
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity admin_promo_manager is
    generic (
        DATA_WIDTH      : integer := 16;
        ITEM_ID_WIDTH   : integer := 3;
        PROMO_EVERY_N   : positive := 3;
        PROMO_DISCOUNT  : integer := 5;
        DEFAULT_RESTOCK : integer := 5
    );
    port (
        clk            : in  std_logic;
        rst            : in  std_logic;
        admin_mode     : in  std_logic;
        admin_confirm  : in  std_logic;
        tx_success     : in  std_logic;

        item_sel       : in  std_logic_vector(ITEM_ID_WIDTH - 1 downto 0);
        base_price     : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
        restock_qty_in : in  std_logic_vector(DATA_WIDTH - 1 downto 0);
        use_custom_qty : in  std_logic;

        final_price    : out std_logic_vector(DATA_WIDTH - 1 downto 0);
        promo_active   : out std_logic;
        tx_counter_out : out std_logic_vector(DATA_WIDTH - 1 downto 0);

        restock_pulse  : out std_logic;
        restock_item   : out std_logic_vector(ITEM_ID_WIDTH - 1 downto 0);
        restock_amount : out std_logic_vector(DATA_WIDTH - 1 downto 0)
    );
end entity admin_promo_manager;


architecture rtl of admin_promo_manager is

    -- Counter hanya menyimpan nilai 0 sampai PROMO_EVERY_N-1.
    -- Untuk PROMO_EVERY_N = 3, nilainya hanya 0, 1, dan 2.
    signal tx_count_reg : natural range 0 to PROMO_EVERY_N - 1 := 0;

    signal promo_en_comb : std_logic;

    signal base_price_u  : unsigned(DATA_WIDTH - 1 downto 0);
    signal discount_u    : unsigned(DATA_WIDTH - 1 downto 0);
    signal final_price_u : unsigned(DATA_WIDTH - 1 downto 0);

    signal restock_pulse_reg : std_logic := '0';

    signal restock_item_reg :
        std_logic_vector(ITEM_ID_WIDTH - 1 downto 0) := (others => '0');

    signal restock_amt_reg :
        unsigned(DATA_WIDTH - 1 downto 0) := (others => '0');

begin

    ----------------------------------------------------------------
    -- INPUT CONVERSION
    ----------------------------------------------------------------

    base_price_u <= unsigned(base_price);

    discount_u <= to_unsigned(PROMO_DISCOUNT, DATA_WIDTH);


    ----------------------------------------------------------------
    -- PROMO DETECTION
    ----------------------------------------------------------------
    -- Promo aktif pada transaksi sukses ke-N.
    -- Contoh PROMO_EVERY_N = 3:
    -- Counter 0 -> transaksi pertama, tanpa promo
    -- Counter 1 -> transaksi kedua, tanpa promo
    -- Counter 2 -> transaksi ketiga, dengan promo
    --
    -- Tidak menggunakan operasi modulo.
    ----------------------------------------------------------------

    process(admin_mode, tx_count_reg)
    begin

        if (admin_mode = '0') and
           (tx_count_reg = PROMO_EVERY_N - 1) then

            promo_en_comb <= '1';

        else

            promo_en_comb <= '0';

        end if;

    end process;


    ----------------------------------------------------------------
    -- FINAL PRICE CALCULATION
    ----------------------------------------------------------------
    -- Harga akhir tidak boleh negatif.
    ----------------------------------------------------------------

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


    ----------------------------------------------------------------
    -- MAIN SEQUENTIAL PROCESS
    ----------------------------------------------------------------

    process(clk)

        variable amt_var : unsigned(DATA_WIDTH - 1 downto 0);

    begin

        if rising_edge(clk) then

            if rst = '1' then

                tx_count_reg      <= 0;
                restock_pulse_reg <= '0';
                restock_item_reg  <= (others => '0');
                restock_amt_reg   <= (others => '0');

            else

                -- Default pulse restock = 0
                restock_pulse_reg <= '0';


                ----------------------------------------------------
                -- ADMIN MODE
                ----------------------------------------------------

                if admin_mode = '1' then

                    if admin_confirm = '1' then

                        if use_custom_qty = '1' then

                            amt_var := unsigned(restock_qty_in);

                        else

                            amt_var := to_unsigned(
                                DEFAULT_RESTOCK,
                                DATA_WIDTH
                            );

                        end if;

                        restock_pulse_reg <= '1';
                        restock_item_reg  <= item_sel;
                        restock_amt_reg   <= amt_var;

                    end if;


                ----------------------------------------------------
                -- NORMAL OPERATING MODE
                ----------------------------------------------------

                else

                    if tx_success = '1' then

                        -- Promo counter mencapai transaksi ke-N
                        if tx_count_reg = PROMO_EVERY_N - 1 then

                            tx_count_reg <= 0;

                        else

                            tx_count_reg <= tx_count_reg + 1;

                        end if;

                    end if;

                end if;

            end if;

        end if;

    end process;


    ----------------------------------------------------------------
    -- OUTPUT ASSIGNMENTS
    ----------------------------------------------------------------

    final_price <= std_logic_vector(final_price_u);

    promo_active <= promo_en_comb;

    tx_counter_out <= std_logic_vector(
        to_unsigned(tx_count_reg, DATA_WIDTH)
    );

    restock_pulse <= restock_pulse_reg;

    restock_item <= restock_item_reg;

    restock_amount <= std_logic_vector(restock_amt_reg);


end architecture rtl;
