# Visual Demo Agent Task: Preview Polish

You are `visual_demo_agent` for Hermes OS-Doom Harness.

## Read First

- `tests/playable_test.sh`
- `scripts/render_demo_preview.py`
- `artifacts/demo_commands.md`
- `docs/agent-runs/handoffs/visual-demo-agent.md`

## Allowed Files

- `scripts/render_demo_preview.py`
- `tests/playable_test.sh`
- `artifacts/demo_commands.md`
- `docs/agent-runs/handoffs/visual-demo-agent.md`

## Goal

Keep the final demo preview dependency-free and derived only from the QEMU-produced frame dump.

## Required Gate

```bash
./evaluate.sh playable
```

## Report Format

- files changed
- preview artifacts produced
- command output
- known limits
