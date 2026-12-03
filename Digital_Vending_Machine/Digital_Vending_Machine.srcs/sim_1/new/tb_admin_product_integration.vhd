
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_admin_product_integration is
end tb_admin_product_integration;

architecture Simulation of tb_admin_product_integration is

    -- Clock configuration
    constant CLK_PERIOD : time := 10 ns;

    -- General signals
    signal clk : STD_LOGIC := '0';
    signal reset : STD_LOGIC := '1';

    -- Product Manager signals
    signal product_id       : STD_LOGIC_VECTOR(2 downto 0) := "010";
    signal purchase_success : STD_LOGIC := '0';

    signal product_price : STD_LOGIC_VECTOR(15 downto 0);
    signal stock_count   : STD_LOGIC_VECTOR(3 downto 0);
    signal available     : STD_LOGIC;

    -- Admin Promo Manager signals
    signal admin_mode     : STD_LOGIC := '0';
    signal admin_confirm  : STD_LOGIC := '0';
    signal use_custom_qty : STD_LOGIC := '0';

    signal item_sel       : STD_LOGIC_VECTOR(2 downto 0) := "010";
    signal base_price     : STD_LOGIC_VECTOR(15 downto 0);
    signal restock_qty_in : STD_LOGIC_VECTOR(15 downto 0)
                           := (others => '0');

    signal final_price    : STD_LOGIC_VECTOR(15 downto 0);
    signal promo_active   : STD_LOGIC;
    signal tx_counter_out : STD_LOGIC_VECTOR(15 downto 0);

    -- Connection between Admin and Product Manager
    signal restock_pulse  : STD_LOGIC;
    signal restock_item   : STD_LOGIC_VECTOR(2 downto 0);
    signal restock_amount : STD_LOGIC_VECTOR(15 downto 0);

begin

    -- Clock generator
    clk <= not clk after CLK_PERIOD / 2;

    -- Admin Promo Manager
    ADMIN_UNIT: entity work.admin_promo_manager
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
            tx_success     => purchase_success,
            item_sel       => item_sel,
            base_price     => base_price,
            restock_qty_in => restock_qty_in,
            use_custom_qty => use_custom_qty,

            final_price    => final_price,
            promo_active   => promo_active,
            tx_counter_out => tx_counter_out,

            restock_pulse  => restock_pulse,
            restock_item   => restock_item,
            restock_amount => restock_amount
        );

    -- Product Manager
    PRODUCT_UNIT: entity work.product_manager
        port map (
            clk              => clk,
            reset            => reset,
            product_id       => product_id,
            purchase_success => purchase_success,

            restock_pulse    => restock_pulse,
            restock_item     => restock_item,
            restock_amount   => restock_amount,

            product_price    => product_price,
            stock_count      => stock_count,
            available        => available
        );

    -- Connect product price to Admin Promo Manager
    base_price <= product_price;

    -- Main test process
    stimulus: process
    begin

        ------------------------------------------------
        -- TEST 1: RESET
        ------------------------------------------------

        reset <= '1';

        wait for 2 * CLK_PERIOD;

        reset <= '0';

        wait for CLK_PERIOD;

        assert unsigned(stock_count) = 10
            report "TEST 1 FAILED: Initial stock should be 10"
            severity failure;


        ------------------------------------------------
        -- TEST 2: DEFAULT RESTOCK (+5)
        ------------------------------------------------

        -- Activate admin mode
        admin_mode <= '1';

        -- Select product ID 2
        item_sel <= "010";

        -- Use default restock quantity
        use_custom_qty <= '0';

        -- Confirm restock
        wait until falling_edge(clk);
        admin_confirm <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert restock_pulse = '1'
            report "TEST 2 FAILED: Restock pulse not generated"
            severity failure;

        assert unsigned(restock_amount) = 5
            report "TEST 2 FAILED: Default restock amount should be 5"
            severity failure;

        -- Release confirmation
        wait until falling_edge(clk);
        admin_confirm <= '0';

        -- Product Manager receives the registered pulse
        wait until rising_edge(clk);
        wait for 1 ns;

        assert unsigned(stock_count) = 15
            report "TEST 2 FAILED: Stock should increase to 15"
            severity failure;

        assert restock_pulse = '0'
            report "TEST 2 FAILED: Restock pulse should return LOW"
            severity failure;


        ------------------------------------------------
        -- TEST 3: SUCCESSFUL PURCHASE (-1)
        ------------------------------------------------

        -- Leave admin mode
        admin_mode <= '0';

        -- Simulate successful purchase
        wait until falling_edge(clk);
        purchase_success <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert unsigned(stock_count) = 14
            report "TEST 3 FAILED: Stock should decrease to 14"
            severity failure;

        -- Release purchase signal
        wait until falling_edge(clk);
        purchase_success <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;


        ------------------------------------------------
        -- TEST 4: CUSTOM RESTOCK (+3)
        ------------------------------------------------

        -- Activate admin mode again
        admin_mode <= '1';

        item_sel <= "010";

        -- Select custom restock quantity
        use_custom_qty <= '1';

        restock_qty_in <= std_logic_vector(
            to_unsigned(3, 16)
        );

        -- Confirm restock
        wait until falling_edge(clk);
        admin_confirm <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert restock_pulse = '1'
            report "TEST 4 FAILED: Custom restock pulse not generated"
            severity failure;

        assert unsigned(restock_amount) = 3
            report "TEST 4 FAILED: Custom restock amount should be 3"
            severity failure;

        -- Release confirmation
        wait until falling_edge(clk);
        admin_confirm <= '0';

        -- Wait for Product Manager to process restock
        wait until rising_edge(clk);
        wait for 1 ns;

        assert unsigned(stock_count) = 15
            report "TEST 4 FAILED: Stock should return to 15"
            severity failure;


        ------------------------------------------------
        -- ALL TESTS COMPLETED
        ------------------------------------------------

        report "ALL ADMIN-PRODUCT INTEGRATION TESTS PASSED!"
            severity note;

        wait;

    end process;

end Simulation;
