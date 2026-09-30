library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use work.wordle_things.all;

ENTITY wordle_logic IS
PORT ( 	clk			: in	STD_LOGIC;
		rx_data			: in STD_LOGIC_VECTOR(7 downto 0);
        new_data, new_game		: in  STD_Logic;
        match, fail		: out	STD_LOGIC;
        done            : out STD_LOGIC;
        green_idx_arr, yellow_idx_arr : out index_arr;
        guess_out : out std_logic_vector(39 downto 0);
        answer_out : out std_logic_vector(39 downto 0)
        );
end wordle_logic;


architecture behavioral of wordle_logic is


type regfile_type is array(0 to 4) of std_logic_vector(7 downto 0);

type word_array is array (0 to 127) of std_logic_vector(39 downto 0);

signal green, yellow : index_arr := (others => 7); --from the package
signal word, input : regfile_type:= (others => (others => '0'));

type state is (idle_reset, idle_wait, shift, delete_char, gCheck, yCheck, updateDisp, win, loss);
signal nex, curr : state := idle_reset;
signal green_ct, yellow_ct, game_ct, in_ct, i, j : unsigned(2 downto 0) := "000";
signal word_list_idx : unsigned(6 downto 0) := "0000000";

constant ASCII_BS  : std_logic_vector(7 downto 0) := X"08"; --backspace
constant ASCII_DEL : std_logic_vector(7 downto 0) := X"7F"; --delete
constant ASCII_CR  : std_logic_vector(7 downto 0) := X"0D"; --\n
constant ASCII_LF  : std_logic_vector(7 downto 0) := X"0A"; --down one line

-- used claude to generate this as I did not want to write out all 128 lines
constant WORD_LIST : word_array := (
  0 => "0110000101110000011100000110110001100101",  -- apple
  1 => "0110001001110010011000010111011001100101",  -- brave
  2 => "0110001101101000011000010110100101110010",  -- chair
  3 => "0110010001100001011011100110001101100101",  -- dance
  4 => "0110010101100001011001110110110001100101",  -- eagle
  5 => "0110011001100001011000100110110001100101",  -- fable
  6 => "0110011101101100011011110111001001111001",  -- glory
  7 => "0110100001101111011101010111001101100101",  -- house
  8 => "0110100101101101011000010110011101100101",  -- image
  9 => "0110101001101111011010110110010101110010",  -- joker
  10 => "0110101101101110011010010110011001100101",  -- knife
  11 => "0110110001100101011011010110111101101110",  -- lemon
  12 => "0110110101100001011011100110011101101111",  -- mango
  13 => "0110111001101111011000100110110001100101",  -- noble
  14 => "0110111101100011011001010110000101101110",  -- ocean
  15 => "0111000001101001011000010110111001101111",  -- piano
  16 => "0111000101110101011001010110010101101110",  -- queen
  17 => "0111001001101001011101100110010101110010",  -- river
  18 => "0111001101101110011000010110101101100101",  -- snake
  19 => "0111010001100001011000100110110001100101",  -- table
  20 => "0111010101101110011000110110110001100101",  -- uncle
  21 => "0111011001101001011101100110100101100100",  -- vivid
  22 => "0111011101100001011101000110010101110010",  -- water
  23 => "0111100001100101011011100110111101101110",  -- xenon
  24 => "0111100101101001011001010110110001100100",  -- yield
  25 => "0111101001100101011000100111001001100001",  -- zebra
  26 => "0110000101100011011101000110111101110010",  -- actor
  27 => "0110001001101100011001010110111001100100",  -- blend
  28 => "0110001101110010011010010111001101110000",  -- crisp
  29 => "0110010001110111011001010110110001101100",  -- dwell
  30 => "0110010101101100011000100110111101110111",  -- elbow
  31 => "0110011001101100011010010110111001110100",  -- flint
  32 => "0110011101110010011000010111001101110000",  -- grasp
  33 => "0110100001101111011011100110010101111001",  -- honey
  34 => "0110100101101110011001000110010101111000",  -- index
  35 => "0110101001101111011011000110110001111001",  -- jolly
  36 => "0110101101101110011011110110001101101011",  -- knock
  37 => "0110110001100001011100000111001101100101",  -- lapse
  38 => "0110110101101111011101000110111101110010",  -- motor
  39 => "0110111001100101011100100111011001100101",  -- nerve
  40 => "0110111101110010011000100110100101110100",  -- orbit
  41 => "0111000001101111011101010110001101101000",  -- pouch
  42 => "0111000101110101011010010111001001101011",  -- quirk
  43 => "0111001001100001011011000110110001111001",  -- rally
  44 => "0111001101100011011001010110111001110100",  -- scent
  45 => "0111010001101001011001110110010101110010",  -- tiger
  46 => "0111010101110011011010000110010101110010",  -- usher
  47 => "0111011001100001011101010110110001110100",  -- vault
  48 => "0111011101101000011010010111001101110100",  -- whist
  49 => "0111100101100101011000010111001001101110",  -- yearn
  50 => "0111101001101111011011100110000101101100",  -- zonal
  51 => "0110000101101101011000100110010101110010",  -- amber
  52 => "0110001001101100011000010111101001100101",  -- blaze
  53 => "0110001101110010011000010110111001100101",  -- crane
  54 => "0110010001110010011010010110011001110100",  -- drift
  55 => "0110010101110110011001010110111001110100",  -- event
  56 => "0110011001101100011000010110110101100101",  -- flame
  57 => "0110011101110010011000010111000001100101",  -- grape
  58 => "0110100001101111011101100110010101110010",  -- hover
  59 => "0110100101100100011001010110000101101100",  -- ideal
  60 => "0110101001101111011010010110111001110100",  -- joint
  61 => "0110101101101110011001010110010101101100",  -- kneel
  62 => "0110110001110101011000110110101101111001",  -- lucky
  63 => "0110110101101001011100100111010001101000",  -- mirth
  64 => "0110111001110101011001000110011101100101",  -- nudge
  65 => "0110111101101100011010010111011001100101",  -- olive
  66 => "0111000001101100011101010110110101100010",  -- plumb
  67 => "0111000101110101011010010110110001110100",  -- quilt
  68 => "0111001001101111011000010111001101110100",  -- roast
  69 => "0111001101110000011010010110101101100101",  -- spike
  70 => "0111010001110010011000010110001101100101",  -- trace
  71 => "0111010101110010011000100110000101101110",  -- urban
  72 => "0111011001100001011100000110111101110010",  -- vapor
  73 => "0111011101101000011000010110110001100101",  -- whale
  74 => "0111100101100001011000110110100001110100",  -- yacht
  75 => "0111101001100101011100110111010001111001",  -- zesty
  76 => "0110000101101001011100110110110001100101",  -- aisle
  77 => "0110001001100101011011100110001101101000",  -- bench
  78 => "0110001101101000011000010111001001101101",  -- charm
  79 => "0110010001101111011110100110010101101110",  -- dozen
  80 => "0110010101111000011000010110110001110100",  -- exalt
  81 => "0110011001110010011011110111001101110100",  -- frost
  82 => "0110011101110010011011110110111101101101",  -- groom
  83 => "0110100001100101011010010111001101110100",  -- heist
  84 => "0110100101110110011011110111001001111001",  -- ivory
  85 => "0110101001110101011011010110001001101111",  -- jumbo
  86 => "0110101101100001011110010110000101101011",  -- kayak
  87 => "0110110001100001011101000110001101101000",  -- latch
  88 => "0110110101100101011001000110000101101100",  -- medal
  89 => "0110111001101111011100100111010001101000",  -- north
  90 => "0110111101110000011001010111001001100001",  -- opera
  91 => "0111000001101001011110000110010101101100",  -- pixel
  92 => "0111000101110101011011110111010001100001",  -- quota
  93 => "0111001001100001011101100110010101101110",  -- raven
  94 => "0111001101110000011011110110111101101110",  -- spoon
  95 => "0111010001110010011011110110110001101100",  -- troll
  96 => "0111010101101110011010010110011001111001",  -- unify
  97 => "0111011001101001011110000110010101101110",  -- vixen
  98 => "0111011101110010011010010111001101110100",  -- wrist
  99 => "0111100101101111011001000110010101101100",  -- yodel
  100 => "0111101001101001011100000111000001111001",  -- zippy
  101 => "0110000101101101011101010111001101100101",  -- amuse
  102 => "0110001001101100011101010111001101101000",  -- blush
  103 => "0110001101100001011100110111010001100101",  -- caste
  104 => "0110010001110010011000010110011001110100",  -- draft
  105 => "0110010101101100011010010111010001100101",  -- elite
  106 => "0110011001100101011000010111001101110100",  -- feast
  107 => "0110011101110010011000010110100101101110",  -- grain
  108 => "0110100001100101011001000110011101100101",  -- hedge
  109 => "0110100101110011011100110111010101100101",  -- issue
  110 => "0110101001100101011011000110110001111001",  -- jelly
  111 => "0110101101101110011001010110000101100100",  -- knead
  112 => "0110110001101111011110010110000101101100",  -- loyal
  113 => "0110110101101111011101010110111001100100",  -- mound
  114 => "0110111001100001011100110111010001111001",  -- nasty
  115 => "0110111101110101011101000110010001101111",  -- outdo
  116 => "0111000001100101011000010111001001101100",  -- pearl
  117 => "0111000101110101011000010110101101100101",  -- quake
  118 => "0111001001101001011001110110100101100100",  -- rigid
  119 => "0111001101101111011011000110100101100100",  -- solid
  120 => "0111010001100001011100110111010001100101",  -- taste
  121 => "0111010101101110011010010111010001100101",  -- unite
  122 => "0111011001101111011101110110010101101100",  -- vowel
  123 => "0111011101110010011000010111010001101000",  -- wrath
  124 => "0111100101101111011101010110111001100111",  -- young
  125 => "0110001101101001011001000110010101110010",  -- cider
  126 => "0110010001101001011101100110010101110010",  -- diver
  127 => "0110010101101101011000100110010101110010"  -- ember
);

--gives a true when val is in the array so we dont repeat.
function contains(arr : index_arr; value : integer) return boolean is
begin --To return 1 bit at a time
    for i in arr'range loop
        if arr(i) = value then
            return true; --effectively finds the matches
        end if;
    end loop;

    return false; --If no matches, false
end function;


BEGIN
	SU : process(clk) begin
    	if rising_edge(clk) then
        	curr <= nex;
        end if;
    end process SU;
    
    NSL : process(curr, new_data, rx_data, in_ct, word, game_ct, i, j, green_ct, new_game, input) begin
        	nex <= curr;
        	case curr is 
            	when idle_reset =>
                	nex <= idle_wait;
                when idle_wait =>
                    if new_game = '1' then
                    	nex <= idle_reset;
                    elsif new_data = '1' then
						if (rx_data = ASCII_BS) or (rx_data = ASCII_DEL) then
							if in_ct /= "000" then
								nex <= delete_char;
							end if;
						elsif (rx_data = ASCII_CR) or (rx_data = ASCII_LF) then
							nex <= idle_wait;
						elsif ((unsigned(rx_data) >= to_unsigned(16#41#, 8)) and --ranges for ascii valid  chars
						       (unsigned(rx_data) <= to_unsigned(16#5A#, 8))) or
						      ((unsigned(rx_data) >= to_unsigned(16#61#, 8)) and
						       (unsigned(rx_data) <= to_unsigned(16#7A#, 8))) then
							nex <= shift;
						end if;
                   	end if;
                when shift =>
                	if in_ct = "100" then --if all 5 letters then
                    	nex <= gCheck;
                    else 
                    	nex <= idle_wait;
                    end if;
                when delete_char =>
					nex <= idle_wait;
                when gCheck =>
                	if i = "100" then
                		if green_ct = "100" and input(4) = word(4) then 
                		--first 4 letters match but vhdl updates weirdly so mannual check for last letter
                			nex <= win;
                    	else 
                    		nex <= yCheck;
                    	end if;
                    end if;
                    
                when yCheck =>
                	if i = "100" and j = "100" then --when we compare last input
                    	nex <= updateDisp;
                    end if;
                when updateDisp =>
                	if game_ct = "110" then --was the 6th guess
                	--this works because corrrect guesses would never get here
                    	nex <= loss;
                    else
                    	nex <= idle_wait;
                    end if;
                when win =>
                	if new_game = '1' then
                    	nex <= idle_reset;
                    end if;
                when loss =>
                	if new_game = '1' then
                    	nex <= idle_reset;
                    end if;
                when others =>
            end case;
    end process NSL;
    
    OL : process(clk, curr)
    begin
    	if rising_edge(clk) then
			done <= '0'; -- default: done is only a monopulse
        	case curr is
            	when idle_reset =>
                	match <= '0'; --new game
                    fail <= '0';
                    game_ct <= "000";
                    
                    
                when idle_wait => --load the word
                    word(0) <= WORD_LIST(to_integer( --Didn't fit on screen
                    unsigned(word_list_idx)))(39 downto 32);
                    word(1) <= WORD_LIST(to_integer(
                    unsigned(word_list_idx)))(31 downto 24);
                    word(2) <= WORD_LIST(to_integer(
                    unsigned(word_list_idx)))(23 downto 16);
                    word(3) <= WORD_LIST(to_integer(
                    unsigned(word_list_idx)))(15 downto 8);
                    word(4) <= WORD_LIST(to_integer(
                    unsigned(word_list_idx)))(7 downto 0);
                    
                when shift =>
                	input(to_integer(in_ct)) <= rx_data; --store byte in that position
                	--too lazy to deal with cases so we make everything lowercase with automatic +32
                    input(to_integer(in_ct))(5)  <= '1'; 
                    if in_ct = "100" then --we got 5th letter
                        game_ct <= game_ct + 1;
                        green <= (others => 7);
                        yellow <= (others => 7);
                        i <= "000"; --start back at pos 0
                        j <= "000";
                        green_ct <= "000"; --we havent recorded results for positions yet
                        yellow_ct <= "000";
                        in_ct <= "000";
                    else
                    	in_ct <= in_ct + 1;
                    end if;

				when delete_char =>
					-- only entered when at least one letter exists
					input(to_integer(in_ct) - 1) <= (others => '0');
					in_ct <= in_ct - 1;
                    
                when gCheck => --doing Greens
                    if input(to_integer(i)) = word(to_integer(i)) then
                    	green(to_integer(green_ct)) <= to_integer(i); --record the guess pos
                        if green_ct /= "100" then
                        	green_ct <= green_ct + 1;
                        end if;
                    end if;
                    
                    if i = "100" then --done checking green, prepare for yellow
                        i <= "000";
						-- win jumps directly to win
						if green_ct = "100" and input(4) = word(4) then
							done <= '1';
						end if;
                    else
                        i <= i + 1; --next letter
                    end if;
                    
                when yCheck =>
                    if (input(to_integer(i)) = word(to_integer(j))) and (not 
                    		contains(green, to_integer(i)) and not contains(yellow, 
                        	to_integer(i))) then
                    	yellow(to_integer(yellow_ct)) <= to_integer(i);
                        yellow_ct <= yellow_ct + 1;
                    end if;
                    
                    if j = "100" then
                        j <= "000";

                        if i = "100" then
                            i <= "000";
                        else
                            i <= i + 1;
                        end if;
                    else
                        j <= j + 1;
                    end if;
                when updateDisp =>
					done <= '1';
                when win =>
                	match <= '1';
                when loss =>
                	fail <= '1';
                when others =>
                	
            end case;
        end if;
    end process OL;
idx_update : process(clk) begin
	if rising_edge(clk) then
    	if game_ct = "000" and in_ct = "000" then
    		word_list_idx <= word_list_idx + 37;
        end if;
    end if;
end process idx_update;

green_idx_arr <= green;
yellow_idx_arr <= yellow;
guess_out <= input(0) & input(1) & input(2) & input(3) & input(4);
answer_out <= word(0) & word (1) & word (2) & word (3) & word (4);
end behavioral;