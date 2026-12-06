#!/usr/bin/env python3
"""Build per-locale demo backups for the screenshot harness.

Reads the anonymized demo_backup.json plus i18n_keys.json (source strings,
ordered) and i18n/{lang}.json (translations, same order), then writes
Flutter/assets/demo_backup_{lang}.json with every user-visible string
localized: exercise names (bank, history, sessions, favorites, muscle-group
keys), exercise notes, and client goals. Names/dates/ids stay untouched.
"""
import io
import json
import sys
from pathlib import Path

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")

ROOT = Path(__file__).resolve().parents[2]
I18N = ROOT / "tools" / "screenshots" / "i18n"
SRC = ROOT / "Flutter" / "assets" / "demo_backup.json"
OUT_DIR = ROOT / "Flutter" / "assets"

LANGS = ["ar", "de", "en", "es", "fr", "hi", "it", "pl", "pt", "ru", "uk", "zh"]


def norm(s: str) -> str:
    return s.strip().upper()


def main():
    base = json.loads(SRC.read_text(encoding="utf-8"))
    keys = json.loads((I18N.parent / "i18n_keys.json").read_text(encoding="utf-8"))

    ex_src = keys["exercises"]
    note_src = keys["notes"]
    goal_src = keys["goals"]

    for lang in LANGS:
        t = json.loads((I18N / f"{lang}.json").read_text(encoding="utf-8"))
        assert len(t["exercises"]) == len(ex_src), lang
        assert len(t["notes"]) == len(note_src), lang
        assert len(t["goals"]) == len(goal_src), lang

        ex_map = {norm(src): dst for src, dst in zip(ex_src, t["exercises"])}
        note_map = dict(zip(note_src, t["notes"]))
        goal_map = dict(zip(goal_src, t["goals"]))

        data = json.loads(json.dumps(base))  # deep copy

        def tr_name(name):
            return ex_map.get(norm(name), name)

        def tr_note(note):
            if not note:
                return note
            return note_map.get(note, note_map.get(note.strip(), note))

        # exerciseBank + athlete favorites + per-client favorites
        data["exerciseBank"] = [tr_name(n) for n in data["exerciseBank"]]
        data["favoriteExercises"] = [tr_name(n) for n in data["favoriteExercises"]]
        for c in data["clients"]:
            c["favoriteExercises"] = [tr_name(n) for n in c.get("favoriteExercises", [])]
            if c.get("goal"):
                c["goal"] = goal_map.get(c["goal"], c["goal"])

        # workout history
        for w in data["workoutHistory"]:
            for ex in w.get("exercises", []):
                ex["name"] = tr_name(ex["name"])
                if ex.get("note"):
                    ex["note"] = tr_note(ex["note"])

        # trainer schedule (session-level 'note' like FT/PT left as-is)
        for s in data["trainerSchedule"]:
            for ex in s.get("exercises", []):
                ex["name"] = tr_name(ex["name"])
                if ex.get("note"):
                    ex["note"] = tr_note(ex["note"])

        # muscle groups: re-key to translated names (legacy aliases dropped)
        mg = {}
        for k, v in data["exerciseMuscleGroups"].items():
            nk = ex_map.get(norm(k))
            if nk:
                mg[nk] = v
        data["exerciseMuscleGroups"] = mg

        out = OUT_DIR / f"demo_backup_{lang}.json"
        out.write_text(
            json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8"
        )
        print(f"{lang}: {out.name} ({out.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
