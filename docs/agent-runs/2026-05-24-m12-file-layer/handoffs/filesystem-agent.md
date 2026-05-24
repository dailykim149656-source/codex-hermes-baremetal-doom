# Filesystem Agent Handoff

## Implementation Notes

- `embedded_file.c` owns a read-only `hermes.cfg`.
- `embedded_file.c` owns a volatile in-memory `doomsav0.dsg` save slot.
- `libc.c` routes supported embedded/volatile paths through `fopen`, `fread`, `fwrite`, `fseek`, `stat`, and `access`.
- Unsupported write paths still fall back to the previous sink behavior.
- WAD reads remain on the existing Freedoom WAD provider path.

## Boundaries

- Save data is volatile within one boot only.
- There is no directory model, block layer, persistence, or host filesystem passthrough.
- This does not yet drive upstream Doom's actual savegame UX.

## Risks

- Any future `libc.c` expansion should keep `hardening` and the full Doom QEMU link/demo gates green.
- Persistent saves should get their own explicit contract and gate; do not quietly upgrade this test double into a persistence claim.
