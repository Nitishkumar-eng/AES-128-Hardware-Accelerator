#!/bin/bash
set -eu
mkdir -p build
lib=build/typ.lib
if [ ! -s "$lib" ]; then
    curl -fsSL --retry 3 https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/master/flow/platforms/nangate45/lib/NangateOpenCellLibrary_typical.lib -o "$lib"
fi
echo "8d540a4d4cf6d09d27c87ad067857a9c0c2eeb023ab7a56e058cd3113db4e9b1  $lib" | sha256sum -c -
for top in iterative pipelined; do
    yosys -ql build/$top.log -p "read_verilog -sv rtl/*.sv; synth -top $top -noabc; dfflibmap -liberty $lib; abc -liberty $lib -constr physical/abc.constr -D 6000; read_liberty -lib $lib; clean -purge; check -assert -mapped; splitnets; stat -liberty $lib; write_verilog -simple-lhs -noattr -noexpr -nohex -nodec build/$top.v"
    TOP=$top sta -no_init -exit physical/sta.tcl >build/$top.rpt 2>&1
    grep 'Chip area' build/$top.log | tail -1
    if grep -Ei '^Error|No paths found' build/$top.rpt; then exit 1; fi
    grep -E 'slack |^Total' build/$top.rpt
done
