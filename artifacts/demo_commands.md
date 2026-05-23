# Demo Commands

## Full regression

```bash
./scripts/check_deps.sh
./evaluate.sh all
```

Expected final marker: `ALL_PASS`.

## Final playable demo only

```bash
./evaluate.sh playable
```

Expected marker: `PLAYABLE_OK`.

## Regenerate visible preview

```bash
make visible-demo
```

Then open `artifacts/screenshots/demo.html`.

## Primary generated artifacts

- `artifacts/logs/playable.log`
- `artifacts/logs/all.log`
- `artifacts/screenshots/demo.ppm`
- `artifacts/screenshots/demo.png`
- `artifacts/screenshots/demo.html`
- `artifacts/final_report.md`
- `artifacts/test_report.md`

## Notes

- The preview is generated from a QEMU serial frame dump, not from a hand-authored screenshot.
- Freedoom assets are downloaded into ignored local artifact storage.
- Do not add commercial Doom WADs to the repository.
