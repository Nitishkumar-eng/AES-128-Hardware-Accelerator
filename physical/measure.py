from pathlib import Path
import re
import csv

with open("build/ppa.csv","w") as out:
    w=csv.writer(out,lineterminator="\n")
    w.writerow("core,period_ns,area_um2,setup_slack_ns,reg_slack_ns,vectorless_mw,first_transfer,ii,steady_gbps".split(","))
    for core in ("iterative","pipelined"):
        base=Path("build")/core
        timing=base.with_suffix(".rpt").read_text()
        mapped=base.with_suffix(".log").read_text()
        sim=base.with_suffix(".test").read_text()
        area=float(re.findall(r"Chip area for top module .*: ([.0-9]+)",mapped)[-1])
        slack,reg=map(float,re.findall(r"([-+.0-9]+)\s+slack \(MET\)",timing))
        watts=float(re.search(r"^Total\s+\S+\s+\S+\s+\S+\s+(\S+)",timing,re.M)[1])
        first,ii=map(int,re.search(r"first_transfer=(\d+) .*II=(\d+)",sim).groups())
        period=float(re.search(r"-period (\S+)",Path("physical/common.sdc").read_text())[1])
        if min(area,watts,period,ii)<=0 or min(slack,reg)<0:
            raise ValueError(core)
        w.writerow([core,period,area,slack,reg,round(watts*1000,6),first,ii,128/(period*ii)])
