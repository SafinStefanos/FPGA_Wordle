library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;


entity uart_tx is
    generic (
        CLKS_PER_BIT : positive := 10417
    );
    port (
        clk : in  std_logic;
        rst_n : in  std_logic;
        tx_start : in  std_logic; --use to start transmit
        tx_data : in  std_logic_vector(7 downto 0); --8 bits of 1 character
        tx_busy : out std_logic; --when this is high, transmission is actively happening
        tx_done : out std_logic; --monopulsed when we hit the stop bit
        RsTx : out std_logic
    );
end uart_tx;


architecture rtl of uart_tx is

    type tx_state_t is (
        tx_idle, --wait for stop
        tx_start_bit, --send our start (0)
        tx_data_bits,
        tx_stop_bit --send our stop (1)
    );

    signal nstate : tx_state_t := tx_idle;
    signal cstate : tx_state_t := tx_idle;

    --This ensures each bit lasts for our CLKS_PER_BIT
    signal clock_count : integer range 0 to CLKS_PER_BIT - 1 := 0;
    --Bit 0 is sent first, and bit 7 last
    signal bit_index   : integer range 0 to 7 := 0;
    --Store the data so we can confirm no corruption
    signal data_reg : std_logic_vector(7 downto 0) := (others => '0');

    signal busy_reg : std_logic := '0';
    signal done_reg : std_logic := '0';
    signal tx_reg   : std_logic := '1';

begin

    tx_busy <= busy_reg;
    tx_done <= done_reg;
    RsTx <= tx_reg;

    su : process(clk, rst_n)
    begin
        if rst_n = '0' then
            cstate<=tx_idle;
        elsif rising_edge(clk) then
            cstate<=nstate;
        end if;
    end process;
    
    OL : process(clk, rst_n)
    begin
        if rst_n = '0' then
            clock_count <= 0;
            bit_index   <= 0;
            data_reg    <= (others => '0');
            busy_reg    <= '0';
            done_reg    <= '0';
            tx_reg      <= '1'; --When reset is low, we raise tx_reg high for idle
        elsif rising_edge(clk) then
            done_reg <= '0';
            case cstate is
                when tx_idle => --Resting state
                    tx_reg      <= '1';
                    busy_reg    <= '0';
                    clock_count <= 0;
                    if tx_start = '1' then --start, but first save to tx_reg so that 
                    --we know if values change during transmission
                        data_reg <= tx_data;
                        busy_reg <= '1';
                        tx_reg   <= '0';
                    end if;
                when tx_start_bit =>
                    if clock_count = CLKS_PER_BIT - 1 then
                        clock_count <= 0;
                        bit_index   <= 0;
                        tx_reg      <= data_reg(0);
                    else
                        clock_count <= clock_count + 1;
                    end if;

                when tx_data_bits =>
                    if clock_count = CLKS_PER_BIT - 1 then
                        clock_count <= 0;
                        if bit_index = 7 then
                            tx_reg <= '1';
                        else
                            bit_index <= bit_index + 1;
                            tx_reg <= data_reg(bit_index + 1);
                        end if;
                    else
                        clock_count <= clock_count + 1;
                    end if;

                when tx_stop_bit =>
                    if clock_count = CLKS_PER_BIT - 1 then
                        clock_count <= 0;
                        busy_reg    <= '0';
                        done_reg    <= '1';
                        tx_reg      <= '1';
                    else
                        clock_count <= clock_count + 1;
                    end if;

            end case;
        end if;
    end process;

    ns : process(cstate, tx_start, clock_count, bit_index)
    begin
        nstate<=cstate;
           case cstate is
                when tx_idle => --Resting state
                    if tx_start = '1' then
                        nstate    <= tx_start_bit;
                    end if;

                when tx_start_bit =>
                    if clock_count = CLKS_PER_BIT - 1 then
                        nstate       <= tx_data_bits;
                    end if;

                when tx_data_bits =>
                    if clock_count = CLKS_PER_BIT - 1 and bit_index = 7 then
                        nstate  <= tx_stop_bit;
                    end if;

                when tx_stop_bit =>
                    if clock_count = CLKS_PER_BIT - 1 then
                        nstate <= tx_idle;
                    end if;
            end case;
    end process;

end rtl;
