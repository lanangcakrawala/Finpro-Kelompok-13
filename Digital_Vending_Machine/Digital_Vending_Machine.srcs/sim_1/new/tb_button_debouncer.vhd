
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use std.env.all;

entity tb_button_debouncer is
end entity tb_button_debouncer;

architecture Simulation of tb_button_debouncer is

    constant CLK_PERIOD : time := 10 ns;

    signal clk : std_logic := '0';
    signal reset : std_logic := '0';

    signal buttons_in : std_logic_vector(3 downto 0) :=
        (others => '0');

    signal button_pulse_out : std_logic_vector(3 downto 0);

begin

    clk <= not clk after CLK_PERIOD / 2;

    DUT : entity work.button_debouncer
        generic map (
            CLK_FREQ_HZ => 1000,
            DEBOUNCE_MS => 2
        )
        port map (
            clk => clk,
            reset => reset,
            buttons_in => buttons_in,
            button_pulse_out => button_pulse_out
        );

    stimulus : process
        variable pulse_detected : boolean;
    begin

        -- TEST 1: Reset
        report "TEST 1: Reset";

        reset <= '1';
        wait for 30 ns;
        reset <= '0';

        wait for 30 ns;

        assert button_pulse_out = "0000"
            report "FAIL: Unexpected pulse after reset"
            severity failure;


        -- TEST 2: Button press
        report "TEST 2: Stable button press";

        pulse_detected := false;

        buttons_in(0) <= '1';

        for i in 1 to 10 loop
            wait until rising_edge(clk);
            wait for 1 ns;

            if button_pulse_out(0) = '1' then
                pulse_detected := true;
            end if;
        end loop;

        assert pulse_detected
            report "FAIL: Button press was not detected"
            severity failure;


        -- TEST 3: Button remains pressed
        report "TEST 3: No repeated pulse while held";

        wait for 50 ns;

        assert button_pulse_out(0) = '0'
            report "FAIL: Repeated pulse detected"
            severity failure;


        -- TEST 4: Button release
        report "TEST 4: Button release";

        buttons_in(0) <= '0';

        wait for 50 ns;

        assert button_pulse_out(0) = '0'
            report "FAIL: Unexpected pulse during release"
            severity failure;


        -- TEST 5: Another button
        report "TEST 5: Independent button operation";

        pulse_detected := false;

        buttons_in(2) <= '1';

        for i in 1 to 10 loop
            wait until rising_edge(clk);
            wait for 1 ns;

            if button_pulse_out(2) = '1' then
                pulse_detected := true;
            end if;
        end loop;

        assert pulse_detected
            report "FAIL: BTN2 was not detected"
            severity failure;


        report "====================================";
        report "ALL BUTTON DEBOUNCER TESTS PASSED!";
        report "====================================";

        stop;
        wait;

    end process;

end architecture Simulation;
