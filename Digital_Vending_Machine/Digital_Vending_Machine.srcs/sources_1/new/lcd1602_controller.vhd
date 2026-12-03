
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity lcd1602_controller is
    generic (
        CLK_FREQ_HZ : positive := 125_000_000;
        I2C_FREQ_HZ : positive := 100_000;
        LCD_ADDRESS : std_logic_vector(6 downto 0) := "0100111"
    );
    port (
        clk       : in    std_logic;
        reset     : in    std_logic;

        line1_in  : in    std_logic_vector(127 downto 0);
        line2_in  : in    std_logic_vector(127 downto 0);

        lcd_ready : out   std_logic;
        lcd_error : out   std_logic;

        scl       : inout std_logic;
        sda       : inout std_logic
    );
end entity lcd1602_controller;


architecture Behavioral of lcd1602_controller is

    --------------------------------------------------
    -- I2C MASTER SIGNALS
    --------------------------------------------------

    signal i2c_start     : std_logic := '0';
    signal i2c_data      : std_logic_vector(7 downto 0) := (others => '0');

    signal i2c_busy      : std_logic;
    signal i2c_done      : std_logic;
    signal i2c_ack_error : std_logic;


    --------------------------------------------------
    -- FSM
    --------------------------------------------------

    type state_type is (
        POWER_DELAY,
        LOAD_INIT,
        PREPARE_NIBBLE,
        SEND_I2C,
        WAIT_I2C,
        CHECK_I2C,
        NEXT_INIT,
        SET_LINE1,
        SEND_LINE1,
        SET_LINE2,
        SEND_LINE2,
        UPDATE_DELAY,
        ERROR_STATE
    );

    type operation_type is (
        INIT_OPERATION,
        LINE1_COMMAND,
        LINE1_CHARACTER,
        LINE2_COMMAND,
        LINE2_CHARACTER
    );

    signal state     : state_type := POWER_DELAY;
    signal operation : operation_type := INIT_OPERATION;


    --------------------------------------------------
    -- LCD DATA
    --------------------------------------------------

    signal lcd_byte : std_logic_vector(7 downto 0) := x"00";
    signal lcd_rs   : std_logic := '0';

    signal init_index : integer range 0 to 7 := 0;
    signal phase      : integer range 0 to 3 := 0;
    signal char_index : integer range 0 to 15 := 0;

    signal raw_nibble : std_logic := '0';


    --------------------------------------------------
    -- DELAY
    --------------------------------------------------

    constant POWER_DELAY_CYCLES : positive :=
        CLK_FREQ_HZ / 20;

    constant INIT_DELAY_CYCLES : positive :=
        CLK_FREQ_HZ / 200;

    constant CLEAR_DELAY_CYCLES : positive :=
        CLK_FREQ_HZ / 500;

    constant UPDATE_DELAY_CYCLES : positive :=
        CLK_FREQ_HZ / 10;

    signal delay_counter : natural := 0;
    signal delay_target  : natural := 0;


    --------------------------------------------------
    -- HELPER FUNCTION: GET CHARACTER
    --------------------------------------------------

    function get_char (
        line_data : std_logic_vector(127 downto 0);
        index     : integer
    ) return std_logic_vector is
    begin
        return line_data(
            127 - (index * 8) downto
            120 - (index * 8)
        );
    end function;


    --------------------------------------------------
    -- PCF8574 OUTPUT FORMAT
    --
    -- P0 = RS
    -- P1 = RW
    -- P2 = E
    -- P3 = Backlight
    -- P4-P7 = D4-D7
    --------------------------------------------------

    function make_pcf_data (
        nibble : std_logic_vector(3 downto 0);
        rs_val : std_logic;
        enable : std_logic
    ) return std_logic_vector is

        variable result : std_logic_vector(7 downto 0);

    begin

        result(7 downto 4) := nibble;
        result(3) := '1';
        result(2) := enable;
        result(1) := '0';
        result(0) := rs_val;

        return result;

    end function;


begin

    --------------------------------------------------
    -- I2C MASTER
    --------------------------------------------------

    I2C_MASTER: entity work.lcd_i2c_master

        generic map (
            CLK_FREQ_HZ => CLK_FREQ_HZ,
            I2C_FREQ_HZ => I2C_FREQ_HZ
        )

        port map (
            clk        => clk,
            reset      => reset,

            start      => i2c_start,
            slave_addr => LCD_ADDRESS,
            data_in    => i2c_data,

            busy       => i2c_busy,
            done       => i2c_done,
            ack_error  => i2c_ack_error,

            scl        => scl,
            sda        => sda
        );


    --------------------------------------------------
    -- STATUS OUTPUTS
    --------------------------------------------------

    lcd_ready <= '1' when state = UPDATE_DELAY else '0';
    lcd_error <= '1' when state = ERROR_STATE else '0';


    --------------------------------------------------
    -- MAIN CONTROLLER FSM
    --------------------------------------------------

    process(clk)

        variable nibble_value :
            std_logic_vector(3 downto 0);

    begin

        if rising_edge(clk) then

            if reset = '1' then

                state <= POWER_DELAY;
                operation <= INIT_OPERATION;

                i2c_start <= '0';
                i2c_data <= (others => '0');

                lcd_byte <= x"00";
                lcd_rs <= '0';

                init_index <= 0;
                phase <= 0;
                char_index <= 0;

                raw_nibble <= '0';

                delay_counter <= 0;
                delay_target <= POWER_DELAY_CYCLES;

            else

                -- Default: one-clock start pulse
                i2c_start <= '0';

                case state is

                    ----------------------------------
                    -- POWER-UP WAIT
                    ----------------------------------

                    when POWER_DELAY =>

                        if delay_counter < delay_target then

                            delay_counter <= delay_counter + 1;

                        else

                            delay_counter <= 0;

                            -- After clear display command,
                            -- continue to line 1.
                            if init_index = 7 then
                                state <= SET_LINE1;
                            else
                                state <= LOAD_INIT;
                            end if;

                        end if;


                    ----------------------------------
                    -- LOAD INITIALIZATION SEQUENCE
                    ----------------------------------

                    when LOAD_INIT =>

                        lcd_rs <= '0';

                        case init_index is

                            -- First three raw 0x3 nibbles
                            when 0 | 1 | 2 =>

                                raw_nibble <= '1';
                                lcd_byte <= x"30";

                            -- Raw 0x2 nibble
                            when 3 =>

                                raw_nibble <= '1';
                                lcd_byte <= x"20";

                            -- Normal LCD commands
                            when 4 =>

                                raw_nibble <= '0';
                                lcd_byte <= x"28";

                            when 5 =>

                                raw_nibble <= '0';
                                lcd_byte <= x"0C";

                            when 6 =>

                                raw_nibble <= '0';
                                lcd_byte <= x"06";

                            when 7 =>

                                raw_nibble <= '0';
                                lcd_byte <= x"01";

                            when others =>

                                raw_nibble <= '0';
                                lcd_byte <= x"00";

                        end case;

                        phase <= 0;
                        operation <= INIT_OPERATION;

                        state <= PREPARE_NIBBLE;


                    ----------------------------------
                    -- PREPARE LCD NIBBLE OR BYTE
                    ----------------------------------

                    when PREPARE_NIBBLE =>

                        if raw_nibble = '1' then

                            nibble_value := lcd_byte(7 downto 4);

                            if phase = 0 then

                                i2c_data <= make_pcf_data(
                                    nibble_value, lcd_rs, '1'
                                );

                            else

                                i2c_data <= make_pcf_data(
                                    nibble_value, lcd_rs, '0'
                                );

                            end if;

                        else

                            if phase = 0 then

                                i2c_data <= make_pcf_data(
                                    lcd_byte(7 downto 4), lcd_rs, '1'
                                );

                            elsif phase = 1 then

                                i2c_data <= make_pcf_data(
                                    lcd_byte(7 downto 4), lcd_rs, '0'
                                );

                            elsif phase = 2 then

                                i2c_data <= make_pcf_data(
                                    lcd_byte(3 downto 0), lcd_rs, '1'
                                );

                            else

                                i2c_data <= make_pcf_data(
                                    lcd_byte(3 downto 0), lcd_rs, '0'
                                );

                            end if;

                        end if;

                        state <= SEND_I2C;


                    ----------------------------------
                    -- START I2C TRANSACTION
                    ----------------------------------

                    when SEND_I2C =>

                        i2c_start <= '1';
                        state <= WAIT_I2C;


                    ----------------------------------
                    -- WAIT FOR I2C MASTER
                    ----------------------------------

                    when WAIT_I2C =>

                        if i2c_done = '1' then

                            state <= CHECK_I2C;

                        end if;


                    ----------------------------------
                    -- CHECK ACK RESULT
                    ----------------------------------

                    when CHECK_I2C =>

                        if i2c_ack_error = '1' then

                            state <= ERROR_STATE;

                        else

                            if raw_nibble = '1' then

                                if phase = 0 then

                                    phase <= 1;
                                    state <= PREPARE_NIBBLE;

                                else

                                    state <= NEXT_INIT;

                                end if;

                            else

                                if phase = 3 then

                                    case operation is

                                        when INIT_OPERATION =>
                                            state <= NEXT_INIT;

                                        when LINE1_COMMAND =>
                                            char_index <= 0;
                                            state <= SEND_LINE1;

                                        when LINE1_CHARACTER =>

                                            if char_index = 15 then
                                                state <= SET_LINE2;
                                            else
                                                char_index <= char_index + 1;
                                                state <= SEND_LINE1;
                                            end if;

                                        when LINE2_COMMAND =>
                                            char_index <= 0;
                                            state <= SEND_LINE2;

                                        when LINE2_CHARACTER =>

                                            if char_index = 15 then

                                                delay_counter <= 0;
                                                delay_target <= UPDATE_DELAY_CYCLES;
                                                state <= UPDATE_DELAY;

                                            else

                                                char_index <= char_index + 1;
                                                state <= SEND_LINE2;

                                            end if;

                                    end case;

                                else

                                    phase <= phase + 1;
                                    state <= PREPARE_NIBBLE;

                                end if;

                            end if;

                        end if;


                    ----------------------------------
                    -- NEXT INITIALIZATION COMMAND
                    ----------------------------------

                    when NEXT_INIT =>

                        if init_index = 7 then

                            -- Clear display command completed.
                            -- Wait 2 ms before continuing.
                            delay_counter <= 0;
                            delay_target <= CLEAR_DELAY_CYCLES;
                            state <= POWER_DELAY;

                        else

                            init_index <= init_index + 1;
                            phase <= 0;

                            -- Wait after the first 0x3 nibble
                            if init_index = 0 then

                                delay_counter <= 0;
                                delay_target <= INIT_DELAY_CYCLES;
                                state <= POWER_DELAY;

                            -- Short settling delay after other
                            -- raw initialization nibbles
                            elsif init_index < 3 then

                                delay_counter <= 0;
                                delay_target <= CLK_FREQ_HZ / 6666;
                                state <= POWER_DELAY;

                            else

                                state <= LOAD_INIT;

                            end if;

                        end if;


                    ----------------------------------
                    -- SET CURSOR TO LINE 1
                    ----------------------------------

                    when SET_LINE1 =>

                        lcd_byte <= x"80";
                        lcd_rs <= '0';

                        raw_nibble <= '0';
                        phase <= 0;
                        operation <= LINE1_COMMAND;

                        state <= PREPARE_NIBBLE;


                    ----------------------------------
                    -- SEND LINE 1 CHARACTERS
                    ----------------------------------

                    when SEND_LINE1 =>

                        lcd_byte <= get_char(line1_in, char_index);
                        lcd_rs <= '1';

                        raw_nibble <= '0';
                        phase <= 0;
                        operation <= LINE1_CHARACTER;

                        state <= PREPARE_NIBBLE;


                    ----------------------------------
                    -- SET CURSOR TO LINE 2
                    ----------------------------------

                    when SET_LINE2 =>

                        lcd_byte <= x"C0";
                        lcd_rs <= '0';

                        raw_nibble <= '0';
                        phase <= 0;
                        operation <= LINE2_COMMAND;

                        state <= PREPARE_NIBBLE;


                    ----------------------------------
                    -- SEND LINE 2 CHARACTERS
                    ----------------------------------

                    when SEND_LINE2 =>

                        lcd_byte <= get_char(line2_in, char_index);
                        lcd_rs <= '1';

                        raw_nibble <= '0';
                        phase <= 0;
                        operation <= LINE2_CHARACTER;

                        state <= PREPARE_NIBBLE;


                    ----------------------------------
                    -- WAIT BEFORE REFRESHING DISPLAY
                    ----------------------------------

                    when UPDATE_DELAY =>

                        if delay_counter < delay_target then

                            delay_counter <= delay_counter + 1;

                        else

                            delay_counter <= 0;
                            state <= SET_LINE1;

                        end if;


                    ----------------------------------
                    -- I2C ERROR
                    ----------------------------------

                    when ERROR_STATE =>

                        state <= ERROR_STATE;


                    ----------------------------------
                    -- DEFAULT STATE
                    ----------------------------------

                    when others =>

                        state <= ERROR_STATE;

                end case;

            end if;

        end if;

    end process;

end architecture Behavioral;
