
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_lcd_i2c_master is
end tb_lcd_i2c_master;

architecture Behavioral of tb_lcd_i2c_master is

    --------------------------------------------------
    -- CLOCK CONFIGURATION
    --------------------------------------------------

    constant CLK_PERIOD : time := 8 ns;


    --------------------------------------------------
    -- MASTER SIGNALS
    --------------------------------------------------

    signal clk        : std_logic := '0';
    signal reset      : std_logic := '1';
    signal start      : std_logic := '0';

    signal slave_addr : std_logic_vector(6 downto 0)
                        := "0100111";

    signal data_in    : std_logic_vector(7 downto 0)
                        := x"48";

    signal busy       : std_logic;
    signal done       : std_logic;
    signal ack_error  : std_logic;


    --------------------------------------------------
    -- I2C BUS
    --------------------------------------------------

    signal scl : std_logic := 'H';
    signal sda : std_logic := 'H';


    --------------------------------------------------
    -- SLAVE SIMULATION SIGNALS
    --------------------------------------------------

    signal slave_ack : std_logic := '0';

    signal bit_count : integer range 0 to 8 := 0;

    signal ack_active : std_logic := '0';


begin

    --------------------------------------------------
    -- CLOCK GENERATION
    --------------------------------------------------

    clk <= not clk after CLK_PERIOD / 2;


    --------------------------------------------------
    -- I2C PULL-UP SIMULATION
    --------------------------------------------------

    scl <= 'H';
    sda <= 'H';


    --------------------------------------------------
    -- SLAVE ACK OUTPUT
    --------------------------------------------------

    sda <= '0' when slave_ack = '1' else 'Z';


    --------------------------------------------------
    -- DEVICE UNDER TEST
    --------------------------------------------------

    DUT: entity work.lcd_i2c_master

        port map (

            clk        => clk,
            reset      => reset,

            start      => start,

            slave_addr => slave_addr,
            data_in    => data_in,

            busy       => busy,
            done       => done,
            ack_error  => ack_error,

            scl        => scl,
            sda        => sda

        );


    --------------------------------------------------
    -- I2C SLAVE ACK MODEL
    --------------------------------------------------

    process(scl)
    begin

        if rising_edge(scl) then

            -- Count the eight data bits
            if bit_count < 8 then

                bit_count <= bit_count + 1;

            end if;


        elsif falling_edge(scl) then

            -- Pull SDA LOW during the ninth clock
            if bit_count = 8 and ack_active = '0' then

                slave_ack <= '1';
                ack_active <= '1';

            -- Release SDA after ACK clock
            elsif ack_active = '1' then

                slave_ack <= '0';
                ack_active <= '0';

                bit_count <= 0;

            end if;

        end if;

    end process;


    --------------------------------------------------
    -- TEST PROCESS
    --------------------------------------------------

    stimulus: process
    begin

        report "================================";
        report "STARTING I2C MASTER TEST";
        report "================================";


        -- RESET
        reset <= '1';

        wait for 100 ns;

        reset <= '0';

        wait for 100 ns;


        -- START TRANSMISSION
        report "TEST: Starting I2C transmission";

        start <= '1';

        wait for CLK_PERIOD;

        start <= '0';


        -- WAIT FOR TRANSACTION COMPLETION
        wait until done = '1' for 2 ms;


        --------------------------------------------------
        -- CHECK TRANSACTION RESULT
        --------------------------------------------------

        if done /= '1' then

            assert false
                report "TEST FAILED: Transmission timeout"
                severity failure;

        elsif ack_error = '1' then

            assert false
                report "TEST FAILED: ACK error detected"
                severity failure;

        else

            report "TEST PASSED: I2C transmission completed"
                severity note;

        end if;


        report "================================";
        report "I2C MASTER TEST FINISHED";
        report "================================";

        wait;

    end process;

end Behavioral;
