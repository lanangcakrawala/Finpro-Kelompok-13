library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity admin_promo_manager is
    generic (
        DATA_WIDTH     : integer := 8;
        ITEM_ID_WIDTH  : integer := 2;
        PROMO_EVERY_N  : integer := 3; -- Diskon aktif setiap transaksi sukses ke-N
        PROMO_DISCOUNT : integer := 5; -- Nominal potongan harga
        DEFAULT_RESTOCK: integer := 5  -- Jumlah tambahan stok saat restock
    );
    port (
        clk            : in  std_logic;
        rst            : in  std_logic; -- Synchronous active-high reset
        admin_mode     : in  std_logic; -- '1' = mode admin/restock aktif
        admin_confirm  : in  std_logic; -- Pulse/strobe konfirmasi restock (1 clk)
        tx_success     : in  std_logic; -- Pulse 1 clk saat transaksi berhasil
        item_sel       : in  std_logic_vector(ITEM_ID_WIDTH - 1 downto 0);
        base_price     : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
        restock_qty_in : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
        use_custom_qty : in  std_logic; -- '1' pakai restock_qty_in, '0' pakai DEFAULT_RESTOCK

        final_price    : out std_logic_vector(DATA_WIDTH - 1 downto 0);
        promo_active   : out std_logic; -- '1' jika transaksi saat ini mendapat promo
        tx_counter_out : out std_logic_vector(DATA_WIDTH - 1 downto 0);
        restock_pulse  : out std_logic; -- Pulse 1 clk ke product_manager
        restock_item   : out std_logic_vector(ITEM_ID_WIDTH - 1 downto 0);
        restock_amount : out std_logic_vector(DATA_WIDTH - 1 downto 0)
    );
end entity admin_promo_manager;

architecture rtl of admin_promo_manager is
    signal tx_count_reg      : unsigned(DATA_WIDTH - 1 downto 0) := (others => '0');
    signal promo_en_comb     : std_logic;
    signal base_price_u      : unsigned(DATA_WIDTH - 1 downto 0);
    signal discount_u        : unsigned(DATA_WIDTH - 1 downto 0);
    signal final_price_u     : unsigned(DATA_WIDTH - 1 downto 0);
    signal restock_pulse_reg : std_logic := '0';
    signal restock_item_reg  : std_logic_vector(ITEM_ID_WIDTH - 1 downto 0) := (others => '0');
    signal restock_amt_reg   : unsigned(DATA_WIDTH - 1 downto 0) := (others => '0');
begin

    base_price_u <= unsigned(base_price);
    discount_u   <= to_unsigned(PROMO_DISCOUNT, DATA_WIDTH);

    -- Promo aktif jika transaksi berikutnya adalah kelipatan ke-PROMO_EVERY_N
    -- dan bukan di tengah admin_mode
    process(admin_mode, tx_count_reg)
    begin
        if (admin_mode = '0') and (PROMO_EVERY_N > 0) and
           (((to_integer(tx_count_reg) + 1) mod PROMO_EVERY_N) = 0) then
            promo_en_comb <= '1';
        else
            promo_en_comb <= '0';
        end if;
    end process;

    -- Hitung harga akhir dengan proteksi underflow (minimal 0)
    process(promo_en_comb, base_price_u, discount_u)
    begin
        if promo_en_comb = '1' then
            if base_price_u > discount_u then
                final_price_u <= base_price_u - discount_u;
            else
                final_price_u <= (others => '0');
            end if;
        else
            final_price_u <= base_price_u;
        end if;
    end process;

    -- Register utama untuk counter transaksi promo & pulsa restock admin
    process(clk)
        variable amt_var : unsigned(DATA_WIDTH - 1 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                tx_count_reg      <= (others => '0');
                restock_pulse_reg <= '0';
                restock_item_reg  <= (others => '0');
                restock_amt_reg   <= (others => '0');
            else
                -- Default pulsa restock kembali '0' tiap siklus
                restock_pulse_reg <= '0';

                if admin_mode = '1' then
                    if admin_confirm = '1' then
                        if use_custom_qty = '1' then
                            amt_var := unsigned(restock_qty_in);
                        else
                            amt_var := to_unsigned(DEFAULT_RESTOCK, DATA_WIDTH);
                        end if;
                        restock_pulse_reg <= '1';
                        restock_item_reg  <= item_sel;
                        restock_amt_reg   <= amt_var;
                    end if;
                else
                    -- Mode operasi normal: hitung transaksi sukses untuk promo
                    if tx_success = '1' then
                        if PROMO_EVERY_N > 0 and ((to_integer(tx_count_reg) + 1) >= PROMO_EVERY_N) then
                            tx_count_reg <= (others => '0');
                        else
                            tx_count_reg <= tx_count_reg + 1;
                        end if;
                    end if;
                end if;
            end if;
        end if;
    end process;

    final_price    <= std_logic_vector(final_price_u);
    promo_active   <= promo_en_comb;
    tx_counter_out <= std_logic_vector(tx_count_reg);
    restock_pulse  <= restock_pulse_reg;
    restock_item   <= restock_item_reg;
    restock_amount <= std_logic_vector(restock_amt_reg);

end architecture rtl;