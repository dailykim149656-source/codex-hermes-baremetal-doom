# Paging Contract

Owner: `kernel_agent`

## Scope

Dedicated sidecar paging smoke for identity-mapped kernel execution.

## Completion command

```bash
./evaluate.sh paging
```

## PASS criteria

- QEMU boots a dedicated `PAGING_SMOKE` kernel
- a 4MiB identity map is installed with 4KiB-aligned page directory/table
- CR0 paging bit is enabled
- an identity-mapped scratch write/read succeeds after paging is enabled
- serial log contains `PAGING_ENABLED_OK`, `PAGING_IDENTITY_WRITE_OK`, and `PAGING_OK`

## Claim boundary

This gate proves a bounded identity-mapped paging sidecar only. It does not provide virtual memory isolation, page faults, a physical frame allocator, user processes, or Doom-path paging migration.
