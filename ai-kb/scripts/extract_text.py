"""Extract the text of every page of a PDF (AILP-110).

Usage (from the ai-kb folder):
    python scripts/extract_text.py sources/2023-ict-syllabus.pdf
"""
from __future__ import annotations

import sys
from pathlib import Path

from pypdf import PdfReader

# A page with fewer letters than this is probably a scanned image with no text layer.
MIN_CHARS_FOR_TEXT_PAGE = 40


def extract_pages(pdf_path: Path) -> list[str]:
    """Return one string per page. Pages with no text layer return ''."""
    reader = PdfReader(str(pdf_path))
    if reader.is_encrypted:
        try:
            reader.decrypt("")
        except Exception as exc:  # noqa: BLE001
            raise RuntimeError(f"{pdf_path.name} is password-protected") from exc
    pages: list[str] = []
    for page in reader.pages:
        try:
            pages.append(page.extract_text() or "")
        except Exception:  # noqa: BLE001 - one bad page must not stop the whole file
            pages.append("")
    return pages


def needs_ocr(pages: list[str]) -> bool:
    """True when most pages have (almost) no text, i.e. the PDF is a scan."""
    if not pages:
        return True
    text_pages = sum(1 for p in pages if len(p.strip()) >= MIN_CHARS_FOR_TEXT_PAGE)
    return text_pages < len(pages) / 2


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(1)
    path = Path(sys.argv[1])
    result = extract_pages(path)
    print(f"{path.name}: {len(result)} pages, needs OCR: {needs_ocr(result)}")
    for number, text in enumerate(result, start=1):
        preview = text.strip().replace("\n", " ")[:90]
        print(f"  page {number}: {len(text)} chars | {preview}")