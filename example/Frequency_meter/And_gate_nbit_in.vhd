-------------------------------------------------------------------------------
-- File     : And_gate_nbit_in.vhd
-- Author   : Jampag
-- Date     : 2026 November 08
-- Revision : 1.0 
-- Description: AND gate with a parametric number of inputs. 
--
-- Block Diagram: 
--
--                     ______
--   i_Data[0] -------|      \
--   i_Data[1] -------|       \
--       ...          |  AND   )------ o_And
--   i_Data[n] -------|       /
--                    |______/
--
-- Timing Example: x
--
-- Dependencies: x
-- Note: x
--

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity And_gate_nbit_in is
    generic(
        G_INPUTS : integer := 2
    );
    port(
        i_Data : in std_logic_vector(G_INPUTS - 1 downto 0);
        o_And  : out std_logic
    );
end And_gate_nbit_in;

architecture behavior of And_gate_nbit_in is

begin
    
    o_And <= '1' when (i_Data = (i_Data'range =>  '1')) else '0';

end behavior;