-- Testbench for payment_manager
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_payment_manager is
end entity tb_payment_manager;

architecture sim of tb_payment_manager is
    signal clk : std_logic := '0';
    signal reset : std_logic := '0';
    signal switches : std_logic_vector(3 downto 0) := "0000";
    signal payment_confirm : std_logic := '0';
    signal product_price : std_logic_vector(15 downto 0) := (others => '0');
    signal product_available : std_logic := '1';
    signal purchase_request : std_logic := '0';
    signal balance : std_logic_vector(15 downto 0);
    signal change : std_logic_vector(15 downto 0);
    signal sufficient_funds : std_logic;
    signal payment_error : std_logic;
    signal payment_added : std_logic;
    signal transaction_success : std_logic;
    signal transaction_fail : std_logic;

    constant CLK_PERIOD : time := 10 ns;
begin
    clk <= not clk after CLK_PERIOD/2;

    uut: entity work.payment_manager
        port map (
            clk => clk,
            reset => reset,
            switches => switches,
            payment_confirm => payment_confirm,
            product_price => product_price,
            product_available => product_available,
            purchase_request => purchase_request,
            balance => balance,
            change => change,
            sufficient_funds => sufficient_funds,
            payment_error => payment_error,
            payment_added => payment_added,
            transaction_success => transaction_success,
            transaction_fail => transaction_fail
        );

    stimulus: process
    begin
        -- Reset and check initial balance.
        reset <= '1';
        wait for CLK_PERIOD;
        reset <= '0';
        wait for CLK_PERIOD;
        assert balance = x"0000" report "Reset: balance should be zero" severity error;

        -- Add Rp5,000 using SW2 (switch pattern 0100).
        switches <= "0100";
        payment_confirm <= '1';
        wait for CLK_PERIOD;
        assert balance = x"1388" report "SW2 should add Rp5,000" severity error;
        assert payment_added = '1' report "payment_added pulse expected" severity error;
        payment_confirm <= '0';
        wait for CLK_PERIOD;

        -- Add Rp10,000 using SW3, total balance Rp15,000.
        switches <= "1000";
        payment_confirm <= '1';
        wait for CLK_PERIOD;
        assert balance = x"3A98" report "Balance should be Rp15,000" severity error;
        payment_confirm <= '0';
        wait for CLK_PERIOD;

        -- Successful purchase: price Rp7,000, change Rp8,000.
        product_price <= x"1B58"; -- 7000 decimal
        product_available <= '1';
        purchase_request <= '1';
        wait for CLK_PERIOD;
        assert transaction_success = '1' report "Purchase should succeed" severity error;
        assert change = x"1F40" report "Change should be Rp8,000" severity error;
        assert balance = x"0000" report "Balance should clear after successful purchase" severity error;
        purchase_request <= '0';
        wait for CLK_PERIOD;

        -- Insufficient funds: add Rp1,000 then try to buy Rp4,000.
        switches <= "0001";
        payment_confirm <= '1';
        wait for CLK_PERIOD;
        assert balance = x"03E8" report "SW0 should add Rp1,000" severity error;
        payment_confirm <= '0';
        wait for CLK_PERIOD;
        product_price <= x"0FA0"; -- 4000 decimal
        purchase_request <= '1';
        wait for CLK_PERIOD;
        assert transaction_fail = '1' report "Insufficient balance should fail" severity error;
        assert balance = x"03E8" report "Balance must be retained after insufficient funds" severity error;
        purchase_request <= '0';
        wait for CLK_PERIOD;

        -- Invalid switch combination must be rejected (no money added).
        switches <= "0011";
        payment_confirm <= '1';
        wait for CLK_PERIOD;
        assert payment_error = '1' report "Multiple active switches should be rejected" severity error;
        assert balance = x"03E8" report "Invalid switch must not change balance" severity error;
        payment_confirm <= '0';
        wait for CLK_PERIOD;

        -- Out-of-stock purchase should fail even when funds are sufficient.
        product_available <= '0';
        product_price <= x"03E8";
        purchase_request <= '1';
        wait for CLK_PERIOD;
        assert transaction_fail = '1' report "Unavailable product should fail" severity error;
        purchase_request <= '0';
        wait for CLK_PERIOD;

        report "All payment_manager test scenarios completed." severity note;
        wait;
    end process;
end architecture sim;
