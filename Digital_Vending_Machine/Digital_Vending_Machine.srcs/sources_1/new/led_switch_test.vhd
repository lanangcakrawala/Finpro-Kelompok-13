library IEEE;

use IEEE.STD_LOGIC_1164.ALL;

entity led_switch_test is
    Port (
        SW  : in  STD_LOGIC_VECTOR(3 downto 0);
        LED : out STD_LOGIC_VECTOR(3 downto 0)
    );
end led_switch_test;

architecture Behavioral of led_switch_test is
begin

    LED <= SW;

end Behavioral;
