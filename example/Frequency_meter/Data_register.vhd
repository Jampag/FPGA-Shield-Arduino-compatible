-------------------------------------------------------------------------------
-- File     : Data_register.vhd
-- Author   : Jampag
-- Date     : 2026 November 08
-- Revision : 1.0 
-- Description: Parametric register with clock enable. On every rising edge of
--              i_Clk, when i_CE is '1' the value on i_Data is stored in o_Data.
--              When i_CE is '0' o_Data holds its value.
--
-- Block Diagram: 
--                   _______________ 
--                  |               |
--   i_Data[n:0] ===|D[n:0]  Q[n:0] |==> o_Data[n:0]
--    i_Reset_n  ---|R              |
--         i_CE  ---|CE             |
--        i_Clk  ---|CK             |
--                  |_______________|
--
-- Timing Example:
--
--   i_Clk         |__|__|__|__|__|__|__|__|
--
--   i_Reset_n      1  1  1  1  1  1  0  1
--   i_CE           0  0  1  0  0  1  1  0
--   i_Data         3  4  5  6  7  8  9  A
--   o_Data         0  0  0  5  5  5  8  0
--
-- Dependencies: x
-- Note: 
--

library IEEE;
use IEEE.STD_LOGIC_1164.all;

entity Data_register is
    generic(
        G_BIT : integer := 32 
    );
    port(
        i_Clk     : in std_logic;
        i_CE      : in std_logic;
        i_Reset_n : in std_logic;
        i_Data    : in std_logic_vector(G_BIT -1 downto 0);
        o_Data    : out std_logic_vector(G_BIT -1 downto 0)
    );
end Data_register;

architecture behavior of Data_register is

    signal r_Data : std_logic_vector(G_BIT -1 downto 0) := (others => '0');

begin

    o_Data <= r_Data;

    process(i_Clk)
        begin
            if rising_edge(i_Clk) then
            
                if(i_Reset_n = '0') then
                    r_Data <= (others => '0');
                    
                elsif (i_CE = '1') then
                    r_Data <= i_Data;
                end if;
            
            end if;    
    end process;

end behavior;