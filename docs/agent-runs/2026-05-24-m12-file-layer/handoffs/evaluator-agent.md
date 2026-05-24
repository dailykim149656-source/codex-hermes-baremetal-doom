# Evaluator Handoff

## Gate

`./evaluate.sh file-layer`

## Required Markers

- `KERNEL_START`
- `BOOT_OK`
- `FILE_LAYER_SMOKE_START`
- `FILE_LAYER_CONFIG_OPEN_OK`
- `FILE_LAYER_SAVE_READBACK_OK`
- `FILE_LAYER_VOLATILE_ONLY`
- `FILE_LAYER_OK`

## Numeric Checks

The evaluator verifies:

- config byte count is nonzero
- config checksum is nonzero
- save write/readback byte count is exactly `0x0000000C`
- save checksum is nonzero

## Regression Expectation

Because M12c extends `libc.c`, keep these green:

```bash
./evaluate.sh hardening
./evaluate.sh doom-kernel-link
./evaluate.sh all
```
