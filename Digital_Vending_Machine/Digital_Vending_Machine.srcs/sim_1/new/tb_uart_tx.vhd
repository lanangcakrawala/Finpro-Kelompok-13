library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_uart_tx is
end tb_uart_tx;

architecture Behavioral of tb_uart_tx is
    constant clk_period : time := 8 ns;
    constant bit_period : time := 104168 ns;
    
    signal clk : std_logic := '0';
    signal reset : std_logic := '1';
    
    signal tx_start : std_logic := '0';
    signal tx_data : std_logic_vector(7 downto 0) := (others => '0');
    
    signal tx_serial : std_logic;
    signal tx_busy : std_logic;
    signal tx_done : std_logic;
    
    signal finished : boolean := false;

begin
    clk <= not clk after clk_period / 2 when not finished else '0';
    
    dut : entity work.uart_tx
        port map(
            clk => clk,
            reset => reset,
            tx_start => tx_start,
            tx_data => tx_data,
            tx_serial => tx_serial,
            tx_busy => tx_busy,
            tx_done => tx_done
            );
            
        stimulus : process
            procedure send_and_check(constant data : in std_logic_vector(7 downto 0)) is
                variable received : std_logic_vector(7 downto 0);
            begin
                wait until falling_edge(clk);
                
                assert tx_busy = '0' report "UART is still busy" severity failure;
                
                tx_data <= data;
                tx_start <= '1';
                
                wait until falling_edge(clk);
                tx_start <= '0';
                
                wait for bit_period / 2;
                
                assert tx_serial = '0' report "Incorrect start bit" severity failure;
                
                assert tx_busy = '1' report "Busy signal should be HIGH" severity failure;
                
                for i in 0 to 7 loop wait for bit_period;
                    received(i) := tx_serial;
                end loop;
                
                assert received = data report "Received data does not match" severity failure;
                
                wait for bit_period;
                
                assert tx_serial = '1' report "Incorrect stop bit" severity failure;
                
                wait until tx_done = '1' for bit_period;
                
                assert tx_done = '1' report "Transmission timeout" severity failure;
                
                wait for 1 ns;
                
                assert tx_busy = '0' report "UART failed to return to idle" severity failure;
                
                wait for clk_period;
                
                assert tx_done = '0' report "tx_done must be a single clock pulse" severity failure;
                end procedure;
                
                begin
                    wait for 100 ns;
                    wait until falling_edge(clk);
                    
                    reset <= '0';
                    
                    wait for clk_period;
                    
                    assert tx_serial = '1' report "Incorrect idle level" severity failure;
                    
                    report "RESET TEST PASSED";
                    
                    send_and_check(x"41");
                    report "TEST 1 PASSED: Character A";
                    
                    send_and_check(x"42");
                    report "TEST 2 PASSED: Character B";
                    
                    send_and_check(x"43");
                    report "TEST 3 PASSED: Character C";
                    
                    report "ALL UART TESTS PASSED" severity note;
                    
                    finished <= true;
                    
                    wait;
                    end process;
end Behavioral;
