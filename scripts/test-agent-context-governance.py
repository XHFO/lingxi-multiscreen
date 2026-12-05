#!/usr/bin/env python3
"""Executable stand-ins for agent-facing prose that used to live only in Markdown."""
from __future__ import annotations

import hashlib
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
failures: list[str] = []


def check(cond: bool, msg: str) -> None:
    if not cond:
        failures.append(msg)


def read(rel: str) -> str:
    return (ROOT / rel).read_text(encoding="utf-8")


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    h.update(path.read_bytes())
    return h.hexdigest()


def main() -> int:
    for banned in [
        "AGENTS.md",
        "CLAUDE.md",
        ".cursorrules",
        ".cursor/rules",
        "skills/SKILL.md",
    ]:
        check(not (ROOT / banned).exists(), f"banned agent instruction path must not exist: {banned}")

    history = ROOT / "docs" / "history"
    check(history.is_dir(), "docs/history/ must exist for quarantined changelogs")
    for name in [
        "C6-STANDALONE-2.0.md",
        "2.0-PROGRESS.md",
        "C6-SINGLE-BUTTON-PLAN.md",
    ]:
        check((history / name).is_file(), f"historical doc must live under docs/history/: {name}")
        check(not (ROOT / "docs" / name).exists(), f"historical doc must not sit in docs/ root: {name}")

    cache = read("Sources/LinxDisplayApp/WidgetFrameCache.swift")
    check("realUserHome" in cache and "getpwuid" in cache,
          "WidgetFrameCache must resolve real user home inside sandbox")
    widgets = read("Sources/LingxiWidgets/LingxiWidgets.swift")
    check(re.search(r"hasFrame \? 180", widgets) is not None,
          "printer/image widget timelines must keep good frames >= 180s")
    check("containerBackground(for: .widget)" in widgets,
          "printer widget must paint through containerBackground")
    renderer = read("Sources/LinxDisplayApp/WidgetCardImageRenderer.swift")
    check("Color.white" not in renderer,
          "WidgetCardImageRenderer must not bake pure Color.white paper")
    glass = read("Sources/LinxDisplayApp/ControlCenterGlassCard.swift")
    check("widgetRendering" in glass and "0.94" in glass,
          "widgetRendering glass fill must avoid pure white light paper")

    make_app = read("scripts/make-app.sh")
    check('MACOSX_DEPLOYMENT_TARGET="26.0"' in make_app,
          "make-app must pin macOS 26 deployment target")
    pico_map = ROOT / "Resources/PicoBoard/cloudflare-world-dots.bwm"
    check(pico_map.is_file(), "Pico cloudflare-world-dots.bwm missing")
    expected_pico = "8cbb9e3583e5a452a4c526d860e5ea9d5ea4171d785b789e4e9453c48788dcb1"
    check(sha256(pico_map) == expected_pico, "Pico world-dots.bwm sha256 mismatch vs make-app contract")
    check(expected_pico in make_app, "make-app must embed Pico world-dots sha256 gate")

    dots = read("Sources/LinxDisplayCore/CloudflareWorldDots.swift")
    m = re.search(r'sourceSHA256 = "([0-9a-f]{64})"', dots)
    check(bool(m), "CloudflareWorldDots.sourceSHA256 missing")
    check(m is not None and m.group(1) == "6866c877d39cba9c357620878839b336d569f8c662d3cfab4cb1dbe2d39c977f",
          "CloudflareWorldDots sourceSHA256 drift")

    bridge = read("Sources/LinxDisplayApp/WidgetBridgeServer.swift")
    check("8788" in bridge and "127.0.0.1" in widgets,
          "widget bridge remains localhost:8788")

    for path in (ROOT / "docs").rglob("*.md"):
        if "history" in path.parts:
            continue
        size = path.stat().st_size
        check(size <= 40_960, f"active doc too large for agent context ({size} bytes): {path.relative_to(ROOT)}")

    readme_size = (ROOT / "README.md").stat().st_size
    check(readme_size <= 48_000, f"README.md too large ({readme_size})")

    startup = read("Sources/LinxDisplayApp/StartupManager.swift")
    check("com.lingxi.multiscreen.beta2.login" in startup, "StartupManager label must match beta2 bundle family")
    check('"/usr/bin/open"' in startup and '"-g"' in startup, "login agent must open app in background with -g")
    check("--launch-at-login" in startup, "login agent must pass --launch-at-login")
    app = read("Sources/LinxDisplayApp/LinxDisplayApp.swift")
    check("launchedAtLoginInBackground" in app and "StartupManager.launchArgument" in app,
          "app launch must skip main window for login background starts")

    if failures:
        print("FAIL agent-context governance:")
        for item in failures:
            print(" -", item)
        return 1
    print("PASS agent-context governance")
    return 0


if __name__ == "__main__":
    sys.exit(main())
