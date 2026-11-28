-- Digital Vending Machine - Payment Manager
-- Zybo Z7-10 / Vivado compatible VHDL
-- Reset: synchronous, active HIGH

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity payment_manager is
    port (
        clk                 : in  std_logic;
        reset               : in  std_logic;

        switches            : in  std_logic_vector(3 downto 0);
        payment_confirm     : in  std_logic;

        product_price      : in  std_logic_vector(15 downto 0);
        product_available  : in  std_logic;
        purchase_request   : in  std_logic;

        balance             : out std_logic_vector(15 downto 0);
        change              : out std_logic_vector(15 downto 0);
        sufficient_funds     : out std_logic;
        payment_error       : out std_logic;
        payment_added       : out std_logic;
        transaction_success : out std_logic;
        transaction_fail    : out std_logic
    );
end entity payment_manager;


architecture Behavioral of payment_manager is
    constant MAX_BALANCE : integer := 65535;

    signal balance_reg : unsigned(15 downto 0) := (others => '0');
    signal change_reg  : unsigned(15 downto 0) := (others => '0');

    signal payment_confirm_prev : std_logic := '0';
    signal purchase_request_prev : std_logic := '0';

    signal payment_error_reg       : std_logic := '0';
    signal payment_added_reg        : std_logic := '0';
    signal transaction_success_reg  : std_logic := '0';
    signal transaction_fail_reg     : std_logic := '0';

    signal switch_amount : unsigned(15 downto 0) := (others => '0');
    signal switch_valid  : std_logic := '0';
begin
    -- Decode only the four valid one-hot switch combinations.
    process(switches)
    begin
        switch_amount <= (others => '0');
        switch_valid <= '0';

        case switches is
            when "0001" =>
                switch_amount <= to_unsigned(1000, 16);
                switch_valid <= '1';
            when "0010" =>
                switch_amount <= to_unsigned(2000, 16);
                switch_valid <= '1';
            when "0100" =>
                switch_amount <= to_unsigned(5000, 16);
                switch_valid <= '1';
            when "1000" =>
                switch_amount <= to_unsigned(10000, 16);
                switch_valid <= '1';
            when others =>
                switch_amount <= (others => '0');
                switch_valid <= '0';
        end case;
    end process;


    -- Synchronous control: add money and process purchase requests on rising edges
    -- of the corresponding control signals.
    process(clk)
        variable new_balance : unsigned(16 downto 0);
        variable price_value : unsigned(15 downto 0);
    begin
        if rising_edge(clk) then
            if reset = '1' then
                balance_reg <= (others => '0');
                change_reg <= (others => '0');
                payment_confirm_prev <= '0';
                purchase_request_prev <= '0';
                payment_error_reg <= '0';
                payment_added_reg <= '0';
                transaction_success_reg <= '0';
                transaction_fail_reg <= '0';
            else
                -- Outputs that represent events are pulses, one clock long.
                payment_error_reg <= '0';
                payment_added_reg <= '0';
                transaction_success_reg <= '0';
                transaction_fail_reg <= '0';

                -- Add money on a rising edge of payment_confirm.
                if (payment_confirm = '1' and payment_confirm_prev = '0') then
                    if switch_valid = '1' then
                        new_balance := ('0' & balance_reg) + ('0' & switch_amount);
                        if new_balance > to_unsigned(MAX_BALANCE, 17) then
                            balance_reg <= to_unsigned(MAX_BALANCE, 16);
                        else
                            balance_reg <= new_balance(15 downto 0);
                        end if;
                        payment_added_reg <= '1';
                    else
                        -- Zero switches or more than one switch: reject payment.
                        payment_error_reg <= '1';
                    end if;
                end if;

                -- Process purchase on a rising edge of purchase_request.
                if (purchase_request = '1' and purchase_request_prev = '0') then
                    price_value := unsigned(product_price);
                    if product_available = '0' then
                        transaction_fail_reg <= '1';
                        payment_error_reg <= '1';
                    elsif balance_reg >= price_value then
                        change_reg <= balance_reg - price_value;
                        balance_reg <= (others => '0');
                        transaction_success_reg <= '1';
                    else
                        -- Insufficient funds: keep the balance so the user can add money.
                        transaction_fail_reg <= '1';
                    end if;
                end if;

                payment_confirm_prev <= payment_confirm;
                purchase_request_prev <= purchase_request;
            end if;
        end if;
    end process;


    balance <= std_logic_vector(balance_reg);
    change <= std_logic_vector(change_reg);

    sufficient_funds <= '1' when balance_reg >= unsigned(product_price) else '0';

    payment_error <= payment_error_reg;
    payment_added <= payment_added_reg;
    transaction_success <= transaction_success_reg;
    transaction_fail <= transaction_fail_reg;
end architecture Behavioral;
