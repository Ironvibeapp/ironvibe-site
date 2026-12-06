#!/usr/bin/env python3
"""Anonymize an IronVibe backup JSON for store screenshots.

Replaces client names / last names with neutral international names,
scrubs free-text notes that may contain personal or medical info,
and renames client attachment display names. Workout data
(exercises, sets, weights, dates) is preserved untouched.

Usage:
  python anonymize_backup.py <input.json> <output.json>
"""
import json
import sys
import io

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")

FAKE_NAMES = [
    ("Anna", "Kowalski"),
    ("Marco", "Rossi"),
    ("Yuki", "Tanaka"),
    ("Sofia", "Garcia"),
    ("Liam", "Brown"),
    ("Emma", "Wilson"),
    ("Noah", "Chen"),
    ("Olivia", "Dubois"),
    ("Ethan", "Novak"),
    ("Mia", "Silva"),
    ("Lucas", "Kim"),
    ("Aria", "Johansson"),
    ("Diego", "Fernandez"),
    ("Chloe", "Martin"),
    ("Kai", "Weber"),
    ("Lena", "Fischer"),
]

# Generic, non-medical client notes (rotated). Empty string allowed.
GENERIC_CLIENT_NOTES = [
    "",
    "",
    "Prefers morning sessions.",
    "Working on technique before adding weight.",
    "",
]

GENERIC_GOALS = {
    "": "",
}

ATTACHMENT_NAMES = {
    "jpg": "progress_photo.jpg",
    "jpeg": "progress_photo.jpg",
    "png": "progress_photo.png",
    "pdf": "training_plan.pdf",
    "doc": "training_plan.doc",
    "docx": "training_plan.docx",
    "csv": "progress_export.csv",
    "zip": "backup_archive.zip",
}

# Short session note markers -> neutral Latin equivalents.
SESSION_NOTE_MAP = {
    "ФТ": "FT",
    "ПТ": "PT",
}


def norm(s):
    return (s or "").strip().lower()


def main():
    src, dst = sys.argv[1], sys.argv[2]
    with open(src, encoding="utf-8") as f:
        data = json.load(f)

    clients = data.get("clients") or []
    sessions = data.get("trainerSchedule") or []

    # Build original -> fake name mapping, keyed by client id first,
    # falling back to (name, lastName) identity.
    name_map = {}          # (orig_name_key, orig_last_key) -> (fake_name, fake_last)
    id_map = {}            # client id -> (fake_name, fake_last)
    report = []

    used = set()
    for i, c in enumerate(clients):
        if "ДЕТИ" in (c.get("name") or "").upper():
            fake = ("Kids", "Group")
        else:
            fake = FAKE_NAMES[i % len(FAKE_NAMES)]
            while fake in used:
                fake = FAKE_NAMES[(i + len(used) + 1) % len(FAKE_NAMES)]
        used.add(fake)
        orig_name = c.get("name", "")
        orig_last = c.get("lastName", "")
        cid = c.get("id")
        key = (norm(orig_name), norm(orig_last))
        name_map[key] = fake
        if cid:
            id_map[cid] = fake
        report.append(f"client {orig_name} {orig_last} -> {fake[0]} {fake[1]}")

        c["name"], c["lastName"] = fake
        # Notes may contain health/personal details -> replace with generic pool.
        if c.get("notes"):
            report.append(f"  scrubbed client notes: {c['notes'][:80]!r}")
            c["notes"] = GENERIC_CLIENT_NOTES[i % len(GENERIC_CLIENT_NOTES)]
        # Attachments: rename display name, keep metadata shape.
        for a in c.get("attachments") or []:
            ext = (a.get("ext") or "").lower()
            new_name = ATTACHMENT_NAMES.get(ext, f"file.{ext or 'bin'}")
            if a.get("name") != new_name:
                report.append(f"  attachment {a.get('name')!r} -> {new_name!r}")
                a["name"] = new_name

    def fake_for_session(s):
        cid = s.get("clientId")
        if cid and cid in id_map:
            return id_map[cid]
        return name_map.get((norm(s.get("clientName")), norm(s.get("clientLastName"))))

    renamed_sessions = 0
    for s in sessions:
        fake = fake_for_session(s)
        if fake:
            if (s.get("clientName"), s.get("clientLastName")) != fake:
                renamed_sessions += 1
            s["clientName"], s["clientLastName"] = fake
        note = (s.get("note") or "").strip()
        if note in SESSION_NOTE_MAP:
            s["note"] = SESSION_NOTE_MAP[note]

    # workoutHistory has no person names; exercise notes are generic training
    # notes. Scrub nothing there, but verify no leftover client names appear.
    leftover = []
    blob = json.dumps(data, ensure_ascii=False)
    for (orig_name, orig_last), _ in name_map.items():
        if orig_name and orig_name in blob:
            leftover.append(orig_name)

    with open(dst, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)

    print("\n".join(report))
    print(f"sessions renamed: {renamed_sessions}/{len(sessions)}")
    print(f"leftover original client names in JSON: {leftover or 'none'}")
    print(f"wrote {dst}")


if __name__ == "__main__":
    main()
