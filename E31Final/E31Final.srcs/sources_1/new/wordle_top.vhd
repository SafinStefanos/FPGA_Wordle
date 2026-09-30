library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use work.wordle_things.all;


entity wordle_top is
    port (
        clk          : in  std_logic;
        rst_n        : in  std_logic;

        -- Computer terminal to FPGA
        RsRx         : in  std_logic;

        -- FPGA to computer terminal
        RsTx         : out std_logic;

        btn_new_game : in  std_logic;

        -- status
        match        : out std_logic;
        fail         : out std_logic;
        done         : out std_logic
    );
end wordle_top;


architecture rtl of wordle_top is

    -- receiver
    component uart_rx is
        generic (
            CLKS_PER_BIT : positive := 10417
        );
        port (
            clk     : in  std_logic;
            rst_n   : in  std_logic; --reset
            RsRx    : in  std_logic; --receive
            d_out   : out std_logic_vector(7 downto 0);
            d_ready : out std_logic
        );
    end component;


    -- Wordle game logic
    component wordle_logic is
        port (
            clk       : in  std_logic;
            rx_data   : in  std_logic_vector(7 downto 0);
            new_data  : in  std_logic;
            new_game  : in  std_logic;
            --status stuff
            match     : out std_logic;
            fail      : out std_logic;
            done      : out std_logic;
            --tracking
            green_idx_arr        : out index_arr;
            yellow_idx_arr         : out index_arr;
            answer_out : out std_logic_vector(39 downto 0);
            guess_out : out std_logic_vector(39 downto 0)
        );
    end component;


    -- Wordle terminal-output controller
    component wordle_uart_output is
        generic (
            CLKS_PER_BIT : positive := 10417
        );
        port (
            clk            : in  std_logic;
            rst_n          : in  std_logic;
            new_game       : in  std_logic;

            done           : in  std_logic;
            fail           : in  std_logic;
            match          : in  std_logic;

            guess_word     : in  std_logic_vector(39 downto 0);
            answer_word     : in  std_logic_vector(39 downto 0);
            green_indices  : in  index_arr; --these were declared in package
            yellow_indices : in  index_arr;

            RsTx           : out std_logic
        );
    end component;

    -- UART receiver signals
    signal uart_byte : std_logic_vector(7 downto 0); --for 8 bits at a time

    signal uart_ready : std_logic;


    -- Wordle signals
    signal match_internal : std_logic;
    signal fail_internal : std_logic;
    signal done_internal : std_logic;
    signal green_internal : index_arr := (others => 7);
    signal yellow_internal : index_arr := (others => 7);
    signal answer_internal : std_logic_vector(39 downto 0) := (others => '0');
    signal guess_internal :std_logic_vector(39 downto 0) := (others => '0');

begin

    -- Status outputs
    match <= match_internal;
    fail  <= fail_internal;
    done  <= done_internal;

    -- Receive characters from PuTTY (I had to researxh how to use this because
    --had never even heard of it before)
    uart_receiver : uart_rx
        generic map (
            CLKS_PER_BIT => 10417
        )
        port map (
            clk     => clk,
            rst_n   => rst_n,
            RsRx    => RsRx,

            d_out   => uart_byte,
            d_ready => uart_ready
        );

    -- Process the Wordle guess
    wordle_game : wordle_logic
        port map (
            clk       => clk,
            rx_data   => uart_byte,
            new_data  => uart_ready,
            new_game  => btn_new_game,

            match     => match_internal,
            fail      => fail_internal,
            done      => done_internal,

            green_idx_arr => green_internal,
            yellow_idx_arr         => yellow_internal,
            answer_out => answer_internal,
            guess_out => guess_internal
        );


    -- Print results back to PuTTY
    terminal_output : wordle_uart_output
        generic map (
            CLKS_PER_BIT => 10417
        )
        port map (
            clk            => clk,
            rst_n          => rst_n,
            new_game       => btn_new_game,

            done           => done_internal,
            fail           => fail_internal,
            match          => match_internal,

            guess_word     => guess_internal,
            answer_word => answer_internal,
            green_indices  => green_internal,
            yellow_indices => yellow_internal,

            RsTx           => RsTx
        );

end rtl;


