## 100 MHz system clock
set_property PACKAGE_PIN W5 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]
create_clock -period 10.000 -waveform {0.000 5.000} \
    -name sys_clk_pin [get_ports clk]


## USB-UART: computer to FPGA
set_property PACKAGE_PIN B18 [get_ports RsRx]
set_property IOSTANDARD LVCMOS33 [get_ports RsRx]


## USB-UART: FPGA to computer
set_property PACKAGE_PIN A18 [get_ports RsTx]
set_property IOSTANDARD LVCMOS33 [get_ports RsTx]


## SW0: active-low reset
set_property PACKAGE_PIN V17 [get_ports rst_n]
set_property IOSTANDARD LVCMOS33 [get_ports rst_n]


## Center button: new game
set_property PACKAGE_PIN U18 [get_ports btn_new_game]
set_property IOSTANDARD LVCMOS33 [get_ports btn_new_game]


## LD0: match
set_property PACKAGE_PIN U16 [get_ports match]
set_property IOSTANDARD LVCMOS33 [get_ports match]


## LD1: fail
set_property PACKAGE_PIN E19 [get_ports fail]
set_property IOSTANDARD LVCMOS33 [get_ports fail]


## LD2: done
set_property PACKAGE_PIN U19 [get_ports done]
set_property IOSTANDARD LVCMOS33 [get_ports done]


