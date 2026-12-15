.PHONY: test map ppa gate power clean
test:
	bash tb/run.sh
map:
	bash physical/ppa.sh
ppa: test map
	python3 physical/measure.py
	cat build/ppa.csv
gate: ppa
	bash physical/gate.sh
power: gate
	bash physical/power.sh
clean:
	rm -rf build
