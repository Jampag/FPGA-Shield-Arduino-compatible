-------------------------------------------------------------------------------
-- File     : N_counter.vhd
-- Author   : Jampag
-- Date     : 2026 October 21
-- Revision : 1.0 
-- Description: Counter for reciprocal frequency counter. The counter will 
--              increments by one if i_EN is '1' every rising edge of i_Clk. 
--              The counter is cleared by i_Reset.
--              i_EN must be high for one clock cycle, synchronous with i_Clk.
--              If it remains high for more than one clock cycle, the counter 
--              will increment every i_Clk.
--              The counter starts from 1 after the reset,  because the last 
--              i_EN pulse (stop) is not counted yet when the register captures
--              the value.
-- Block Diagram:
--
--                   ________________
--                  |                |
--        i_Clk ----|CK         [n:0]|====> o_count
--      i_Reset ----|R               |
--         i_EN ----|EN   COUNTER    |
--                  |________________|
--                                   
-- Timing Example:
--   i_Clk         |__|__|__|__|__|__|__|__|
--
--   i_Reset        0  1  0  0  0  0  0  0
--   i_EN           0  0  0  1  0  1  1  0
--   o_count        5  5  1  1  2  2  3  4
--
-- Dependencies: x
-- Note: The counter start from 1
--
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.numeric_std.all;

entity N_counter is
    generic(
        G_BIT_DEPTH : integer := 32
    );
    port(
        i_Reset   : in std_logic;
        i_Clk     : in std_logic;
        i_EN      : in std_logic;
        o_count   : out std_logic_vector(G_BIT_DEPTH - 1 downto 0 )
    );
end N_counter;

architecture Behavioral of N_counter is

    signal r_counter : unsigned(G_BIT_DEPTH-1 downto 0 ) := (others => '0');

begin

    o_count <= std_logic_vector(r_counter);

    process(i_Clk)
    begin
        if rising_edge(i_Clk)then

            if (i_Reset = '1') then
                r_counter <= (0 => '1', others => '0'); -- start from 1
                
            elsif ( i_EN = '1' ) then
                r_counter <= r_counter + 1;               

            end if;
        end if;
    end process;

end Behavioral;