"""Build output/documents.jsonl from every PDF in sources/ (AILP-110).

Each line of the output is one page:
    {"doc_id", "file_name", "page", "text", "chars", "needs_ocr"}

Usage (from the ai-kb folder):
    python scripts/build_dataset.py
"""
from __future__ import annotations

import json
import sys
from pathlib import Path

from extract_text import extract_pages, needs_ocr
from normalize import clean_document

ROOT = Path(__file__).resolve().parent.parent
SOURCES = ROOT / "sources"
OUTPUT = ROOT / "output" / "documents.jsonl"


def doc_id_for(pdf: Path) -> str:
    return pdf.stem.lower().replace(" ", "-")


def main() -> int:
    pdfs = sorted(SOURCES.glob("*.pdf"))
    if not pdfs:
        print(f"No PDFs found in {SOURCES}. Copy the approved PDFs there first.")
        return 1

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    pages_written = 0
    ocr_files = []
    with OUTPUT.open("w", encoding="utf-8") as out:
        for pdf in pdfs:
            raw = extract_pages(pdf)
            ocr = needs_ocr(raw)
            if ocr:
                ocr_files.append(pdf.name)
            for number, text in enumerate(clean_document(raw), start=1):
                record = {
                    "doc_id": doc_id_for(pdf),
                    "file_name": pdf.name,
                    "page": number,
                    "text": text,
                    "chars": len(text),
                    "needs_ocr": ocr,
                }
                out.write(json.dumps(record, ensure_ascii=False) + "\n")
                pages_written += 1
            print(f"  {pdf.name}: {len(raw)} pages{'  (needs OCR)' if ocr else ''}")

    print(f"\nWrote {pages_written} pages from {len(pdfs)} PDFs to {OUTPUT.relative_to(ROOT)}")
    if ocr_files:
        print(f"{len(ocr_files)} scanned PDF(s) need OCR in Sprint 5: {', '.join(ocr_files)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())