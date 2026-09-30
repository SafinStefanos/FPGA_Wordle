library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use std.textio.all;
use work.wordle_things.all;


entity wordle_uart_output is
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
        answer_word : in std_logic_vector(39 downto 0);

        green_indices  : in  index_arr;
        yellow_indices : in  index_arr;

        RsTx           : out std_logic
    );
end wordle_uart_output;


architecture rtl of wordle_uart_output is

    -- UART transmitter
    component uart_tx is
        generic (
            CLKS_PER_BIT : positive := 10417
        );
        port (
            clk      : in  std_logic;
            rst_n    : in  std_logic;

            tx_start : in  std_logic;
            tx_data  : in  std_logic_vector(7 downto 0);

            tx_busy  : out std_logic;
            tx_done  : out std_logic;

            RsTx     : out std_logic
        );
    end component;


    -- Controller types
    type controller_state_t is ( wait_done,  wait_for_result, send_heading, send_result,
  wait_tx
    );

    type result_t is (
        colors_result, --colors
        fail_result,  --fail
        match_result  --latch
    );

    type saved_index_arr_t is array(0 to 4) of integer;


    -- Controller registers
    signal cstate : controller_state_t := wait_done;
    signal nstate : controller_state_t := wait_done;
     --choose between send heading and send result
    signal return_state : controller_state_t := send_heading;
    
    --saved results. All of this is because the data can disappear after transmission
    signal result_kind : result_t := colors_result; --which result do we print?
    signal saved_guess : std_logic_vector(39 downto 0) := (others => '0'); 
    signal saved_green : saved_index_arr_t := (others => 7);
    signal saved_yellow : saved_index_arr_t := (others => 7);
    
    
    signal attempt_number : integer range 1 to 6 := 1;
    signal character_index : integer range 0 to 18 := 0; --What should be sent to PuTTY?  
    signal saved_answer : std_logic_vector(39 downto 0) := (others => '0');

    -- transmitter control signals
    signal tx_start : std_logic := '0';
    signal tx_data : std_logic_vector(7 downto 0) := (others => '0');
    signal tx_busy : std_logic;
    signal tx_done : std_logic;


    -- ASCII constants
    constant ASCII_CR : std_logic_vector(7 downto 0) := X"0D";
    constant ASCII_LF : std_logic_vector(7 downto 0) := X"0A";


    -- checks whether a letter position is in an index array
    function contains(
        arr   : saved_index_arr_t;
        value : integer
    ) return boolean is
    begin
        for k in arr'range loop
            if arr(k) = value then
                return true;
            end if;
        end loop;

        return false;
    end function;


    function heading_character( --Just telling you stuff like which guess sequentially bc of the comm protocol.
        position : integer;
        attempt : integer;
        guess : std_logic_vector(39 downto 0)
    ) return std_logic_vector is
    begin
        case position is
            when 0 =>
                return ASCII_CR; -- \n
            when 1 =>
                return ASCII_LF; 
            when 2 =>
                return X"47"; -- G
            when 3 =>
                return X"75"; -- u
            when 4 =>
                return X"65"; -- e
            when 5 =>
                return X"73"; -- s
            when 6 =>
                return X"73"; -- s
            when 7 =>
                return X"20"; -- space
            when 8 =>
                return std_logic_vector(
                    to_unsigned(16#30# + attempt, 8)--ascii 0 + attempt number
                );

            when 9 =>
                return X"3A"; -- :
            when 10 =>
                return X"20"; -- space
            when 11 =>
                return guess(39 downto 32);
            when 12 =>
                return guess(31 downto 24);
            when 13 =>
                return guess(23 downto 16);
            when 14 =>
                return guess(15 downto 8);
            when 15 =>
                return guess(7 downto 0);
            when 16 =>
                return ASCII_CR;
            when others =>
                return ASCII_LF;
        end case;
    end function;

    -- Returns one character from the result line
    function result_character(
        position : integer;
        kind     : result_t;
        greens   : saved_index_arr_t;
        yellows  : saved_index_arr_t;
        answer : std_logic_vector(39 downto 0)
    ) return std_logic_vector is
    begin
        case kind is
            -- Print FAIL
            when fail_result =>
                case position is
                    when 0 =>
                        return X"46"; -- F
                    when 1 =>
                        return X"41"; -- A
                    when 2 =>
                        return X"49"; -- I
                    when 3 =>
                        return X"4C"; -- L
                    when 4 =>
                        return X"3A"; -- :
                    when 5 =>
                        return X"20"; -- space
                    when 6 =>
                        return answer(39 downto 32);
                    when 7 =>
                        return answer(31 downto 24);
                    when 8 =>
                        return answer(23 downto 16);
                    when 9 =>
                        return answer(15 downto 8);
                    when 10 =>
                        return answer(7 downto 0);
                    when 11 =>
                        return ASCII_CR;
                    when 12 =>
                        return ASCII_LF;
                    when 13 =>
                        return ASCII_LF;
                    when others =>
                        return ASCII_CR;
                end case;
            -- Print MATCH
            when match_result =>
                case position is
                    when 0 =>
                        return X"4D"; -- M
                    when 1 =>
                        return X"41"; -- A
                    when 2 =>
                        return X"54"; -- T
                    when 3 =>
                        return X"43"; -- C
                    when 4 =>
                        return X"48"; -- H
                    when 5 =>
                        return ASCII_CR;
                    when others =>
                        return ASCII_LF;
                end case;
            -- Print five G/Y/_ characters
            when colors_result =>
                if position <= 4 then
                    -- Green takes priority
                    if contains(greens, position) then
                        return X"47"; -- G
                    elsif contains(yellows, position) then
                        return X"59"; -- Y
                    else
                        return X"5F"; -- _
                    end if;
                elsif position = 5 then
                    return ASCII_CR;
                else
                    return ASCII_LF;
                end if;

        end case;
    end function;

begin

    -- UART transmitter instance
    transmitter : uart_tx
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


    -- Output controller
    
    
    su : process(clk, rst_n)
    begin 
        if rst_n = '0' then --we reset
            cstate <= wait_done;
        elsif rising_edge(clk) then
            if new_game = '1' then
                cstate <= wait_done;
            else
                cstate <= nstate;
            end if;
        end if;
    end process su;
    
    ns : process(cstate, done, tx_busy, tx_done, return_state, character_index, result_kind)
    begin
        nstate <= cstate;
        case cstate is
         -- Wait for Wordle to complete a guess
            when wait_done =>
                if done = '1' then
                    nstate <= wait_for_result;
                end if;
            when wait_for_result =>
                nstate <= send_heading;

            when send_heading =>
                if tx_busy = '0' then
                    nstate <= wait_tx;
                end if;
                
            when send_result =>
                if tx_busy = '0' then
                    nstate <= wait_tx;
                end if;
                
                    -- Wait for the transmitter to finish

            when wait_tx =>
            if tx_done = '1' then
                    if return_state = send_heading then
                        if character_index = 17 then
                            nstate <= send_result;
                    else
                        nstate <= send_heading;
                    end if;

                else
                    if (result_kind = fail_result and character_index = 13)
                    or(result_kind = match_result and character_index = 6)
                    or(result_kind = colors_result and character_index = 6) then
                        nstate <= wait_done;

                    else
                        nstate <= send_result;
                    end if;
                 end if;
           end if;

           end case;
    end process;

    
    output : process(clk, rst_n)
    begin
        if rst_n = '0' then --we reset
            return_state    <= send_heading;
            result_kind     <= colors_result;

            saved_guess     <= (others => '0');
            saved_answer     <= (others => '0');
            saved_green     <= (others => 7);
            saved_yellow    <= (others => 7);

            attempt_number  <= 1;
            character_index <= 0;

            tx_start        <= '0';
            tx_data         <= (others => '0');

        elsif rising_edge(clk) then
            -- Monopulse tx_start
            tx_start <= '0';

            if new_game = '1' then
                return_state    <= send_heading;
                result_kind     <= colors_result;
                attempt_number  <= 1;
                character_index <= 0;

            else
                case cstate is
                    -- Wait for Wordle to complete a guess
                    when wait_done =>
                        if done = '1' then --save the complete result
                            saved_guess <= guess_word;
                            saved_answer <= answer_word;
                            for k in 0 to 4 loop
                                saved_green(k) <= green_indices(k);
                                saved_yellow(k) <= yellow_indices(k);
                            end loop;
                            -- Wordle currently updates match/fail
                            -- after the done pulse.
                        end if;

                    -- Wait one clock for match/fail
                    when wait_for_result =>
                        if fail = '1' then
                            result_kind <= fail_result;
                        elsif match = '1' then
                            result_kind <= match_result;
                        else
                            result_kind <= colors_result;
                        end if;
                        character_index <= 0;

                    -- Send "Guess N: WORD"
                    when send_heading =>
                        if tx_busy = '0' then
                            tx_data <= heading_character(character_index,
                                attempt_number,
                                saved_guess
                            );

                            tx_start     <= '1';
                            return_state <= send_heading;
                        end if;


                    -- Send G/Y/R, FAIL, or MATCH
                    when send_result =>
                        if tx_busy = '0' then
                            tx_data <= result_character(
                                character_index,
                                result_kind,
                                saved_green,
                                saved_yellow,
                                saved_answer
                            );

                            tx_start     <= '1';
                            return_state <= send_result;
                        end if;


                    -- Wait for the transmitter to finish

                    when wait_tx =>
                        if tx_done = '1' then

                            if return_state = send_heading then
                                if character_index = 17 then
                                    character_index <= 0;

                                else
                                    character_index <=
                                        character_index + 1;
                                end if;

                            else
                                -- Result-line completion
                                if (result_kind = fail_result and character_index = 13)
                                    or(result_kind = match_result and character_index = 6)
                                    or(result_kind = colors_result and character_index = 6)
                                then
                                    if attempt_number < 6 then
                                        attempt_number <=
                                            attempt_number + 1;
                                    end if;
                                    character_index <= 0;

                                else
                                    character_index <= character_index + 1;
                                end if;

                            end if;
                        end if;

                end case;
            end if;
        end if;
    end process;

end rtl;


