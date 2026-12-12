"""Clean extracted PDF text so it is ready for embeddings in Sprint 5 (AILP-110)."""
from __future__ import annotations

import re
import unicodedata
from collections import Counter

_PAGE_NUMBER = re.compile(r"^\s*(page\s*)?\d{1,4}(\s*(of|/)\s*\d{1,4})?\s*$", re.IGNORECASE)
_HYPHEN_BREAK = re.compile(r"([A-Za-z])-\n([a-z])")
_SPACES = re.compile(r"[ \t ]+")
_MANY_NEWLINES = re.compile(r"\n{3,}")


def normalize_text(text: str) -> str:
    """Unicode NFC (keeps Sinhala letters in one standard form), fix broken
    English words, remove page-number lines and extra spaces."""
    text = unicodedata.normalize("NFC", text)
    text = text.replace("­", "")          # soft hyphen
    text = text.replace("\r\n", "\n").replace("\r", "\n")
    text = _HYPHEN_BREAK.sub(r"\1\2", text)    # "infor-\nmation" -> "information"
    lines = []
    for line in text.split("\n"):
        line = _SPACES.sub(" ", line).strip()
        if _PAGE_NUMBER.match(line):
            continue
        lines.append(line)
    text = "\n".join(lines)
    return _MANY_NEWLINES.sub("\n\n", text).strip()


MAX_HEADER_LENGTH = 80


def remove_repeated_lines(pages: list[str], edge_lines: int = 1, min_share: float = 0.8) -> list[str]:
    """Remove headers and footers: short lines at the very top or bottom of a
    page that appear on at least 80% of the pages (only for 3+ page documents)."""
    if len(pages) < 3:
        return pages
    counts: Counter[str] = Counter()
    for page in pages:
        lines = [l for l in page.split("\n") if l.strip()]
        edges = {l for l in lines[:edge_lines] + lines[-edge_lines:] if len(l) <= MAX_HEADER_LENGTH}
        counts.update(edges)
    limit = max(2, int(len(pages) * min_share))
    repeated = {line for line, n in counts.items() if n >= limit}
    if not repeated:
        return pages
    cleaned = []
    for page in pages:
        lines = page.split("\n")
        non_empty = [i for i, l in enumerate(lines) if l.strip()]
        edge_idx = set(non_empty[:edge_lines] + non_empty[-edge_lines:])
        kept = [l for i, l in enumerate(lines) if not (i in edge_idx and l in repeated)]
        cleaned.append("\n".join(kept).strip())
    return cleaned


def clean_document(raw_pages: list[str]) -> list[str]:
    """Normalise every page, then strip repeated headers/footers."""
    return remove_repeated_lines([normalize_text(p) for p in raw_pages])