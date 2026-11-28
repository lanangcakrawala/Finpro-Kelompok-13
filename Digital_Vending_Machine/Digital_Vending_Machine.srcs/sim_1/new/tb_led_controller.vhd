
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_led_controller is
end tb_led_controller;

architecture Simulation of tb_led_controller is

    signal clk : STD_LOGIC := '0';
    signal reset : STD_LOGIC := '0';

    signal transaction_success : STD_LOGIC := '0';
    signal transaction_failed  : STD_LOGIC := '0';

    signal led : STD_LOGIC_VECTOR(3 downto 0);

begin

    -- Clock 100 Hz untuk simulasi
    clk <= not clk after 5 ms;

    uut: entity work.led_controller
        generic map (
            CLK_FREQ_HZ => 100,
            EVENT_DURATION_SEC => 2
        )
        port map (
            clk => clk,
            reset => reset,

            transaction_success => transaction_success,
            transaction_failed => transaction_failed,

            led => led
        );

    stimulus: process
    begin

        -- TEST 1: Reset
        reset <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert led = "0000"
            report "TEST 1 FAILED: Reset LED"
            severity failure;

        reset <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        -- TEST 2: Idle
        assert led = "0001"
            report "TEST 2 FAILED: Idle LED"
            severity failure;

        -- TEST 3: Transaksi berhasil
        transaction_success <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        transaction_success <= '0';

        assert led = "0011"
            report "TEST 3 FAILED: Success indicator"
            severity failure;

        -- Tunggu hingga LED berkedip OFF
        for i in 1 to 30 loop
            wait until rising_edge(clk);
            wait for 1 ns;
        end loop;

        assert led = "0000"
            report "TEST 4 FAILED: Success blink"
            severity failure;

        -- TEST 5: Transaksi gagal
        transaction_failed <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        transaction_failed <= '0';

        assert led = "1100"
            report "TEST 5 FAILED: Failure indicator"
            severity failure;

        -- Tunggu hingga LED gagal berkedip OFF
        for i in 1 to 60 loop
            wait until rising_edge(clk);
            wait for 1 ns;
        end loop;

        assert led = "0000"
            report "TEST 6 FAILED: Failure blink"
            severity failure;

        report "ALL LED CONTROLLER TESTS PASSED"
            severity note;

        wait;

    end process;

end Simulation;
