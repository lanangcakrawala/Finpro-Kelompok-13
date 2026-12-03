
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_lcd1602_controller is
end tb_lcd1602_controller;

architecture Behavioral of tb_lcd1602_controller is

    --------------------------------------------------
    -- CLOCK CONFIGURATION
    --------------------------------------------------

    constant CLK_PERIOD : time := 1 us;


    --------------------------------------------------
    -- DUT SIGNALS
    --------------------------------------------------

    signal clk       : std_logic := '0';
    signal reset     : std_logic := '1';

    signal line1_in  : std_logic_vector(127 downto 0);
    signal line2_in  : std_logic_vector(127 downto 0);

    signal lcd_ready : std_logic;
    signal lcd_error : std_logic;

    signal scl : std_logic := 'H';
    signal sda : std_logic := 'H';


    --------------------------------------------------
    -- I2C SLAVE ACK MODEL
    --------------------------------------------------

    signal ack_drive : std_logic := '0';

    signal bit_count : integer range 0 to 8 := 0;


begin

    --------------------------------------------------
    -- CLOCK GENERATOR
    --------------------------------------------------

    clk <= not clk after CLK_PERIOD / 2;


    --------------------------------------------------
    -- I2C PULL-UP RESISTORS
    --------------------------------------------------

    scl <= 'H';
    sda <= 'H';

    -- Simulated slave pulls SDA LOW during ACK
    sda <= '0' when ack_drive = '1' else 'Z';


    --------------------------------------------------
    -- DEVICE UNDER TEST
    --------------------------------------------------

    DUT: entity work.lcd1602_controller

        generic map (
            CLK_FREQ_HZ => 1_000_000,
            I2C_FREQ_HZ => 100_000,
            LCD_ADDRESS => "0100111"
        )

        port map (
            clk       => clk,
            reset     => reset,

            line1_in  => line1_in,
            line2_in  => line2_in,

            lcd_ready => lcd_ready,
            lcd_error => lcd_error,

            scl       => scl,
            sda       => sda
        );


    --------------------------------------------------
    -- SIMULATED I2C SLAVE
    -- START, STOP AND ACK DETECTION
    --------------------------------------------------

    process(scl, sda)

    begin

        -- Detect START condition:
        -- SDA falls while SCL is HIGH
        if falling_edge(sda) and to_X01(scl) = '1' then

            bit_count <= 0;
            ack_drive <= '0';


        -- Detect STOP condition:
        -- SDA rises while SCL is HIGH
        elsif rising_edge(sda) and to_X01(scl) = '1' then

            bit_count <= 0;
            ack_drive <= '0';


        -- Count received data bits
        elsif rising_edge(scl) then

            if bit_count = 8 then
                bit_count <= 0;
            else
                bit_count <= bit_count + 1;
            end if;


        -- Generate ACK on the ninth clock
        elsif falling_edge(scl) then

            if bit_count = 8 then
                ack_drive <= '1';
            else
                ack_drive <= '0';
            end if;

        end if;

    end process;


    --------------------------------------------------
    -- TEST STIMULUS
    --------------------------------------------------

    process

    begin

        report "================================";
        report "LCD1602 CONTROLLER TEST START";
        report "================================";


        --------------------------------------------------
        -- DISPLAY TEST DATA
        --------------------------------------------------

        line1_in <=
            x"48454C4C4F20574F524C442020202020";

        line2_in <=
            x"56454E44494E47204D414348494E4520";


        --------------------------------------------------
        -- RESET
        --------------------------------------------------

        reset <= '1';

        wait for 10 us;

        reset <= '0';

        report "Reset released";


        --------------------------------------------------
        -- WAIT FOR LCD INITIALIZATION
        --------------------------------------------------

        wait until lcd_ready = '1'
            for 100 ms;


        --------------------------------------------------
        -- CHECK RESULT
        --------------------------------------------------

        if lcd_ready = '1' then

            assert lcd_error = '0'
                report "TEST FAILED: LCD I2C error detected"
                severity failure;

            report "TEST PASSED: LCD initialization completed"
                severity note;

        else

            assert false
                report "TEST FAILED: LCD controller timeout"
                severity failure;

        end if;


        --------------------------------------------------
        -- FINISH
        --------------------------------------------------

        report "================================";
        report "LCD1602 CONTROLLER TEST FINISHED";
        report "================================";

        wait;

    end process;

end Behavioral;
