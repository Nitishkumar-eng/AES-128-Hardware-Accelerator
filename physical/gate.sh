#!/bin/bash
set -eu
yosys -ql build/models.log -p 'read_liberty -ignore_miss_func -ignore_miss_dir -ignore_miss_data_latch build/typ.lib; write_verilog -noattr build/cells.v'
for top in iterative pipelined; do
    ii=1
    if [ "$top" = iterative ]; then ii=10; fi
    iverilog -g2012 -s test -D"II=$ii" -D"DUT=$top" -D"EVENTS=\"build/$top.gate.dat\"" -D"TRACEFILE=\"build/$top.gate.vcd\"" -o build/$top.gsim build/cells.v build/$top.v tb/test.sv
    vvp build/$top.gsim +short +power >build/$top.gate.log
    cat build/$top.gate.log
    diff -u build/$top.dat build/$top.gate.dat
done
