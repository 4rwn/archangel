library ieee;
library pll_125M;
library pll_250M;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity archangel is
    port (
        clk100M_i : in std_logic;

        enet_resetn_1v8_o : out std_logic;
        enet_mdc_o : out std_logic;
        enet_mdio_io : inout std_logic;

        enet_rx_clk_i : in std_logic;
        enet_rx_ctrl_i : in std_logic;
        enet_rx_d_i : in std_logic_vector(3 downto 0);

        enet_tx_clk_o : out std_logic;
        enet_tx_ctrl_o : out std_logic;
        enet_tx_d_o : out std_logic_vector(3 downto 0)
    );
end entity;

architecture rtl of archangel is
    -- System
    signal clk250M : std_logic := '0';
    signal clk250M_lck : std_logic := '0';

    -- PHY MDIO
    signal clk2M5_rise_en : std_logic := '0';
    signal clk2M5_fall_en : std_logic := '0';

    signal mdc : std_logic := '0';
    signal mdio_tx_en : std_logic := '0';
    signal mdio_tx : std_logic := '0';
    signal mdio_rx : std_logic := '0';

    signal mdio_start : std_logic := '0';
    signal mdio_reg_addr : unsigned(4 downto 0) := (others => '0');
    signal cnt : unsigned(19 downto 0) := (0 => '1', others => '0');

    -- RGMII
    signal rx_rgmii_data : std_logic_vector(7 downto 0) := (others => '0');
    signal rx_rgmii_vld : std_logic := '0';
    signal rx_rgmii_err : std_logic := '0';

    signal tx_rgmii_clk : std_logic := '0';
begin



---------
-- MAC --
---------

mac : entity work.mac
port map (
    enet_rx_clk_i => enet_rx_clk_i,

    data_i => rx_rgmii_data,
    vld_i => rx_rgmii_vld,
    err_i => rx_rgmii_err,

    dst_mac_o => open,
    src_mac_o => open,
    tag_o => open,
    tag_vld_o => open,
    ethertype_o => open,
    data_o => open,
    err_o => open,
    vld_o => open
);

-----------
-- RGMII --
-----------

rx_rgmii : entity work.rx_rgmii
port map (
    enet_rx_clk_i => enet_rx_clk_i,
    enet_rx_ctrl_i => enet_rx_ctrl_i,
    enet_rx_d_i => enet_rx_d_i,

    data_o => rx_rgmii_data,
    vld_o => rx_rgmii_vld,
    err_o => rx_rgmii_err
);

enet_tx_clk_o <= tx_rgmii_clk;

-------------------------------------------------
-- MDIO access, reads all registers repeatedly --
-------------------------------------------------

process (clk100M_i)
    constant CLK2M5_DIVIDER : integer := 40;

    variable clk2M5_counter : unsigned(4 downto 0) := (others => '0');
begin
    if rising_edge(clk100M_i) then
        clk2M5_rise_en <= '0';
        clk2M5_fall_en <= '0';

        clk2M5_counter := clk2M5_counter + 1;
        if clk2M5_counter = CLK2M5_DIVIDER / 2 then
            clk2M5_counter := (others => '0');

            mdc <= not mdc;
            if mdc = '0' then
                clk2M5_rise_en <= '1';
            else
                clk2M5_fall_en <= '1';
            end if;
        end if;
    end if;
end process;

process (clk100M_i)
begin
    if rising_edge(clk100M_i) then
        mdio_start <= '0';
        cnt <= cnt + 1;
        if cnt = 0 then
            mdio_start <= '1';
        end if;
        if mdio_start = '1' then
            mdio_reg_addr <= mdio_reg_addr + 1;
        end if;
    end if;
end process;

mdio : entity work.mdio
port map (
    clk100M_i => clk100M_i,
    clk2M5_rise_en_i => clk2M5_rise_en,
    clk2M5_fall_en_i => clk2M5_fall_en,

    start_i => mdio_start,
    rd_nwr_i => '1',
    phy_addr_i => "01111",
    reg_addr_i => std_logic_vector(mdio_reg_addr),
    data_i => (others => '0'),

    done_o => open,
    data_o => open,
    err_o => open,

    mdio_tx_en_o => mdio_tx_en,
    mdio_tx_o => mdio_tx,
    mdio_rx_i => mdio_rx
);

enet_mdc_o <= mdc;
enet_mdio_io <= '0' when mdio_tx_en = '1' and mdio_tx = '0' else 'Z';
mdio_rx <= enet_mdio_io;
enet_resetn_1v8_o <= '0';

---------------------------------
-- RGMII TX clock (125 MHz) --
---------------------------------

rgmii_tx_pll : entity pll_125M.pll_125M
port map (
    refclk => clk100M_i,
    rst => '0',
    outclk_0 => tx_rgmii_clk
);

----------------------------
-- System clock (250 MHz) --
----------------------------

sys_pll : entity pll_250M.pll_250M
port map (
    refclk => clk100M_i,
    rst => '0',
    outclk_0 => clk250M
);

end architecture;
