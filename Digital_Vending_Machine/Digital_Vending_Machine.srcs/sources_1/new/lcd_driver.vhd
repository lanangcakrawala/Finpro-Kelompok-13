library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity lcd_driver is
    generic (
        clk_freq : positive := 125_000_000;
        baud_rate : positive := 9600;
        init_cycles : positive := 12_500_000;
        gap_cycles : positive := 125_000
    );
    port (
        clk : in std_logic;
        reset : in std_logic;

        lcd_line1 : in std_logic_vector(127 downto 0);
        lcd_line2 : in std_logic_vector(127 downto 0);

        lcd_tx : out std_logic;
        lcd_busy : out std_logic
    );
end lcd_driver;

architecture Behavioral of lcd_driver is
    type state_type is (
        init_wait,
        check_frame,
        load_byte,
        start_byte,
        wait_done,
        byte_gap
    );

    signal state : state_type := init_wait;

    -- Snapshot of the display data
    signal line1_reg : std_logic_vector(127 downto 0) := (others => '0');

    signal line2_reg : std_logic_vector(127 downto 0) := (others => '0');

    signal first_frame : std_logic := '1';

    -- 6 command bytes + 16 characters
    -- repeated for both display lines
    signal byte_index : integer range 0 to 43 := 0;

    signal init_counter : integer
        range 0 to init_cycles - 1 := 0;

    signal gap_counter : integer
        range 0 to gap_cycles - 1 := 0;

    -- UART interface
    signal tx_start_s : std_logic := '0';

    signal tx_data_s : std_logic_vector(7 downto 0) := (others => '0');

    signal tx_busy_s : std_logic;
    signal tx_done_s : std_logic;

    subtype byte_type is std_logic_vector(7 downto 0);

    type command_array is array (0 to 5) of byte_type;

    -- ESC[0;0H
    constant cmd_row0 : command_array := (
        x"1B", x"5B", x"30",
        x"3B", x"30", x"48"
    );

    -- ESC[1;0H
    constant cmd_row1 : command_array := (
        x"1B", x"5B", x"31",
        x"3B", x"30", x"48"
    );

    function get_char(
        line_data : std_logic_vector(127 downto 0);
        position  : integer
    ) return byte_type is
    begin
        return line_data(
            127 - position * 8 downto
            120 - position * 8
        );
    end function;

begin
    UART_INST : entity work.uart_tx
        generic map (
            clk_freq  => clk_freq,
            baud_rate => baud_rate
        )
        port map (
            clk => clk,
            reset => reset,
            tx_start => tx_start_s,
            tx_data => tx_data_s,
            tx_serial => lcd_tx,
            tx_busy => tx_busy_s,
            tx_done => tx_done_s
        );

    lcd_busy <= '0' when state = check_frame
                else '1';

    process(clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                state <= init_wait;
                init_counter <= 0;
                gap_counter <= 0;
                byte_index <= 0;

                line1_reg <= (others => '0');
                line2_reg <= (others => '0');

                first_frame <= '1';

                tx_start_s <= '0';
                tx_data_s <= (others => '0');
            else
                -- Default: one-clock start pulse
                tx_start_s <= '0';

                case state is
                    when init_wait =>
                        if init_counter = init_cycles - 1 then
                            init_counter <= 0;
                            state <= check_frame;
                        else
                            init_counter <= init_counter + 1;
                        end if;
                    when check_frame =>
                        if first_frame = '1' or
                           lcd_line1 /= line1_reg or
                           lcd_line2 /= line2_reg then

                            -- Capture a complete frame
                            line1_reg <= lcd_line1;
                            line2_reg <= lcd_line2;

                            first_frame <= '0';
                            byte_index <= 0;

                            state <= load_byte;
                        end if;
                    when load_byte =>
                        if byte_index < 6 then

                            tx_data_s <= cmd_row0(byte_index);
                        elsif byte_index < 22 then

                            tx_data_s <= get_char(
                                line1_reg,
                                byte_index - 6
                            );
                        elsif byte_index < 28 then

                            tx_data_s <= cmd_row1(
                                byte_index - 22
                            );
                        else
                            tx_data_s <= get_char(
                                line2_reg,
                                byte_index - 28
                            );
                        end if;

                        state <= start_byte;

                    when start_byte =>
                        if tx_busy_s = '0' then
                            tx_start_s <= '1';
                            state <= wait_done;
                        end if;

                    when wait_done =>
                        if tx_done_s = '1' then
                            gap_counter <= 0;
                            state <= byte_gap;
                        end if;

                    when byte_gap =>
                        if gap_counter = gap_cycles - 1 then
                            gap_counter <= 0;

                            if byte_index = 43 then
                                byte_index <= 0;
                                state <= check_frame;
                            else
                                byte_index <= byte_index + 1;
                                state <= load_byte;
                            end if;
                        else
                            gap_counter <= gap_counter + 1;
                        end if;
                end case;
            end if;
        end if;
    end process;
end Behavioral;