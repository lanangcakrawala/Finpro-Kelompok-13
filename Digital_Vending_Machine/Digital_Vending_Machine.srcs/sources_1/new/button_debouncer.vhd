
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity button_debouncer is
    generic (
        CLK_FREQ_HZ : positive := 125_000_000;
        DEBOUNCE_MS : positive := 10
    );
    port (
        clk : in std_logic;
        reset : in std_logic;

        buttons_in : in std_logic_vector(3 downto 0);

        button_pulse_out : out std_logic_vector(3 downto 0)
    );
end entity button_debouncer;


architecture Behavioral of button_debouncer is

    -- Number of clock cycles required for a stable button input
    constant DEBOUNCE_CYCLES : positive :=
        (CLK_FREQ_HZ / 1000) * DEBOUNCE_MS;

    -- Counter array for four buttons
    type counter_array_type is array (0 to 3) of
        natural range 0 to DEBOUNCE_CYCLES;

    signal debounce_count : counter_array_type := (others => 0);

    -- Two-stage synchronizer
    signal sync_ff1 : std_logic_vector(3 downto 0) := (others => '0');
    signal sync_ff2 : std_logic_vector(3 downto 0) := (others => '0');

    -- Debounced button state
    signal stable_state : std_logic_vector(3 downto 0) := (others => '0');

    -- One-clock pulse output
    signal pulse_reg : std_logic_vector(3 downto 0) := (others => '0');

begin

    button_pulse_out <= pulse_reg;

    process(clk)
    begin
        if rising_edge(clk) then

            if reset = '1' then

                sync_ff1 <= (others => '0');
                sync_ff2 <= (others => '0');

                stable_state <= (others => '0');
                pulse_reg <= (others => '0');

                debounce_count <= (others => 0);

            else

                -- Synchronize asynchronous button inputs
                sync_ff1 <= buttons_in;
                sync_ff2 <= sync_ff1;

                -- Default pulse output
                pulse_reg <= (others => '0');

                -- Process each button independently
                for i in 0 to 3 loop

                    -- Input matches current stable state
                    if sync_ff2(i) = stable_state(i) then

                        debounce_count(i) <= 0;

                    else

                        -- Input has remained different long enough
                        if debounce_count(i) >= DEBOUNCE_CYCLES - 1 then

                            stable_state(i) <= sync_ff2(i);
                            debounce_count(i) <= 0;

                            -- Generate pulse only when pressed
                            if sync_ff2(i) = '1' then
                                pulse_reg(i) <= '1';
                            end if;

                        else

                            debounce_count(i) <=
                                debounce_count(i) + 1;

                        end if;

                    end if;

                end loop;

            end if;
        end if;
    end process;

end architecture Behavioral;
