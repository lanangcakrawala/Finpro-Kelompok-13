# Hardware Wiring Documentation

This directory contains the hardware wiring documentation for the Digital Vending Machine project.

## Hardware Components

- Digilent Zybo Z7-10
- LCD1602 with I2C backpack
- Arduino UNO (5V power source)
- Breadboard
- Jumper wires

## LCD1602 to Zybo Z7-10 Connections

LCD1602 Pin -> Zybo Z7-10 Pin
SDA -> W16 (JE2) 
SCL -> V12 (JE1) 
VCC -> Arduino 5V 
GND -> Common GND 

## Power Connections

- LCD VCC is supplied by Arduino 5V.
- Zybo GND and LCD GND share a common ground.
- Zybo 3V3 is not connected.
