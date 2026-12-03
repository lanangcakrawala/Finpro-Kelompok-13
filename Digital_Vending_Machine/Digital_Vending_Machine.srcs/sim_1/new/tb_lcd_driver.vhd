library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_lcd_driver is
end tb_lcd_driver;

architecture Simulation of tb_lcd_driver is
    constant clk_period : time := 1 us;
    constant bit_period : time := 10 us;

    signal clk : std_logic := '0';
    signal reset : std_logic := '1';

    signal lcd_line1 : std_logic_vector(127 downto 0);
    signal lcd_line2 : std_logic_vector(127 downto 0);

    signal lcd_tx : std_logic;
    signal lcd_busy : std_logic;

    signal finished : boolean := false;

    subtype lcd_text is string(1 to 16);

    subtype lcd_vector is std_logic_vector(127 downto 0);

    subtype byte_type is std_logic_vector(7 downto 0);

    function text_to_ascii(text : lcd_text) return lcd_vector is
        variable result : lcd_vector;

    begin
        for i in 1 to 16 loop
            result(
                127 - (i - 1) * 8 downto
                120 - (i - 1) * 8
            ) := std_logic_vector(
                to_unsigned(character'pos(text(i)), 8)
            );
        end loop;

        return result;
    end function;

    constant first_line : lcd_text := "Air Mineral     ";

    constant second_line : lcd_text := "Harga: Rp04000  ";

    constant updated_line : lcd_text := "Uang:Rp05000    ";

    -- Expected command sequences
    constant row0_command : string := character'val(27) & "[0;0H";

    constant row1_command : string := character'val(27) & "[1;0H";

begin
    clk <= not clk after clk_period / 2 when not finished else '0';

    DUT : entity work.lcd_driver
        generic map (
            clk_freq => 1_000_000,
            baud_rate => 100_000,
            init_cycles => 20,
            gap_cycles => 10
        )
        port map (
            clk => clk,
            reset => reset,
            lcd_line1 => lcd_line1,
            lcd_line2 => lcd_line2,
            lcd_tx => lcd_tx,
            lcd_busy => lcd_busy
        );

    stimulus : process

        procedure receive_byte(
            variable received : out byte_type) is
        begin
            -- Detect the falling edge of start bit
            wait until falling_edge(lcd_tx) for 2 ms;

            assert lcd_tx = '0'
                report "UART start timeout"
                severity failure;

            wait for bit_period / 2;

            assert lcd_tx = '0'
                report "Invalid start bit"
                severity failure;

            -- Sample eight data bits
            for i in 0 to 7 loop
                wait for bit_period;
                received(i) := lcd_tx;
            end loop;

            wait for bit_period;

            assert lcd_tx = '1'
                report "Invalid stop bit"
                severity failure;
        end procedure;

        procedure check_text(constant expected : in string) is
            variable received : byte_type;
            variable expected_byte : byte_type;

        begin
            for i in expected'range loop
                receive_byte(received);

                expected_byte := std_logic_vector(
                    to_unsigned(character'pos(expected(i)),8)
                );

                assert received = expected_byte
                    report "LCD byte mismatch at position "
                           & integer'image(i)
                    severity failure;
            end loop;
        end procedure;

    begin
        lcd_line1 <= text_to_ascii(first_line);
        lcd_line2 <= text_to_ascii(second_line);

        reset <= '1';

        wait for 10 us;
        wait until falling_edge(clk);

        assert lcd_tx = '1'
            report "UART idle level incorrect"
            severity failure;

        reset <= '0';

        report "RESET TEST PASSED";

        -- Test first cursor command
        check_text(row0_command);

        report "TEST 1 PASSED: Row 0 command";

        -- Test first display line
        check_text(first_line);

        report "TEST 2 PASSED: LCD line 1";

        -- Change input in the middle of a frame.
        -- The current transmission must still
        -- use the previous snapshot.
        lcd_line2 <= text_to_ascii(updated_line);

        -- Test second cursor command
        check_text(row1_command);

        report "TEST 3 PASSED: Row 1 command";

        -- Previous frame must remain consistent
        check_text(second_line);

        report "TEST 4 PASSED: Frame snapshot";

        -- Verify the complete updated frame
        check_text(row0_command);
        check_text(first_line);
        check_text(row1_command);
        check_text(updated_line);

        report "TEST 5 PASSED: Display refresh";

        -- Verify driver returns to idle
        wait until lcd_busy = '0' for 2 ms;

        assert lcd_busy = '0'
            report "LCD driver did not return to idle"
            severity failure;

        -- Check that unchanged data is not resent
        wait until lcd_tx = '0' for 500 us;

        assert lcd_tx = '1'
            report "Unexpected refresh detected"
            severity failure;

        assert lcd_busy = '0'
            report "LCD driver unexpectedly busy"
            severity failure;

        report "TEST 6 PASSED: No unnecessary refresh";

        report "ALL LCD DRIVER TESTS PASSED"
            severity note;

        finished <= true;

        wait;
    end process;
end Simulation;