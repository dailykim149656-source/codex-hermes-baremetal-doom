# Physical Allocator Contract

Owner: `kernel_agent`

## Scope

Dedicated sidecar smoke for a Multiboot memory-map-backed physical page allocator.

## Completion command

```bash
./evaluate.sh physical-allocator
```

## PASS criteria

- QEMU boots a dedicated `PHYSICAL_ALLOC_SMOKE` kernel
- the allocator selects a 4KiB-aligned available region after the kernel image from the Multiboot memory map
- two physical pages are allocated from the selected region and are distinct/aligned
- freeing a page makes that page reusable
- draining the bounded free stack reaches a deterministic OOM result
- serial log contains `PHYS_ALLOC_SOURCE=MULTIBOOT`, `PHYS_ALLOC_FREE_REUSE_OK`, `PHYS_ALLOC_OOM_OK`, and `PHYS_ALLOC_OK`

## Claim boundary

This gate proves a small sidecar physical page free stack over one Multiboot-selected region. It does not migrate the Doom path, provide page-fault handling, implement virtual memory isolation, or create a production memory manager.
