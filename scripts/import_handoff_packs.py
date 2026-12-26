#!/usr/bin/env python3
"""
Batch importer & 12-key validator for FretBox handoff phrase packs.

Automatically discovers:
  - handoff/curated_licks_pack.json
  - handoff/pack_*.json
  - handoff/bassline108_*.json

Validates ID uniqueness, note-sequence deduplication, template syntax,
optional chordProgression DTOs, and 0...22 fret bounds across all 12 keys,
then safely merges into:
  - Sources/FretBoxCore/Resources/licks_single.json
  - Sources/FretBoxCore/Resources/licks_overlay.json
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HANDOFF_DIR = ROOT / "handoff"
RES_DIR = ROOT / "Sources/FretBoxCore/Resources"
SINGLE_PATH = RES_DIR / "licks_single.json"
OVERLAY_PATH = RES_DIR / "licks_overlay.json"

TOKEN_RE = re.compile(r"\{d:(\d+)(?::([^}]+))?\}")
VALID_QUALITIES = {"maj7", "dom7", "m7", "m7b5", "dim7", "mMaj7", "sixth"}
GUITAR_OPEN = [64, 59, 55, 50, 45, 40]
BASS_OPEN = [43, 38, 33, 28]
BLUES_INTERVALS = {0, 3, 5, 6, 7, 10}


def record_signature(rec: dict) -> str:
    steps_sig = []
    for st in rec["steps"]:
        ns = ",".join(f"{n['s']}:{n['o']}:{n.get('t', '')}" for n in st["n"])
        steps_sig.append(f"{ns}@{st.get('r', '')}")
    return f"{rec['instrument']}|{rec['primaryScale']}|{rec.get('overlayScale') or ''}|" + "|".join(steps_sig)


def contains_major_blues_tones(rec: dict) -> bool:
    """Returns True if a single-scale 'blues' phrase contains major 3rd (4) or major 6th (9)."""
    if rec.get("primaryScale") != "blues" or rec.get("overlayScale"):
        return False
    open_midis = GUITAR_OPEN if rec["instrument"] == "guitar" else BASS_OPEN
    for st in rec["steps"]:
        for n in st["n"]:
            if "x" in (n.get("t") or ""):
                continue
            s_idx = n["s"] - 1
            if 0 <= s_idx < len(open_midis):
                iv = (open_midis[s_idx] + n["o"] - 4) % 12
                if iv in (4, 9):
                    return True
    return False


def normalize_classification(rec: dict) -> dict:
    """Reclassifies major-blues phrases (with maj3/maj6) from 'blues' to 'mixolydian'."""
    if contains_major_blues_tones(rec):
        updated = dict(rec)
        updated["primaryScale"] = "mixolydian"
        if updated["id"].startswith("pro-g-blues-") and not updated["tipTemplate"].startswith("ブルース寄り："):
            updated["tipTemplate"] = "ブルース寄り：" + updated["tipTemplate"]
        return updated
    return rec


def validate_record(rec: dict) -> None:
    rid = rec["id"]
    cleaned = TOKEN_RE.sub("", rec["tipTemplate"])
    if "{d:" in cleaned:
        raise ValueError(f"Unexpanded/malformed template token in {rid}: {rec['tipTemplate']}")

    max_s = 6 if rec["instrument"] == "guitar" else 4
    offsets = []
    for st in rec["steps"]:
        for n in st["n"]:
            if not (1 <= n["s"] <= max_s):
                raise ValueError(f"Invalid string {n['s']} for {rec['instrument']} in {rid}")
            offsets.append(n["o"])

    if offsets:
        min_o, max_o = min(offsets), max(offsets)
        for key in range(12):
            base = (key - 4) % 12
            anchor = base + 12 if base + min_o < 0 else base
            if anchor + max_o > 22 and (anchor - 12 + min_o) >= 0:
                anchor -= 12
            for st in rec["steps"]:
                for n in st["n"]:
                    fret = anchor + n["o"]
                    if not (0 <= fret <= 22):
                        raise ValueError(f"Fret {fret} out of 0..22 for {rid} in key={key}")

    if "chordProgression" in rec and rec["chordProgression"] is not None:
        cp = rec["chordProgression"]
        if not isinstance(cp, list) or not cp:
            raise ValueError(f"chordProgression must be a non-empty list in {rid}")
        for idx, bar in enumerate(cp):
            if not isinstance(bar.get("o"), int):
                raise ValueError(f"chordProgression[{idx}].o must be int in {rid}")
            if bar.get("q") not in VALID_QUALITIES:
                raise ValueError(f"Invalid chordProgression[{idx}].q={bar.get('q')} in {rid}")


def discover_pack_files() -> list[Path]:
    files: list[Path] = []
    curated = HANDOFF_DIR / "curated_licks_pack.json"
    if curated.exists():
        files.append(curated)
    files.extend(sorted(HANDOFF_DIR.glob("pack_*.json")))
    files.extend(sorted(HANDOFF_DIR.glob("bassline108_*.json")))
    return files


def merge_prioritized(front: list[dict], existing: list[dict]) -> tuple[list[dict], int, int]:
    out: list[dict] = []
    seen_ids: set[str] = set()
    seen_sigs: set[str] = set()
    dup_id = 0
    dup_sig = 0
    for raw in front + existing:
        rec = normalize_classification(raw)
        rid = rec["id"]
        rsig = record_signature(rec)
        if rid in seen_ids:
            dup_id += 1
            continue
        if rsig in seen_sigs:
            dup_sig += 1
            continue
        seen_ids.add(rid)
        seen_sigs.add(rsig)
        out.append(rec)
    return out, dup_id, dup_sig


def main() -> int:
    pack_files = discover_pack_files()
    all_packs: list[dict] = []
    for pf in pack_files:
        data = json.loads(pf.read_text(encoding="utf-8"))
        print(f"Loaded {pf.name}: {len(data)} phrases")
        all_packs.extend(data)

    existing_single = json.loads(SINGLE_PATH.read_text(encoding="utf-8"))
    existing_overlay = json.loads(OVERLAY_PATH.read_text(encoding="utf-8"))

    reclassified_count = sum(1 for r in (all_packs + existing_single) if contains_major_blues_tones(r))

    pack_single = [r for r in all_packs if not r.get("overlayScale")]
    pack_overlay = [r for r in all_packs if r.get("overlayScale")]

    merged_single, s_dup_id, s_dup_sig = merge_prioritized(pack_single, existing_single)
    merged_overlay, o_dup_id, o_dup_sig = merge_prioritized(pack_overlay, existing_overlay)

    # Cross-file ID uniqueness check & full 12-key validation
    all_ids = [r["id"] for r in merged_single + merged_overlay]
    if len(all_ids) != len(set(all_ids)):
        raise ValueError("Cross-file ID collision detected!")

    for rec in merged_single + merged_overlay:
        validate_record(rec)

    SINGLE_PATH.write_text(json.dumps(merged_single, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    OVERLAY_PATH.write_text(json.dumps(merged_overlay, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    print(f"Reclassified major-blues -> mixolydian entries checked: {reclassified_count}")
    print(f"Merged single:  {len(merged_single)} (skipped dup_id={s_dup_id}, dup_sig={s_dup_sig})")
    print(f"Merged overlay: {len(merged_overlay)} (skipped dup_id={o_dup_id}, dup_sig={o_dup_sig})")
    print(f"GRAND TOTAL:    {len(merged_single) + len(merged_overlay)} phrases — all 12 keys verified!")
    return 0


if __name__ == "__main__":
    sys.exit(main())
