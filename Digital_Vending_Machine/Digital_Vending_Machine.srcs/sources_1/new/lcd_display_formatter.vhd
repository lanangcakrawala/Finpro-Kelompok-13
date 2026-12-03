library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity lcd_display_formatter is
    Port (
        state_code    : in  STD_LOGIC_VECTOR(2 downto 0);
        product_id    : in  STD_LOGIC_VECTOR(2 downto 0);
        balance       : in  STD_LOGIC_VECTOR(15 downto 0);
        change        : in  STD_LOGIC_VECTOR(15 downto 0);
        product_price : in  STD_LOGIC_VECTOR(15 downto 0);
        stock_count   : in  STD_LOGIC_VECTOR(3 downto 0);
        promo_active  : in  STD_LOGIC;

        line1_out     : out STD_LOGIC_VECTOR(127 downto 0);
        line2_out     : out STD_LOGIC_VECTOR(127 downto 0)
    );
end lcd_display_formatter;

architecture Behavioral of lcd_display_formatter is

    subtype lcd_line_t is STRING(1 to 16);

    type product_name_array is array (0 to 7) of STRING(1 to 12);

    constant PRODUCT_NAMES : product_name_array := (
        0 => "AIR MINERAL ",
        1 => "TEH         ",
        2 => "KOPI        ",
        3 => "JUS         ",
        4 => "SUSU        ",
        5 => "SODA        ",
        6 => "ROTI        ",
        7 => "MAKANAN RING"
    );

    -- Mengubah angka 0-15 menjadi dua digit ASCII.
    function dec2(value : UNSIGNED(3 downto 0))
        return STRING is

        variable result : STRING(1 to 2);
        variable n      : NATURAL;

    begin
        n := to_integer(value);

        result(1) :=
            character'val(character'pos('0') + (n / 10));

        result(2) :=
            character'val(character'pos('0') + (n mod 10));

        return result;
    end function;

    -- Mengubah angka 0-65535 menjadi lima digit ASCII
    -- menggunakan metode Double Dabble.
    function dec5(value : UNSIGNED(15 downto 0))
        return STRING is

        variable bcd    : UNSIGNED(19 downto 0) := (others => '0');
        variable result : STRING(1 to 5);

    begin
        for i in 15 downto 0 loop

            -- Koreksi setiap digit BCD sebelum shifting.
            for digit in 0 to 4 loop
                if bcd((digit * 4) + 3 downto digit * 4) > 4 then
                    bcd((digit * 4) + 3 downto digit * 4) :=
                        bcd((digit * 4) + 3 downto digit * 4) + 3;
                end if;
            end loop;

            -- Geser BCD dan masukkan bit biner berikutnya.
            bcd := bcd(18 downto 0) & value(i);

        end loop;

        result(1) := character'val(
            character'pos('0') + to_integer(bcd(19 downto 16))
        );

        result(2) := character'val(
            character'pos('0') + to_integer(bcd(15 downto 12))
        );

        result(3) := character'val(
            character'pos('0') + to_integer(bcd(11 downto 8))
        );

        result(4) := character'val(
            character'pos('0') + to_integer(bcd(7 downto 4))
        );

        result(5) := character'val(
            character'pos('0') + to_integer(bcd(3 downto 0))
        );

        return result;
    end function;

    -- Mengemas 16 karakter menjadi 128-bit ASCII.
    -- Karakter pertama berada pada bit 127 downto 120.
    function to_ascii_vector(s : lcd_line_t)
        return STD_LOGIC_VECTOR is

        variable result : STD_LOGIC_VECTOR(127 downto 0);

    begin
        for i in 1 to 16 loop
            result(127 - ((i - 1) * 8) downto
                   120 - ((i - 1) * 8)) :=
                STD_LOGIC_VECTOR(
                    to_unsigned(character'pos(s(i)), 8)
                );
        end loop;

        return result;
    end function;

begin

    process(
        state_code,
        product_id,
        balance,
        change,
        product_price,
        stock_count,
        promo_active
    )

        variable line1 : lcd_line_t;
        variable line2 : lcd_line_t;

        variable selected_product : STRING(1 to 12);
        variable price_text       : STRING(1 to 5);
        variable balance_text     : STRING(1 to 5);
        variable change_text      : STRING(1 to 5);
        variable stock_text       : STRING(1 to 2);

        variable product_index : NATURAL range 0 to 7;

    begin

        -- Tampilan awal: semua karakter berupa spasi.
        line1 := (others => ' ');
        line2 := (others => ' ');

        -- Ambil nama produk berdasarkan product_id.
        product_index := to_integer(unsigned(product_id));
        selected_product := PRODUCT_NAMES(product_index);

        -- Konversi seluruh data numerik menjadi teks.
        price_text   := dec5(unsigned(product_price));
        balance_text := dec5(unsigned(balance));
        change_text  := dec5(unsigned(change));
        stock_text   := dec2(unsigned(stock_count));

        case state_code is

            -- IDLE: menampilkan produk dan harga.
            when "000" =>

                if promo_active = '1' then
                    line1(1 to 12) := "PROMO AKTIF!";
                else
                    line1(1 to 12) := selected_product;
                end if;

                line2(1 to 9) := "HARGA: Rp";
                line2(10 to 14) := price_text;

            -- PAYMENT: menampilkan produk dan saldo.
            when "001" =>

                line1(1 to 12) := selected_product;

                line2(1 to 9) := "SALDO: Rp";
                line2(10 to 14) := balance_text;

            -- PROCESS: transaksi sedang diproses.
            when "010" =>

                line1(1 to 12) := "MEMPROSES...";
                line2(1 to 12) := "MOHON TUNGGU";

            -- SUCCESS: transaksi berhasil dan tampilkan kembalian.
            when "011" =>

                line1(1 to 12) := "TRANSAKSI OK";

                line2(1 to 10) := "KEMBALI Rp";
                line2(11 to 15) := change_text;

            -- ADMIN: tampilkan produk dan stok.
            when "100" =>

                line1(1 to 12) := selected_product;

                line2(1 to 6) := "STOK: ";
                line2(7 to 8) := stock_text;

            -- ERROR: transaksi gagal.
            when "101" =>

                line1(1 to 15) := "TRANSAKSI GAGAL";
                line2(1 to 14) := "CEK STOK/SALDO";

            -- Kondisi state tidak dikenal.
            when others =>

                line1(1 to 11) := "SISTEM SIAP";
                line2(1 to 12) := "PILIH PRODUK";

        end case;

        -- Keluarkan dua baris ASCII ke LCD controller.
        line1_out <= to_ascii_vector(line1);
        line2_out <= to_ascii_vector(line2);

    end process;

end Behavioral;