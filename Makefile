# make          compile src/profile.cbl and render dist/*.svg from build/stats.dat
# make stats    ask GitHub for fresh numbers first (needs gh; OFFLINE=1 for zeros)
COBC ?= cobc

all: render

build/profile: src/profile.cbl
	@mkdir -p build
	$(COBC) -x -free -Wall -o $@ $<

build/stats.dat:
	tools/fetch-stats.sh

stats:
	tools/fetch-stats.sh

render: build/profile build/stats.dat
	@mkdir -p dist
	build/profile

clean:
	rm -rf build dist

.PHONY: all stats render clean
