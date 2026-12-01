set_global_assignment -entity "pll_250M" -library "lib_pll_250M" -name IP_TOOL_NAME "altera_pll"
set_global_assignment -entity "pll_250M" -library "lib_pll_250M" -name IP_TOOL_VERSION "25.1"
set_global_assignment -entity "pll_250M" -library "lib_pll_250M" -name IP_TOOL_ENV "mwpim"
set_global_assignment -library "lib_pll_250M" -name SPD_FILE [file join $::quartus(sip_path) "pll_250M.spd"]

set_global_assignment -library "lib_pll_250M" -name MISC_FILE [file join $::quartus(sip_path) "pll_250M_sim/pll_250M.vho"]
