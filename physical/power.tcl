set p /OpenROAD-flow-scripts/flow/platforms/nangate45
read_lef $p/lef/NangateOpenCellLibrary.tech.lef
read_lef $p/lef/NangateOpenCellLibrary.macro.mod.lef
read_liberty build/typ.lib
set top $::env(TOP)
read_verilog build/$top.v
link_design $top
source physical/common.sdc
read_vcd -scope test/dut build/$top.gate.vcd
report_activity_annotation
report_power -digits 6
