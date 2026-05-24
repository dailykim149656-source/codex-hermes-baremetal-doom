# M12c Embedded File/config Test-double Smoke

Date: 2026-05-24

## Scope

M12c adds a sidecar evaluator gate for the first file/config slice. It proves that the kernel compatibility layer can serve an embedded config file and a volatile save-file test double through stdio/stat/access-style APIs.

This is not a persistent filesystem, block device, directory layer, or full in-game save/load flow.

## Execution

Root executor: Codex goal executor.

Child-agent note: no child agents were spawned for this slice because the current Codex thread had already reached its native subagent limit. The run record is intentionally direct rather than inventing worker evidence.

## Changed Surface

- `ports/doomgeneric/kernel_compat/embedded_file.c`
- `ports/doomgeneric/kernel_compat/embedded_file.h`
- `ports/doomgeneric/kernel_compat/file_smoke.c`
- `ports/doomgeneric/kernel_compat/file_smoke.h`
- `ports/doomgeneric/kernel_compat/libc.c`
- `ports/doomgeneric/kernel_compat/include/errno.h`
- `tests/file_layer_test.sh`
- QEMU Doom/Freedoom scripts that link `libc.c`
- M12 status/docs/handoff files

## Evidence

Focused gate:

```bash
./evaluate.sh file-layer
```

Observed log:

```text
FILE_LAYER_SMOKE_START
FILE_LAYER_CONFIG_OPEN_OK
FILE_LAYER_CONFIG_BYTES=0x00000038
FILE_LAYER_CONFIG_CHECKSUM=0x1008E1A1
FILE_LAYER_SAVE_WRITE_BYTES=0x0000000C
FILE_LAYER_SAVE_CHECKSUM=0x7C0912A1
FILE_LAYER_SAVE_READBACK_OK
FILE_LAYER_VOLATILE_ONLY
FILE_LAYER_OK
```

Regression spot checks:

```bash
./evaluate.sh hardening
./evaluate.sh doom-kernel-link
```

## Claim Boundary

Allowed claim: M12c proves an embedded config read path and volatile save-file test double through kernel compatibility file APIs.

Disallowed claims:

- Persistent saves exist.
- A block device exists.
- A production filesystem exists.
- Directory traversal or path mounting exists.
- Full in-game save/load UX is complete.
