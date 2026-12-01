create_clock -name clk100M_i -period 10.000 [get_ports {clk100M_i}]

derive_pll_clocks
derive_clock_uncertainty

create_clock -name enet_rx_clk_i -period 8.000 [get_ports {enet_rx_clk_i}]
set enet_rx [get_ports {enet_rx_ctrl_i enet_rx_d_i*}]
set_input_delay -clock enet_rx_clk_i -max -1.2 $enet_rx
set_input_delay -clock enet_rx_clk_i -min -2.8 $enet_rx
set_input_delay -clock enet_rx_clk_i -clock_fall -max -1.2 -add_delay $enet_rx
set_input_delay -clock enet_rx_clk_i -clock_fall -min -2.8 -add_delay $enet_rx