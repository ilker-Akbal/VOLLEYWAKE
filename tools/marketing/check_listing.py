"""Check the plain-text store fields in the two source listings."""

import argparse
import re
import sys
import unicodedata
from pathlib import Path
from urllib.parse import urlsplit

ROOT = Path(__file__).resolve().parents[2]
LIMITS = {
    "google.name": 30,
    "google.short": 80,
    "google.description": 4000,
    "apple.name": 30,
    "apple.subtitle": 30,
    "apple.promo": 170,
    "apple.description": 4000,
    "apple.keywords": 100,
}
URL_FIELDS = ("apple.support", "apple.privacy")
FENCE = chr(96) * 3
FIELD = re.compile(
    rf"^<!-- store:([a-z.]+) -->\n{FENCE}text\n(.*?)\n{FENCE}$",
    re.MULTILINE | re.DOTALL,
)


def read_fields(content):
    fields = {}
    for name, value in FIELD.findall(content):
        if name in fields:
            raise ValueError(f"Duplicate field {name}")
        fields[name] = value
    return fields


def field_size(name, value):
    if name == "apple.keywords":
        return len(value.encode("utf-8"))
    return len(value)


def check(fields, ready=False):
    errors = []
    pending = []
    expected = set(LIMITS).union(URL_FIELDS)
    if set(fields) != expected:
        errors.append(f"Fields differ from schema: {sorted(set(fields) ^ expected)}")
    for name, value in fields.items():
        if not value or value != value.strip():
            errors.append(f"{name} is empty or has outer whitespace")
        if value != unicodedata.normalize("NFC", value):
            errors.append(f"{name} needs NFC normalization")
        if any(unicodedata.category(char).startswith("C") and char != "\n" for char in value):
            errors.append(f"{name} contains a control character")
        if name in LIMITS and field_size(name, value) > LIMITS[name]:
            errors.append(f"{name} exceeds {LIMITS[name]}")
        if name == "apple.keywords":
            words = value.split(",")
            if any(len(word.strip()) < 3 or word != word.strip() for word in words):
                errors.append("Use comma-separated keywords of at least three characters")
            if len({word.casefold() for word in words}) != len(words):
                errors.append("Duplicate Apple keyword")
        if name in URL_FIELDS:
            if value.startswith("{PUBLISHER_HTTPS_ORIGIN}/"):
                pending.append(name)
                if ready:
                    errors.append(f"{name} is waiting for a publisher-owned URL")
            else:
                url = urlsplit(value)
                if url.scheme != "https" or not url.hostname or any(c.isspace() for c in value):
                    errors.append(f"{name} needs a complete HTTPS URL")
    return errors, pending


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--ready", action="store_true", help="also require completed publisher URLs")
    parser.add_argument("files", nargs="*", type=Path)
    args = parser.parse_args()
    files = args.files or [ROOT / "docs" / f"STORE_LISTING_{lang}.md" for lang in ("EN", "TR")]
    failures = 0
    for path in files:
        try:
            fields = read_fields(path.read_text(encoding="utf-8-sig"))
            errors, pending = check(fields, args.ready)
        except (OSError, ValueError) as exc:
            print(f"{path.name}: {exc}", file=sys.stderr)
            failures += 1
            continue
        for name, limit in LIMITS.items():
            if name in fields:
                unit = "UTF-8 bytes" if name == "apple.keywords" else "characters"
                print(f"{path.name} {name} {field_size(name, fields[name])}/{limit} {unit}")
        if pending:
            print(f"{path.name} awaiting publisher URLs: {', '.join(pending)}")
        for message in errors:
            print(f"{path.name}: {message}", file=sys.stderr)
        failures += len(errors)
    return int(failures > 0)


if __name__ == "__main__":
    raise SystemExit(main())
