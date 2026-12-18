
# =====================================================
# ZYBO Z7-10 REV B - VENDING MACHINE
# Top Module: vending_machine_board_top
# Clock: 125 MHz
# =====================================================


# -----------------------------------------------------
# 1. CLOCK
# -----------------------------------------------------

set_property -dict { PACKAGE_PIN K17 IOSTANDARD LVCMOS33 } \
[get_ports { clk_125mhz }]

create_clock -add -name sys_clk_pin \
-period 8.00 -waveform {0 4} \
[get_ports { clk_125mhz }]


# -----------------------------------------------------
# 2. PUSH BUTTONS
# -----------------------------------------------------

# BTN0 - Next Product
set_property -dict { PACKAGE_PIN K18 IOSTANDARD LVCMOS33 } \
[get_ports { buttons[0] }]

# BTN1 - Previous Product
set_property -dict { PACKAGE_PIN P16 IOSTANDARD LVCMOS33 } \
[get_ports { buttons[1] }]

# BTN2 - Confirm / Add Payment / Restock
set_property -dict { PACKAGE_PIN K19 IOSTANDARD LVCMOS33 } \
[get_ports { buttons[2] }]

# BTN3 - Checkout / Admin
set_property -dict { PACKAGE_PIN Y16 IOSTANDARD LVCMOS33 } \
[get_ports { buttons[3] }]


# -----------------------------------------------------
# 3. SLIDE SWITCHES
# -----------------------------------------------------

# SW0 - Rp1,000
set_property -dict { PACKAGE_PIN G15 IOSTANDARD LVCMOS33 } \
[get_ports { switches[0] }]

# SW1 - Rp2,000
set_property -dict { PACKAGE_PIN P15 IOSTANDARD LVCMOS33 } \
[get_ports { switches[1] }]

# SW2 - Rp5,000
set_property -dict { PACKAGE_PIN W13 IOSTANDARD LVCMOS33 } \
[get_ports { switches[2] }]

# SW3 - Rp10,000
set_property -dict { PACKAGE_PIN T16 IOSTANDARD LVCMOS33 } \
[get_ports { switches[3] }]


# -----------------------------------------------------
# 4. LED OUTPUTS
# -----------------------------------------------------

# LD0
set_property -dict { PACKAGE_PIN M14 IOSTANDARD LVCMOS33 } \
[get_ports { leds[0] }]

# LD1
set_property -dict { PACKAGE_PIN M15 IOSTANDARD LVCMOS33 } \
[get_ports { leds[1] }]

# LD2
set_property -dict { PACKAGE_PIN G14 IOSTANDARD LVCMOS33 } \
[get_ports { leds[2] }]

# LD3
set_property -dict { PACKAGE_PIN D18 IOSTANDARD LVCMOS33 } \
[get_ports { leds[3] }]

## LCD1602 I2C - Pmod JE
set_property -dict { PACKAGE_PIN V12 IOSTANDARD LVCMOS33 } [get_ports { lcd_scl }]; 
set_property -dict { PACKAGE_PIN W16 IOSTANDARD LVCMOS33 } [get_ports { lcd_sda }]; 