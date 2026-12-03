
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use std.env.all;

entity tb_vending_machine_top is
end entity tb_vending_machine_top;

architecture Simulation of tb_vending_machine_top is

    constant CLK_PERIOD : time := 10 ns;

    signal clk   : std_logic := '0';
    signal reset : std_logic := '0';

    signal btn_next_pulse    : std_logic := '0';
    signal btn_prev_pulse    : std_logic := '0';
    signal btn_confirm_pulse : std_logic := '0';
    signal btn_action_pulse  : std_logic := '0';

    signal switches : std_logic_vector(3 downto 0) := "0000";

    signal led : std_logic_vector(3 downto 0);

    signal product_id_debug    : std_logic_vector(2 downto 0);
    signal state_code_debug    : std_logic_vector(2 downto 0);
    signal balance_debug       : std_logic_vector(15 downto 0);
    signal change_debug        : std_logic_vector(15 downto 0);
    signal stock_count_debug   : std_logic_vector(3 downto 0);
    signal product_price_debug : std_logic_vector(15 downto 0);
    signal promo_active_debug  : std_logic;
    signal admin_mode_debug    : std_logic;

begin

    --------------------------------------------------
    -- CLOCK GENERATION
    --------------------------------------------------

    clk <= not clk after CLK_PERIOD / 2;


    --------------------------------------------------
    -- DUT: VENDING MACHINE TOP
    --------------------------------------------------

    DUT : entity work.vending_machine_top
        generic map (
            CLK_FREQ_HZ          => 10,
            SUCCESS_DURATION_SEC => 1,
            ERROR_DURATION_SEC   => 1
        )
        port map (
            clk => clk,
            reset => reset,

            btn_next_pulse    => btn_next_pulse,
            btn_prev_pulse    => btn_prev_pulse,
            btn_confirm_pulse => btn_confirm_pulse,
            btn_action_pulse  => btn_action_pulse,

            switches => switches,

            led => led,

            product_id_debug    => product_id_debug,
            state_code_debug    => state_code_debug,
            balance_debug       => balance_debug,
            change_debug        => change_debug,
            stock_count_debug   => stock_count_debug,
            product_price_debug => product_price_debug,
            promo_active_debug  => promo_active_debug,
            admin_mode_debug    => admin_mode_debug
        );


    --------------------------------------------------
    -- TEST PROCESS
    --------------------------------------------------

    stimulus : process

        -- Wait for a number of clock cycles
        procedure wait_cycles(constant n : in natural) is
        begin
            for i in 1 to n loop
                wait until rising_edge(clk);
            end loop;
        end procedure;

        -- Generate one-clock input pulse
        procedure pulse_button(signal target : out std_logic) is
        begin
            target <= '1';
            wait until rising_edge(clk);

            target <= '0';
            wait until rising_edge(clk);
        end procedure;

    begin

        --------------------------------------------------
        -- TEST 1: RESET
        --------------------------------------------------

        report "TEST 1: Reset system";

        reset <= '1';
        wait_cycles(3);

        reset <= '0';
        wait_cycles(2);

        assert state_code_debug = "000"
            report "FAIL: FSM did not enter IDLE"
            severity failure;

        assert stock_count_debug = "1010"
            report "FAIL: Initial stock is not 10"
            severity failure;


        --------------------------------------------------
        -- TEST 2: SELECT PRODUCT 0
        --------------------------------------------------

        report "TEST 2: Select product";

        assert product_id_debug = "000"
            report "FAIL: Initial product ID is not 0"
            severity failure;

        pulse_button(btn_confirm_pulse);
        wait_cycles(1);

        assert state_code_debug = "001"
            report "FAIL: FSM did not enter PAYMENT"
            severity failure;


        --------------------------------------------------
        -- TEST 3: INSUFFICIENT PAYMENT
        --------------------------------------------------

        report "TEST 3: Insufficient payment";

        -- SW0 = Rp1,000
        switches <= "0001";

        pulse_button(btn_confirm_pulse);
        wait_cycles(1);

        assert unsigned(balance_debug) = 1000
            report "FAIL: First payment was not added"
            severity failure;

        -- Checkout with only Rp1,000
        pulse_button(btn_action_pulse);
        wait_cycles(3);

        assert state_code_debug = "001"
            report "FAIL: FSM did not return to PAYMENT"
            severity failure;

        assert unsigned(balance_debug) = 1000
            report "FAIL: Balance was not retained"
            severity failure;


        --------------------------------------------------
        -- TEST 4: COMPLETE FIRST TRANSACTION
        --------------------------------------------------

        report "TEST 4: Complete first transaction";

        -- Add another Rp3,000
        for i in 1 to 3 loop
            pulse_button(btn_confirm_pulse);
            wait_cycles(1);
        end loop;

        assert unsigned(balance_debug) = 4000
            report "FAIL: Balance should be Rp4,000"
            severity failure;

        -- Checkout
        pulse_button(btn_action_pulse);
        wait_cycles(3);

        assert state_code_debug = "011"
            report "FAIL: First transaction did not succeed"
            severity failure;

        assert unsigned(balance_debug) = 0
            report "FAIL: Balance was not cleared"
            severity failure;

        assert unsigned(stock_count_debug) = 9
            report "FAIL: Stock was not reduced to 9"
            severity failure;

        wait_cycles(12);


        --------------------------------------------------
        -- TEST 5: SECOND SUCCESSFUL TRANSACTION
        --------------------------------------------------

        report "TEST 5: Second successful transaction";

        pulse_button(btn_confirm_pulse);
        wait_cycles(1);

        -- Add Rp4,000
        for i in 1 to 4 loop
            pulse_button(btn_confirm_pulse);
            wait_cycles(1);
        end loop;

        pulse_button(btn_action_pulse);
        wait_cycles(3);

        assert state_code_debug = "011"
            report "FAIL: Second transaction did not succeed"
            severity failure;

        assert unsigned(stock_count_debug) = 8
            report "FAIL: Stock should be 8"
            severity failure;

        wait_cycles(12);


        --------------------------------------------------
        -- TEST 6: THIRD TRANSACTION PROMO
        --------------------------------------------------

        report "TEST 6: Third transaction promo";

        -- Promo should be active for the third transaction
        assert promo_active_debug = '1'
            report "FAIL: Promo is not active"
            severity failure;

        assert unsigned(product_price_debug) = 3500
            report "FAIL: Promo price should be Rp3,500"
            severity failure;

        pulse_button(btn_confirm_pulse);
        wait_cycles(1);

        -- Add Rp4,000
        for i in 1 to 4 loop
            pulse_button(btn_confirm_pulse);
            wait_cycles(1);
        end loop;

        pulse_button(btn_action_pulse);
        wait_cycles(3);

        assert state_code_debug = "011"
            report "FAIL: Third transaction did not succeed"
            severity failure;

        assert unsigned(change_debug) = 500
            report "FAIL: Change should be Rp500"
            severity failure;

        assert unsigned(stock_count_debug) = 7
            report "FAIL: Stock should be 7"
            severity failure;

        wait_cycles(12);


        --------------------------------------------------
        -- TEST 7: ADMIN MODE
        --------------------------------------------------

        report "TEST 7: Enter admin mode";

        pulse_button(btn_action_pulse);
        wait_cycles(1);

        assert admin_mode_debug = '1'
            report "FAIL: Admin mode was not activated"
            severity failure;

        assert state_code_debug = "100"
            report "FAIL: FSM did not enter ADMIN"
            severity failure;


        --------------------------------------------------
        -- TEST 8: DEFAULT RESTOCK (+5)
        --------------------------------------------------

        report "TEST 8: Admin restocking";

        pulse_button(btn_confirm_pulse);

        -- Allow admin manager and product manager
        -- to process their registered pulses.
        wait_cycles(5);

        assert unsigned(stock_count_debug) = 12
            report "FAIL: Stock should increase to 12"
            severity failure;


        --------------------------------------------------
        -- TEST 9: EXIT ADMIN
        --------------------------------------------------

        report "TEST 9: Exit admin mode";

        pulse_button(btn_action_pulse);
        wait_cycles(1);

        assert admin_mode_debug = '0'
            report "FAIL: Admin mode was not deactivated"
            severity failure;

        assert state_code_debug = "000"
            report "FAIL: FSM did not return to IDLE"
            severity failure;


        --------------------------------------------------
        -- ALL TESTS PASSED
        --------------------------------------------------

        report "========================================";
        report "ALL VENDING MACHINE INTEGRATION TESTS PASSED!";
        report "========================================";

        stop;
        wait;

    end process;

end architecture Simulation;
