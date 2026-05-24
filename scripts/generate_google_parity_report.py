#!/usr/bin/env python3
import json
import pathlib
import sys


def has_marker(root: pathlib.Path, rel: str, marker: str) -> bool:
    path = root / rel
    return path.is_file() and marker in path.read_text(errors="ignore")


def file_nonempty(root: pathlib.Path, rel: str) -> bool:
    path = root / rel
    return path.is_file() and path.stat().st_size > 0


def score_item(ok: bool, points: int) -> int:
    return points if ok else 0


def main() -> int:
    if len(sys.argv) != 2:
        print("usage: generate_google_parity_report.py <repo-root>", file=sys.stderr)
        return 2

    root = pathlib.Path(sys.argv[1])
    report_path = root / "artifacts/google_parity_report.md"
    score_path = root / "artifacts/google_parity_score.json"

    checks = {
        "all_pass": has_marker(root, "artifacts/logs/all.log", "ALL_PASS")
        or has_marker(root, "artifacts/logs/all.log", "ALL_GATES_PASS"),
        "playable": has_marker(root, "artifacts/logs/playable.log", "PLAYABLE_OK"),
        "live_display": has_marker(root, "artifacts/logs/live-display.log", "LIVE_DISPLAY_OK"),
        "public_demo": has_marker(root, "artifacts/logs/public-demo.log", "PUBLIC_DEMO_OK"),
        "swarm_evidence": has_marker(root, "artifacts/logs/swarm-evidence.log", "SWARM_EVIDENCE_OK"),
        "memory_map": has_marker(root, "artifacts/logs/memory-map.log", "MEMORY_MAP_OK"),
        "memory_heap": has_marker(root, "artifacts/logs/memory-heap.log", "MEMORY_HEAP_OK"),
        "paging": has_marker(root, "artifacts/logs/paging.log", "PAGING_OK"),
        "physical_allocator": has_marker(root, "artifacts/logs/physical-allocator.log", "PHYS_ALLOC_OK"),
        "persistent_save": has_marker(
            root, "artifacts/logs/persistent-save.log", "PERSIST_SAVE_PERSISTED_ACROSS_BOOT_OK"
        ),
        "file_layer": has_marker(root, "artifacts/logs/file-layer.log", "FILE_LAYER_OK"),
        "irq": has_marker(root, "artifacts/logs/irq.log", "IRQ_OK"),
        "irq_doom": has_marker(root, "artifacts/logs/irq-doom.log", "DOOM_IRQ_OK"),
        "demo_png": file_nonempty(root, "artifacts/screenshots/demo.png"),
        "live_display_png": file_nonempty(root, "artifacts/screenshots/live-display.png"),
        "public_report": file_nonempty(root, "artifacts/public_demo_report.md"),
        "agent_metrics": file_nonempty(root, "artifacts/agent_metrics.json"),
        "video_capture": has_marker(root, "artifacts/logs/video-capture-demo.log", "VIDEO_CAPTURE_DEMO_OK"),
        "demo_gif": file_nonempty(root, "artifacts/videos/demo.gif"),
        "video_report": file_nonempty(root, "artifacts/video_capture_report.md"),
        "real_agent_swarm_run": has_marker(
            root, "artifacts/logs/real-agent-swarm-run.log", "REAL_AGENT_SWARM_RUN_OK"
        ),
        "real_agent_swarm_metrics": file_nonempty(root, "artifacts/real_agent_swarm_metrics.json"),
    }

    os_depth_missing = []
    if not checks["paging"]:
        os_depth_missing.append("paging")
    if not checks["physical_allocator"]:
        os_depth_missing.append("physical page allocator")
    if not checks["persistent_save"]:
        os_depth_missing.append("persistent filesystem/save")

    dimensions = [
        {
            "name": "reproducible_qemu_doom_demo",
            "score": score_item(checks["playable"], 12)
            + score_item(checks["live_display"], 8)
            + score_item(checks["demo_png"], 3)
            + score_item(checks["live_display_png"], 2),
            "max": 25,
            "evidence": ["playable", "live-display", "demo/live-display artifacts"],
        },
        {
            "name": "os_depth",
            "score": score_item(checks["memory_map"], 5)
            + score_item(checks["memory_heap"], 5)
            + score_item(checks["paging"], 5)
            + score_item(checks["physical_allocator"], 3)
            + score_item(checks["persistent_save"], 2)
            + score_item(checks["file_layer"], 4)
            + score_item(checks["irq"], 3)
            + score_item(checks["irq_doom"], 3),
            "max": 30,
            "evidence": [
                "memory-map",
                "memory-heap",
                "paging",
                "physical-allocator",
                "persistent-save",
                "file-layer",
                "irq",
                "irq-doom",
            ],
            "missing": os_depth_missing,
        },
        {
            "name": "agentic_orchestration_evidence",
            "score": score_item(checks["swarm_evidence"], 8)
            + score_item(checks["agent_metrics"], 4)
            + score_item(checks["real_agent_swarm_run"], 6),
            "max": 20,
            "evidence": ["swarm-evidence", "agent metrics artifact", "real Codex-native subagent run"],
            "missing": [
                item
                for item, missing in [
                    ("real Codex-native subagent run", not checks["real_agent_swarm_run"]),
                    ("Google-scale 93-agent count", True),
                    ("exported token/cost metrics", True),
                ]
                if missing
            ],
        },
        {
            "name": "public_reproducibility",
            "score": score_item(checks["public_demo"], 8)
            + score_item(checks["public_report"], 4)
            + score_item(checks["all_pass"], 3),
            "max": 15,
            "evidence": ["public-demo", "public report", "all"],
        },
        {
            "name": "stage_polish",
            "score": (2 if checks["public_demo"] else 0)
            + score_item(checks["video_capture"], 2)
            + score_item(checks["demo_gif"], 2),
            "max": 10,
            "evidence": ["one-command report", "QEMU/VNC animated GIF capture"],
            "missing": [
                item
                for item, missing in [
                    ("QEMU/VNC video/GIF capture", not (checks["video_capture"] and checks["demo_gif"])),
                    ("human-playable polished window flow", True),
                    ("real hardware or richer graphics path", True),
                ]
                if missing
            ],
        },
    ]

    total = sum(item["score"] for item in dimensions)
    max_score = sum(item["max"] for item in dimensions)
    parity_achieved = total >= 90 and all(
        key in checks and checks[key]
        for key in [
            "all_pass",
            "playable",
            "live_display",
            "public_demo",
            "swarm_evidence",
            "paging",
            "physical_allocator",
            "persistent_save",
            "video_capture",
            "real_agent_swarm_run",
        ]
    )

    next_gates = []
    if not checks["all_pass"]:
        next_gates.append("all")
    if not checks["paging"]:
        next_gates.append("paging")
    if not checks["physical_allocator"]:
        next_gates.append("physical-allocator")
    if not checks["persistent_save"]:
        next_gates.append("persistent-save")
    if not (checks["video_capture"] and checks["demo_gif"]):
        next_gates.append("video-capture-demo")
    if not checks["real_agent_swarm_run"]:
        next_gates.append("real-agent-swarm-run")

    score = {
        "schema_version": 1,
        "audit_id": "google-demo-parity-audit",
        "score": total,
        "max_score": max_score,
        "percent": round(total * 100 / max_score, 1),
        "parity_achieved": parity_achieved,
        "checks": checks,
        "dimensions": dimensions,
        "next_gates": next_gates,
        "claim_boundary": (
            "Project-defined Google-demo parity threshold reached; retain caveats for agent scale, production OS, and live-stage polish."
            if parity_achieved
            else "Do not claim Google-demo parity until parity_achieved is true and supporting gates are green."
        ),
    }
    score_path.write_text(json.dumps(score, indent=2) + "\n", encoding="utf-8")

    lines = [
        "# Google-demo Parity Audit",
        "",
        f"Score: {total}/{max_score} ({score['percent']}%)",
        f"parity_achieved: {str(parity_achieved).lower()}",
        "",
        "## Interpretation",
        "",
        (
            "The project has reached the repository's evaluator-backed Google-demo parity threshold."
            if parity_achieved
            else "The project is a strong evaluator-backed QEMU/Freedoom OS-Doom reproduction, but it is not yet Google-demo parity."
        ),
        "Remaining caveat: this is not a Google-scale 93-agent run, production OS, real-hardware video proof, or polished live stage recording.",
        "",
        "## Dimension Scores",
        "",
    ]
    for item in dimensions:
        lines.append(f"- {item['name']}: {item['score']}/{item['max']}")
        if item.get("missing"):
            lines.append(f"  Missing: {', '.join(item['missing'])}")

    lines.extend([
        "",
        "## Next Gates",
        "",
    ])
    if next_gates:
        for gate in next_gates:
            lines.append(f"- `{gate}`")
    else:
        lines.append("- none")

    lines.extend([
        "",
        "## Claim Boundary",
        "",
        (
            "Allowed: evaluator-backed Google-demo parity threshold for this QEMU/Freedoom OS-Doom reproduction."
            if parity_achieved
            else "Allowed: evaluator-backed QEMU/Freedoom OS-Doom reproduction with public artifacts."
        ),
        "Not allowed: Google-scale 93-agent count claim, production OS claim, real-hardware proof claim, or polished stage-demo recording claim.",
    ])
    report_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
