library ieee;
use ieee.std_logic_1164.all;

entity rx_rgmii is
    port (
        enet_rx_clk_i : in std_logic;
        enet_rx_ctrl_i : in std_logic;
        enet_rx_d_i : in std_logic_vector(3 downto 0);

        data_o : out std_logic_vector(7 downto 0);
        vld_o : out std_logic;
        err_o : out std_logic
    );
end entity;

architecture rtl of rx_rgmii is
    signal data_h : std_logic_vector(4 downto 0) := (others => '0');
    signal data_h_d : std_logic_vector(4 downto 0) := (others => '0');
    signal data_l : std_logic_vector(4 downto 0) := (others => '0');
begin

ddio : entity work.rgmii_ddio_in
port map(
    datain => enet_rx_ctrl_i & enet_rx_d_i,
    inclock => enet_rx_clk_i,
    dataout_h => data_h,
    dataout_l => data_l
);

process (enet_rx_clk_i)
begin
    if rising_edge(enet_rx_clk_i) then
        data_h_d <= data_h;
    end if;
end process;

data_o <= data_l(3 downto 0) & data_h_d(3 downto 0);
vld_o <= data_h_d(4);
err_o <= data_h_d(4) xor data_l(4);

end architecture;