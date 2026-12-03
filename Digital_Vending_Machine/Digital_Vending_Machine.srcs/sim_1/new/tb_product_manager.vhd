
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_product_manager is
end tb_product_manager;

architecture Behavioral of tb_product_manager is

    -- ==========================================
    -- INPUT SIGNALS
    -- ==========================================

    signal clk              : STD_LOGIC := '0';
    signal reset            : STD_LOGIC := '0';
    signal product_id       : STD_LOGIC_VECTOR(2 downto 0) := "000";
    signal purchase_success : STD_LOGIC := '0';

    -- Sinyal untuk fitur restock oleh admin
    signal restock_pulse  : STD_LOGIC := '0';
    signal restock_item   : STD_LOGIC_VECTOR(2 downto 0) := "000";
    signal restock_amount : STD_LOGIC_VECTOR(15 downto 0) := (others => '0');

    -- ==========================================
    -- OUTPUT SIGNALS
    -- ==========================================

    signal product_price : STD_LOGIC_VECTOR(15 downto 0);
    signal stock_count   : STD_LOGIC_VECTOR(3 downto 0);
    signal available     : STD_LOGIC;

    -- Periode clock sebesar 10 ns
    constant CLK_PERIOD : time := 10 ns;

begin

    -- ==========================================
    -- CLOCK GENERATOR
    -- ==========================================

    clk <= not clk after CLK_PERIOD / 2;

    -- ==========================================
    -- DEVICE UNDER TEST (DUT)
    -- ==========================================

    DUT: entity work.product_manager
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

    -- ==========================================
    -- TESTING PROCESS
    -- ==========================================

    stimulus: process
    begin

        -- ======================================
        -- TEST 1: RESET
        -- ======================================

        -- Mengaktifkan reset untuk mengembalikan stok
        -- seluruh produk ke nilai awal, yaitu 10.
        reset <= '1';

        wait for 2 * CLK_PERIOD;

        reset <= '0';

        wait for 1 ns;

        -- Memastikan stok produk ID 0 kembali menjadi 10.
        product_id <= "000";

        wait for 1 ns;

        assert unsigned(stock_count) = 10
            report "TEST 1 FAILED: Reset stok produk"
            severity failure;


        -- ======================================
        -- TEST 2: MEMILIH PRODUK ID 0
        -- ======================================

        -- Produk ID 0 memiliki harga Rp4.000
        -- dan stok awal sebanyak 10.
        product_id <= "000";

        wait for 1 ns;

        assert unsigned(product_price) = 4000
            report "TEST 2 FAILED: Harga produk ID 0 salah"
            severity failure;

        assert unsigned(stock_count) = 10
            report "TEST 2 FAILED: Stok produk ID 0 salah"
            severity failure;

        assert available = '1'
            report "TEST 2 FAILED: Produk ID 0 seharusnya tersedia"
            severity failure;


        -- ======================================
        -- TEST 3: MEMILIH PRODUK ID 2
        -- ======================================

        -- Produk ID 2 memiliki harga Rp6.000.
        product_id <= "010";

        wait for 1 ns;

        assert unsigned(product_price) = 6000
            report "TEST 3 FAILED: Harga produk ID 2 salah"
            severity failure;

        assert unsigned(stock_count) = 10
            report "TEST 3 FAILED: Stok awal produk ID 2 salah"
            severity failure;


        -- ======================================
        -- TEST 4: PEMBELIAN PRODUK ID 2
        -- ======================================

        -- Memberikan pulsa purchase_success.
        -- Stok produk ID 2 seharusnya berkurang satu.
        wait until falling_edge(clk);

        purchase_success <= '1';

        wait until rising_edge(clk);

        wait for 1 ns;

        assert unsigned(stock_count) = 9
            report "TEST 4 FAILED: Stok tidak berkurang setelah pembelian"
            severity failure;

        -- Menonaktifkan sinyal pembelian.
        purchase_success <= '0';

        wait until rising_edge(clk);

        wait for 1 ns;


        -- ======================================
        -- TEST 5: MEMERIKSA STOK PRODUK LAIN
        -- ======================================

        -- Memastikan pembelian produk ID 2
        -- tidak memengaruhi stok produk ID 0.
        product_id <= "000";

        wait for 1 ns;

        assert unsigned(stock_count) = 10
            report "TEST 5 FAILED: Stok produk lain ikut berkurang"
            severity failure;


        -- ======================================
        -- TEST 6: RESTOCK PRODUK ID 2
        -- ======================================

        -- Stok produk ID 2 saat ini adalah 9.
        -- Admin menambahkan 10 stok.
        -- Total seharusnya 19, tetapi maksimum stok adalah 15.

        restock_item   <= "010";
        restock_amount <= std_logic_vector(to_unsigned(10, 16));
        restock_pulse  <= '1';

        -- Menunggu rising edge agar modul menerima perintah restock.
        wait until rising_edge(clk);

        wait for 1 ns;

        -- Menonaktifkan pulsa restock.
        restock_pulse <= '0';

        -- Memilih kembali produk ID 2.
        product_id <= "010";

        wait for 1 ns;

        -- Memastikan stok dibatasi maksimal 15.
        assert unsigned(stock_count) = 15
            report "TEST 6 FAILED: Stok tidak dibatasi maksimal 15"
            severity failure;

        assert available = '1'
            report "TEST 6 FAILED: Produk seharusnya tersedia setelah restock"
            severity failure;


        -- ======================================
        -- TEST 7: MEMERIKSA STOK PRODUK LAIN
        -- ======================================

        -- Memastikan restock produk ID 2
        -- tidak mengubah stok produk ID 0.
        product_id <= "000";

        wait for 1 ns;

        assert unsigned(stock_count) = 10
            report "TEST 7 FAILED: Restock memengaruhi produk lain"
            severity failure;


        -- ======================================
        -- HASIL AKHIR PENGUJIAN
        -- ======================================

        report "ALL PRODUCT MANAGER TESTS PASSED!"
            severity note;

        wait;

    end process;

end Behavioral;
