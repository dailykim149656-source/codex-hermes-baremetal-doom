# Visual Demo Agent Handoff

Role: make the final demo easier to inspect without adding dependencies or weakening the QEMU gate.

## Implementation Boundary

- Source evidence remains `artifacts/logs/playable.log`.
- Raw frame output remains `artifacts/screenshots/demo.ppm`.
- Preview output is generated from the PPM using `scripts/render_demo_preview.py`.

## Deliverables

- `scripts/render_demo_preview.py` converts raw PPM to PNG using only Python standard-library modules.
- `artifacts/screenshots/demo.png` is a browser-friendly still frame.
- `artifacts/screenshots/demo.html` embeds the PNG and labels the source command.
- `artifacts/demo_commands.md` lists the final gate and primary artifacts.

## Acceptance Criteria

```bash
./evaluate.sh playable
file artifacts/screenshots/demo.png
test -f artifacts/screenshots/demo.html
```

The preview must be derived from the QEMU-produced frame dump, not from a hand-authored image.
