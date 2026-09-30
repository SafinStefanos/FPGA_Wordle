library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity tb_uart_rx is
end tb_uart_rx;

architecture simulation of tb_uart_rx is

    constant CLK_PERIOD   : time := 10 ns;
    constant CLKS_PER_BIT : positive := 8;
    constant BIT_PERIOD   : time :=
        CLK_PERIOD * CLKS_PER_BIT;

    signal clk     : std_logic := '0';
    signal rst_n   : std_logic := '0';
    signal RsRx    : std_logic := '1';

    signal d_out   : std_logic_vector(7 downto 0);
    signal d_ready : std_logic;

    -- sends one complete UART character.
    procedure send_byte(
        signal serial_line : out std_logic;
        constant value     : in std_logic_vector(7 downto 0)
    ) is
    begin
        -- Start bit
        serial_line <= '0';
        wait for BIT_PERIOD;
        -- 8 data bits, lsb first
        for i in 0 to 7 loop
            serial_line <= value(i);
            wait for BIT_PERIOD;
        end loop;

        -- Stop bit
        serial_line <= '1';
        wait for BIT_PERIOD;
    end procedure;

begin
    -- 100 MHz clock
    clk <= not clk after CLK_PERIOD / 2;


    receiver_under_test : entity work.uart_rx(rtl)
        generic map (
            CLKS_PER_BIT => CLKS_PER_BIT
        )
        port map (
            clk     => clk,
            rst_n   => rst_n,
            RsRx    => RsRx,
            d_out   => d_out,
            d_ready => d_ready
        );


    stimulus : process
    begin
        -- Reset
        rst_n <= '0';
        RsRx  <= '1';
        wait for 50 ns;

        rst_n <= '1';
        wait for 100 ns;
        
        -- send uppercase A = 0x41
        send_byte(RsRx, X"41");

        -- Idle time between characters
        wait for 5 * BIT_PERIOD;
        -- send lowercase z = 0x7A
        send_byte(RsRx, X"7A");

        wait;
    end process;

end simulation;


