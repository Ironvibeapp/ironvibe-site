#!/usr/bin/env python3
"""Update the static site for per-language screenshot galleries.

- screenshots-lightbox.js: locale-aware paths + dynamic shot count
- theme-toggle.js: locale-aware thumb URLs
- {lang}/index.html: locale-prefixed thumb srcs, thumbs 5..N, 5-col grid
"""
import re
import sys
import io
from pathlib import Path

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding="utf-8")

ROOT = Path(__file__).resolve().parents[2]
LANGS = ["en", "ru", "ar", "de", "es", "fr", "hi", "it", "pl", "pt", "uk", "zh"]
TOTAL_SHOTS = 10

THUMB_RE = re.compile(
    r'^(?P<indent>\s*)<button type="button" class="[^"]*" data-screenshot="(?P<n>\d+)".*?</button>\s*$',
    re.DOTALL,
)


def update_lightbox():
    p = ROOT / "screenshots-lightbox.js"
    s = p.read_text(encoding="utf-8")
    s = s.replace("var TOTAL = 4;", "var TOTAL = 0;")
    s = s.replace(
        """  function themeFolder() {
    return document.documentElement.getAttribute("data-theme") === "dark" ? "dark" : "light";
  }
""",
        """  function themeFolder() {
    return document.documentElement.getAttribute("data-theme") === "dark" ? "dark" : "light";
  }

  var SUPPORTED = ["en", "ru", "ar", "de", "es", "fr", "hi", "it", "pl", "pt", "uk", "zh"];

  function siteLang() {
    var seg = window.location.pathname.replace(/\\/+$/, "").split("/")[1] || "";
    return SUPPORTED.indexOf(seg) !== -1 ? seg : "en";
  }
""",
    )
    s = s.replace(
        'return "../screenshots/" + f + "/" + i + ".jpg?v=180-" + f;',
        'return "../screenshots/" + siteLang() + "/" + f + "/" + i + ".jpg?v=181-" + f;',
    )
    s = s.replace(
        """    lightboxImg = document.getElementById("lightbox-img");
    backdrop = document.getElementById("lightbox-backdrop");""",
        """    lightboxImg = document.getElementById("lightbox-img");
    backdrop = document.getElementById("lightbox-backdrop");
    TOTAL = document.querySelectorAll("[data-screenshot]").length || TOTAL;""",
    )
    p.write_text(s, encoding="utf-8")
    print("updated", p)


def update_theme_toggle():
    p = ROOT / "theme-toggle.js"
    s = p.read_text(encoding="utf-8")
    s = s.replace(
        """  function syncScreenshotThumbs() {
    var dark = getTheme() === "dark";
    var folder = dark ? "dark" : "light";""",
        """  var SUPPORTED_LANGS = ["en", "ru", "ar", "de", "es", "fr", "hi", "it", "pl", "pt", "uk", "zh"];

  function siteLang() {
    var seg = window.location.pathname.replace(/\\/+$/, "").split("/")[1] || "";
    return SUPPORTED_LANGS.indexOf(seg) !== -1 ? seg : "en";
  }

  function syncScreenshotThumbs() {
    var dark = getTheme() === "dark";
    var folder = dark ? "dark" : "light";
    var lang = siteLang();""",
    )
    s = s.replace(
        'var url = "../screenshots/" + folder + "/" + n + ".jpg?v=180-" + folder;',
        'var url = "../screenshots/" + lang + "/" + folder + "/" + n + ".jpg?v=181-" + folder;',
    )
    p.write_text(s, encoding="utf-8")
    print("updated", p)


def thumb_line(template: str, n: int, lang: str) -> str:
    line = template
    line = re.sub(r'data-screenshot="\d+"', f'data-screenshot="{n}"', line)
    line = line.replace("../screenshots/light/", f"../screenshots/{lang}/light/")
    line = re.sub(r"light/(\d+)\.jpg", lambda m: f"light/{n}.jpg", line)
    line = line.replace("?v=180", "?v=181")
    return line


def update_locale_html(lang: str):
    p = ROOT / lang / "index.html"
    s = p.read_text(encoding="utf-8")
    lines = s.split("\n")

    # Locate thumb button lines.
    idx = [i for i, l in enumerate(lines) if 'data-screenshot="' in l]
    if not idx:
        print(f"{lang}: no thumbs found, skipped")
        return
    template = lines[idx[-1]]
    existing = {int(re.search(r'data-screenshot="(\d+)"', l).group(1)) for l in (lines[i] for i in idx)}

    # Rewrite existing thumb lines for locale path + new cache key.
    for i in idx:
        l = lines[i]
        l = l.replace("../screenshots/light/", f"../screenshots/{lang}/light/")
        l = l.replace("?v=180", "?v=181")
        lines[i] = l

    # 5-column grid on desktop for 10 thumbs.
    for i, l in enumerate(lines):
        if "lg:grid-cols-4" in l and "grid-cols-2" in l:
            lines[i] = l.replace("lg:grid-cols-4", "lg:grid-cols-5")

    # Insert missing thumbs after the last existing one, in order.
    insert_at = idx[-1] + 1
    missing = [n for n in range(1, TOTAL_SHOTS + 1) if n not in existing]
    new_lines = [thumb_line(template, n, lang) for n in missing]
    lines[insert_at:insert_at] = new_lines

    p.write_text("\n".join(lines), encoding="utf-8")
    print(f"{lang}: thumbs {sorted(existing)} + {missing}")


def main():
    update_lightbox()
    update_theme_toggle()
    for lang in LANGS:
        update_locale_html(lang)


if __name__ == "__main__":
    main()
