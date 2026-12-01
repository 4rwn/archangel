set_global_assignment -entity "pll_125M" -library "lib_pll_125M" -name IP_TOOL_NAME "altera_pll"
set_global_assignment -entity "pll_125M" -library "lib_pll_125M" -name IP_TOOL_VERSION "25.1"
set_global_assignment -entity "pll_125M" -library "lib_pll_125M" -name IP_TOOL_ENV "mwpim"
set_global_assignment -library "lib_pll_125M" -name SPD_FILE [file join $::quartus(sip_path) "pll_125M.spd"]

set_global_assignment -library "lib_pll_125M" -name MISC_FILE [file join $::quartus(sip_path) "pll_125M_sim/pll_125M.vho"]
