library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity product_manager is
    Port (
        clk              : in  STD_LOGIC;
        reset            : in  STD_LOGIC;
        product_id       : in  STD_LOGIC_VECTOR(2 downto 0);
        purchase_success : in  STD_LOGIC;
        
        restock_pulse  : in STD_LOGIC;
        restock_item   : in STD_LOGIC_VECTOR(2 downto 0);
        restock_amount : in STD_LOGIC_VECTOR(15 downto 0);

        product_price    : out STD_LOGIC_VECTOR(15 downto 0);
        stock_count      : out STD_LOGIC_VECTOR(3 downto 0);
        available        : out STD_LOGIC
    );
end product_manager;

architecture Behavioral of product_manager is

    -- Array untuk menyimpan harga 8 produk
    type price_array_t is array (0 to 7) of
        unsigned(15 downto 0);

    constant PRICE_TABLE : price_array_t := (
        0 => to_unsigned(4000, 16),
        1 => to_unsigned(5000, 16),
        2 => to_unsigned(6000, 16),
        3 => to_unsigned(7000, 16),
        4 => to_unsigned(8000, 16),
        5 => to_unsigned(5000, 16),
        6 => to_unsigned(7000, 16),
        7 => to_unsigned(3000, 16)
    );

    -- Array untuk menyimpan stok setiap produk
    type stock_array_t is array (0 to 7) of
        unsigned(3 downto 0);

    signal stock_table : stock_array_t :=
        (others => to_unsigned(10, 4));

    -- Menyimpan kondisi purchase_success sebelumnya
    signal purchase_success_d : STD_LOGIC := '0';

begin

    -- Mengambil harga produk berdasarkan ID
    product_price <= std_logic_vector(
        PRICE_TABLE(to_integer(unsigned(product_id)))
    );

    -- Mengambil jumlah stok berdasarkan ID
    stock_count <= std_logic_vector(
        stock_table(to_integer(unsigned(product_id)))
    );

    -- Memeriksa ketersediaan produk
    available <= '1' when
        stock_table(to_integer(unsigned(product_id))) /= 0
        else '0';

    
-- Proses pengelolaan stok
process(clk)
    variable selected_index : integer range 0 to 7;
    variable restock_index  : integer range 0 to 7;
    variable restock_sum    : unsigned(16 downto 0);
begin
    if rising_edge(clk) then

        if reset = '1' then
            stock_table <= (others => to_unsigned(10, 4));
            purchase_success_d <= '0';

        else
            selected_index :=
                to_integer(unsigned(product_id));

            -- Restock produk oleh admin
            if restock_pulse = '1' then

                restock_index :=
                    to_integer(unsigned(restock_item));

                restock_sum :=
                    resize(stock_table(restock_index), 17) +
                    resize(unsigned(restock_amount), 17);

                -- Maksimum stok adalah 15
                if restock_sum > to_unsigned(15, 17) then
                    stock_table(restock_index) <= to_unsigned(15, 4);
                else
                    stock_table(restock_index) <=
                        resize(restock_sum, 4);
                end if;

            -- Mengurangi stok saat transaksi berhasil
            elsif purchase_success = '1' and
                  purchase_success_d = '0' then

                if stock_table(selected_index) > 0 then
                    stock_table(selected_index) <=
                        stock_table(selected_index) - 1;
                end if;

            end if;

            purchase_success_d <= purchase_success;

        end if;
    end if;
end process;

end Behavioral;
