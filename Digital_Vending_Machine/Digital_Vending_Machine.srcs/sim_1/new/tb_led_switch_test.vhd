
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_led_switch_test is
end tb_led_switch_test;

architecture Simulation of tb_led_switch_test is

    signal SW  : STD_LOGIC_VECTOR(3 downto 0);
    signal LED : STD_LOGIC_VECTOR(3 downto 0);

begin

    uut: entity work.led_switch_test
        port map (
            SW  => SW,
            LED => LED
        );

    stimulus: process
    begin

        SW <= "0000";
        wait for 10 ns;
        assert LED = "0000"
            report "Test 1 Failed"
            severity error;

        SW <= "0001";
        wait for 10 ns;
        assert LED = "0001"
            report "Test 2 Failed"
            severity error;

        SW <= "0010";
        wait for 10 ns;
        assert LED = "0010"
            report "Test 3 Failed"
            severity error;

        SW <= "0100";
        wait for 10 ns;
        assert LED = "0100"
            report "Test 4 Failed"
            severity error;

        SW <= "1000";
        wait for 10 ns;
        assert LED = "1000"
            report "Test 5 Failed"
            severity error;

        SW <= "1010";
        wait for 10 ns;
        assert LED = "1010"
            report "Test 6 Failed"
            severity error;

        report "All tests passed!" severity note;

        wait;
    end process;

end Simulation;
