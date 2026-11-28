library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use ieee.numeric_std.all;

entity uart_tx is
    generic (
        clk_freq : positive := 125_000_000;
        baud_rate : positive := 9600
    );
    port (
        clk : in std_logic;
        reset : in std_logic;
        tx_start : in std_logic;
        tx_data : in std_logic_vector(7 downto 0);
        
        tx_serial : out std_logic;
        tx_busy : out std_logic;
        tx_done : out std_logic
    );
    end uart_tx;
    
architecture behavioral of uart_tx is
    constant clks_per_bit : positive := (clk_freq + baud_rate / 2) / baud_rate;
    
    type state_type is (
        idle,
        start_bit,
        data_bits,
        stop_bit
        );
        
    signal state : state_type := idle;
    
    signal counter : integer
        range 0 to clks_per_bit - 1 := 0;
        
    signal bit_index : integer
        range 0 to 7 := 0;
        
    signal data_reg : std_logic_vector(7 downto 0) := (others => '0');
    
begin
    tx_busy <= '0' when state = idle else '1';
    process(clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                state <= idle;
                counter <= 0;
                bit_index <= 0;
                data_reg <= (others => '0');
                tx_done <= '0';
            else
                tx_done <= '0';
                case state is
                    when idle =>
                        counter <= 0;
                        bit_index <= 0;
                        
                        if tx_start = '1' then
                            data_reg <= tx_data;
                            state <= start_bit;
                        end if;
                        
                    when start_bit =>
                        if counter = clks_per_bit - 1 then
                            counter <= 0;
                            state <= data_bits;
                        else
                            counter <= counter + 1;
                        end if;
                        
                    when data_bits =>
                        if counter = clks_per_bit - 1 then
                            counter <= 0;
                            
                            if bit_index = 7 then
                                bit_index <= 0;
                                state <= stop_bit;
                            else
                                bit_index <= bit_index + 1;
                            end if;
                            
                        else 
                            counter <= counter + 1;
                        end if;
                        
                    when stop_bit =>
                        if counter = clks_per_bit - 1 then
                            counter <= 0;
                            tx_done <= '1';
                        else
                            counter <= counter + 1;
                        end if;
                    end case;
                    end if;
                    end if;
                    end process;
                    
                    with state select
                        tx_serial <=
                            '1' when idle,
                            '0' when start_bit,
                            data_reg(bit_index) when data_bits,
                            '1' when stop_bit;

end Behavioral;