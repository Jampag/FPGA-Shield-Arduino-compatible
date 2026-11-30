-------------------------------------------------------------------------------
-- File     : Serial_Divider.vhd
-- Author   : Jampag
-- Date     : 2026 November 10
-- Revision : 1.0
-- Description: Unsigned serial binary divider based on the restoring division
--              algorithm.
--              When i_Start is asserted, the inputs are stored in the internal
--              registers.
--              The MSB of the Dividend is concatenated with the partial
--              remainder every clock cycle. If the temporary remainder is 
--              greater than or equal to the divisor, '1' is appended to the
--              quotient and the divisor is subtracted (storing the result in 
--              the partial remainder), otherwise '0' is appended to 
--              the quotient. The Dividend register is left-shifted.
--              The computation requires G_DIVIDEND_WIDTH + 2 clock cycles.
--              o_Valid is asserted for one clock cycle when o_Quotient and
--              o_Remainder contain the final result.
--
-- Block Diagram:
--
--                   ____________________
--                  |                    |
--        i_Clk ----|CK                  |
--    i_Reset_n ----|R                   |
--      i_Start ----|START               |----> o_Valid
--                  |                    |
--   i_Dividend ===>|DIVIDEND   SERIAL   |====> o_Quotient (Result)
--    i_Divisor ===>|DIVISOR    DIVIDER  |====> o_Remainder
--                  |____________________|
--
--
--  >State Machine<
--
--                 i_Start = '1'
--            +--------------------+
--            |                    v      
--      ___________          ___________                ___________
--     |           |        |           |  r_Count = 0 |           |
--     |  ST_IDLE  |------->|  ST_CALC  |------------->|  ST_DONE  |
--     |___________|        |___________|              |___________|
--           A                   |    A                      |
--           |                   |____|                      |
--           |                  r_Count > 0                  |
--           |                                               |
--           +-----------------------------------------------+
--                          one clock cycle
--
--   >Division Example<  G_DIVIDEND_WIDTH=4, G_DIVISOR_WIDTH=4, 13/3(1101/0011)
--
--    Iter  | r_Count | MSB | Temp      | Temp >= 11(3) ?| Remainder | Quotient
--    ------+---------+-----+-----------+----------------+-----------+---------
--    start | -       | -   | -         | -              | 0000      | 0
--    1     | 3       | 1   | 00001 = 1 | no             | 0001      | 0
--    2     | 2       | 1   | 00011 = 3 | yes: 11-11 = 0 | 0000      | 01
--    3     | 1       | 0   | 00000 = 0 | no             | 0000      | 010
--    4     | 0       | 1   | 00001 = 1 | no             | 0001      | 0100
--
--
-- Timing Example: x
--
-- Dependencies: x
--
-- Notes:
--   - G_DIVIDEND_WIDTH must be greater than or equal to 2.
--   - i_Start is accepted only when the divider is in ST_IDLE.
--   - o_Valid is asserted for one clock cycle in ST_DONE.
--   - The input operands are treated as unsigned values.
--   - Division by zero is not handled in this revision.
-------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity Serial_Divider is
    generic (
        G_DIVIDEND_WIDTH : positive := 64;
        G_DIVISOR_WIDTH  : positive := 32
    );
    port (
        i_Clk       : in  std_logic;
        i_Reset_n     : in  std_logic;
        i_Start     : in  std_logic;
        i_Dividend  : in  std_logic_vector(G_DIVIDEND_WIDTH - 1 downto 0);
        i_Divisor   : in  std_logic_vector(G_DIVISOR_WIDTH - 1 downto 0);
        o_Quotient  : out std_logic_vector(G_DIVIDEND_WIDTH - 1 downto 0); -- Result
        o_Remainder : out std_logic_vector(G_DIVISOR_WIDTH - 1 downto 0);
        o_Valid     : out std_logic
    );
end entity Serial_Divider;

architecture Behavioral of Serial_Divider is

    -- Finite-state machine
    type t_State is (ST_IDLE, ST_CALC, ST_DONE);
    signal r_State : t_State := ST_IDLE;

    -- Partial remainder with one additional bit
    signal r_Rem : unsigned(G_DIVISOR_WIDTH downto 0) := (others => '0');

    -- Registered divisor
    signal r_DivS : unsigned(G_DIVISOR_WIDTH - 1 downto 0) := (others => '0');

    -- Quotient register
    signal r_Q : unsigned(G_DIVIDEND_WIDTH - 1 downto 0) := (others => '0');

    -- Shift register containing the dividend
    signal r_DivD_Shift : unsigned(G_DIVIDEND_WIDTH - 1 downto 0) := (others => '0');

    -- Number of remaining division iterations
    signal r_Count : integer range 0 to G_DIVIDEND_WIDTH - 1 := 0;

    -- Registered valid output
    signal r_Valid : std_logic := '0';

begin

    o_Quotient  <= std_logic_vector(r_Q);
    o_Remainder <= std_logic_vector(r_Rem(G_DIVISOR_WIDTH - 1 downto 0));
    o_Valid     <= r_Valid;

    process(i_Clk, i_Reset_n)

        -- Temporary remainder used in the current iteration
        variable v_Temp_Rem : unsigned(G_DIVISOR_WIDTH downto 0);

    begin

        if i_Reset_n = '0' then

            r_State      <= ST_IDLE;
            r_Rem        <= (others => '0');
            r_DivS       <= (others => '0');
            r_Q          <= (others => '0');
            r_DivD_Shift <= (others => '0');
            r_Count      <= 0;
            r_Valid      <= '0';

        elsif rising_edge(i_Clk) then

            case r_State is

                -- Wait for a new division request
                when ST_IDLE =>

                    r_Valid <= '0';

                    if i_Start = '1' then

                        -- Register the operands and clear internal registers
                        r_Rem        <= (others => '0');
                        r_DivS       <= unsigned(i_Divisor);
                        r_DivD_Shift <= unsigned(i_Dividend);
                        r_Q          <= (others => '0');
                        r_Count      <= G_DIVIDEND_WIDTH - 1;
                        r_State      <= ST_CALC;

                    end if;

                -- Process one dividend bit per clock cycle
                when ST_CALC =>

                    -- Append the current dividend MSB to the partial remainder
                    v_Temp_Rem := r_Rem(G_DIVISOR_WIDTH - 1 downto 0) & r_DivD_Shift(G_DIVIDEND_WIDTH - 1);

                    -- Shift the dividend to prepare the next bit
                    r_DivD_Shift <= r_DivD_Shift(G_DIVIDEND_WIDTH - 2 downto 0) & '0';

                    -- Generate one quotient bit
                    if v_Temp_Rem >= ('0' & r_DivS) then

                        r_Rem <= v_Temp_Rem - ('0' & r_DivS);
                        --if v_Temp_Rem >= resize(r_DivS, v_Temp_Rem'length) then
                        -- r_Rem <= v_Temp_Rem - resize(r_DivS, v_Temp_Rem'length);
                        r_Q   <= r_Q(G_DIVIDEND_WIDTH - 2 downto 0) & '1';

                    else

                        r_Rem <= v_Temp_Rem;
                        r_Q   <= r_Q(G_DIVIDEND_WIDTH - 2 downto 0) & '0';

                    end if;

                    -- Move to DONE after processing the final dividend bit
                    if r_Count = 0 then
                        r_State <= ST_DONE;
                    else
                        r_Count <= r_Count - 1;
                    end if;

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