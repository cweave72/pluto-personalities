# Common make rules for a personality. The Makefile of each personality
# includes this file:
#
#   include ../personality.mk
#
# Targets:
#   ipk     Make build/personality-<name>_<version>_all.ipk (default).
#   clean   Remove the stage directory. Keep the ipks.
#
# To add files or commands, define a "stage-extra::" rule in the Makefile.
# It runs after the common stage step and before the packer. Start a recipe
# line with $(LOAD) to get the variables of personality.sh:
#
#   stage-extra::
#   	$(LOAD) echo "$$VERSION" > $(STAGE)/firmware/version.txt

SHELL := /bin/bash

PERS_REPO := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
# The directory name is the personality name.
NAME      := $(notdir $(CURDIR))
BUILD     := $(PERS_REPO)/build
STAGE     := $(BUILD)/stage/$(NAME)
PACK      := $(PERS_REPO)/scripts/personality-pack

# Source personality.sh. Remove the parameters first: a value from the
# calling shell must not replace a parameter that the file does not set.
PARAMS := VERSION DESCRIPTION CONTRACT FPGA_BIN ZEPHYR_ELF FIRMWARE
LOAD   := set -aeuo pipefail; unset $(PARAMS); source ./personality.sh;

.DEFAULT_GOAL := ipk
.PHONY: ipk clean stage stage-extra

# Run the steps one after the other, also with "make -j".
ipk:
	@test -f personality.sh || { \
	    echo "ERROR: personality.sh not found. Run: cp personality.sh.example personality.sh" >&2; \
	    exit 1; }
	@$(MAKE) --no-print-directory stage
	@$(MAKE) --no-print-directory stage-extra
	@$(PACK) $(STAGE) $(BUILD)

# Make the input directory of the packer. The generated personality.conf
# contains no local paths.
stage:
	@rm -rf $(STAGE)
	@mkdir -p $(STAGE)/firmware
	@$(LOAD) \
	die() { echo "ERROR: $$*" >&2; exit 1; }; \
	add() { \
	    [ -f "$$1" ] || die "file not found: $$1"; \
	    [ ! -e "$(STAGE)/firmware/$$2" ] || die "two firmware files have the name $$2"; \
	    cp "$$1" "$(STAGE)/firmware/$$2"; \
	    echo "$$2 <- $$1"; \
	}; \
	for p in VERSION DESCRIPTION CONTRACT; do \
	    [ -n "$${!p:-}" ] || die "personality.sh: $$p has no value"; \
	    case "$${!p}" in *'"'*|*$$'\n'*) die "personality.sh: $$p contains a quote or a new line" ;; esac; \
	    printf '%s="%s"\n' "$$p" "$${!p}"; \
	done > $(STAGE)/personality.conf; \
	echo 'NAME="$(NAME)"' >> $(STAGE)/personality.conf; \
	[ -d init ] || die "directory init/ not found"; \
	cp -r init $(STAGE)/; \
	if [ -n "$${FPGA_BIN:-}" ]; then \
	    add "$$FPGA_BIN" fpga.bin; \
	    [[ "$$(head -c 1024 "$$FPGA_BIN" | od -An -v -tx1 | tr -d ' \n')" == *665599aa* ]] \
	        || die "$$FPGA_BIN is not a .bit.bin file (sync word not found)"; \
	fi; \
	if [ -n "$${ZEPHYR_ELF:-}" ]; then add "$$ZEPHYR_ELF" zephyr.elf; fi; \
	for f in $${FIRMWARE:-}; do add "$$f" "$$(basename "$$f")"; done

stage-extra::
	@:

clean:
	rm -rf $(STAGE)
