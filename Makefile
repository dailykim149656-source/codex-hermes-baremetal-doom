.PHONY: sanity build build-freedoom clean run boot display input timer runtime memory-map memory-heap paging physical-allocator persistent-save file-layer swarm-evidence public-demo video-capture-demo real-agent-swarm-run google-parity-audit doom-init doom-frame doom-os-bridge freedoom-host freedoom-qemu doom-kernel-compile doom-kernel-link doom-kernel-demo doom-kernel-input interactive-input irq irq-doom playable live-display hardening assert-panic visible-demo interactive-demo help

BUILD_DIR := build
KERNEL_DIR := kernel
DOOM_PORT_DIR := ports/doomgeneric
CC := gcc
LD := ld
OBJCOPY := objcopy
CFLAGS := -m32 -ffreestanding -fno-pie -fno-stack-protector -fno-builtin -fno-asynchronous-unwind-tables -Wall -Wextra -Werror -DDOOMGENERIC_RESX=320 -DDOOMGENERIC_RESY=200 -Ikernel -Idrivers -Iruntime -Iports/doomgeneric -Iports/doomgeneric/upstream/doomgeneric
ASFLAGS := -m32 -ffreestanding -fno-pie -fno-asynchronous-unwind-tables -Ikernel
LDFLAGS := -m elf_i386 -T linker.ld -nostdlib -z noexecstack
KERNEL_BASE_OBJS := $(BUILD_DIR)/entry.o $(BUILD_DIR)/serial.o $(BUILD_DIR)/display.o $(BUILD_DIR)/keyboard.o $(BUILD_DIR)/timer.o $(BUILD_DIR)/runtime_memory.o $(BUILD_DIR)/runtime_string.o $(BUILD_DIR)/runtime_malloc.o $(BUILD_DIR)/doom_os_glue_kernel.o $(BUILD_DIR)/doom_kernel_smoke.o
KERNEL_OBJS := $(BUILD_DIR)/kernel.o $(KERNEL_BASE_OBJS)
KERNEL_FREEDOOM_OBJS := $(BUILD_DIR)/kernel_freedoom.o $(KERNEL_BASE_OBJS) $(BUILD_DIR)/freedoom_wad.o $(BUILD_DIR)/freedoom_wad_probe.o $(BUILD_DIR)/freedoom2_wad.o

help:
	@echo "Targets: sanity build build-freedoom boot display input timer runtime memory-map memory-heap paging physical-allocator persistent-save file-layer swarm-evidence public-demo video-capture-demo real-agent-swarm-run google-parity-audit doom-init doom-frame doom-os-bridge freedoom-host freedoom-qemu doom-kernel-compile doom-kernel-link doom-kernel-demo doom-kernel-input interactive-input irq irq-doom playable live-display hardening assert-panic visible-demo interactive-demo run clean"
	@echo "Milestone 1: build a minimal QEMU-bootable serial kernel."
	@echo "Milestone 2: verify deterministic VGA text-mode display smoke."
	@echo "Milestone 3: verify PS/2 keyboard scancode input smoke."
	@echo "Milestone 4: verify PIT-backed timer and sleep smoke."
	@echo "Milestone 5: verify freestanding runtime and heap smoke."
	@echo "Milestone 6: verify doomgeneric host compile/init smoke."
	@echo "Milestone 7: verify deterministic doomgeneric frame bridge smoke."
	@echo "Milestone 8a: verify Doom platform bridge inside QEMU."
	@echo "Milestone 8b: verify upstream doomgeneric reaches a Freedoom frame on host."
	@echo "Milestone 8c: verify kernel-linked Freedoom WAD metadata inside QEMU."
	@echo "Milestone 8d: verify upstream doomgeneric sources compile for the freestanding kernel target."
	@echo "Milestone 8e: verify upstream doomgeneric objects link into the Freedoom QEMU kernel."
	@echo "Milestone 8f: verify upstream doomgeneric initializes and draws a Freedoom frame inside QEMU."
	@echo "Milestone 8g: verify QEMU-injected PS/2 input reaches Doom key events."
	@echo "Milestone 8 final: verify sustained QEMU Doom/Freedoom demo and artifacts."
	@echo "Milestone 9: verify Doom/Freedoom frames blit to a QEMU-visible live display surface."
	@echo "Milestone 10: verify multi-key press/release input for interactive Doom control."
	@echo "Milestone 11: verify IDT/PIC groundwork plus PIT and keyboard IRQ smoke."
	@echo "Milestone 11b: verify IRQ-backed Doom input/timer smoke in a dedicated gate."
	@echo "Milestone 12a: verify Multiboot memory-map inspection in a dedicated gate."
	@echo "Milestone 12b: verify memory-map-backed heap initialization in a dedicated gate."
	@echo "Milestone 12d/M15b: verify identity-mapped paging in a dedicated sidecar gate."
	@echo "Milestone 15c: verify memory-map-backed physical page allocator smoke."
	@echo "Milestone 15d: verify a QEMU raw-disk persistent save across two boots."
	@echo "Milestone 12c: verify embedded config and volatile save-file test double in a dedicated gate."
	@echo "Milestone 13: verify actual agent-run evidence without fabricated swarm claims."
	@echo "Milestone 14: verify one-command public demo package and conservative claims."
	@echo "Milestone 15e: verify animated GIF capture from QEMU-derived demo artifacts."
	@echo "Milestone 15f: verify real Codex-native multi-agent run evidence."
	@echo "Milestone 15a: audit Google-demo parity criteria and score current readiness."
	@echo "Hardening: verify WAD bounds and libc compatibility shim error handling."
	@echo "Assert/panic: verify freestanding assert diagnostics and NDEBUG behavior."

sanity:
	@./evaluate.sh sanity

$(BUILD_DIR)/entry.o: $(KERNEL_DIR)/entry.S
	@mkdir -p $(BUILD_DIR)
	$(CC) $(ASFLAGS) -c $< -o $@

$(BUILD_DIR)/kernel.o: $(KERNEL_DIR)/kernel.c $(KERNEL_DIR)/serial.h
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR)/kernel_freedoom.o: $(KERNEL_DIR)/kernel.c $(KERNEL_DIR)/serial.h $(DOOM_PORT_DIR)/freedoom_wad_probe.h
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) -DFREEDOOM_WAD_SMOKE -c $< -o $@

$(BUILD_DIR)/serial.o: $(KERNEL_DIR)/serial.c $(KERNEL_DIR)/serial.h
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR)/display.o: drivers/display.c drivers/display.h $(KERNEL_DIR)/serial.h
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR)/keyboard.o: drivers/keyboard.c drivers/keyboard.h $(KERNEL_DIR)/serial.h
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR)/timer.o: drivers/timer.c drivers/timer.h $(KERNEL_DIR)/serial.h
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR)/runtime_memory.o: runtime/memory.c runtime/runtime.h
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR)/runtime_string.o: runtime/string.c runtime/runtime.h
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR)/runtime_malloc.o: runtime/malloc.c runtime/runtime.h $(KERNEL_DIR)/serial.h
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR)/doom_os_glue_kernel.o: $(DOOM_PORT_DIR)/doom_os_glue.c $(DOOM_PORT_DIR)/doom_port.h drivers/timer.h
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) -DDOOM_PORT_KERNEL -c $< -o $@

$(BUILD_DIR)/doom_kernel_smoke.o: $(DOOM_PORT_DIR)/doom_kernel_smoke.c $(DOOM_PORT_DIR)/doom_kernel_smoke.h $(DOOM_PORT_DIR)/doom_port.h $(KERNEL_DIR)/serial.h
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR)/freedoom_wad.o: $(DOOM_PORT_DIR)/freedoom_wad.c $(DOOM_PORT_DIR)/freedoom_wad.h runtime/runtime.h
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR)/freedoom_wad_probe.o: $(DOOM_PORT_DIR)/freedoom_wad_probe.c $(DOOM_PORT_DIR)/freedoom_wad_probe.h $(DOOM_PORT_DIR)/freedoom_wad.h $(KERNEL_DIR)/serial.h
	@mkdir -p $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(BUILD_DIR)/freedoom2.wad: scripts/fetch_freedoom.sh
	@mkdir -p $(BUILD_DIR)
	@wad_path="$$(./scripts/fetch_freedoom.sh | tail -1)"; cp "$$wad_path" $@

$(BUILD_DIR)/freedoom2_wad.o: $(BUILD_DIR)/freedoom2.wad
	$(OBJCOPY) -I binary -O elf32-i386 -B i386 $< $@

$(BUILD_DIR)/kernel.elf: $(KERNEL_OBJS) linker.ld
	@mkdir -p $(BUILD_DIR)
	$(LD) $(LDFLAGS) $(KERNEL_OBJS) -o $@

$(BUILD_DIR)/kernel.bin: $(BUILD_DIR)/kernel.elf
	$(OBJCOPY) -O binary $< $@

$(BUILD_DIR)/kernel_freedoom.elf: $(KERNEL_FREEDOOM_OBJS) linker.ld
	@mkdir -p $(BUILD_DIR)
	$(LD) $(LDFLAGS) $(KERNEL_FREEDOOM_OBJS) -o $@

$(BUILD_DIR)/kernel_freedoom.bin: $(BUILD_DIR)/kernel_freedoom.elf
	$(OBJCOPY) -O binary $< $@

build: $(BUILD_DIR)/kernel.elf $(BUILD_DIR)/kernel.bin
	@echo "BUILD_OK"

build-freedoom: $(BUILD_DIR)/kernel_freedoom.elf $(BUILD_DIR)/kernel_freedoom.bin
	@echo "FREEDOOM_BUILD_OK"

boot: build
	@./evaluate.sh boot

display: build
	@./evaluate.sh display

input: build
	@./evaluate.sh input

timer: build
	@./evaluate.sh timer

runtime: build
	@./evaluate.sh runtime

memory-map:
	@./evaluate.sh memory-map

memory-heap:
	@./evaluate.sh memory-heap

paging:
	@./evaluate.sh paging

physical-allocator:
	@./evaluate.sh physical-allocator

persistent-save:
	@./evaluate.sh persistent-save

file-layer:
	@./evaluate.sh file-layer

swarm-evidence:
	@./evaluate.sh swarm-evidence

doom-init:
	@./evaluate.sh doom-init

doom-frame:
	@./evaluate.sh doom-frame

doom-os-bridge:
	@./evaluate.sh doom-os-bridge

freedoom-host:
	@./evaluate.sh freedoom-host

freedoom-qemu:
	@./evaluate.sh freedoom-qemu

doom-kernel-compile:
	@./evaluate.sh doom-kernel-compile

doom-kernel-link:
	@./evaluate.sh doom-kernel-link

doom-kernel-demo:
	@./evaluate.sh doom-kernel-demo

doom-kernel-input:
	@./evaluate.sh doom-kernel-input

interactive-input:
	@./evaluate.sh interactive-input

irq:
	@./evaluate.sh irq

irq-doom:
	@./evaluate.sh irq-doom

playable:
	@./evaluate.sh playable

live-display:
	@./evaluate.sh live-display

public-demo:
	@./evaluate.sh public-demo

video-capture-demo:
	@./evaluate.sh video-capture-demo

real-agent-swarm-run:
	@./evaluate.sh real-agent-swarm-run

google-parity-audit:
	@./evaluate.sh google-parity-audit

hardening:
	@./evaluate.sh hardening

assert-panic:
	@./evaluate.sh assert-panic

visible-demo:
	@./evaluate.sh playable
	@echo "VISIBLE_DEMO_OK artifacts/screenshots/demo.html"

interactive-demo:
	@./evaluate.sh interactive-input
	@echo "Run manually: qemu-system-x86_64 -kernel build/kernel_doom_interactive_input.elf -serial stdio -display gtk -no-reboot -no-shutdown"

run: build
	@if ! command -v qemu-system-x86_64 >/dev/null 2>&1; then \
		echo "QEMU_MISSING: install qemu-system-x86_64 to run the kernel." >&2; \
		exit 4; \
	fi
	qemu-system-x86_64 -kernel $(BUILD_DIR)/kernel.elf -serial stdio -display none -no-reboot -no-shutdown

clean:
	@rm -rf $(BUILD_DIR)
	@mkdir -p $(BUILD_DIR)
