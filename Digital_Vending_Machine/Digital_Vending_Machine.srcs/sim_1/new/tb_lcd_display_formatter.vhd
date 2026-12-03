library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_lcd_display_formatter is
end entity;

architecture Simulation of tb_lcd_display_formatter is

    signal state_code    : STD_LOGIC_VECTOR(2 downto 0) := "000";
    signal product_id    : STD_LOGIC_VECTOR(2 downto 0) := "010";
    signal balance       : STD_LOGIC_VECTOR(15 downto 0) := (others => '0');
    signal change        : STD_LOGIC_VECTOR(15 downto 0) := (others => '0');
    signal product_price : STD_LOGIC_VECTOR(15 downto 0) := (others => '0');
    signal stock_count   : STD_LOGIC_VECTOR(3 downto 0) := "1010";
    signal promo_active  : STD_LOGIC := '0';

    signal line1_out : STD_LOGIC_VECTOR(127 downto 0);
    signal line2_out : STD_LOGIC_VECTOR(127 downto 0);

    -- Mengubah output 128-bit menjadi string 16 karakter.
    function decode_line(
        data : STD_LOGIC_VECTOR(127 downto 0)
    ) return STRING is

        variable result : STRING(1 to 16);

    begin
        for i in 1 to 16 loop
            result(i) := CHARACTER'VAL(
                TO_INTEGER(
                    UNSIGNED(
                        data(127 - ((i - 1) * 8) downto
                             120 - ((i - 1) * 8))
                    )
                )
            );
        end loop;

        return result;
    end function;

begin

    DUT : entity work.lcd_display_formatter
        port map (
            state_code    => state_code,
            product_id    => product_id,
            balance       => balance,
            change        => change,
            product_price => product_price,
            stock_count   => stock_count,
            promo_active  => promo_active,
            line1_out     => line1_out,
            line2_out     => line2_out
        );

    stimulus : process

        variable actual_line1 : STRING(1 to 16);
        variable actual_line2 : STRING(1 to 16);

    begin

        -- Data awal pengujian.
        product_id    <= "010"; -- KOPI
        product_price <= STD_LOGIC_VECTOR(TO_UNSIGNED(6000, 16));
        balance       <= STD_LOGIC_VECTOR(TO_UNSIGNED(5000, 16));
        change        <= STD_LOGIC_VECTOR(TO_UNSIGNED(1000, 16));
        stock_count   <= "1010"; -- 10
        promo_active  <= '0';

        wait for 10 ns;

        -- TEST 1: IDLE tanpa promo.
        state_code <= "000";
        wait for 10 ns;

        actual_line1 := decode_line(line1_out);
        actual_line2 := decode_line(line2_out);

        assert actual_line1 = "KOPI            "
            report "FAIL: IDLE line 1" severity error;

        assert actual_line2 = "HARGA: Rp06000  "
            report "FAIL: IDLE line 2" severity error;

        report "TEST 1 IDLE: PASS" severity note;


        -- TEST 2: IDLE dengan promo.
        promo_active  <= '1';
        product_price <= STD_LOGIC_VECTOR(TO_UNSIGNED(3000, 16));
        wait for 10 ns;

        actual_line1 := decode_line(line1_out);
        actual_line2 := decode_line(line2_out);

        assert actual_line1 = "PROMO AKTIF!    "
            report "FAIL: PROMO line 1" severity error;

        assert actual_line2 = "HARGA: Rp03000  "
            report "FAIL: PROMO price" severity error;

        report "TEST 2 PROMO: PASS" severity note;


        -- TEST 3: PAYMENT.
        promo_active <= '0';
        state_code   <= "001";
        wait for 10 ns;

        actual_line1 := decode_line(line1_out);
        actual_line2 := decode_line(line2_out);

        assert actual_line1 = "KOPI            "
            report "FAIL: PAYMENT line 1" severity error;

        assert actual_line2 = "SALDO: Rp05000  "
            report "FAIL: PAYMENT line 2" severity error;

        report "TEST 3 PAYMENT: PASS" severity note;


        -- TEST 4: PROCESS.
        state_code <= "010";
        wait for 10 ns;

        actual_line1 := decode_line(line1_out);
        actual_line2 := decode_line(line2_out);

        assert actual_line1 = "MEMPROSES...    "
            report "FAIL: PROCESS line 1" severity error;

        assert actual_line2 = "MOHON TUNGGU    "
            report "FAIL: PROCESS line 2" severity error;

        report "TEST 4 PROCESS: PASS" severity note;


        -- TEST 5: SUCCESS.
        state_code <= "011";
        wait for 10 ns;

        actual_line1 := decode_line(line1_out);
        actual_line2 := decode_line(line2_out);

        assert actual_line1 = "TRANSAKSI OK    "
            report "FAIL: SUCCESS line 1" severity error;

        assert actual_line2 = "KEMBALI Rp01000 "
            report "FAIL: SUCCESS line 2" severity error;

        report "TEST 5 SUCCESS: PASS" severity note;


        -- TEST 6: ADMIN.
        state_code <= "100";
        wait for 10 ns;

        actual_line1 := decode_line(line1_out);
        actual_line2 := decode_line(line2_out);

        assert actual_line1 = "KOPI            "
            report "FAIL: ADMIN line 1" severity error;

        assert actual_line2 = "STOK: 10        "
            report "FAIL: ADMIN line 2" severity error;

        report "TEST 6 ADMIN: PASS" severity note;


        -- TEST 7: ERROR.
        state_code <= "101";
        wait for 10 ns;

        actual_line1 := decode_line(line1_out);
        actual_line2 := decode_line(line2_out);

        assert actual_line1 = "TRANSAKSI GAGAL "
            report "FAIL: ERROR line 1" severity error;

        assert actual_line2 = "CEK STOK/SALDO  "
            report "FAIL: ERROR line 2" severity error;

        report "TEST 7 ERROR: PASS" severity note;


        -- TEST 8: INVALID STATE.
        state_code <= "110";
        wait for 10 ns;

        actual_line1 := decode_line(line1_out);
        actual_line2 := decode_line(line2_out);

        assert actual_line1 = "SISTEM SIAP     "
            report "FAIL: DEFAULT line 1" severity error;

        assert actual_line2 = "PILIH PRODUK    "
            report "FAIL: DEFAULT line 2" severity error;

        report "TEST 8 DEFAULT: PASS" severity note;


        report "========================================" severity note;
        report "ALL LCD DISPLAY FORMATTER TESTS PASSED!" severity note;
        report "========================================" severity note;

        wait;

    end process;

end Simulation;