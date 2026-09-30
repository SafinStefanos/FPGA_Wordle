library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;


entity uart_rx is
    generic (
        CLKS_PER_BIT : positive := 10417
    );
    port (
        clk     : in  std_logic;
        rst_n   : in  std_logic;
        RsRx    : in  std_logic; 

        d_out   : out std_logic_vector(7 downto 0);
        d_ready : out std_logic
    );
end uart_rx;


architecture rtl of uart_rx is

    type state_t is (
        idle,
        start_bit,
        data_bits,
        stop_bit,
        cleanup
    );

    signal cstate : state_t := idle; --initialize to idle
    signal nstate : state_t := idle; --initialize to idle

    signal rx_sync_1 : std_logic := '1'; --idle is set to high
    signal rx_sync_2 : std_logic := '1';

    signal clock_count : integer range 0 to CLKS_PER_BIT - 1 := 0;
    
    signal bit_index : integer range 0 to 7 := 0;
    signal data_register : std_logic_vector(7 downto 0) := (others => '0');
    signal ready_register :
        std_logic := '0';

begin

    d_out   <= data_register;
    d_ready <= ready_register;

    -- Synchronize the asynchronous UART input
    synchronizer : process(clk, rst_n)
    begin
        if rst_n = '0' then
            rx_sync_1 <= '1';
            rx_sync_2 <= '1';

        elsif rising_edge(clk) then
            rx_sync_1 <= RsRx;
            rx_sync_2 <= rx_sync_1; --delaying for sampling
        end if;
    end process;
    
    next_state_logic : process( cstate, rx_sync_2, clock_count, bit_index)
    begin
        nstate <= cstate;

        case cstate is
            when idle =>
                if rx_sync_2 = '0' then
                    nstate <= start_bit;
                end if;

            when start_bit =>
                if clock_count = (CLKS_PER_BIT - 1)/2 then
                    if rx_sync_2 = '0' then
                        nstate <= data_bits;
                    else
                        nstate <= idle;
                    end if;
                end if;

            when data_bits =>
                if clock_count = CLKS_PER_BIT - 1 and bit_index = 7 then
                    nstate <= stop_bit;
                end if;

            when stop_bit =>
                if clock_count = CLKS_PER_BIT - 1 then
                    nstate <= cleanup;
                end if;

            when cleanup =>
                nstate <= idle;
        end case;
    end process next_state_logic;




    receiver : process(clk, rst_n)
    begin
        if rst_n = '0' then
            clock_count    <= 0;
            bit_index     <= 0;
            data_register  <= (others => '0');
            ready_register <= '0';
        elsif rising_edge(clk) then
            -- d_ready is normally low
            ready_register <= '0';
            case cstate is
                -- Wait for the start bit
                when idle =>
                    clock_count <= 0;
                    bit_index   <= 0;

                -- verify the start bit at its center
                when start_bit =>
                    if clock_count =
                        (CLKS_PER_BIT - 1) / 2 then
                        clock_count <= 0;
                    else
                        clock_count <= clock_count + 1;
                    end if;

                -- receive eight data bits
                when data_bits =>
                    if clock_count =
                        CLKS_PER_BIT - 1 then
                        clock_count <= 0;
                        -- Sends its least-significant bit first
                        data_register(bit_index) <= rx_sync_2;

                        if bit_index = 7 then
                            bit_index <= 0;
                        else
                            bit_index <= bit_index + 1;
                        end if;
                    else
                        clock_count <= clock_count + 1;
                    end if;

                -- Receive the stop bit
                when stop_bit =>
                    if clock_count = CLKS_PER_BIT - 1 then
                        clock_count <= 0;

                        if rx_sync_2 = '1' then
                            ready_register <= '1';
                        end if;
                    else
                        clock_count <= clock_count + 1;
                    end if;
                -- One dead clock before the next byte
                when cleanup =>
                    null;
            end case;
        end if;
    end process;

-- update
    Supdate : process(clk, rst_n)--was easier to put reset in state update to override
    begin
        if rst_n = '0' then
            cstate <= idle;
        elsif rising_edge(clk) then
            cstate <= nstate;
        end if;
    end process supdate;
      
end rtl;