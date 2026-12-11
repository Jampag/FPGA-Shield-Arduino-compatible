-------------------------------------------------------------------------------
-- File : top_level_recip_freq_counter.vhd
-- Author : Jampag
-- Date     : 2026 November 10
-- Description: Top-level of Reciprocal Gated Frequency Counter (the Serial
--              divider is not included yet).
--              All the logic works in the i_Ref_Clk domain. i_Ext_Clk is the
--              measured signal, it is used as data (not as clock) and it is
--              synchronized with a 2FF synchronizer.
--
--   Arrows with the same name (Pulse_Ext, Start, Stop, clear) are the same signal.
--   All the CK pins are connected to i_Ref_Clk.
--
--  ___________________________________________________________________________________________________
-- |                               .. Rise detector .....                           _________          |            
-- |                               :                    :                          |And_gate_\         |            
-- |                               :              ___   :             Pulse_Ext -->|nbit_in   \        |            
-- |               _________       : .---------->|   |  :                 Start -->|           )--.    |
-- |              |Sync_2FF |      : |  _____    |AND|------> Pulse_Ext     .----->|          /   |    |            
-- | i_Ext_Clk -->|D       Q|--------+>|D   Q|-o>|   |  :                   |      |_________/    |    |            
-- |              |         |      :   |     |   |___|  :                   |                     |    |            
-- |              |CK       |      :   |CK   |          :                   |   Stop <--+---------'    |
-- |              |_________|      :   |_____|          :                   |           |              |
-- |                               ......................             FLAG  |           |  _________   |            
-- |                                                                        |           | |Sync_2FF |  |            
-- |                                                                        |           '-|D       Q|--|--> o_valid
-- |                                                                        |             |         |  |
-- |                                                            _________   |             |CK       |  |            
-- |                               .. Edge detector .....      |M counter|--'             |_________|  |            
-- |                               :                    :      |      ovf|-----------------------------|--> o_ovf            
-- |                               :              ___   :      |         |          _________          |            
-- |               ___________     : .---------->|   |  :      |         |         |Register |         |            
-- |              |Event latch|    : |  _____    |XOR|-----+-->|R        |  Stop-->|CE       |         |            
-- |       '1' -->|D         Q|-+----+>|D   Q|-->|   |  :  |   |         |         |CK       |         |            
-- | Pulse_Ext -->|CE         | |  :   |     |   |___|  :  |   |CK       |-m_count>|D       Q|---------|--> o_M 
-- |              |CK         | |  :   |CK   |          :  |   |         |         |_________|         |            
-- |      Stop -->|R          | |  :   |_____|          :  |   |_________|                             |
-- |              |___________| |  ......................  |    _________           _________          |            
-- |                            v                          |   |N counter|         |Register |         |            
-- |                          Start                        '-->|R        | Stop -->|CE       |         |            
-- |                                              Pulse_Ext -->|EN       |         |CK       |         |            
-- |                                                           |CK       |-n_count>|D       Q|---------|--> o_N 
-- |                                                           |_________|         |_________|         |            
-- |___________________________________________________________________________________________________|
--                     ^              ^
--          i_Ref_Clk--'   i_Ext_Clk--'
--
-- Dependencies: Sync_2FF.vhd; Rise_detector.vhd; Event_latch.vhd;
--               Edge_detector.vhd; M_counter.vhd; N_counter.vhd;
--               And_gate_nbit_in.vhd; Data_register.vhd
-- Revision: 1.0 top_level_recip_freq_counter.vhd
-- Additional Comments:
--   * The measured frequency is f = N * f_ref / M.
--   * M_counter restarts from 2 and N_counter from 1 after clear, to
--     compensate the latency of Event_latch and of the synchronous reset
--     (M), and the last Ext_Clk pulse that is not counted yet when the
--     registers capture the value (N).

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
-- Entity
entity top_level_recip_freq_counter is
    generic(
        G_M_BIT_DEPTH : integer := 32;
        G_N_BIT_DEPTH : integer := 32;
        G_GATE_T1     : integer := 1_000_000
    );
    Port (
        i_Ref_Clk : in std_logic;
        i_Ext_Clk : in std_logic;
        o_ovf   : out std_logic;
        o_valid : out std_logic;
        o_M     : out std_logic_vector(G_M_BIT_DEPTH - 1 downto 0);
        o_N     : out std_logic_vector(G_N_BIT_DEPTH - 1 downto 0)
        );
end top_level_recip_freq_counter;

-- Architecture
architecture behavior of top_level_recip_freq_counter is

    -------------------------
    -- Component declaration
    -------------------------
    component Sync_2FF
        port(
            i_Clk   : in std_logic;
            i_Async : in std_logic;
            i_Reset : in std_logic;
            o_Sync  : out std_logic
        );
    end component;

    component Rise_detector
        port(
            i_CK    : in std_logic;
            i_IN    : in std_logic;
            o_Pulse : out std_logic
        );
    end component;

    component Event_latch
        port(
            i_Clk       : in std_logic;
            i_Data      : in std_logic;
            i_Reset     : in std_logic;
            o_DataLatch : out std_logic
        );
    end component;

    component Edge_detector
        port(
            i_Clk     : in std_logic;
            i_EdgeDet : in std_logic;
            o_Pulse   : out std_logic
        );
    end component;

    component M_counter
        generic(
            G_BIT_DEPTH : integer;
            G_GATE_T1   : integer
        );
        port(
            i_Reset : in std_logic;
            i_Clk   : in std_logic;
            o_count : out std_logic_vector(G_BIT_DEPTH - 1 downto 0);
            o_flag  : out std_logic;
            o_ovf   : out std_logic
        );
    end component;

    component N_counter
        generic(
            G_BIT_DEPTH : integer
        );
        port(
            i_Reset : in std_logic;
            i_Clk   : in std_logic;
            i_EN    : in std_logic;
            o_count : out std_logic_vector(G_BIT_DEPTH - 1 downto 0)
        );
    end component;

    component And_gate_nbit_in
        generic(
            G_INPUTS : integer
        );
        port(
            i_Data : in std_logic_vector(G_INPUTS - 1 downto 0);
            o_And  : out std_logic
        );
    end component;

    component Data_register
        generic(
            G_BIT : integer
        );
        port(
            i_Clk     : in std_logic;
            i_CE      : in std_logic;
            i_Reset_n : in std_logic;
            i_Data    : in std_logic_vector(G_BIT - 1 downto 0);
            o_Data    : out std_logic_vector(G_BIT - 1 downto 0)
        );
    end component;

    --------------------
    -- Internal signals
    --------------------
    signal ext_sync  : std_logic;
    signal pulse_ext : std_logic;
    signal start     : std_logic;
    signal clear     : std_logic;
    signal m_flag    : std_logic;
    signal stop      : std_logic;
    signal stop_dly  : std_logic;
    signal stop_in   : std_logic_vector(2 downto 0);
    signal m_count   : std_logic_vector(G_M_BIT_DEPTH - 1 downto 0);
    signal n_count   : std_logic_vector(G_N_BIT_DEPTH - 1 downto 0);

begin

    o_valid <= stop_dly;

    -----------------------
    -- Sync_2FF to i_Ref_Clk
    -----------------------
    u_sync_ext: Sync_2FF
        port map(
            i_Clk   => i_Ref_Clk,
            i_Async => i_Ext_Clk,
            i_Reset => '1',
            o_Sync  => ext_sync
        );

    -----------------------
    -- Delayed stop
    -----------------------
    u_sync_delay: Sync_2FF
        port map(
            i_Clk   => i_Ref_Clk,
            i_Async => stop,
            i_Reset => '1',
            o_Sync  => stop_dly
        );  

    -----------------------
    -- Rise detector
    -----------------------
    u_rise_detect: Rise_detector
        port map(
            i_CK    => i_Ref_Clk,
            i_IN    => ext_sync,
            o_Pulse => pulse_ext
        );

    -----------------------
    -- Event latch
    -----------------------
    u_latch: Event_latch
        port map(
            i_Clk       => i_Ref_Clk,
            i_Data      => pulse_ext,
            i_Reset     => stop,
            o_DataLatch => start
        );

    -----------------------
    -- Edge detector
    -----------------------
    u_edge_detect: Edge_detector
        port map(
            i_Clk     => i_Ref_Clk,
            i_EdgeDet => start,
            o_Pulse   => clear
        );

    -----------------------
    -- M counter
    -----------------------
    u_cnt_m: M_counter
        generic map(
            G_BIT_DEPTH => G_M_BIT_DEPTH,
            G_GATE_T1   => G_GATE_T1
        )
        port map(
            i_Reset => clear,
            i_Clk   => i_Ref_Clk,
            o_count => m_count,
            o_flag  => m_flag,
            o_ovf   => o_ovf
        );

    -----------------------
    -- N counter
    -----------------------
    u_cnt_n: N_counter
        generic map(
            G_BIT_DEPTH => G_N_BIT_DEPTH
        )
        port map(
            i_Reset => clear,
            i_Clk   => i_Ref_Clk,
            i_EN    => pulse_ext,
            o_count => n_count
        );

    -----------------------
    -- Stop = pulse_ext AND start AND m_flag
    -----------------------
    stop_in <= m_flag & start & pulse_ext;

    u_and_stop: And_gate_nbit_in
        generic map(
            G_INPUTS => 3
        )
        port map(
            i_Data => stop_in,
            o_And  => stop
        );

    -----------------------
    -- Registers
    -----------------------
    u_reg_m: Data_register
        generic map(
            G_BIT => G_M_BIT_DEPTH
        )
        port map(
            i_Clk     => i_Ref_Clk,
            i_CE      => stop,
            i_Reset_n => '1',
            i_Data    => m_count,
            o_Data    => o_M
        );

    u_reg_n: Data_register
        generic map(
            G_BIT => G_N_BIT_DEPTH
        )
        port map(
            i_Clk     => i_Ref_Clk,
            i_CE      => stop,
            i_Reset_n => '1',
            i_Data    => n_count,
            o_Data    => o_N
        );

end behavior;
