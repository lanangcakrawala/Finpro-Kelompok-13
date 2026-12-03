
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_admin_promo_manager is
end entity tb_admin_promo_manager;

architecture sim of tb_admin_promo_manager is

    -- Konfigurasi disamakan dengan interface Product Manager
    constant DATA_WIDTH    : integer := 16;
    constant ITEM_ID_WIDTH : integer := 3;
    constant CLK_PERIOD    : time := 10 ns;

    -- Input signals
    signal clk            : std_logic := '0';
    signal rst            : std_logic := '1';
    signal admin_mode     : std_logic := '0';
    signal admin_confirm  : std_logic := '0';
    signal tx_success     : std_logic := '0';

    signal item_sel       : std_logic_vector(ITEM_ID_WIDTH - 1 downto 0) := "000";
    signal base_price     : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => '0');
    signal restock_qty_in : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => '0');
    signal use_custom_qty : std_logic := '0';

    -- Output signals
    signal final_price    : std_logic_vector(DATA_WIDTH - 1 downto 0);
    signal promo_active   : std_logic;
    signal tx_counter_out : std_logic_vector(DATA_WIDTH - 1 downto 0);

    signal restock_pulse  : std_logic;
    signal restock_item   : std_logic_vector(ITEM_ID_WIDTH - 1 downto 0);
    signal restock_amount : std_logic_vector(DATA_WIDTH - 1 downto 0);

begin

    -- Clock generator dengan periode 10 ns
    clk <= not clk after CLK_PERIOD / 2;

    -- Device Under Test (DUT)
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

    -- Proses stimulus dan pengujian
    stim_proc: process
    begin

        --------------------------------------------------
        -- TEST 1: RESET
        --------------------------------------------------

        rst <= '1';
        base_price <= std_logic_vector(to_unsigned(12, DATA_WIDTH));

        wait until rising_edge(clk);
        wait until rising_edge(clk);
        wait for 1 ns;

        rst <= '0';

        wait until falling_edge(clk);
        wait for 1 ns;

        assert unsigned(tx_counter_out) = 0
            report "TEST 1 FAILED: Transaction counter tidak reset"
            severity failure;


        --------------------------------------------------
        -- TEST 2: TRANSAKSI PERTAMA TANPA PROMO
        -- Harga normal = 12
        --------------------------------------------------

        assert promo_active = '0'
            report "TEST 2 FAILED: Promo seharusnya tidak aktif"
            severity failure;

        assert unsigned(final_price) = 12
            report "TEST 2 FAILED: Harga seharusnya 12"
            severity failure;

        wait until falling_edge(clk);
        tx_success <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        tx_success <= '0';

        assert unsigned(tx_counter_out) = 1
            report "TEST 2 FAILED: Counter seharusnya 1"
            severity failure;


        --------------------------------------------------
        -- TEST 3: TRANSAKSI KEDUA TANPA PROMO
        --------------------------------------------------

        wait until falling_edge(clk);

        assert promo_active = '0'
            report "TEST 3 FAILED: Promo seharusnya tidak aktif"
            severity failure;

        assert unsigned(final_price) = 12
            report "TEST 3 FAILED: Harga seharusnya 12"
            severity failure;

        tx_success <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        tx_success <= '0';

        assert unsigned(tx_counter_out) = 2
            report "TEST 3 FAILED: Counter seharusnya 2"
            severity failure;


        --------------------------------------------------
        -- TEST 4: TRANSAKSI KETIGA DENGAN PROMO
        -- Harga 12 - diskon 5 = 7
        --------------------------------------------------

        wait until falling_edge(clk);

        assert promo_active = '1'
            report "TEST 4 FAILED: Promo seharusnya aktif"
            severity failure;

        assert unsigned(final_price) = 7
            report "TEST 4 FAILED: Harga promo seharusnya 7"
            severity failure;

        tx_success <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        tx_success <= '0';

        assert unsigned(tx_counter_out) = 0
            report "TEST 4 FAILED: Counter seharusnya kembali 0"
            severity failure;


        --------------------------------------------------
        -- TEST 5: PROMO DENGAN PROTEKSI UNDERFLOW
        -- Harga 3 - diskon 5 harus menjadi 0
        --------------------------------------------------

        base_price <= std_logic_vector(to_unsigned(3, DATA_WIDTH));

        -- Transaksi pertama
        wait until falling_edge(clk);
        tx_success <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;
        tx_success <= '0';

        -- Transaksi kedua
        wait until falling_edge(clk);
        tx_success <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;
        tx_success <= '0';

        -- Transaksi ketiga berikutnya mendapat promo
        wait until falling_edge(clk);

        assert promo_active = '1'
            report "TEST 5 FAILED: Promo seharusnya aktif"
            severity failure;

        assert unsigned(final_price) = 0
            report "TEST 5 FAILED: Harga underflow harus menjadi 0"
            severity failure;


        --------------------------------------------------
        -- TEST 6: RESTOCK DEFAULT
        -- Item ID 2 mendapat tambahan stok 5
        --------------------------------------------------

        wait until falling_edge(clk);

        admin_mode <= '1';
        item_sel <= "010";
        use_custom_qty <= '0';

        wait for 1 ns;

        -- Aktifkan konfirmasi restock
        wait until falling_edge(clk);
        admin_confirm <= '1';

        -- Periksa tepat setelah rising edge
        wait until rising_edge(clk);
        wait for 1 ns;

        assert restock_pulse = '1'
            report "TEST 6 FAILED: Restock pulse tidak aktif"
            severity failure;

        assert restock_item = "010"
            report "TEST 6 FAILED: Item ID salah"
            severity failure;

        assert unsigned(restock_amount) = 5
            report "TEST 6 FAILED: Default restock harus 5"
            severity failure;

        -- Lepaskan konfirmasi
        wait until falling_edge(clk);
        admin_confirm <= '0';

        -- Pastikan pulsa kembali LOW pada clock berikutnya
        wait until rising_edge(clk);
        wait for 1 ns;

        assert restock_pulse = '0'
            report "TEST 6 FAILED: Restock pulse tidak kembali LOW"
            severity failure;


        --------------------------------------------------
        -- TEST 7: RESTOCK CUSTOM
        -- Item ID 5 mendapat tambahan stok 7
        --------------------------------------------------

        wait until falling_edge(clk);

        item_sel <= "101";
        restock_qty_in <= std_logic_vector(to_unsigned(7, DATA_WIDTH));
        use_custom_qty <= '1';

        wait until falling_edge(clk);
        admin_confirm <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert restock_pulse = '1'
            report "TEST 7 FAILED: Custom restock pulse tidak aktif"
            severity failure;

        assert restock_item = "101"
            report "TEST 7 FAILED: Custom restock item salah"
            severity failure;

        assert unsigned(restock_amount) = 7
            report "TEST 7 FAILED: Custom restock harus 7"
            severity failure;

        -- Lepaskan konfirmasi
        wait until falling_edge(clk);
        admin_confirm <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert restock_pulse = '0'
            report "TEST 7 FAILED: Custom restock pulse tidak kembali LOW"
            severity failure;


        --------------------------------------------------
        -- TEST 8: SELESAI
        --------------------------------------------------

        admin_mode <= '0';

        wait for 1 ns;

        report "ALL ADMIN PROMO MANAGER TESTS PASSED!"
            severity note;

        wait;

    end process;

end architecture sim;
