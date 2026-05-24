# Persistent Save Contract

Owner: `kernel_agent`

## Scope

Dedicated sidecar smoke for QEMU-backed persistent save storage.

## Completion command

```bash
./evaluate.sh persistent-save
```

## PASS criteria

- QEMU boots a dedicated `PERSISTENT_SAVE_SMOKE` kernel with a raw IDE disk image
- the first boot writes a checked save record to LBA 1
- the second boot reuses the same disk image and reads the prior generation
- the second boot writes the next generation and the host-side verifier confirms it in the disk image
- serial log contains `PERSIST_SAVE_READBACK_OK`, `PERSIST_SAVE_PERSISTED_ACROSS_BOOT_OK`, and `PERSIST_SAVE_OK`

## Claim boundary

This gate proves a tiny persistent block-backed save record across two QEMU boots. It is not a POSIX filesystem, Doom save migration, journaling layer, or production storage stack.
