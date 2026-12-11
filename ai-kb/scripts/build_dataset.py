"""Build output/documents.jsonl from the catalogued PDFs in sources/ (AILP-110 + AILP-111).

Each output line is one page, with the document's catalogue fields copied on,
so every AI answer in Sprint 5 can say exactly where it came from:
    {"doc_id", "title", "doc_type", "language", "year", "syllabus_unit", "topic_ids",
     "source", "source_url", "permission", "sha256", "file_name", "page", "text",
     "chars", "needs_ocr"}

The build STOPS if any PDF has no catalogue row, a row is incomplete,
or a file changed after it was catalogued.

Usage (from the ai-kb folder):
    python scripts/build_dataset.py
"""
from __future__ import annotations

import json
import sys

from catalog import ROOT, SOURCES, load_and_validate
from extract_text import extract_pages, needs_ocr
from normalize import clean_document

OUTPUT = ROOT / "output" / "documents.jsonl"


def main() -> int:
    entries, errors = load_and_validate()
    if errors:
        print("catalog.csv has problems. Fix these, then run again:\n")
        for e in errors:
            print(f"  - {e}")
        return 1
    if not entries:
        print("catalog.csv is empty. Copy PDFs into sources/ and run scripts/add_to_catalog.py")
        return 1

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    pages_written = 0
    ocr_files = []
    with OUTPUT.open("w", encoding="utf-8") as out:
        for name, entry in sorted(entries.items()):
            raw = extract_pages(SOURCES / name)
            ocr = needs_ocr(raw)
            if ocr:
                ocr_files.append(name)
            for number, text in enumerate(clean_document(raw), start=1):
                record = {
                    **entry.metadata(),
                    "file_name": name,
                    "page": number,
                    "text": text,
                    "chars": len(text),
                    "needs_ocr": ocr,
                }
                out.write(json.dumps(record, ensure_ascii=False) + "\n")
                pages_written += 1
            print(f"  {name}: {len(raw)} pages · {entry.doc_type} · {entry.language}{'  (needs OCR)' if ocr else ''}")

    print(f"\nWrote {pages_written} pages from {len(entries)} PDFs to {OUTPUT.relative_to(ROOT)}")
    if ocr_files:
        print(f"{len(ocr_files)} scanned PDF(s) need OCR in Sprint 5: {', '.join(ocr_files)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())