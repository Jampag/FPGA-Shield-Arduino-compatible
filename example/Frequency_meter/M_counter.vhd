-------------------------------------------------------------------------------
-- File     : M_counter.vhd
-- Author   : Jampag
-- Date     : 2026 October 21
-- Revision : 1.0 
-- Description: Free-running counter of i_Clk cycles, used to measure the time
--              of a measurement in the reciprocal frequency counter.
--              The counter increments on every rising edge of i_Clk and it is
--              cleared by i_Reset ('1' for one clock cycle).
--              When the count reaches G_GATE_Tx cycles (minimum gate time),
--              o_flag is set to '1' and remains asserted until the next reset.
--              The counter keeps counting after the flag.
--              If the counter reaches its maximum value and wraps to zero,
--              o_ovf is set to '1' (invalid measurement) and remains asserted
--              until the next reset.
--              The counter starts from 2 after the reset, to compensate the
--              latency of the Event_latch and of the synchronous reset.
--
-- Block Diagram:
--
--                   ____________________
--                  |                    |
--        i_Clk ----|CK          [n:0]   |====> o_count
--      i_Reset ----|R                   |
--                  |   FREE-RUNNING     |----> o_flag  (count >= G_GATE_Tx)
--                  |   COUNTER + COMPARE|
--                  |                    |----> o_ovf   
--                  |____________________|
--
-- Timing Example 1: G_GATE_T1 = 4
--
--   i_Clk         |__|__|__|__|__|__|__|__|__|
--
--   i_Reset        0  1  0  0  0  0  0  0  0
--   o_count        7  7  2  3  4  5  6  7  8  
--   o_flag         1  1  0  0  1  1  1  1  1
--
--
-- Dependencies: x
-- Note: The counter start from 2
--
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.numeric_std.all;

entity M_counter is
    generic(
        G_BIT_DEPTH : integer := 32;
        G_GATE_T1   : integer := 1_000_000   
    );
    port(
        i_Reset   : in std_logic;
        i_Clk     : in std_logic;
        o_count   : out std_logic_vector(G_BIT_DEPTH - 1 downto 0 );
        o_flag    : out std_logic;
        o_ovf     : out std_logic
    );
end M_counter;

architecture Behavioral of M_counter is

    constant MAX_GATE_T1 : unsigned(G_BIT_DEPTH - 1 downto 0 ) := to_unsigned(G_GATE_T1 - 1, G_BIT_DEPTH);
    constant MAX_COUNT   : unsigned(G_BIT_DEPTH - 1 downto 0 ) := (others => '1');

    signal r_counter : unsigned(G_BIT_DEPTH - 1 downto 0 ) := (others => '0');
    signal r_flag    : std_logic := '0';
    signal r_ovf     : std_logic := '0';

begin

    o_count <= std_logic_vector(r_counter);
    o_flag  <= r_flag;
    o_ovf   <= r_ovf;

    process(i_Clk)
    begin
        if rising_edge(i_Clk) then

            if (i_Reset = '1') then
                r_counter <= (1 => '1',others => '0'); -- bit 1 at 1 equal to 0x02
                r_flag    <= '0';
                r_ovf     <= '0';

            else
                r_counter <= r_counter + 1;

                if ( r_counter >= MAX_GATE_T1 ) then
                    r_flag <= '1';
                end if;

                if ( r_counter = MAX_COUNT ) then
                    r_ovf <= '1';
                end if;

            end if;
        end if;
    end process;

end Behavioral;
