library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity mac is
    port (
        enet_rx_clk_i : in std_logic;

        data_i : in std_logic_vector(7 downto 0);
        vld_i : in std_logic;
        err_i : in std_logic;
        
        dst_mac_o : out std_logic_vector(47 downto 0);
        src_mac_o : out std_logic_vector(47 downto 0);
        tag_o : out std_logic_vector(31 downto 0);
        tag_vld_o : out std_logic;
        ethertype_o : out std_logic_vector(15 downto 0);

        data_o : out std_logic_vector(7 downto 0);
        err_o : out std_logic;
        vld_o : out std_logic
    );
end entity;

architecture rtl of mac is
    type state_t is (IDLE, PRE, HEAD, DATA, FCS, ERR, SKIP);
        
    signal state : state_t := IDLE;

    signal in_delay : std_logic_vector(39 downto 0) := (others => '0');
    signal data_d4 : std_logic_vector(7 downto 0) := (others => '0');
    signal vld_d4 : std_logic := '0';
    signal err_d4 : std_logic := '0';

    signal tag : std_logic_vector(31 downto 0) := (others => '0');
    signal tag_vld : std_logic := '0';

    signal idx : unsigned(10 downto 0) := (others => '0');
    signal header : std_logic_vector(143 downto 0) := (others => '0');
    signal crc : std_logic_vector(31 downto 0) := (others => '0');
begin

process (enet_rx_clk_i)
begin
    if rising_edge(enet_rx_clk_i) then
        in_delay <= in_delay(29 downto 0) & data_i & vld_i & err_i;
    end if;
end process;

data_d4 <= in_delay(39 downto 32);
vld_d4 <= in_delay(31);
err_d4 <= in_delay(30);

process (enet_rx_clk_i)
begin
    if rising_edge(enet_rx_clk_i) then
        case state is
            when IDLE =>
                if vld_d4 = '1' then
                    idx <= (others => '0');
                    state <= PRE;
                end if;

            when PRE =>
                if vld_d4 = '0' or err_d4 = '1' then
                    state <= ERR;
                else
                    if idx = 6 then
                        if data_d4 = x"D5" then
                            idx <= (others => '0');
                            state <= HEAD;
                        else
                            state <= ERR;
                        end if;
                    else
                        if data_d4 /= x"55" then
                            state <= ERR;
                        else
                            idx <= idx + 1;
                        end if;
                    end if;
                end if;

            when HEAD =>
                if vld_d4 = '0' or err_d4 = '1' then
                    state <= ERR;
                else 
                    idx <= idx + 1;
                    header(143 - 8*to_integer(idx) downto 136 -  8*to_integer(idx)) <= data_d4;
                    
                    if idx = 13 and (header(47 downto 40) & data_d4) /= x"8100" then
                        state <= DATA;
                    end if;
                    if idx = 17 and tag_vld = '1' then
                        state <= DATA;
                    end if;
                end if;

            when DATA =>
                if vld_d4 = '0' or err_d4 = '1' then
                    state <= ERR;
                elsif vld_i = '0'  then
                    state <= FCS;
                end if;
            
            when FCS =>
                if vld_d4 = '0' then
                    if crc = x"DEBB20E3" then
                        state <= IDLE;
                    else
                        state <= ERR;
                    end if;
                elsif err_d4 = '1' then
                    state <= ERR;
                end if;
                
            when ERR =>
                state <= SKIP;

            when SKIP =>
                if vld_d4 = '0' then
                    state <= IDLE;
                end if;
        
            when others =>
                null;
        end case;
    end if;
end process;

dst_mac_o <= header(143 downto 96);
src_mac_o <= header(95 downto 48);
tag <= header(47 downto 16);
tag_vld <= '1' when tag(31 downto 16) = x"8100" else '0';
ethertype_o <= header(47 downto 32) when tag_vld = '0' else header(15 downto 0);

data_o <= data_d4;
vld_o <= '1' when (state = DATA and vld_i = '1') or state = ERR else '0';
err_o <= '1' when state = ERR else '0';

process (enet_rx_clk_i)
    variable c : std_logic_vector(31 downto 0);
begin
    if rising_edge(enet_rx_clk_i) then
        case state is
            when PRE =>
                crc <= x"FFFFFFFF";

            when HEAD | DATA | FCS =>
                c := crc;
                for i in 0 to 7 loop
                    if (c(0) xor data_d4(i)) = '1' then
                        c := ('0' & c(31 downto 1)) xor x"EDB88320";
                    else
                        c := '0' & c(31 downto 1);
                    end if;
                end loop;
                crc <= c;
        
            when others =>
                null;
        end case;
    end if;
end process;

tag_o <= tag;
tag_vld_o <= tag_vld;

end architecture;