-------------------------------------------------------------------------------
-- File     : Serial_Multiplier.vhd
-- Author   : Jampag
-- Date     : 2026 November 12
-- Revision : 1.0
-- Description: Unsigned serial binary multiplier based on the shift-and-add
--              algorithm.
--              When i_Start is asserted, the inputs are stored in the internal
--              registers. The multiplicand register is extended to
--              G_MULTIPLIER_WIDTH + G_MULTIPLICAND_WIDTH bits.
--              Every clock cycle the LSB of the multiplier is checked: if it
--              is '1' the multiplicand is added to the accumulator, otherwise
--              the accumulator is unchanged. Then the multiplicand is left
--              shifted and the multiplier is right shifted.
--              The computation requires G_MULTIPLIER_WIDTH clock cycles.
--              o_Valid is asserted for one clock cycle when o_Product
--              contains the final result.
--
-- Block Diagram:
--
--                    ________________________
--                   |                        |
--          i_Clk ---|CK                      |
--      i_Reset_n ---|R                       |
--        i_Start ---|START                   |---> o_Valid
--                   |                        |
--   i_Multiplier ==>|MULTIPLIER    SERIAL    |==> o_Product
-- i_Multiplicand ==>|MULTIPLICAND  MULTIPLIER|
--                   |________________________|
--
--  >State Machine<
--
--     ___________                    ___________              ___________
--    |           |   i_Start = '1'  |           |  r_Count   |           |
--    |  ST_IDLE  |----------------->|  ST_CALC  |----------->|  ST_DONE  |
--    |___________|                  |___________|   = 0      |___________|
--          A                          |      A                    |
--          |                          |______|                    |
--          |                       r_Count > 0                    |
--          |                                                      |
--          '------------------------------------------------------'
--                              one clock cycle
--
--  >Multiplication Example<  G_MULTIPLIER_WIDTH = 3, G_MULTIPLICAND_WIDTH = 4
--                            11 x 5 (1011 x 101), values after each cycle
--
--    Cycle | r_Multiplier(0) | r_Multiplicand | r_Acc   | r_Multiplier
--    ------+-----------------+----------------+---------+-------------
--    start | -               | 0001011        | 0000000 | 101
--    1     | 1 (add)         | 0010110        | 0001011 | 010
--    2     | 0 (shift only)  | 0101100        | 0001011 | 001
--    3     | 1 (add)         | 1011000        | 0110111 | 000
--
--    Result: r_Acc = 0110111 = 55 = 11 x 5
--
-- Timing Example: x
--
-- Dependencies: x
--
-- Notes:
--   - G_MULTIPLIER_WIDTH must be greater than or equal to 2.
--   - o_Product is G_MULTIPLIER_WIDTH + G_MULTIPLICAND_WIDTH bits wide.
--   - i_Start is accepted only when the multiplier is in ST_IDLE.
--   - o_Valid is asserted for one clock cycle, G_MULTIPLIER_WIDTH + 2 clock
--     cycles after the cycle in which i_Start is sampled.
--   - o_Product holds its value until the next i_Start.
--   - The input operands are treated as unsigned values.
--   - The reset i_Reset_n is asynchronous and active low.
-------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity Serial_Multiplier is
    generic (
        G_MULTIPLIER_WIDTH  : positive := 27;
        G_MULTIPLICAND_WIDTH : positive := 34
    );
    port (
        i_Clk          : in  std_logic;
        i_Reset_n      : in  std_logic;
        i_Start        : in  std_logic;
        i_Multiplier   : in  std_logic_vector(G_MULTIPLIER_WIDTH - 1 downto 0);
        i_Multiplicand : in  std_logic_vector(G_MULTIPLICAND_WIDTH - 1 downto 0);
        o_Product      : out std_logic_vector(G_MULTIPLIER_WIDTH + G_MULTIPLICAND_WIDTH - 1 downto 0);
        o_Valid        : out std_logic
    );
end entity Serial_Multiplier;

architecture Behavioral of Serial_Multiplier is

    type t_State is (ST_IDLE, ST_CALC, ST_DONE);
    signal r_State : t_State := ST_IDLE;
    
    constant C_PROD_W : integer := G_MULTIPLIER_WIDTH + G_MULTIPLICAND_WIDTH;

    signal r_Acc          : unsigned(C_PROD_W-1 downto 0) := (others => '0');
    signal r_Multiplier   : unsigned(G_MULTIPLIER_WIDTH-1 downto 0) := (others => '0');
    signal r_Multiplicand : unsigned(C_PROD_W-1 downto 0) := (others => '0');
    signal r_Count        : integer range 0 to G_MULTIPLIER_WIDTH - 1 := 0;
    signal r_Valid        : std_logic := '0';

begin

    o_Product <= std_logic_vector(r_Acc);
    o_Valid   <= r_Valid;

    process(i_Clk, i_Reset_n)
    begin
        if i_Reset_n = '0' then
            r_State        <= ST_IDLE;
            r_Acc          <= (others => '0');
            r_Multiplier   <= (others => '0');
            r_Multiplicand <= (others => '0');
            r_Count        <= 0;
            r_Valid        <= '0';
        elsif rising_edge(i_Clk) then
            case r_State is
                
                -- 1. Wait for start pulse
                when ST_IDLE =>
                    r_Valid <= '0';
                    if i_Start = '1' then
                        r_Acc          <= (others => '0');
                        r_Multiplier   <= unsigned(i_Multiplier);
                        r_Multiplicand <= resize(unsigned(i_Multiplicand), C_PROD_W);
                        r_Count        <= G_MULTIPLIER_WIDTH - 1;
                        r_State        <= ST_CALC;
                    end if;

                -- 2. Shift-and-Add processing (1 bit per cycle)
                when ST_CALC =>
                    -- If the LSB of the multiplier is '1', add the shifted multiplicand
                    if r_Multiplier(0) = '1' then
                        r_Acc <= r_Acc + r_Multiplicand;
                    end if;

                    -- Shift multiplier right and multiplicand left
                    r_Multiplier   <= '0' & r_Multiplier(G_MULTIPLIER_WIDTH-1 downto 1);
                    r_Multiplicand <= r_Multiplicand(C_PROD_W-2 downto 0) & '0';

                    if r_Count = 0 then
                        r_State <= ST_DONE;
                    else
                        r_Count <= r_Count - 1;
                    end if;

                -- 3. Calculation complete (assert valid pulse for one clock cycle)
                when ST_DONE =>
                    r_Valid <= '1';
                    r_State <= ST_IDLE;

                when others =>
                    r_State <= ST_IDLE;
                    r_Valid <= '0';
            end case;
        end if;
    end process;

end architecture Behavioral;