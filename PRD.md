# PRD: Hermes Multi-Agent Harness로 QEMU Toy OS에 Doom 구동하기

## 1. 제품명

**Codex × Hermes BareMetal Doom Experiment**

부제: **“AI 에이전트 팀이 검증 루프 안에서 OS core를 만들고 Doom-compatible 데모를 구동할 수 있는가?”**

---

## 2. 한 줄 요약

Hermes Agent를 루트 오케스트레이터로 사용해 여러 서브에이전트가 부트로더, 커널, 드라이버, 런타임, Doom 포팅을 분담하고, 모든 산출물을 `evaluate.sh`와 QEMU 부팅 테스트로 검증하는 멀티에이전트 실험/포트폴리오 프로젝트.

Hermes는 persistent memory, auto-generated skills, isolated subagents, sandbox backend 등을 주요 기능으로 내세우고 있고, 공식 문서상 subagent delegation, Docker/SSH/Modal 등 실행 backend, provider/model routing을 지원한다. 따라서 이 프로젝트에서는 Hermes를 “코더”가 아니라 **장기 과제 운영자 + 작업 분배자 + 검증 루프 관리자**로 사용한다. ([Hermes Agent][1])

---

## 3. 배경

최근 AI 개발 데모들의 핵심은 “모델 하나가 모든 걸 한 번에 만든다”가 아니라, **작업을 쪼개고, 실행하고, 실패 로그를 읽고, 다시 시도하는 에이전트 운영 체계**에 있다.

이 프로젝트는 그 문제의식을 OS/Doom이라는 고난도 데모에 적용한다. 단, 목표는 범용 OS가 아니라 **QEMU에서 부팅되고, 화면·입력·타이머·메모리·파일 추상화를 최소 구현해 Doom-compatible engine을 실행하는 toy OS**다. QEMU는 full system emulation을 제공하므로 OS 부팅과 장치 에뮬레이션을 반복 테스트하기에 적합하다. ([qemu.org][2])

Doom 실행은 `doomgeneric` 기반으로 접근한다. `doomgeneric`은 포팅을 쉽게 하기 위해 `DG_Init`, `DG_DrawFrame`, `DG_SleepMs`, `DG_GetTicksMs`, `DG_GetKey` 같은 소수의 플랫폼 함수를 구현하는 방식으로 설계되어 있다. ([GitHub][3]) 게임 데이터는 상용 WAD가 아니라 Freedoom을 사용한다. Freedoom은 Doom engine용 free/libre 콘텐츠를 제공하는 프로젝트다. ([Free content game using the Doom engine][4])

---

## 4. 문제 정의

LLM 에이전트는 단기 코드 생성에는 강하지만, OS 개발처럼 다음 조건이 겹치는 장기 과제에서 쉽게 무너진다.

1. 부트로더, 링커, 커널, 드라이버, 런타임, 애플리케이션 포팅이 강하게 얽혀 있다.
2. 실패가 자연어가 아니라 QEMU 로그, triple fault, 링커 에러, 인터럽트 미동작, 화면 미출력 같은 저수준 신호로 나타난다.
3. 부분 성공을 추적하지 않으면 같은 문제를 반복한다.
4. 여러 에이전트가 동시에 작업하면 파일 충돌, API 계약 불일치, 잘못된 리팩터링이 발생한다.
5. “돌아가는 것처럼 보이는 코드”와 “QEMU에서 실제로 부팅되는 코드”가 다르다.

따라서 제품의 핵심은 **AI가 코드를 많이 쓰는 것**이 아니라, **검증 가능한 작은 단위로 분해하고, 실패를 축적하고, 재시도 가능한 구조를 만드는 것**이다.

---

## 5. 목표

### Primary Goal

Hermes Agent 기반 멀티에이전트 하네스를 구축해, QEMU에서 부팅되는 toy OS 위에서 Doom-compatible 데모를 실행한다.

### Secondary Goals

이 프로젝트는 다음을 증명한다.

* Hermes를 장기 개발 과제의 오케스트레이터로 사용할 수 있는가.
* 서브에이전트별 책임 분리가 실제 실패율을 낮추는가.
* `evaluate.sh` 중심의 검증 게이트가 LLM hallucination을 줄이는가.
* OS/Doom 같은 복합 과제를 “에이전트 팀 운영 문제”로 다룰 수 있는가.
* 실패하더라도 어떤 지점에서 멀티에이전트가 깨지는지 분석 가능한 로그를 남길 수 있는가.

---

## 6. 비목표

이 프로젝트는 다음을 목표로 하지 않는다.

* 생산용 운영체제 개발
* POSIX 호환 OS 개발
* 멀티태스킹, 파일시스템, 네트워크, 사운드 완전 구현
* 상용 Doom WAD 사용
* 실기기 부팅
* 보안적으로 신뢰 가능한 OS 개발
* Hermes 자체의 성능 벤치마크 논문 작성

---

## 7. 대상 사용자

### 1차 사용자

**프로젝트 오너 / 실험자**

* Hermes Agent를 이용해 멀티에이전트 개발 실험을 수행하려는 개발자
* AI agent harness, KPEH, evaluator, 장기 작업 자동화에 관심 있는 사람
* 포트폴리오용 고난도 데모를 만들고 싶은 사람

### 2차 사용자

**관찰자 / 리뷰어**

* GitHub README를 보고 “AI agent가 정말 장기 개발을 수행했는가?”를 평가하는 사람
* 투자자, 채용 담당자, 연구자, 오픈소스 커뮤니티
* 에이전트 오케스트레이션의 실패/성공 사례를 찾는 사람

---

## 8. 핵심 제품 가설

### H1

하나의 대형 에이전트에게 “OS 만들고 Doom 돌려라”라고 지시하는 것보다, Hermes 루트 에이전트가 작업을 분해하고 서브에이전트에 좁은 책임을 주는 방식이 더 안정적이다.

### H2

모든 작업의 완료 조건을 `evaluate.sh` 통과로 제한하면, LLM이 만든 그럴듯한 미완성 코드를 줄일 수 있다.

### H3

`architecture.md`, `contracts/*.md`, `progress.md`, `failure_log.md`를 강제로 유지하면, 장기 과제에서 같은 실패를 반복하는 빈도가 줄어든다.

### H4

Doom 포팅은 OS 전체를 만드는 것보다 더 좋은 최종 데모다. 왜냐하면 Doom은 화면, 입력, 타이머, 메모리, 파일 데이터 로딩이라는 최소 OS 기능을 모두 압박하기 때문이다.

---

## 9. 성공 지표

### MVP 성공 기준

프로젝트는 다음 조건을 모두 만족하면 MVP 성공으로 본다.

1. `make build`가 커널 이미지를 생성한다.
2. `make run` 또는 `./evaluate.sh boot`가 QEMU에서 OS를 부팅한다.
3. QEMU serial log에 커널 시작 메시지가 출력된다.
4. 화면 출력 smoke test가 통과한다.
5. 키보드 입력 smoke test가 통과한다.
6. 타이머 tick smoke test가 통과한다.
7. `doomgeneric` main loop가 OS 위에서 진입한다.
8. Freedoom 또는 테스트 WAD를 사용해 첫 프레임 렌더링에 성공한다.
9. 최종 `./evaluate.sh all`이 PASS를 반환한다.
10. README에 사람이 재현 가능한 설치/실행 절차가 있다.

### Stretch 성공 기준

* QEMU 창에서 실제 플레이 가능
* 키 입력으로 이동/발사/메뉴 조작 가능
* 프레임레이트와 tick count 기록
* 실행 영상 또는 GIF 자동 캡처
* 실패 로그 기반 postmortem 작성
* Hermes subagent별 작업 이력 요약 자동 생성

---

## 10. 제품 범위

### MVP 범위

MVP는 다음만 포함한다.

* x86 또는 x86_64 QEMU 부팅
* GRUB 또는 Limine 기반 부트
* C/C++ 중심의 freestanding kernel
* VGA text mode 또는 framebuffer 출력
* PS/2 keyboard 또는 QEMU에서 안정적인 입력 경로
* PIT 또는 간단한 timer tick
* bump allocator 또는 매우 단순한 heap
* initrd 또는 내장 WAD blob
* doomgeneric glue layer
* serial log 기반 test harness
* Hermes subagent orchestration protocol

### 제외 범위

* 사운드
* 네트워크
* SMP
* preemptive multitasking
* 가상 메모리 고도화
* 파일시스템 완전 구현
* 마우스 입력
* 저장 기능
* 실제 하드웨어 부팅

---

## 11. 시스템 개요

```text
사용자
  |
  v
Hermes Root Agent
  |
  |-- boot_agent
  |-- kernel_agent
  |-- display_agent
  |-- input_agent
  |-- timer_agent
  |-- memory_agent
  |-- doom_port_agent
  |-- evaluator_agent
  |-- critic_agent
  |
  v
Git Repository
  |
  |-- architecture.md
  |-- progress.md
  |-- contracts/
  |-- kernel/
  |-- drivers/
  |-- runtime/
  |-- ports/doomgeneric/
  |-- tests/
  |-- evaluate.sh
  |
  v
QEMU
  |
  v
PASS / FAIL / Logs
```

---

## 12. 핵심 역할

### 12.1 Hermes Root Agent

책임:

* 전체 목표 유지
* 작업 분해
* 서브에이전트 생성
* 에이전트별 권한 제한
* 산출물 merge 판단
* `progress.md` 업데이트
* 실패 로그 기반 다음 액션 결정
* 성공 조건 확인

Root Agent는 코드를 직접 많이 쓰지 않는다. 주요 역할은 **작업 관리자, 시스템 설계자, 평가자**다.

---

### 12.2 boot_agent

책임:

* 부트로더 설정
* linker script
* kernel entry
* multiboot 또는 Limine protocol 정리
* QEMU boot smoke test

완료 조건:

```text
./evaluate.sh boot
```

PASS 기준:

* QEMU 실행
* serial에 `KERNEL_START` 출력
* triple fault 없음
* timeout 전 종료 또는 heartbeat 확인

---

### 12.3 display_agent

책임:

* VGA text mode 또는 framebuffer 출력
* pixel draw API
* double buffer가 필요하면 최소 구현
* Doom frame buffer와 OS framebuffer 연결

완료 조건:

```text
./evaluate.sh display
```

PASS 기준:

* 화면 또는 framebuffer checksum 확인
* serial에 `DISPLAY_OK` 출력

---

### 12.4 input_agent

책임:

* PS/2 keyboard 또는 QEMU-compatible keyboard path
* scancode 처리
* Doom key event queue 제공
* `DG_GetKey`와 연결

완료 조건:

```text
./evaluate.sh input
```

PASS 기준:

* QEMU에 테스트 키 입력 주입
* serial에 예상 key event 출력

---

### 12.5 timer_agent

책임:

* PIT 또는 timer tick 구현
* millisecond tick API 제공
* `DG_GetTicksMs`, `DG_SleepMs`와 연결

완료 조건:

```text
./evaluate.sh timer
```

PASS 기준:

* tick 증가 확인
* sleep 오차 허용 범위 내 확인

---

### 12.6 memory_agent

책임:

* freestanding 환경에서 allocator 구현
* `malloc/free` subset 또는 Doom용 memory zone 대응
* panic-safe allocation log

완료 조건:

```text
./evaluate.sh memory
```

PASS 기준:

* allocator smoke test
* Doom init 단계에서 allocation crash 없음

---

### 12.7 doom_port_agent

책임:

* doomgeneric 소스 통합
* OS platform glue 구현
* WAD 로딩 경로 구현
* 사운드 비활성화
* main loop 진입

`doomgeneric`은 포팅을 위해 몇 개의 플랫폼 함수를 구현하는 구조를 제공하므로, 이 agent의 핵심 작업은 `DG_DrawFrame`, `DG_GetTicksMs`, `DG_GetKey` 등을 OS API에 연결하는 것이다. ([GitHub][3])

완료 조건:

```text
./evaluate.sh doom
```

PASS 기준:

* Doom init 성공
* 첫 frame 렌더링
* serial에 `DOOM_FRAME_1_OK` 출력
* QEMU timeout 전 crash 없음

---

### 12.8 evaluator_agent

책임:

* `evaluate.sh` 관리
* QEMU 실행 옵션 관리
* 로그 파싱
* timeout 처리
* PASS/FAIL 기준 명확화
* 실패 재현 명령 제공

완료 조건:

```text
./evaluate.sh all
```

PASS 기준:

* 모든 개별 테스트 실행
* 실패 시 원인별 exit code 반환
* 사람이 읽을 수 있는 `artifacts/test_report.md` 생성

---

### 12.9 critic_agent

책임:

* 실패 로그 분석
* 원인 후보 정리
* 다음 작업자 추천
* 불필요한 대규모 리팩터링 차단
* API 계약 위반 탐지

완료 조건:

```text
cat artifacts/failure_analysis.md
```

PASS 기준:

* 실패 원인 1~3개 제시
* 관련 파일 명시
* 다음 수정 범위 제한
* “추측”과 “로그 기반 사실” 분리

---

## 13. 기능 요구사항

### FR-1. 프로젝트 초기화

시스템은 다음 파일 구조를 생성해야 한다.

```text
/
  README.md
  PRD.md
  architecture.md
  progress.md
  failure_log.md
  Makefile
  evaluate.sh

/contracts
  boot.md
  display.md
  input.md
  timer.md
  memory.md
  doom.md

/kernel
  entry.S
  kernel.c
  panic.c
  serial.c

/drivers
  display.c
  keyboard.c
  timer.c

/runtime
  string.c
  memory.c
  malloc.c

/ports
  /doomgeneric
    doomgeneric/
    doom_os_glue.c
    wad_loader.c

/tests
  boot_test.sh
  display_test.sh
  input_test.sh
  timer_test.sh
  doom_test.sh

/artifacts
  logs/
  screenshots/
  test_report.md
```

---

### FR-2. Hermes 작업 프로토콜

각 서브에이전트는 작업 시작 전 다음 파일을 읽어야 한다.

```text
PRD.md
architecture.md
contracts/<own_module>.md
progress.md
failure_log.md
```

각 서브에이전트는 작업 종료 전 다음을 남겨야 한다.

```text
- 수정한 파일 목록
- 실행한 테스트
- PASS/FAIL 결과
- 다음 agent가 알아야 할 제약
- 실패 시 재현 명령
```

---

### FR-3. 권한 제한

각 서브에이전트는 자기 모듈 외 파일을 수정할 수 없다.

예:

```text
input_agent 수정 허용:
- drivers/keyboard.c
- contracts/input.md
- tests/input_test.sh
- ports/doomgeneric/doom_os_glue_input.c

input_agent 수정 금지:
- kernel/memory.c
- linker.ld
- drivers/display.c
```

예외는 Root Agent가 명시적으로 승인한 경우만 허용한다.

---

### FR-4. Build/Test Loop

모든 구현은 다음 루프를 따른다.

```text
1. 변경
2. make build
3. ./evaluate.sh <target>
4. 실패 로그 저장
5. critic_agent 분석
6. 같은 agent 또는 다음 agent에게 제한된 수정 요청
```

완료 선언은 자연어 보고가 아니라 `evaluate.sh` 결과로만 판단한다.

---

### FR-5. QEMU 실행

시스템은 QEMU를 사용해 커널을 실행해야 한다. QEMU는 full system emulation 문서를 제공하며, 이 프로젝트에서는 OS-level 부팅과 장치 테스트를 자동화하는 실행 환경으로 사용한다. ([qemu.org][2])

기본 실행 명령 예시는 다음과 같다.

```bash
qemu-system-x86_64 \
  -kernel build/kernel.elf \
  -serial stdio \
  -display gtk \
  -no-reboot \
  -no-shutdown
```

부트로더 사용 시 다음처럼 변경될 수 있다.

```bash
qemu-system-x86_64 \
  -cdrom build/os.iso \
  -serial stdio \
  -display gtk \
  -no-reboot \
  -no-shutdown
```

---

### FR-6. DoomGeneric 통합

Doom 포팅은 `doomgeneric` 기반으로 진행한다. `doomgeneric`은 플랫폼별로 몇 개의 함수만 구현해 포팅할 수 있도록 설계되어 있으며, WAD 파일이 필요하다. ([GitHub][3])

필수 glue API:

```c
void DG_Init(void);
void DG_DrawFrame(void);
void DG_SleepMs(uint32_t ms);
uint32_t DG_GetTicksMs(void);
int DG_GetKey(int* pressed, unsigned char* doomKey);
void DG_SetWindowTitle(const char* title);
```

MVP에서는 `DG_SetWindowTitle`과 sound는 no-op으로 처리한다.

---

### FR-7. Game Data

상용 Doom WAD를 repo에 포함하지 않는다. 기본 경로는 Freedoom WAD 또는 작은 테스트 WAD를 사용한다. Freedoom은 Doom engine용 free/libre game content 제공을 목표로 하는 프로젝트다. ([Free content game using the Doom engine][4])

정책:

```text
- repo에 상용 WAD 포함 금지
- README에 상용 WAD 다운로드 안내 금지
- Freedoom 사용 경로 명시
- WAD 파일은 /assets 외부 또는 gitignored 경로에 배치
```

---

### FR-8. 결과물 기록

각 테스트 실행 후 다음이 생성되어야 한다.

```text
/artifacts/logs/qemu_<target>.log
/artifacts/test_report.md
/artifacts/failure_analysis.md
```

최종 성공 시 다음을 생성한다.

```text
/artifacts/final_report.md
/artifacts/demo_commands.md
/artifacts/screenshot.png 또는 demo.gif
```

---

## 14. 비기능 요구사항

### NFR-1. 재현성

새로운 환경에서 다음 명령으로 재현 가능해야 한다.

```bash
git clone <repo>
cd <repo>
./scripts/setup.sh
./evaluate.sh all
```

---

### NFR-2. 안전성

Hermes 공식 설정 문서에 따르면 Docker backend에서 parallel subagent가 같은 long-lived container를 공유할 수 있고, 동시에 같은 경로를 수정하면 충돌할 수 있다. 따라서 이 프로젝트는 서브에이전트별 workspace 또는 per-task image override를 기본 원칙으로 둔다. ([GitHub][5])

보안 원칙:

```text
- 개인 파일 없는 전용 workspace 사용
- API key 없는 빌드 컨테이너 사용
- repo 외부 write 금지
- network는 dependency fetch 단계 이후 차단 가능해야 함
- memory write는 수동 승인
- YOLO mode 금지
- MCP/tool whitelist 적용
```

---

### NFR-3. 관측 가능성

모든 agent 작업은 다음 단위로 기록한다.

```text
agent_name
task_id
input_contract
modified_files
commands_run
test_result
failure_summary
next_recommendation
```

---

### NFR-4. 최소 리팩터링

서브에이전트는 실패 해결을 위해 전체 구조를 갈아엎을 수 없다. 리팩터링은 Root Agent 승인 하에만 가능하다.

---

### NFR-5. 라이선스 준수

* Doom engine/doomgeneric 관련 라이선스 확인
* Freedoom asset 라이선스 확인
* 상용 WAD 제외
* README에 라이선스 표기

---

## 15. MVP 마일스톤

### Milestone 0: Repo + Harness

목표:

```text
- repo 구조 생성
- PRD.md, architecture.md, contracts 생성
- Makefile 기본화
- evaluate.sh skeleton 생성
```

성공 기준:

```bash
./evaluate.sh sanity
```

출력:

```text
SANITY_OK
```

---

### Milestone 1: Boot

목표:

```text
- QEMU 부팅
- kernel entry 진입
- serial 출력
```

성공 기준:

```bash
./evaluate.sh boot
```

출력:

```text
KERNEL_START
BOOT_OK
```

---

### Milestone 2: Display

목표:

```text
- VGA text 또는 framebuffer 출력
- pixel/text API 구현
```

성공 기준:

```bash
./evaluate.sh display
```

출력:

```text
DISPLAY_OK
```

---

### Milestone 3: Input + Timer

목표:

```text
- keyboard event queue
- timer tick
- sleep/tick API
```

성공 기준:

```bash
./evaluate.sh input
./evaluate.sh timer
```

출력:

```text
INPUT_OK
TIMER_OK
```

---

### Milestone 4: Runtime

목표:

```text
- string/memory 함수
- allocator
- panic/logging
```

성공 기준:

```bash
./evaluate.sh runtime
```

출력:

```text
RUNTIME_OK
```

---

### Milestone 5: DoomGeneric Port

목표:

```text
- doomgeneric import
- OS glue 구현
- WAD loader
- sound disabled
```

성공 기준:

```bash
./evaluate.sh doom-init
```

출력:

```text
DOOM_INIT_OK
```

---

### Milestone 6: First Frame

목표:

```text
- Doom frame buffer → OS framebuffer
- 첫 프레임 렌더링
```

성공 기준:

```bash
./evaluate.sh doom-frame
```

출력:

```text
DOOM_FRAME_1_OK
```

---

### Milestone 7: Playable Demo

목표:

```text
- keyboard mapping
- game loop stable
- QEMU에서 사람이 조작 가능
```

성공 기준:

```bash
./evaluate.sh all
```

출력:

```text
ALL_PASS
```

---

## 16. Agent Prompt Template

### Root Agent Prompt

```text
You are the root orchestrator for Codex × Hermes BareMetal Doom Experiment.

Your job is not to write all code directly.
Your job is to:
1. read PRD.md, architecture.md, progress.md, and failure_log.md
2. split work into narrow subagent tasks
3. enforce module boundaries
4. require evaluate.sh results before accepting work
5. update progress.md after each completed task
6. prevent broad rewrites unless explicitly necessary

Completion is defined only by evaluate.sh PASS results.
Never mark a task done based on explanation alone.
```

---

### Subagent Prompt

```text
You are <agent_name>.

Scope:
- You may modify only the files listed below:
  <allowed_files>

Required reading:
- PRD.md
- architecture.md
- contracts/<module>.md
- progress.md
- failure_log.md

Task:
<task_description>

Rules:
- Do not modify unrelated modules.
- Do not change public contracts unless instructed.
- Run make build before running tests.
- Run ./evaluate.sh <target>.
- If the test fails, inspect logs and make the smallest fix.
- At the end, write a report with:
  1. files changed
  2. commands run
  3. test result
  4. remaining risks
  5. next recommended task
```

---

### Critic Agent Prompt

```text
You are the critic agent.

Your job is to analyze failures, not to rewrite code.

Inputs:
- artifacts/logs/*.log
- failure_log.md
- latest git diff
- contracts/*.md

Output:
- observed facts from logs
- likely root causes
- files probably involved
- smallest next fix
- agent best suited for the fix

Do not invent facts.
Separate evidence from hypothesis.
```

---

## 17. API 계약 초안

### Display Contract

```c
void display_init(void);
void display_clear(uint32_t color);
void display_put_pixel(int x, int y, uint32_t color);
void display_blit_8bit_palette(
    const uint8_t* src,
    const uint32_t* palette,
    int width,
    int height
);
void display_present(void);
```

---

### Input Contract

```c
typedef struct {
    int pressed;
    unsigned char doom_key;
} input_event_t;

void input_init(void);
int input_poll(input_event_t* event);
```

---

### Timer Contract

```c
void timer_init(void);
uint32_t timer_ticks_ms(void);
void timer_sleep_ms(uint32_t ms);
```

---

### Memory Contract

```c
void memory_init(void* start, size_t size);
void* kmalloc(size_t size);
void kfree(void* ptr);
void* kcalloc(size_t count, size_t size);
```

MVP에서는 `kfree`가 no-op이어도 된다. 단, 문서에 명시해야 한다.

---

### Doom Glue Contract

```c
void doom_os_init(void);
void doom_os_draw_frame(const uint8_t* screen);
uint32_t doom_os_get_ticks_ms(void);
void doom_os_sleep_ms(uint32_t ms);
int doom_os_get_key(int* pressed, unsigned char* key);
```

---

## 18. 평가 스크립트 설계

`evaluate.sh`는 다음 인터페이스를 가진다.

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

예상 구현:

```bash
#!/usr/bin/env bash
set -euo pipefail

TARGET="${1:-all}"

case "$TARGET" in
  sanity)
    test -f Makefile
    test -f architecture.md
    echo "SANITY_OK"
    ;;

  build)
    make clean
    make build
    echo "BUILD_OK"
    ;;

  boot)
    make build
    timeout 20s qemu-system-x86_64 \
      -cdrom build/os.iso \
      -serial stdio \
      -display none \
      -no-reboot \
      -no-shutdown \
      > artifacts/logs/boot.log 2>&1 || true

    grep -q "BOOT_OK" artifacts/logs/boot.log
    echo "BOOT_TEST_PASS"
    ;;

  all)
    "$0" sanity
    "$0" build
    "$0" boot
    "$0" display
    "$0" input
    "$0" timer
    "$0" runtime
    "$0" doom-init
    "$0" doom-frame
    echo "ALL_PASS"
    ;;

  *)
    echo "Unknown target: $TARGET"
    exit 2
    ;;
esac
```

---

## 19. 리스크와 대응

| 리스크                 | 설명                                    | 대응                                    |
| ------------------- | ------------------------------------- | ------------------------------------- |
| 부팅 단계 장기 정체         | linker/boot protocol 문제로 커널 진입 실패     | GRUB 또는 Limine 사용 허용                  |
| 서브에이전트 충돌           | 여러 agent가 같은 파일 수정                    | 모듈별 allowed files 강제                  |
| QEMU 테스트 불안정        | timeout, display, serial 파싱 문제        | serial-first 테스트 설계                   |
| Doom 포팅 과도한 복잡도     | libc, file I/O, memory 요구 증가          | doomgeneric + no sound + embedded WAD |
| 입력 구현 지연            | PS/2 scancode 처리 실패                   | 초기에는 demo loop 자동 입력 허용               |
| asset/license 문제    | 상용 WAD 포함 위험                          | Freedoom 또는 테스트 WAD만 사용               |
| Hermes container 충돌 | parallel subagent가 같은 container 공유 가능 | per-task workspace/image 사용           |
| 에이전트 hallucination  | PASS 없이 완료 주장                         | evaluate.sh 통과만 완료 인정                 |

---

## 20. 운영 원칙

이 프로젝트의 운영 원칙은 다음이다.

```text
1. 작은 성공을 먼저 만든다.
2. 모든 성공은 테스트로 증명한다.
3. 모든 실패는 로그로 저장한다.
4. agent는 자기 영역 밖을 고치지 않는다.
5. Root Agent는 코더보다 운영자에 가깝다.
6. Doom은 최종 데모이지 첫 목표가 아니다.
7. 실패도 결과물이다.
```

---

## 21. README용 포지셔닝 문구

```text
Codex × Hermes BareMetal Doom Experiment is an experiment in long-horizon multi-agent software engineering.

Instead of asking one coding agent to "build an OS", the project uses Hermes Agent as an orchestrator that delegates narrow, testable tasks to isolated subagents. The system builds a minimal QEMU-bootable toy OS and attempts to port doomgeneric on top of it using a strict evaluation loop.

The core claim is not that AI can magically create an operating system.
The core claim is that agent teams need contracts, sandboxes, logs, and executable tests to make progress on complex systems.
```

한국어 버전:

```text
Codex × Hermes BareMetal Doom Experiment는 장기 멀티에이전트 소프트웨어 개발 실험입니다.

하나의 코딩 에이전트에게 “OS를 만들어라”라고 지시하는 대신, Hermes Agent를 오케스트레이터로 두고 좁고 검증 가능한 작업을 서브에이전트에 위임합니다. 시스템은 QEMU에서 부팅되는 toy OS를 만들고, 그 위에 doomgeneric을 포팅하는 것을 목표로 합니다.

핵심 주장은 “AI가 마법처럼 OS를 만든다”가 아닙니다.
핵심 주장은 복잡한 시스템 개발에서 에이전트 팀에는 계약, 샌드박스, 로그, 실행 가능한 테스트가 필요하다는 것입니다.
```

---

## 22. 최종 산출물

MVP 완료 시 산출물은 다음이다.

```text
1. GitHub repo
2. PRD.md
3. architecture.md
4. contracts/*.md
5. evaluate.sh
6. QEMU bootable toy OS
7. doomgeneric port glue
8. Freedoom/test WAD 실행 절차
9. demo screenshot 또는 GIF
10. final_report.md
11. failure_postmortem.md
```

---

## 23. 다음 액션

바로 시작하려면 첫 커밋은 이렇게 잡으면 됩니다.

```text
commit 1: scaffold repo and evaluation harness
commit 2: add architecture and contracts
commit 3: implement QEMU boot smoke test
commit 4: add Hermes subagent task templates
commit 5: start boot_agent
```

첫 번째 Hermes 지시는 이렇게 주는 게 좋습니다.

```text
Read PRD.md and create the initial repository scaffold.

Do not implement the OS yet.
Create:
- architecture.md
- progress.md
- failure_log.md
- contracts/*.md
- Makefile skeleton
- evaluate.sh skeleton
- agent task templates

Then run:
./evaluate.sh sanity

Only report success if the sanity test passes.
```

[1]: https://hermes-agent.nousresearch.com/ "Hermes Agent — The Agent That Grows With You | Nous Research"
[2]: https://www.qemu.org/docs/master/system/index.html "System Emulation — QEMU  documentation"
[3]: https://github.com/ozkl/doomgeneric "GitHub - ozkl/doomgeneric: Easily portable doom · GitHub"
[4]: https://freedoom.github.io/ "Freedoom — Home"
[5]: https://github.com/NousResearch/hermes-agent/blob/main/website/docs/user-guide/configuration.md "hermes-agent/website/docs/user-guide/configuration.md at main · NousResearch/hermes-agent · GitHub"
