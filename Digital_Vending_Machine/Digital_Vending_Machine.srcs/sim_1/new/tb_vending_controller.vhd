
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_vending_controller is
end entity tb_vending_controller;

architecture Simulation of tb_vending_controller is

    constant CLK_PERIOD : time := 10 ns;

    -- Clock and reset
    signal clk   : std_logic := '0';
    signal reset : std_logic := '1';

    -- Button pulse inputs
    signal btn_next_pulse    : std_logic := '0';
    signal btn_prev_pulse    : std_logic := '0';
    signal btn_confirm_pulse : std_logic := '0';
    signal btn_action_pulse  : std_logic := '0';

    -- Status inputs
    signal product_available   : std_logic := '1';
    signal sufficient_funds    : std_logic := '0';
    signal transaction_success : std_logic := '0';
    signal transaction_fail    : std_logic := '0';

    -- Controller outputs
    signal product_id       : std_logic_vector(2 downto 0);
    signal payment_confirm  : std_logic;
    signal purchase_request : std_logic;
    signal admin_mode       : std_logic;
    signal admin_confirm    : std_logic;
    signal state_code       : std_logic_vector(2 downto 0);

begin

    -- Clock generator
    clk <= not clk after CLK_PERIOD / 2;


    ------------------------------------------------
    -- DEVICE UNDER TEST
    ------------------------------------------------

    DUT: entity work.vending_controller

        generic map (
            CLK_FREQ_HZ          => 10,
            SUCCESS_DURATION_SEC => 1,
            ERROR_DURATION_SEC   => 1
        )

        port map (
            clk   => clk,
            reset => reset,

            btn_next_pulse    => btn_next_pulse,
            btn_prev_pulse    => btn_prev_pulse,
            btn_confirm_pulse => btn_confirm_pulse,
            btn_action_pulse  => btn_action_pulse,

            product_available   => product_available,
            sufficient_funds    => sufficient_funds,
            transaction_success => transaction_success,
            transaction_fail    => transaction_fail,

            product_id       => product_id,
            payment_confirm  => payment_confirm,
            purchase_request => purchase_request,
            admin_mode       => admin_mode,
            admin_confirm    => admin_confirm,

            state_code => state_code
        );


    ------------------------------------------------
    -- TEST PROCESS
    ------------------------------------------------

    stimulus: process
    begin

        ------------------------------------------------
        -- TEST 1: RESET
        ------------------------------------------------

        report "TEST 1: Reset controller" severity note;

        reset <= '1';

        wait until rising_edge(clk);
        wait until rising_edge(clk);
        wait for 1 ns;

        assert state_code = "000"
            report "TEST 1 FAILED: Initial state should be IDLE"
            severity failure;

        assert product_id = "000"
            report "TEST 1 FAILED: Initial product ID should be 0"
            severity failure;

        reset <= '0';


        ------------------------------------------------
        -- TEST 2: PRODUCT NAVIGATION
        ------------------------------------------------

        report "TEST 2: Product navigation" severity note;

        wait until falling_edge(clk);
        btn_next_pulse <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert product_id = "001"
            report "TEST 2 FAILED: Next product should be ID 1"
            severity failure;

        wait until falling_edge(clk);
        btn_next_pulse <= '0';


        ------------------------------------------------
        -- TEST 3: CONFIRM PRODUCT
        ------------------------------------------------

        report "TEST 3: Confirm product" severity note;

        wait until falling_edge(clk);
        btn_confirm_pulse <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert state_code = "001"
            report "TEST 3 FAILED: Controller should enter PAYMENT"
            severity failure;

        wait until falling_edge(clk);
        btn_confirm_pulse <= '0';


        ------------------------------------------------
        -- TEST 4: PAYMENT CONFIRMATION
        ------------------------------------------------

        report "TEST 4: Payment confirmation" severity note;

        wait until falling_edge(clk);
        btn_confirm_pulse <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert payment_confirm = '1'
            report "TEST 4 FAILED: Payment confirm pulse missing"
            severity failure;

        wait until falling_edge(clk);
        btn_confirm_pulse <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert payment_confirm = '0'
            report "TEST 4 FAILED: Payment confirm should return LOW"
            severity failure;


        ------------------------------------------------
        -- TEST 5: CHECKOUT
        ------------------------------------------------

        report "TEST 5: Checkout request" severity note;

        wait until falling_edge(clk);
        btn_action_pulse <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert state_code = "010"
            report "TEST 5 FAILED: Controller should enter PROCESS"
            severity failure;

        assert purchase_request = '1'
            report "TEST 5 FAILED: Purchase request pulse missing"
            severity failure;

        wait until falling_edge(clk);
        btn_action_pulse <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert purchase_request = '0'
            report "TEST 5 FAILED: Purchase request should return LOW"
            severity failure;


        ------------------------------------------------
        -- TEST 6: SUCCESSFUL TRANSACTION
        ------------------------------------------------

        report "TEST 6: Successful transaction" severity note;

        wait until falling_edge(clk);
        transaction_success <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert state_code = "011"
            report "TEST 6 FAILED: Controller should enter SUCCESS"
            severity failure;

        wait until falling_edge(clk);
        transaction_success <= '0';

        -- Wait for success duration (10 clock cycles)
        for i in 1 to 10 loop
            wait until rising_edge(clk);
            wait for 1 ns;
        end loop;

        assert state_code = "000"
            report "TEST 6 FAILED: Controller should return to IDLE"
            severity failure;


        ------------------------------------------------
        -- TEST 7: INSUFFICIENT FUNDS
        ------------------------------------------------

        report "TEST 7: Insufficient funds" severity note;

        sufficient_funds <= '0';

        -- Confirm product
        wait until falling_edge(clk);
        btn_confirm_pulse <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert state_code = "001"
            report "TEST 7 FAILED: Controller should enter PAYMENT"
            severity failure;

        wait until falling_edge(clk);
        btn_confirm_pulse <= '0';

        -- Request checkout
        wait until falling_edge(clk);
        btn_action_pulse <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert state_code = "010"
            report "TEST 7 FAILED: Controller should enter PROCESS"
            severity failure;

        wait until falling_edge(clk);
        btn_action_pulse <= '0';

        -- Simulate insufficient funds result
        wait until falling_edge(clk);
        transaction_fail <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert state_code = "001"
            report "TEST 7 FAILED: Controller should return to PAYMENT"
            severity failure;

        wait until falling_edge(clk);
        transaction_fail <= '0';


        ------------------------------------------------
        -- TEST 8: PRODUCT UNAVAILABLE
        ------------------------------------------------

        report "TEST 8: Product unavailable" severity note;

        -- Reset before testing the unavailable-product path
        wait until falling_edge(clk);
        reset <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        reset <= '0';
        product_available <= '0';

        wait until falling_edge(clk);
        btn_confirm_pulse <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert state_code = "101"
            report "TEST 8 FAILED: Controller should enter ERROR"
            severity failure;

        wait until falling_edge(clk);
        btn_confirm_pulse <= '0';

        -- Wait for error duration (10 clock cycles)
        for i in 1 to 10 loop
            wait until rising_edge(clk);
            wait for 1 ns;
        end loop;

        assert state_code = "000"
            report "TEST 8 FAILED: Controller should return to IDLE"
            severity failure;

        product_available <= '1';


        ------------------------------------------------
        -- TEST 9: ADMIN MODE
        ------------------------------------------------

        report "TEST 9: Admin mode" severity note;

        wait until falling_edge(clk);
        btn_action_pulse <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert state_code = "100"
            report "TEST 9 FAILED: Controller should enter ADMIN"
            severity failure;

        assert admin_mode = '1'
            report "TEST 9 FAILED: Admin mode output should be HIGH"
            severity failure;

        wait until falling_edge(clk);
        btn_action_pulse <= '0';


        ------------------------------------------------
        -- TEST 10: ADMIN RESTOCK CONFIRMATION
        ------------------------------------------------

        report "TEST 10: Admin restock confirmation" severity note;

        wait until falling_edge(clk);
        btn_confirm_pulse <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert admin_confirm = '1'
            report "TEST 10 FAILED: Admin confirm pulse missing"
            severity failure;

        wait until falling_edge(clk);
        btn_confirm_pulse <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert admin_confirm = '0'
            report "TEST 10 FAILED: Admin confirm should return LOW"
            severity failure;


        ------------------------------------------------
        -- TEST 11: EXIT ADMIN MODE
        ------------------------------------------------

        report "TEST 11: Exit admin mode" severity note;

        wait until falling_edge(clk);
        btn_action_pulse <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert state_code = "000"
            report "TEST 11 FAILED: Controller should return to IDLE"
            severity failure;

        assert admin_mode = '0'
            report "TEST 11 FAILED: Admin mode should be LOW"
            severity failure;

        wait until falling_edge(clk);
        btn_action_pulse <= '0';


        ------------------------------------------------
        -- ALL TESTS COMPLETED
        ------------------------------------------------

        report "========================================"
            severity note;

        report "ALL VENDING CONTROLLER TESTS PASSED!"
            severity note;

        report "========================================"
            severity note;

        wait;

    end process;

end architecture Simulation;
