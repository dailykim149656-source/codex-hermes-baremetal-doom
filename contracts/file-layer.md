# File Layer Contract

Owner: `filesystem_agent`

## Scope

Embedded read-only config data and volatile save/config test doubles for the kernel compatibility layer.

## Allowed primary files

This contract owner may modify `ports/doomgeneric/kernel_compat/embedded_file.*`, the file-layer smoke, and this contract. Cross-module changes to libc, Doom integration, or evaluator scripts require Root Agent approval and a progress note.

## Completion command

```bash
./evaluate.sh file-layer
```

## PASS criteria

- QEMU boots a dedicated `FILE_LAYER_SMOKE` sidecar kernel
- `hermes.cfg` is available through compatibility `access`, `stat`, `fopen`, and `fread`
- `doomsav0.dsg` can be written, appended, reopened, and read back within the same boot
- serial log includes `FILE_LAYER_CONFIG_OPEN_OK`, `FILE_LAYER_SAVE_READBACK_OK`, `FILE_LAYER_VOLATILE_ONLY`, and `FILE_LAYER_OK`
- the gate does not claim persistent disk writes or a production filesystem

## Required handoff note

At task completion, report:

- Files changed
- Tests run
- PASS/FAIL result
- Log/artifact paths
- Claim boundary for volatile-only save/config behavior
