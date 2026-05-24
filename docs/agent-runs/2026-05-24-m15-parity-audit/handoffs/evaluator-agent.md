# Evaluator Handoff

## Gates

- `./evaluate.sh google-parity-audit`
- `./evaluate.sh paging`
- `./evaluate.sh physical-allocator`
- `./evaluate.sh persistent-save`
- `./evaluate.sh video-capture-demo`
- `./evaluate.sh real-agent-swarm-run`

## Required Markers

- `GOOGLE_PARITY_AUDIT_OK`
- `PAGING_ENABLED_OK`
- `PAGING_IDENTITY_WRITE_OK`
- `PAGING_OK`
- `PHYS_ALLOC_SOURCE=MULTIBOOT`
- `PHYS_ALLOC_FREE_REUSE_OK`
- `PHYS_ALLOC_OOM_OK`
- `PHYS_ALLOC_OK`
- `PERSIST_SAVE_READBACK_OK`
- `PERSIST_SAVE_PERSISTED_ACROSS_BOOT_OK`
- `PERSIST_SAVE_OK`
- `VIDEO_CAPTURE_DEMO_OK`
- `REAL_AGENT_SWARM_RUN_OK`
- `GOOGLE_PARITY_AUDIT_OK` with `parity_achieved=true`

## Regression

Because the new OS-depth gates are sidecar-only, normal Doom paths should remain unchanged. Keep `./evaluate.sh all` green.
