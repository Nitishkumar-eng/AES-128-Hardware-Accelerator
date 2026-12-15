#!/bin/bash
set -eu
mkdir -p build
python3 tb/vectors.py
for top in iterative pipelined; do
    ii=1
    if [ "$top" = iterative ]; then ii=10; fi
    iverilog -g2012 -s test -D"II=$ii" -D"DUT=$top" -D"EVENTS=\"build/$top.dat\"" -D"TRACEFILE=\"build/$top.vcd\"" -o build/$top.sim rtl/*.sv tb/test.sv
    vvp build/$top.sim +trace >build/$top.test
    cat build/$top.test
done
