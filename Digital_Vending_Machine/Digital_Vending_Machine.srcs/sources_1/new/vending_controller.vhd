
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity vending_controller is
    generic (
        CLK_FREQ_HZ          : positive := 125_000_000;
        SUCCESS_DURATION_SEC : positive := 2;
        ERROR_DURATION_SEC   : positive := 2
    );
    port (
        -- Clock and reset
        clk   : in std_logic;
        reset : in std_logic;

        -- Button pulses
        btn_next_pulse    : in std_logic;
        btn_prev_pulse    : in std_logic;
        btn_confirm_pulse : in std_logic;
        btn_action_pulse  : in std_logic;

        -- Inputs from other modules
        product_available  : in std_logic;
        sufficient_funds   : in std_logic;
        transaction_success : in std_logic;
        transaction_fail    : in std_logic;

        -- Control outputs
        product_id       : out std_logic_vector(2 downto 0);
        payment_confirm  : out std_logic;
        purchase_request : out std_logic;
        admin_mode       : out std_logic;
        admin_confirm    : out std_logic;

        -- State output for LCD/debugging
        state_code : out std_logic_vector(2 downto 0)
    );
end entity vending_controller;


architecture Behavioral of vending_controller is

    -- FSM states
    type state_type is (
        IDLE,
        PAYMENT,
        PROCESSING,
        SUCCESS,
        ADMIN,
        ERROR
    );

    signal current_state : state_type := IDLE;

    -- Selected product register
    signal product_id_reg : unsigned(2 downto 0) := (others => '0');

    -- Timer constants
    constant SUCCESS_CYCLES : positive :=
        CLK_FREQ_HZ * SUCCESS_DURATION_SEC;

    constant ERROR_CYCLES : positive :=
        CLK_FREQ_HZ * ERROR_DURATION_SEC;

    -- Timer counter
    signal timer_count : natural := 0;

begin

    --------------------------------------------------
    -- Output assignments
    --------------------------------------------------

    product_id <= std_logic_vector(product_id_reg);

    -- Admin mode is active only in ADMIN state
    admin_mode <= '1' when current_state = ADMIN else '0';

    -- State encoding
    with current_state select
        state_code <=
            "000" when IDLE,
            "001" when PAYMENT,
            "010" when PROCESSING,
            "011" when SUCCESS,
            "100" when ADMIN,
            "101" when ERROR;

    --------------------------------------------------
    -- Main FSM process
    --------------------------------------------------

    process(clk)
    begin
        if rising_edge(clk) then

            if reset = '1' then

                current_state  <= IDLE;
                product_id_reg <= (others => '0');
                timer_count    <= 0;

                payment_confirm  <= '0';
                purchase_request <= '0';
                admin_confirm    <= '0';

            else

                -- Default output pulses
                -- All pulses return to LOW every clock cycle
                payment_confirm  <= '0';
                purchase_request <= '0';
                admin_confirm    <= '0';

                case current_state is

                    ----------------------------------
                    -- IDLE STATE
                    ----------------------------------
                    when IDLE =>

                        timer_count <= 0;

                        -- Enter ADMIN mode
                        if btn_action_pulse = '1' then
                            current_state <= ADMIN;

                        -- Select next product
                        elsif btn_next_pulse = '1' then

                            if product_id_reg = 7 then
                                product_id_reg <= (others => '0');
                            else
                                product_id_reg <= product_id_reg
                                    + to_unsigned(1, 3);
                            end if;

                        -- Select previous product
                        elsif btn_prev_pulse = '1' then

                            if product_id_reg = 0 then
                                product_id_reg <= to_unsigned(7, 3);
                            else
                                product_id_reg <= product_id_reg
                                    - to_unsigned(1, 3);
                            end if;

                        -- Confirm selected product
                        elsif btn_confirm_pulse = '1' then

                            if product_available = '1' then
                                current_state <= PAYMENT;
                            else
                                current_state <= ERROR;
                                timer_count <= 0;
                            end if;

                        end if;


                    ----------------------------------
                    -- PAYMENT STATE
                    ----------------------------------
                    when PAYMENT =>

                        -- Add selected denomination
                        if btn_confirm_pulse = '1' then
                            payment_confirm <= '1';
                        end if;

                        -- Checkout
                        if btn_action_pulse = '1' then
                            purchase_request <= '1';
                            current_state <= PROCESSING;
                        end if;


                    ----------------------------------
                    -- PROCESSING STATE
                    ----------------------------------
                    when PROCESSING =>

                        -- Purchase successful
                        if transaction_success = '1' then

                            current_state <= SUCCESS;
                            timer_count <= 0;

                        -- Transaction failed
                        elsif transaction_fail = '1' then

                            -- Insufficient balance:
                            -- Return to PAYMENT state
                            if sufficient_funds = '0'
                                and product_available = '1' then

                                current_state <= PAYMENT;

                            -- Product unavailable or other failure
                            else

                                current_state <= ERROR;
                                timer_count <= 0;

                            end if;

                        end if;


                    ----------------------------------
                    -- SUCCESS STATE
                    ----------------------------------
                    when SUCCESS =>

                        -- Wait before returning to IDLE
                        if timer_count >= SUCCESS_CYCLES - 1 then

                            timer_count <= 0;
                            current_state <= IDLE;

                        else

                            timer_count <= timer_count + 1;

                        end if;


                    ----------------------------------
                    -- ADMIN STATE
                    ----------------------------------
                    when ADMIN =>

                        -- Select next product
                        if btn_next_pulse = '1' then

                            if product_id_reg = 7 then
                                product_id_reg <= (others => '0');
                            else
                                product_id_reg <= product_id_reg
                                    + to_unsigned(1, 3);
                            end if;

                        -- Select previous product
                        elsif btn_prev_pulse = '1' then

                            if product_id_reg = 0 then
                                product_id_reg <= to_unsigned(7, 3);
                            else
                                product_id_reg <= product_id_reg
                                    - to_unsigned(1, 3);
                            end if;

                        -- Confirm restocking
                        elsif btn_confirm_pulse = '1' then

                            admin_confirm <= '1';

                        -- Exit ADMIN mode
                        elsif btn_action_pulse = '1' then

                            current_state <= IDLE;

                        end if;


                    ----------------------------------
                    -- ERROR STATE
                    ----------------------------------
                    when ERROR =>

                        -- Wait before returning to IDLE
                        if timer_count >= ERROR_CYCLES - 1 then

                            timer_count <= 0;
                            current_state <= IDLE;

                        else

                            timer_count <= timer_count + 1;

                        end if;


                    ----------------------------------
                    -- DEFAULT
                    ----------------------------------
                    when others =>

                        current_state <= IDLE;
                        timer_count <= 0;

                end case;

            end if;
        end if;
    end process;

end architecture Behavioral;
