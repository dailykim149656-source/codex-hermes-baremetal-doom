# doc-agent Handoff

Task: document M11b without overstating OS maturity.

Files to update:

- `README.md`
- `architecture.md`
- `progress.md`
- `contracts/doom.md`
- `contracts/input.md`
- `contracts/timer.md`
- `contracts/interrupts.md`
- `docs/plans/2026-05-23-google-demo-level-roadmap.md`
- `.omx/changelog.md`

Required language:

- Say: dedicated `irq-doom` smoke proves IRQ-backed Doom timer/input API path.
- Do not say: the whole OS or default playable Doom loop is now production IRQ-driven.

Evidence to cite:

- `./evaluate.sh irq-doom` -> `IRQ_DOOM_OK`
- `./evaluate.sh irq` -> `IRQ_OK`
- final closeout should include `./evaluate.sh all`, `git diff --check`, and tracked WAD check.
