#!/bin/bash
set -euo pipefail
image=openroad/orfs@sha256:f9aecc32b6c4557b4744998ac249704057c9962327a0437b569736573cb001a3
for top in iterative pipelined; do
    docker run --rm -u "$(id -u):$(id -g)" -e HOME=/tmp -e TOP="$top" -v "$PWD:/project" -w /project "$image" \
        /OpenROAD-flow-scripts/tools/install/OpenROAD/bin/openroad -exit -no_init -threads 2 physical/power.tcl | tee build/$top.power
    grep -E '^Total ' build/$top.power
done
