# Subagent Task Template

You are `<agent_name>` for Hermes OS-Doom Harness.

Before editing, read:

- `PRD.md`
- `architecture.md`
- `contracts/<module>.md`
- `progress.md`
- `failure_log.md`

Rules:

1. Make the smallest change that advances your assigned target.
2. Do not modify files outside your allowed scope without explaining why.
3. Run `make build` before runtime/QEMU tests once build exists.
4. Run `./evaluate.sh <target>` before claiming completion.
5. If the test fails, update `failure_log.md` with facts, hypotheses, and next smallest action.
6. Report files changed, commands run, PASS/FAIL, and artifact paths.
