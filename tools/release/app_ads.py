"""Write the publisher-provided AdMob seller record at a website deployment root."""
import argparse
import re
from pathlib import Path

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--seller-line", required=True, help="Exact Google AdMob console seller line")
    parser.add_argument("--site-root", required=True, type=Path)
    args = parser.parse_args()
    record = args.seller_line.strip()
    if not re.fullmatch(r"google\.com,\s*pub-[0-9]{16},\s*DIRECT,\s*f08c47fec0942fa0", record, re.I):
        parser.error("Use the complete personalized Google DIRECT seller line")
    if not args.site_root.is_dir():
        parser.error("Select the existing hostname deployment root")
    path = args.site_root/"app-ads.txt"
    current = path.read_text(encoding="utf-8") if path.exists() else ""
    if record not in {line.strip() for line in current.splitlines()}:
        path.write_text(current.rstrip("\r\n") + ("\n" if current else "") + record + "\n", encoding="utf-8")
    print(path.resolve())

if __name__ == "__main__":
    main()
