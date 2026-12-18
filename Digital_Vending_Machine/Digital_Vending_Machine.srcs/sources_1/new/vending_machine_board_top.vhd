
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

library UNISIM;
use UNISIM.VComponents.all;

entity vending_machine_board_top is
    generic (
        CLK_FREQ_HZ : positive := 125_000_000;
        DEBOUNCE_MS : positive := 10
    );
    port (
        clk_125mhz : in std_logic;

        buttons : in std_logic_vector(3 downto 0);

        switches : in std_logic_vector(3 downto 0);

        leds : out std_logic_vector(3 downto 0);

        -- LCD1602 I2C physical interface
        lcd_scl : inout std_logic;
        lcd_sda : inout std_logic
    );
end entity vending_machine_board_top;

architecture Structural of vending_machine_board_top is

    --------------------------------------------------
    -- POWER-ON RESET
    --------------------------------------------------

    constant POR_CYCLES : positive := CLK_FREQ_HZ / 100;

    signal por_counter : natural range 0 to POR_CYCLES := 0;
    signal reset_internal : std_logic := '1';

    --------------------------------------------------
    -- BUTTON DEBOUNCER
    --------------------------------------------------

    signal button_pulse : std_logic_vector(3 downto 0);

    --------------------------------------------------
    -- VENDING MACHINE DEBUG SIGNALS
    --------------------------------------------------

    signal product_id_signal    : std_logic_vector(2 downto 0);
    signal state_code_signal    : std_logic_vector(2 downto 0);
    signal balance_signal       : std_logic_vector(15 downto 0);
    signal change_signal        : std_logic_vector(15 downto 0);
    signal stock_count_signal   : std_logic_vector(3 downto 0);
    signal product_price_signal : std_logic_vector(15 downto 0);
    signal promo_active_signal  : std_logic;
    signal admin_mode_signal    : std_logic;

    --------------------------------------------------
    -- LCD DISPLAY FORMATTER SIGNALS
    --------------------------------------------------

    signal lcd_line1 : std_logic_vector(127 downto 0);
    signal lcd_line2 : std_logic_vector(127 downto 0);

    --------------------------------------------------
    -- LCD FORMATTER PIPELINE REGISTERS
    --------------------------------------------------

    signal lcd_line1_reg : std_logic_vector(127 downto 0);
    signal lcd_line2_reg : std_logic_vector(127 downto 0);

    --------------------------------------------------
    -- LCD1602 CONTROLLER STATUS
    --------------------------------------------------

    signal lcd_ready_signal : std_logic;
    signal lcd_error_signal : std_logic;

    --------------------------------------------------
    -- LCD I2C OPEN-DRAIN SIGNALS
    --------------------------------------------------

    signal lcd_scl_drive_low : std_logic;
    signal lcd_sda_drive_low : std_logic;

    signal lcd_scl_in : std_logic;
    signal lcd_sda_in : std_logic;

    signal lcd_scl_t : std_logic;
    signal lcd_sda_t : std_logic;

begin

    --------------------------------------------------
    -- 1. POWER-ON RESET GENERATOR
    --------------------------------------------------

    POR_PROCESS : process(clk_125mhz)
    begin

        if rising_edge(clk_125mhz) then

            if por_counter < POR_CYCLES then

                por_counter <= por_counter + 1;
                reset_internal <= '1';

            else

                reset_internal <= '0';

            end if;

        end if;

    end process;

    --------------------------------------------------
    -- 2. BUTTON DEBOUNCER
    --------------------------------------------------

    BUTTON_INST : entity work.button_debouncer

        generic map (
            CLK_FREQ_HZ => CLK_FREQ_HZ,
            DEBOUNCE_MS => DEBOUNCE_MS
        )

        port map (
            clk => clk_125mhz,
            reset => reset_internal,
            buttons_in => buttons,
            button_pulse_out => button_pulse
        );

    --------------------------------------------------
    -- 3. VENDING MACHINE SYSTEM
    --------------------------------------------------

    VENDING_INST : entity work.vending_machine_top

        generic map (
            CLK_FREQ_HZ          => CLK_FREQ_HZ,
            SUCCESS_DURATION_SEC => 2,
            ERROR_DURATION_SEC   => 2
        )

        port map (
            clk => clk_125mhz,
            reset => reset_internal,

            btn_next_pulse    => button_pulse(0),
            btn_prev_pulse    => button_pulse(1),
            btn_confirm_pulse => button_pulse(2),
            btn_action_pulse  => button_pulse(3),

            switches => switches,

            led => leds,

            product_id_debug    => product_id_signal,
            state_code_debug    => state_code_signal,
            balance_debug       => balance_signal,
            change_debug        => change_signal,
            stock_count_debug   => stock_count_signal,
            product_price_debug => product_price_signal,
            promo_active_debug  => promo_active_signal,
            admin_mode_debug    => admin_mode_signal
        );

    --------------------------------------------------
    -- 4. LCD DISPLAY FORMATTER
    --------------------------------------------------

    LCD_FORMATTER_INST : entity work.lcd_display_formatter

        port map (
            state_code    => state_code_signal,
            product_id    => product_id_signal,
            balance       => balance_signal,
            change        => change_signal,
            product_price => product_price_signal,
            stock_count   => stock_count_signal,
            promo_active  => promo_active_signal,

            line1_out => lcd_line1,
            line2_out => lcd_line2
        );

    --------------------------------------------------
    -- 5. LCD FORMATTER PIPELINE
    --------------------------------------------------

    LCD_PIPELINE_PROCESS : process(clk_125mhz)
    begin

        if rising_edge(clk_125mhz) then

            if reset_internal = '1' then

                lcd_line1_reg <= (others => '0');
                lcd_line2_reg <= (others => '0');

            else

                lcd_line1_reg <= lcd_line1;
                lcd_line2_reg <= lcd_line2;

            end if;

        end if;

    end process;

    --------------------------------------------------
    -- 6. LCD I2C PHYSICAL I/O BUFFERS
    --------------------------------------------------

    -- IOBUF.T = '0': drive output.
    -- IOBUF.T = '1': high impedance.
    -- IOBUF.I is always '0' for open-drain operation.

    lcd_scl_t <= not lcd_scl_drive_low;
    lcd_sda_t <= not lcd_sda_drive_low;

    LCD_SCL_IOBUF : IOBUF
        port map (
            I  => '0',
            O  => lcd_scl_in,
            IO => lcd_scl,
            T  => lcd_scl_t
        );

    LCD_SDA_IOBUF : IOBUF
        port map (
            I  => '0',
            O  => lcd_sda_in,
            IO => lcd_sda,
            T  => lcd_sda_t
        );

    --------------------------------------------------
    -- 7. LCD1602 I2C CONTROLLER
    --------------------------------------------------

    LCD_CONTROLLER_INST : entity work.lcd1602_controller

        generic map (
            CLK_FREQ_HZ => CLK_FREQ_HZ,
            I2C_FREQ_HZ => 100_000,
            LCD_ADDRESS => "0100111"
        )

        port map (
            clk => clk_125mhz,
            reset => reset_internal,

            line1_in => lcd_line1_reg,
            line2_in => lcd_line2_reg,

            lcd_ready => lcd_ready_signal,
            lcd_error => lcd_error_signal,

            scl_drive_low => lcd_scl_drive_low,
            sda_drive_low => lcd_sda_drive_low,

            scl_in => lcd_scl_in,
            sda_in => lcd_sda_in
        );

end architecture Structural;
