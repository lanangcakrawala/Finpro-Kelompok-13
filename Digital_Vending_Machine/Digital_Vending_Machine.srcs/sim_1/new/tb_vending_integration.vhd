
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_vending_integration is
end entity tb_vending_integration;

architecture sim of tb_vending_integration is

    -- Clock configuration
    constant CLK_PERIOD : time := 10 ns;

    -- Payment Manager inputs
    signal clk             : std_logic := '0';
    signal reset           : std_logic := '1';
    signal switches        : std_logic_vector(3 downto 0) := "0000";
    signal payment_confirm : std_logic := '0';
    signal purchase_request: std_logic := '0';

    -- Product selection
    signal product_id : std_logic_vector(2 downto 0) := "010";

    -- Admin Manager inputs
    signal admin_mode     : std_logic := '0';
    signal admin_confirm  : std_logic := '0';
    signal use_custom_qty : std_logic := '0';
    signal restock_qty_in : std_logic_vector(15 downto 0) := (others => '0');

    -- Product Manager outputs
    signal product_price : std_logic_vector(15 downto 0);
    signal stock_count   : std_logic_vector(3 downto 0);
    signal available     : std_logic;

    -- Admin Manager outputs
    signal final_price    : std_logic_vector(15 downto 0);
    signal promo_active   : std_logic;
    signal tx_counter_out : std_logic_vector(15 downto 0);

    signal restock_pulse  : std_logic;
    signal restock_item   : std_logic_vector(2 downto 0);
    signal restock_amount : std_logic_vector(15 downto 0);

    -- Payment Manager outputs
    signal balance             : std_logic_vector(15 downto 0);
    signal change              : std_logic_vector(15 downto 0);
    signal sufficient_funds    : std_logic;
    signal payment_error       : std_logic;
    signal payment_added       : std_logic;
    signal transaction_success : std_logic;
    signal transaction_fail    : std_logic;

begin

    -- Clock generator: periode 10 ns
    clk <= not clk after CLK_PERIOD / 2;


    ------------------------------------------------
    -- PRODUCT MANAGER
    ------------------------------------------------

    U_PRODUCT: entity work.product_manager
        port map (
            clk              => clk,
            reset            => reset,
            product_id       => product_id,
            purchase_success => transaction_success,

            restock_pulse  => restock_pulse,
            restock_item   => restock_item,
            restock_amount => restock_amount,

            product_price => product_price,
            stock_count   => stock_count,
            available     => available
        );


    ------------------------------------------------
    -- ADMIN PROMO MANAGER
    ------------------------------------------------

    U_ADMIN: entity work.admin_promo_manager
        generic map (
            DATA_WIDTH      => 16,
            ITEM_ID_WIDTH   => 3,
            PROMO_EVERY_N   => 3,
            PROMO_DISCOUNT  => 500,
            DEFAULT_RESTOCK => 5
        )
        port map (
            clk            => clk,
            rst            => reset,
            admin_mode     => admin_mode,
            admin_confirm  => admin_confirm,
            tx_success     => transaction_success,

            item_sel       => product_id,
            base_price     => product_price,
            restock_qty_in => restock_qty_in,
            use_custom_qty => use_custom_qty,

            final_price    => final_price,
            promo_active   => promo_active,
            tx_counter_out => tx_counter_out,

            restock_pulse  => restock_pulse,
            restock_item   => restock_item,
            restock_amount => restock_amount
        );


    ------------------------------------------------
    -- PAYMENT MANAGER
    ------------------------------------------------

    U_PAYMENT: entity work.payment_manager
        port map (
            clk                 => clk,
            reset               => reset,

            switches            => switches,
            payment_confirm     => payment_confirm,

            product_price       => final_price,
            product_available   => available,
            purchase_request    => purchase_request,

            balance             => balance,
            change              => change,
            sufficient_funds    => sufficient_funds,
            payment_error       => payment_error,
            payment_added       => payment_added,
            transaction_success => transaction_success,
            transaction_fail    => transaction_fail
        );


    ------------------------------------------------
    -- TEST SCENARIOS
    ------------------------------------------------

    stimulus: process
    begin

        -- TEST 1: RESET
        report "TEST 1: Reset system" severity note;

        reset <= '1';

        wait until rising_edge(clk);
        wait until rising_edge(clk);

        wait until falling_edge(clk);
        reset <= '0';

        wait for 1 ns;

        assert unsigned(balance) = 0
            report "ERROR: Balance should be zero after reset"
            severity failure;

        assert unsigned(stock_count) = 10
            report "ERROR: Initial stock should be 10"
            severity failure;


        ------------------------------------------------
        -- TEST 2: SELECT PRODUCT
        ------------------------------------------------

        report "TEST 2: Select product ID 2" severity note;

        product_id <= "010";

        wait for 1 ns;

        assert unsigned(product_price) = 6000
            report "ERROR: Product price should be 6000"
            severity failure;

        assert available = '1'
            report "ERROR: Product should be available"
            severity failure;

        assert promo_active = '0'
            report "ERROR: Promo should not be active yet"
            severity failure;


        ------------------------------------------------
        -- TEST 3: INSERT MONEY Rp5,000
        ------------------------------------------------

        report "TEST 3: Insert Rp5,000" severity note;

        wait until falling_edge(clk);

        switches <= "0100";
        payment_confirm <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert unsigned(balance) = 5000
            report "ERROR: Balance should be Rp5,000"
            severity failure;

        payment_confirm <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;


        ------------------------------------------------
        -- TEST 4: INSERT MONEY Rp1,000
        ------------------------------------------------

        report "TEST 4: Insert Rp1,000" severity note;

        wait until falling_edge(clk);

        switches <= "0001";
        payment_confirm <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert unsigned(balance) = 6000
            report "ERROR: Balance should be Rp6,000"
            severity failure;

        payment_confirm <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert sufficient_funds = '1'
            report "ERROR: Sufficient funds should be active"
            severity failure;


        ------------------------------------------------
        -- TEST 5: FIRST SUCCESSFUL TRANSACTION
        ------------------------------------------------

        report "TEST 5: First successful purchase" severity note;

        wait until falling_edge(clk);

        purchase_request <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert transaction_success = '1'
            report "ERROR: First transaction should succeed"
            severity failure;

        assert unsigned(change) = 0
            report "ERROR: Change should be zero"
            severity failure;

        assert unsigned(balance) = 0
            report "ERROR: Balance should reset after purchase"
            severity failure;

        purchase_request <= '0';

        -- Allow Product Manager and Admin Manager
        -- to process the transaction success pulse.
        wait until rising_edge(clk);
        wait for 1 ns;

        assert unsigned(stock_count) = 9
            report "ERROR: Stock should decrease to 9"
            severity failure;

        assert unsigned(tx_counter_out) = 1
            report "ERROR: Transaction counter should be 1"
            severity failure;


        ------------------------------------------------
        -- TEST 6: SECOND SUCCESSFUL TRANSACTION
        ------------------------------------------------

        report "TEST 6: Second successful purchase" severity note;

        assert promo_active = '0'
            report "ERROR: Promo should not be active on transaction 2"
            severity failure;

        -- Insert Rp10,000
        wait until falling_edge(clk);

        switches <= "1000";
        payment_confirm <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert unsigned(balance) = 10000
            report "ERROR: Balance should be Rp10,000"
            severity failure;

        payment_confirm <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        -- Purchase product
        purchase_request <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert transaction_success = '1'
            report "ERROR: Second transaction should succeed"
            severity failure;

        assert unsigned(change) = 4000
            report "ERROR: Change should be Rp4,000"
            severity failure;

        purchase_request <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert unsigned(stock_count) = 8
            report "ERROR: Stock should decrease to 8"
            severity failure;

        assert unsigned(tx_counter_out) = 2
            report "ERROR: Transaction counter should be 2"
            severity failure;


        ------------------------------------------------
        -- TEST 7: THIRD TRANSACTION WITH PROMO
        ------------------------------------------------

        report "TEST 7: Third transaction with promo" severity note;

        assert promo_active = '1'
            report "ERROR: Promo should be active on transaction 3"
            severity failure;

        assert unsigned(final_price) = 5500
            report "ERROR: Promo price should be Rp5,500"
            severity failure;

        -- Insert Rp10,000
        wait until falling_edge(clk);

        switches <= "1000";
        payment_confirm <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert unsigned(balance) = 10000
            report "ERROR: Balance should be Rp10,000"
            severity failure;

        payment_confirm <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        -- Purchase using discounted price
        purchase_request <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert transaction_success = '1'
            report "ERROR: Third transaction should succeed"
            severity failure;

        assert unsigned(change) = 4500
            report "ERROR: Change should be Rp4,500"
            severity failure;

        purchase_request <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert unsigned(stock_count) = 7
            report "ERROR: Stock should decrease to 7"
            severity failure;

        assert unsigned(tx_counter_out) = 0
            report "ERROR: Transaction counter should reset to zero"
            severity failure;


        ------------------------------------------------
        -- TEST 8: ADMIN RESTOCK
        ------------------------------------------------

        report "TEST 8: Admin restock product ID 2" severity note;

        wait until falling_edge(clk);

        admin_mode <= '1';
        admin_confirm <= '1';

        product_id <= "010";
        restock_qty_in <= std_logic_vector(to_unsigned(5, 16));
        use_custom_qty <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert restock_pulse = '1'
            report "ERROR: Restock pulse should be active"
            severity failure;

        assert restock_item = "010"
            report "ERROR: Restock item ID is incorrect"
            severity failure;

        assert unsigned(restock_amount) = 5
            report "ERROR: Restock amount should be 5"
            severity failure;

        admin_confirm <= '0';

        -- Product Manager receives the restock pulse
        wait until rising_edge(clk);
        wait for 1 ns;

        assert restock_pulse = '0'
            report "ERROR: Restock pulse should return to zero"
            severity failure;

        assert unsigned(stock_count) = 12
            report "ERROR: Stock should increase from 7 to 12"
            severity failure;

        admin_mode <= '0';


        ------------------------------------------------
        -- ALL TESTS COMPLETED
        ------------------------------------------------

        report "========================================"
            severity note;

        report "ALL VENDING INTEGRATION TESTS PASSED!"
            severity note;

        report "========================================"
            severity note;

        wait;

    end process;

end architecture sim;
