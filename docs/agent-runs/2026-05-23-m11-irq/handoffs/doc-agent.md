# doc_agent Handoff - M11

## Documentation updates

- README status and gate table now include M11 `irq`.
- Architecture notes now distinguish M11 IRQ sidecar proof from the regular polling Doom path.
- `contracts/interrupts.md` records the new IRQ contract.
- Input and timer contracts note that M11 verifies sidecar IRQ delivery without migrating regular consumers.
- Progress and changelog record implementation scope, verification, and known gaps.

## Claim boundary

Use this wording: M11 proves interrupt delivery in a dedicated kernel smoke. Do not say the playable Doom loop is now IRQ-driven.

## Evidence references

- `docs/agent-runs/2026-05-23-m11-irq/README.md`
- `artifacts/logs/irq.log`
- `progress.md`
- `.omx/changelog.md`
