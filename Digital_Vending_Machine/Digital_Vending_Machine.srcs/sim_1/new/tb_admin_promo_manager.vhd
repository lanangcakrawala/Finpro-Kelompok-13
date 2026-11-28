library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_admin_promo_manager is
end entity tb_admin_promo_manager;

architecture sim of tb_admin_promo_manager is
    constant DATA_WIDTH    : integer := 8;
    constant ITEM_ID_WIDTH : integer := 2;
    constant CLK_PERIOD    : time    := 10 ns;

    signal clk            : std_logic := '0';
    signal rst            : std_logic := '1';
    signal admin_mode     : std_logic := '0';
    signal admin_confirm  : std_logic := '0';
    signal tx_success     : std_logic := '0';
    signal item_sel       : std_logic_vector(ITEM_ID_WIDTH - 1 downto 0) := (others => '0');
    signal base_price     : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => '0');
    signal restock_qty_in : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => '0');
    signal use_custom_qty : std_logic := '0';

    signal final_price    : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal promo_active   : std_logic;
    signal tx_counter_out : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal restock_pulse  : std_logic;
    signal restock_item   : std_logic_vector(ITEM_ID_WIDTH - 1 downto 0);
    signal restock_amount : std_logic_vector(DATA_WIDTH - 1 downto 0);
begin

    clk <= not clk after CLK_PERIOD / 2;

    uut: entity work.admin_promo_manager
        generic map (
            DATA_WIDTH      => DATA_WIDTH,
            ITEM_ID_WIDTH   => ITEM_ID_WIDTH,
            PROMO_EVERY_N   => 3,
            PROMO_DISCOUNT  => 5,
            DEFAULT_RESTOCK => 5
        )
        port map (
            clk            => clk,
            rst            => rst,
            admin_mode     => admin_mode,
            admin_confirm  => admin_confirm,
            tx_success     => tx_success,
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

    stim_proc: process
    begin
        -- 1. Reset
        rst <= '1';
        base_price <= std_logic_vector(to_unsigned(12, DATA_WIDTH));
        wait for 2 * CLK_PERIOD;
        rst <= '0';
        wait for CLK_PERIOD;

        -- 2. Transaksi ke-1 (bukan promo: 12 -> 12)
        assert promo_active = '0' and unsigned(final_price) = 12
            report "Gagal pada transaksi 1 (seharusnya tanpa promo)" severity error;
        tx_success <= '1';
        wait for CLK_PERIOD;
        tx_success <= '0';
        wait for CLK_PERIOD;

        -- 3. Transaksi ke-2 (bukan promo: 12 -> 12)
        assert promo_active = '0' and unsigned(final_price) = 12
            report "Gagal pada transaksi 2 (seharusnya tanpa promo)" severity error;
        tx_success <= '1';
        wait for CLK_PERIOD;
        tx_success <= '0';
        wait for CLK_PERIOD;

        -- 4. Transaksi ke-3 (promo aktif: diskon 5 -> 12 - 5 = 7)
        assert promo_active = '1' and unsigned(final_price) = 7
            report "Gagal pada transaksi 3 (seharusnya promo aktif, harga 7)" severity error;
        tx_success <= '1';
        wait for CLK_PERIOD;
        tx_success <= '0';
        wait for CLK_PERIOD;

        -- 5. Uji underflow clamp: transaksi ke-3 dengan harga 3 (diskon 5 -> clamp ke 0)
        base_price <= std_logic_vector(to_unsigned(3, DATA_WIDTH));
        -- tx_count_reg sudah reset ke 0 setelah tx ke-3, jadi majukan 2 tx lagi
        tx_success <= '1'; wait for CLK_PERIOD; tx_success <= '0'; wait for CLK_PERIOD;
        tx_success <= '1'; wait for CLK_PERIOD; tx_success <= '0'; wait for CLK_PERIOD;
        assert promo_active = '1' and unsigned(final_price) = 0
            report "Gagal clamp underflow harga promo" severity error;

        -- 6. Admin mode & restock default (+5 ke item "10")
        admin_mode <= '1';
        item_sel <= "10";
        use_custom_qty <= '0';
        wait for CLK_PERIOD;
        admin_confirm <= '1';
        wait for CLK_PERIOD;
        admin_confirm <= '0';
        wait for CLK_PERIOD;
        assert restock_pulse = '1' and restock_item = "10" and unsigned(restock_amount) = 5
            report "Gagal pulsa restock default" severity error;

        -- Pastikan restock_pulse turun kembali setelah 1 clock
        wait for CLK_PERIOD;
        assert restock_pulse = '0'
            report "restock_pulse tidak kembali ke 0" severity error;

        admin_mode <= '0';
        wait for 2 * CLK_PERIOD;

        report "Semua skenario tb_admin_promo_manager selesai!" severity note;
        wait;
    end process;

end architecture sim;