
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity lcd_i2c_master is
    generic (
        CLK_FREQ_HZ : positive := 125_000_000;
        I2C_FREQ_HZ : positive := 100_000
    );
    port (
        clk        : in  std_logic;
        reset      : in  std_logic;

        start      : in  std_logic;
        slave_addr : in  std_logic_vector(6 downto 0);
        data_in    : in  std_logic_vector(7 downto 0);

        busy       : out std_logic;
        done       : out std_logic;
        ack_error  : out std_logic;

        scl        : inout std_logic;
        sda        : inout std_logic
    );
end entity lcd_i2c_master;


architecture Behavioral of lcd_i2c_master is

    --------------------------------------------------
    -- CLOCK DIVIDER
    --------------------------------------------------

    constant DIVIDER : positive :=
        CLK_FREQ_HZ / (I2C_FREQ_HZ * 2);

    signal divider_counter :
        natural range 0 to DIVIDER - 1 := 0;

    signal tick : std_logic := '0';


    --------------------------------------------------
    -- FSM STATES
    --------------------------------------------------

    type state_type is (
        IDLE,
        START_SETUP,
        START_CONDITION,
        BIT_LOW,
        BIT_HIGH,
        ACK_LOW,
        ACK_HIGH,
        STOP_LOW,
        STOP_HIGH,
        STOP_RELEASE
    );

    signal state : state_type := IDLE;


    --------------------------------------------------
    -- DATA REGISTERS
    --------------------------------------------------

    signal data_reg : std_logic_vector(7 downto 0)
        := (others => '0');

    signal tx_shift : std_logic_vector(7 downto 0)
        := (others => '0');

    signal bit_index : integer range 0 to 7 := 7;

    signal address_ack_phase : std_logic := '1';


    --------------------------------------------------
    -- STATUS REGISTERS
    --------------------------------------------------

    signal ack_error_reg : std_logic := '0';
    signal done_reg      : std_logic := '0';


    --------------------------------------------------
    -- OPEN-DRAIN CONTROL
    --------------------------------------------------

    signal scl_pull_low : std_logic := '0';
    signal sda_pull_low : std_logic := '0';

begin

    --------------------------------------------------
    -- OPEN-DRAIN OUTPUTS
    --------------------------------------------------

    scl <= '0' when scl_pull_low = '1' else 'Z';

    sda <= '0' when sda_pull_low = '1' else 'Z';


    --------------------------------------------------
    -- OUTPUT STATUS
    --------------------------------------------------

    busy      <= '0' when state = IDLE else '1';
    done      <= done_reg;
    ack_error <= ack_error_reg;


    --------------------------------------------------
    -- OUTPUT CONTROL BASED ON FSM
    --------------------------------------------------

    process(state, tx_shift, bit_index)
    begin

        scl_pull_low <= '0';
        sda_pull_low <= '0';

        case state is

            when IDLE =>
                null;

            when START_SETUP =>
                null;

            when START_CONDITION =>
                sda_pull_low <= '1';

            when BIT_LOW =>

                scl_pull_low <= '1';

                if tx_shift(bit_index) = '0' then
                    sda_pull_low <= '1';
                end if;

            when BIT_HIGH =>

                if tx_shift(bit_index) = '0' then
                    sda_pull_low <= '1';
                end if;

            when ACK_LOW =>
                scl_pull_low <= '1';

            when ACK_HIGH =>
                null;

            when STOP_LOW =>

                scl_pull_low <= '1';
                sda_pull_low <= '1';

            when STOP_HIGH =>
                sda_pull_low <= '1';

            when STOP_RELEASE =>
                null;

        end case;

    end process;


    --------------------------------------------------
    -- CLOCK DIVIDER
    --------------------------------------------------

    process(clk)
    begin

        if rising_edge(clk) then

            if reset = '1' then

                divider_counter <= 0;
                tick <= '0';

            else

                tick <= '0';

                if divider_counter = DIVIDER - 1 then

                    divider_counter <= 0;
                    tick <= '1';

                else

                    divider_counter <= divider_counter + 1;

                end if;

            end if;

        end if;

    end process;


    --------------------------------------------------
    -- I2C MASTER FSM
    --------------------------------------------------

    process(clk)
    begin

        if rising_edge(clk) then

            if reset = '1' then

                state <= IDLE;

                data_reg <= (others => '0');
                tx_shift <= (others => '0');

                bit_index <= 7;
                address_ack_phase <= '1';

                ack_error_reg <= '0';
                done_reg <= '0';

            else

                done_reg <= '0';

                --------------------------------------
                -- IDLE: CAPTURE START IMMEDIATELY
                --------------------------------------

                if state = IDLE then

                    if start = '1' then

                        data_reg <= data_in;

                        tx_shift <= slave_addr & '0';

                        bit_index <= 7;
                        address_ack_phase <= '1';

                        ack_error_reg <= '0';

                        state <= START_SETUP;

                    end if;


                --------------------------------------
                -- FSM OPERATION
                --------------------------------------

                elsif tick = '1' then

                    case state is

                        --------------------------------
                        -- START SETUP
                        --------------------------------

                        when START_SETUP =>

                            state <= START_CONDITION;


                        --------------------------------
                        -- START CONDITION
                        --------------------------------

                        when START_CONDITION =>

                            state <= BIT_LOW;


                        --------------------------------
                        -- TRANSMIT BIT LOW
                        --------------------------------

                        when BIT_LOW =>

                            state <= BIT_HIGH;


                        --------------------------------
                        -- TRANSMIT BIT HIGH
                        --------------------------------

                        when BIT_HIGH =>

                            if bit_index = 0 then

                                state <= ACK_LOW;

                            else

                                bit_index <= bit_index - 1;
                                state <= BIT_LOW;

                            end if;


                        --------------------------------
                        -- ACK LOW
                        --------------------------------

                        when ACK_LOW =>

                            state <= ACK_HIGH;


                        --------------------------------
                        -- ACK HIGH
                        --------------------------------

                        when ACK_HIGH =>

                            if to_X01(sda) /= '0' then

                                -- NACK RECEIVED

                                ack_error_reg <= '1';
                                state <= STOP_LOW;

                            else

                                if address_ack_phase = '1' then

                                    -- ADDRESS ACK RECEIVED

                                    tx_shift <= data_reg;

                                    bit_index <= 7;

                                    address_ack_phase <= '0';

                                    state <= BIT_LOW;

                                else

                                    -- DATA ACK RECEIVED

                                    state <= STOP_LOW;

                                end if;

                            end if;


                        --------------------------------
                        -- STOP LOW
                        --------------------------------

                        when STOP_LOW =>

                            state <= STOP_HIGH;


                        --------------------------------
                        -- STOP HIGH
                        --------------------------------

                        when STOP_HIGH =>

                            state <= STOP_RELEASE;


                        --------------------------------
                        -- STOP RELEASE
                        --------------------------------

                        when STOP_RELEASE =>

                            done_reg <= '1';

                            state <= IDLE;


                        --------------------------------
                        -- IDLE
                        --------------------------------

                        when IDLE =>

                            null;

                    end case;

                end if;

            end if;

        end if;

    end process;

end architecture Behavioral;
