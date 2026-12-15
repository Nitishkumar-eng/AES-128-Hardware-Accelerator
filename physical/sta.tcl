set top $::env(TOP)
read_liberty build/typ.lib
read_verilog build/$top.v
link_design $top
source physical/common.sdc
report_checks -path_delay max -digits 5
report_checks -from [all_registers] -to [all_registers] -path_delay max -digits 5
set_power_activity -global -activity 0.1 -duty 0.5
report_power -digits 6
