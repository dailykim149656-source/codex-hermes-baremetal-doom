.PHONY: sanity build clean run help

BUILD_DIR := build

help:
	@echo "Targets: sanity build clean run"
	@echo "Scaffold stage: only sanity is expected to pass."

sanity:
	@./evaluate.sh sanity

build:
	@mkdir -p $(BUILD_DIR)
	@echo "BUILD_NOT_IMPLEMENTED: Milestone 1 must add bootloader/kernel build." >&2
	@exit 3

run:
	@echo "RUN_NOT_IMPLEMENTED: no bootable image exists yet." >&2
	@exit 3

clean:
	@rm -rf $(BUILD_DIR)
	@mkdir -p $(BUILD_DIR)
