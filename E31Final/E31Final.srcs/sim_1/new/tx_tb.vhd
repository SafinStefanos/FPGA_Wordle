library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity tb_uart_tx is
end tb_uart_tx;

architecture simulation of tb_uart_tx is

    constant CLK_PERIOD   : time := 10 ns;
    constant CLKS_PER_BIT : positive := 8;

    signal clk      : std_logic := '0';
    signal rst_n    : std_logic := '0';

    signal tx_start : std_logic := '0';
    signal tx_data  : std_logic_vector(7 downto 0) :=
        (others => '0');

    signal tx_busy  : std_logic;
    signal tx_done  : std_logic;
    signal RsTx     : std_logic;

begin
    -- 100 MHz clock
    clk <= not clk after CLK_PERIOD / 2;


    transmitter_under_test : entity work.uart_tx(rtl)
        generic map (
            CLKS_PER_BIT => CLKS_PER_BIT
        )
        port map (
            clk      => clk,
            rst_n    => rst_n,
            tx_start => tx_start,
            tx_data  => tx_data,
            tx_busy  => tx_busy,
            tx_done  => tx_done,
            RsTx     => RsTx
        );


    stimulus : process
    begin
        -- Reset
        rst_n <= '0';
        wait for 50 ns;
        rst_n <= '1';
        wait for 100 ns;

        -- transmit uppercase A = 0x41
        wait until falling_edge(clk);
        tx_data  <= X"41";
        tx_start <= '1';
        -- tx_start is asserted for one clock
        wait until falling_edge(clk);
        tx_start <= '0';
        -- wait long enough for transmission to finish
        wait until tx_done = '1';
        wait for 200 ns;

        -- Transmit lowercase z = 0x7A
        wait until falling_edge(clk);
        tx_data  <= X"7A";
        tx_start <= '1';
        wait until falling_edge(clk);
        tx_start <= '0';

        wait;
    end process;

end simulation;


