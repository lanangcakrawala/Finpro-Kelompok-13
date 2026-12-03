
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity vending_machine_top is
    generic (
        CLK_FREQ_HZ          : positive := 125_000_000;
        SUCCESS_DURATION_SEC : positive := 2;
        ERROR_DURATION_SEC   : positive := 2
    );
    port (
        -- Clock and reset
        clk   : in std_logic;
        reset : in std_logic;

        -- Button pulses from FSM interface
        btn_next_pulse    : in std_logic;
        btn_prev_pulse    : in std_logic;
        btn_confirm_pulse : in std_logic;
        btn_action_pulse  : in std_logic;

        -- Payment switches
        switches : in std_logic_vector(3 downto 0);

        -- LED output
        led : out std_logic_vector(3 downto 0);

        -- Debug/display outputs
        product_id_debug   : out std_logic_vector(2 downto 0);
        state_code_debug   : out std_logic_vector(2 downto 0);
        balance_debug      : out std_logic_vector(15 downto 0);
        change_debug       : out std_logic_vector(15 downto 0);
        stock_count_debug  : out std_logic_vector(3 downto 0);
        product_price_debug: out std_logic_vector(15 downto 0);
        promo_active_debug : out std_logic;
        admin_mode_debug   : out std_logic
    );
end entity vending_machine_top;


architecture Structural of vending_machine_top is

    --------------------------------------------------
    -- Internal signals
    --------------------------------------------------

    -- FSM signals
    signal product_id_sig       : std_logic_vector(2 downto 0);
    signal payment_confirm_sig  : std_logic;
    signal purchase_request_sig : std_logic;
    signal admin_mode_sig       : std_logic;
    signal admin_confirm_sig    : std_logic;
    signal state_code_sig       : std_logic_vector(2 downto 0);

    -- Product Manager signals
    signal base_price_sig      : std_logic_vector(15 downto 0);
    signal stock_count_sig     : std_logic_vector(3 downto 0);
    signal product_available_sig : std_logic;

    -- Payment Manager signals
    signal balance_sig           : std_logic_vector(15 downto 0);
    signal change_sig            : std_logic_vector(15 downto 0);
    signal sufficient_funds_sig  : std_logic;
    signal payment_error_sig     : std_logic;
    signal payment_added_sig     : std_logic;
    signal transaction_success_sig : std_logic;
    signal transaction_fail_sig    : std_logic;

    -- Admin Promo Manager signals
    signal final_price_sig       : std_logic_vector(15 downto 0);
    signal promo_active_sig      : std_logic;
    signal tx_counter_sig        : std_logic_vector(15 downto 0);

    signal restock_pulse_sig     : std_logic;
    signal restock_item_sig      : std_logic_vector(2 downto 0);
    signal restock_amount_sig    : std_logic_vector(15 downto 0);

begin

    --------------------------------------------------
    -- 1. VENDING CONTROLLER (FSM)
    --------------------------------------------------

    FSM_INST : entity work.vending_controller
        generic map (
            CLK_FREQ_HZ          => CLK_FREQ_HZ,
            SUCCESS_DURATION_SEC => SUCCESS_DURATION_SEC,
            ERROR_DURATION_SEC   => ERROR_DURATION_SEC
        )
        port map (
            clk => clk,
            reset => reset,

            btn_next_pulse    => btn_next_pulse,
            btn_prev_pulse    => btn_prev_pulse,
            btn_confirm_pulse => btn_confirm_pulse,
            btn_action_pulse  => btn_action_pulse,

            product_available  => product_available_sig,
            sufficient_funds   => sufficient_funds_sig,
            transaction_success => transaction_success_sig,
            transaction_fail    => transaction_fail_sig,

            product_id       => product_id_sig,
            payment_confirm  => payment_confirm_sig,
            purchase_request => purchase_request_sig,
            admin_mode       => admin_mode_sig,
            admin_confirm    => admin_confirm_sig,

            state_code => state_code_sig
        );


    --------------------------------------------------
    -- 2. PRODUCT MANAGER
    --------------------------------------------------

    PRODUCT_INST : entity work.product_manager
        port map (
            clk => clk,
            reset => reset,

            product_id => product_id_sig,
            purchase_success => transaction_success_sig,

            restock_pulse  => restock_pulse_sig,
            restock_item   => restock_item_sig,
            restock_amount => restock_amount_sig,

            product_price => base_price_sig,
            stock_count   => stock_count_sig,
            available     => product_available_sig
        );


    --------------------------------------------------
    -- 3. ADMIN PROMO MANAGER
    --------------------------------------------------

    ADMIN_PROMO_INST : entity work.admin_promo_manager
    generic map (
        DATA_WIDTH       => 16,
        ITEM_ID_WIDTH    => 3,
        PROMO_DISCOUNT   => 500
    )
        port map (
            clk => clk,
            rst => reset,

            admin_mode    => admin_mode_sig,
            admin_confirm => admin_confirm_sig,

            tx_success => transaction_success_sig,

            item_sel   => product_id_sig,
            base_price => base_price_sig,

            -- Default restock quantity is used.
            restock_qty_in => (others => '0'),
            use_custom_qty => '0',

            final_price    => final_price_sig,
            promo_active   => promo_active_sig,
            tx_counter_out => tx_counter_sig,

            restock_pulse  => restock_pulse_sig,
            restock_item   => restock_item_sig,
            restock_amount => restock_amount_sig
        );


    --------------------------------------------------
    -- 4. PAYMENT MANAGER
    --------------------------------------------------

    PAYMENT_INST : entity work.payment_manager
        port map (
            clk => clk,
            reset => reset,

            switches => switches,

            payment_confirm => payment_confirm_sig,

            product_price     => final_price_sig,
            product_available => product_available_sig,

            purchase_request => purchase_request_sig,

            balance => balance_sig,
            change  => change_sig,

            sufficient_funds => sufficient_funds_sig,
            payment_error    => payment_error_sig,
            payment_added    => payment_added_sig,

            transaction_success => transaction_success_sig,
            transaction_fail    => transaction_fail_sig
        );


    --------------------------------------------------
    -- 5. LED CONTROLLER
    --------------------------------------------------

    LED_INST : entity work.led_controller
        generic map (
            CLK_FREQ_HZ       => CLK_FREQ_HZ,
            EVENT_DURATION_SEC => 2
        )
        port map (
            clk => clk,
            reset => reset,

            transaction_success => transaction_success_sig,
            transaction_failed  => transaction_fail_sig,

            led => led
        );


    --------------------------------------------------
    -- DEBUG / DISPLAY OUTPUTS
    --------------------------------------------------

    product_id_debug    <= product_id_sig;
    state_code_debug    <= state_code_sig;
    balance_debug       <= balance_sig;
    change_debug        <= change_sig;
    stock_count_debug   <= stock_count_sig;
    product_price_debug <= final_price_sig;
    promo_active_debug  <= promo_active_sig;
    admin_mode_debug    <= admin_mode_sig;

end architecture Structural;
