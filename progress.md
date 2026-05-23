# Progress

## Milestone 0: Repo + Harness

Status: in progress

Completed:

- Created repository scaffold.
- Added PRD-derived architecture, contracts, task templates, Makefile skeleton, and evaluation harness.
- Added `./evaluate.sh sanity` as the first executable gate.

Next:

- Decide boot protocol: GRUB vs Limine.
- Implement a minimal kernel entry and serial output.
- Make `./evaluate.sh build` produce a bootable artifact.
- Make `./evaluate.sh boot` verify a QEMU serial log marker.
