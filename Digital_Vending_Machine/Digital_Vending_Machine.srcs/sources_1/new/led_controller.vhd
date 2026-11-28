
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity led_controller is
    generic (
        CLK_FREQ_HZ        : positive := 125_000_000;
        EVENT_DURATION_SEC : positive := 2
    );

    Port (
        clk                 : in  STD_LOGIC;
        reset               : in  STD_LOGIC;

        transaction_success : in  STD_LOGIC;
        transaction_failed  : in  STD_LOGIC;

        led                 : out STD_LOGIC_VECTOR(3 downto 0)
    );
end led_controller;

architecture Behavioral of led_controller is

    type led_state_type is (
        IDLE,
        SUCCESS,
        FAILURE
    );

    signal led_state : led_state_type := IDLE;

    -- Counter durasi status transaksi
    constant EVENT_TICKS :
        positive := CLK_FREQ_HZ * EVENT_DURATION_SEC;

    signal event_counter :
        integer range 0 to EVENT_TICKS - 1 := 0;

    -- Counter kecepatan kedipan
    constant FAST_TOGGLE_TICKS :
        positive := CLK_FREQ_HZ / 4;

    constant SLOW_TOGGLE_TICKS :
        positive := CLK_FREQ_HZ / 2;

    signal blink_counter :
        integer range 0 to SLOW_TOGGLE_TICKS - 1 := 0;

    signal blink_phase : STD_LOGIC := '0';

begin

    -- FSM dan counter
    process(clk)
    begin
        if rising_edge(clk) then

            if reset = '1' then

                led_state <= IDLE;

                event_counter <= 0;
                blink_counter <= 0;
                blink_phase <= '0';

            else

                -- Prioritas transaksi gagal
                if transaction_failed = '1' then

                    led_state <= FAILURE;

                    event_counter <= 0;
                    blink_counter <= 0;
                    blink_phase <= '0';

                elsif transaction_success = '1' then

                    led_state <= SUCCESS;

                    event_counter <= 0;
                    blink_counter <= 0;
                    blink_phase <= '0';

                else

                    -- Durasi status transaksi
                    if led_state /= IDLE then

                        if event_counter = EVENT_TICKS - 1 then

                            led_state <= IDLE;

                            event_counter <= 0;
                            blink_counter <= 0;
                            blink_phase <= '0';

                        else

                            event_counter <= event_counter + 1;

                        end if;

                    end if;

                    -- Kedipan transaksi berhasil
                    if led_state = SUCCESS then

                        if blink_counter = FAST_TOGGLE_TICKS - 1 then

                            blink_counter <= 0;
                            blink_phase <= not blink_phase;

                        else

                            blink_counter <= blink_counter + 1;

                        end if;

                    -- Kedipan transaksi gagal
                    elsif led_state = FAILURE then

                        if blink_counter = SLOW_TOGGLE_TICKS - 1 then

                            blink_counter <= 0;
                            blink_phase <= not blink_phase;

                        else

                            blink_counter <= blink_counter + 1;

                        end if;

                    else

                        blink_counter <= 0;
                        blink_phase <= '0';

                    end if;

                end if;

            end if;
        end if;
    end process;

    -- Output LED
    process(led_state, blink_phase, reset)
    begin

        if reset = '1' then

            led <= "0000";

        else

            case led_state is

                when IDLE =>
                    led <= "0001";

                when SUCCESS =>
                    if blink_phase = '0' then
                        led <= "0011";
                    else
                        led <= "0000";
                    end if;

                when FAILURE =>
                    if blink_phase = '0' then
                        led <= "1100";
                    else
                        led <= "0000";
                    end if;

            end case;

        end if;

    end process;

end Behavioral;
