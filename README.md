# Hermes OS-Doom Harness

Hermes OS-Doom Harness는 장기 멀티에이전트 소프트웨어 개발 실험입니다.

하나의 코딩 에이전트에게 “OS를 만들어라”라고 지시하는 대신, Hermes Agent를 오케스트레이터로 두고 좁고 검증 가능한 작업을 서브에이전트에 위임합니다. 시스템은 QEMU에서 부팅되는 toy OS를 만들고, 그 위에 doomgeneric을 포팅하는 것을 목표로 합니다.

핵심 주장은 “AI가 마법처럼 OS를 만든다”가 아닙니다. 핵심 주장은 복잡한 시스템 개발에서 에이전트 팀에는 계약, 샌드박스, 로그, 실행 가능한 테스트가 필요하다는 것입니다.

## Current status

Milestone 0 scaffold only. OS implementation has not started.

## Quick start

```bash
./evaluate.sh sanity
```

Expected result:

```text
SANITY_OK
```

## Planned evaluation targets

```bash
./evaluate.sh sanity
./evaluate.sh build
./evaluate.sh boot
./evaluate.sh display
./evaluate.sh input
./evaluate.sh timer
./evaluate.sh runtime
./evaluate.sh doom-init
./evaluate.sh doom-frame
./evaluate.sh all
```

Only `sanity` is expected to pass at scaffold stage.

## Project layout

- `PRD.md` — product requirements and milestones
- `architecture.md` — evolving technical architecture
- `contracts/` — subagent-owned module contracts
- `progress.md` — status log and completed verification
- `failure_log.md` — reproducible failures and analysis
- `evaluate.sh` — single entrypoint for validation
- `agents/templates/` — prompts and handoff templates for Hermes subagents
