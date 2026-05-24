# Evaluator Handoff

## Gate

`./evaluate.sh memory-heap`

## Required Markers

- `KERNEL_START`
- `BOOT_OK`
- `MEMORY_HEAP_SMOKE_START`
- `MEMORY_HEAP_SOURCE=MULTIBOOT`
- `MEMORY_HEAP_ALIGNED_OK`
- `MEMORY_HEAP_OOM_OK`
- `MEMORY_HEAP_OK`

## Numeric Checks

The evaluator verifies:

- heap base is not below `MEMORY_HEAP_KERNEL_END`
- heap base is 4KiB-aligned
- heap size is `0x00010000`
- allocation addresses are monotonic
- allocation addresses stay inside the selected heap
- allocation addresses are 8-byte aligned

## Regression Expectation

After focused success, run:

```bash
bash -n evaluate.sh tests/*.sh
./evaluate.sh irq-doom
./evaluate.sh irq
./evaluate.sh all
git diff --check
```
