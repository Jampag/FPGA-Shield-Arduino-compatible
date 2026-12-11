-------------------------------------------------------------------------------
-- File     : min_max_mem.vhd
-- Author   : Jampag
-- Date     : 2026 November 21
-- Revision : 1.0 
-- Description: Store the min and max values of i_Data signal when i_Valid = 1
-- Block Diagram:
--
--                  +---------------------------------+
--   i_Clk ---------|           min_max_mem           |
--   i_nReset ------|                                 |
--   i_Data  -------|----+--------+                   |
--                  |    |        |                   |
--                  |    v        v                   |
--                  | -------  -------                |
--   i_Valid -------|-|  <  |--|  >  | comparators    |
--                  | -------  -------                |  
--                  |    |        |                   |
--                  |    v        v                   |
--                  |  -------   -------              |
--                  | | r_Min | | r_Max |             |
--                  |  -------   -------              |
--                  |     v         v                 |
--                  +-----+---------+-----------------+
--                        |         |
--                      o_Min     o_Max
-- Dependencies: x
-- Note: x
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity min_max_mem is
  generic (
    G_WIDTH : integer := 66
  );
  port (
    i_Clk   : in  std_logic;
    i_nReset : in  std_logic;
    i_Valid : in  std_logic;
    i_Data : in  std_logic_vector(G_WIDTH-1 downto 0);
    o_Min   : out std_logic_vector(G_WIDTH-1 downto 0);
    o_Max   : out std_logic_vector(G_WIDTH-1 downto 0)
  );
end entity min_max_mem;

architecture Behavioral of min_max_mem is

  signal r_Min : std_logic_vector(G_WIDTH-1 downto 0) := (others => '1');
  signal r_Max : std_logic_vector(G_WIDTH-1 downto 0) := (others => '0');

begin

  process(i_Clk)
  begin
    if rising_edge(i_Clk) then
      if i_nReset = '0' then
        r_Min <= (others => '1');
        r_Max <= (others => '0');
      elsif i_Valid = '1' then
        if unsigned(i_Data) < unsigned(r_Min) then
          r_Min <= i_Data;
        end if;
        if unsigned(i_Data) > unsigned(r_Max) then
          r_Max <= i_Data;
        end if;
      end if;
    end if;
  end process;

  o_Min <= r_Min;
  o_Max <= r_Max;

end architecture Behavioral;