library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_product_manager is
end tb_product_manager;

architecture Behavioral of tb_product_manager is

    -- Input signals
    signal clk              : STD_LOGIC := '0';
    signal reset            : STD_LOGIC := '0';
    signal product_id       : STD_LOGIC_VECTOR(2 downto 0) := "000";
    signal purchase_success : STD_LOGIC := '0';

    -- Output signals
    signal product_price : STD_LOGIC_VECTOR(15 downto 0);
    signal stock_count   : STD_LOGIC_VECTOR(3 downto 0);
    signal available     : STD_LOGIC;

begin

    -- Instansiasi modul Product Manager
    DUT: entity work.product_manager
        port map (
            clk              => clk,
            reset            => reset,
            product_id       => product_id,
            purchase_success => purchase_success,
            product_price    => product_price,
            stock_count      => stock_count,
            available        => available
        );

    -- Clock generator: periode 10 ns
    clk <= not clk after 5 ns;

    -- Proses pengujian
    stimulus: process
    begin

        -- TEST 1: Reset
        reset <= '1';
        wait for 20 ns;
        reset <= '0';
        wait for 1 ns;

        -- TEST 2: Memilih produk ID 0
        product_id <= "000";
        wait for 1 ns;

        assert unsigned(product_price) = 4000
            report "ERROR: Harga produk ID 0 salah"
            severity failure;

        assert unsigned(stock_count) = 10
            report "ERROR: Stok awal produk ID 0 salah"
            severity failure;

        -- TEST 3: Memilih produk ID 2
        product_id <= "010";
        wait for 1 ns;

        assert unsigned(product_price) = 6000
            report "ERROR: Harga produk ID 2 salah"
            severity failure;

        -- TEST 4: Melakukan pembelian produk ID 2
        wait until falling_edge(clk);
        purchase_success <= '1';

        wait until rising_edge(clk);
        wait for 1 ns;

        assert unsigned(stock_count) = 9
            report "ERROR: Stok tidak berkurang setelah pembelian"
            severity failure;

        -- Menonaktifkan sinyal pembelian
        purchase_success <= '0';

        wait until rising_edge(clk);
        wait for 1 ns;

        -- TEST 5: Memastikan stok produk ID 0 tidak berubah
        product_id <= "000";
        wait for 1 ns;

        assert unsigned(stock_count) = 10
            report "ERROR: Stok produk lain ikut berkurang"
            severity failure;

        -- Semua pengujian berhasil
        report "ALL PRODUCT MANAGER TESTS PASSED!"
            severity note;

        wait;
    end process;

end Behavioral;
