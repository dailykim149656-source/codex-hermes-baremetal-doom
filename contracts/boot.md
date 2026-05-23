# Boot Contract

Owner: `boot_agent`

## Scope

Boot protocol, linker script, kernel entry, and QEMU boot smoke test.

## Allowed primary files

This contract owner may modify its own implementation files and this contract. Cross-module changes require Root Agent approval and a progress/failure-log note.

## Completion command

```bash
./evaluate.sh boot
```

## PASS criteria

- Kernel reaches entrypoint
- Serial log contains `KERNEL_START` or later agreed boot marker
- No triple fault before timeout

## Required handoff note

At task completion, report:

- Files changed
- Tests run
- PASS/FAIL result
- Log/artifact paths
- Any contract changes requested
