# Kernel Memory Agent Handoff

## Completed

- Added a bounded physical page allocator sidecar over a Multiboot-selected usable region.
- Added a raw-disk persistent save sidecar that proves a checked save record survives across two QEMU boots.
- Kept both surfaces isolated behind `PHYSICAL_ALLOC_SMOKE` and `PERSISTENT_SAVE_SMOKE`; the normal Doom path is unchanged.
- Verified allocation distinctness, 4KiB alignment, free/reuse, and deterministic OOM markers.

## Evidence

- `./evaluate.sh physical-allocator`
- `./evaluate.sh persistent-save`
- `artifacts/logs/physical-allocator.log`
- `artifacts/logs/persistent-save.log`

## Claim Boundary

These are sidecar proofs, not production memory/storage managers. Future Doom-path allocator or save migration must prove the Doom path separately and keep `./evaluate.sh all` green.
