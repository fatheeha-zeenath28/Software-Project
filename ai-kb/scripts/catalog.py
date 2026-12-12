"""Read and check catalog.csv - one row per source PDF (AILP-111).

Every PDF used by the AI must say where it came from and why we may use it
(its provenance), so answers in Sprint 5 can show their source.
"""
from __future__ import annotations

import csv
import hashlib
import re
from dataclasses import dataclass
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATALOG = ROOT / "catalog.csv"
SOURCES = ROOT / "sources"

COLUMNS = [
    "doc_id", "file_name", "title", "doc_type", "language", "year", "syllabus_unit",
    "topic_ids", "source", "source_url", "permission", "collected_by", "collected_on", "sha256",
]
DOC_TYPES = {"syllabus", "note", "past_paper", "marking_scheme", "textbook", "other"}
LANGUAGES = {"si", "en", "ta"}
REQUIRED = ["doc_id", "file_name", "title", "doc_type", "language", "source", "permission",
            "collected_by", "collected_on", "sha256"]
_DOC_ID = re.compile(r"^[a-z0-9][a-z0-9-]{1,80}$")


@dataclass
class Entry:
    doc_id: str
    file_name: str
    title: str
    doc_type: str
    language: str
    year: int | None
    syllabus_unit: str
    topic_ids: list[int]
    source: str
    source_url: str
    permission: str
    collected_by: str
    collected_on: str
    sha256: str

    def metadata(self) -> dict:
        """The fields copied onto every page record."""
        return {
            "doc_id": self.doc_id, "title": self.title, "doc_type": self.doc_type,
            "language": self.language, "year": self.year, "syllabus_unit": self.syllabus_unit,
            "topic_ids": self.topic_ids, "source": self.source, "source_url": self.source_url,
            "permission": self.permission, "sha256": self.sha256,
        }


def sha256_of(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def read_rows() -> list[dict[str, str]]:
    with CATALOG.open(newline="", encoding="utf-8-sig") as f:
        reader = csv.DictReader(f)
        if reader.fieldnames != COLUMNS:
            raise SystemExit(f"catalog.csv columns must be exactly:\n  {','.join(COLUMNS)}")
        return [{k: (v or "").strip() for k, v in row.items()} for row in reader]


def _check_row(n: int, row: dict[str, str], errors: list[str]) -> Entry | None:
    where = f"catalog.csv line {n} ({row.get('file_name') or '?'})"
    before = len(errors)
    for col in REQUIRED:
        if not row[col] or row[col].upper() == "TODO":
            errors.append(f"{where}: '{col}' is empty or TODO")
    if row["doc_id"] and not _DOC_ID.match(row["doc_id"]):
        errors.append(f"{where}: doc_id must use only a-z, 0-9 and '-'")
    if row["doc_type"] and row["doc_type"] != "TODO" and row["doc_type"] not in DOC_TYPES:
        errors.append(f"{where}: doc_type must be one of {sorted(DOC_TYPES)}")
    if row["language"] and row["language"] != "TODO" and row["language"] not in LANGUAGES:
        errors.append(f"{where}: language must be one of {sorted(LANGUAGES)}")
    year = None
    if row["year"]:
        if not re.fullmatch(r"(19|20)\d\d", row["year"]):
            errors.append(f"{where}: year must look like 2024")
        else:
            year = int(row["year"])
    topic_ids: list[int] = []
    if row["topic_ids"]:
        parts = [p.strip() for p in row["topic_ids"].split(";") if p.strip()]
        if not all(p.isdigit() for p in parts):
            errors.append(f"{where}: topic_ids must be numbers separated by ';' (e.g. 4;7)")
        else:
            topic_ids = [int(p) for p in parts]
    if row["collected_on"] and row["collected_on"] != "TODO":
        try:
            date.fromisoformat(row["collected_on"])
        except ValueError:
            errors.append(f"{where}: collected_on must be a date like 2026-12-11")
    if len(errors) > before:
        return None
    return Entry(
        doc_id=row["doc_id"], file_name=row["file_name"], title=row["title"], doc_type=row["doc_type"],
        language=row["language"], year=year, syllabus_unit=row["syllabus_unit"], topic_ids=topic_ids,
        source=row["source"], source_url=row["source_url"], permission=row["permission"],
        collected_by=row["collected_by"], collected_on=row["collected_on"], sha256=row["sha256"].lower(),
    )


def load_and_validate() -> tuple[dict[str, Entry], list[str]]:
    """Returns (entries by file name, list of problems). The build stops if there are problems."""
    errors: list[str] = []
    entries: dict[str, Entry] = {}
    listed: set[str] = set()
    seen_ids: set[str] = set()
    for n, row in enumerate(read_rows(), start=2):
        if row["file_name"] in listed:
            errors.append(f"catalog.csv line {n}: {row['file_name']} is listed twice")
        if row["doc_id"] and row["doc_id"] in seen_ids:
            errors.append(f"catalog.csv line {n}: doc_id {row['doc_id']} is used twice")
        listed.add(row["file_name"])
        seen_ids.add(row["doc_id"])
        entry = _check_row(n, row, errors)
        if entry:
            entries[entry.file_name] = entry

    pdfs = {p.name: p for p in SOURCES.glob("*.pdf")}
    for name in sorted(set(pdfs) - listed):
        errors.append(f"sources/{name} has no row in catalog.csv (run: python scripts/add_to_catalog.py)")
    for name, entry in sorted(entries.items()):
        if name not in pdfs:
            errors.append(f"catalog.csv lists {name}, but it is not in sources/")
        elif sha256_of(pdfs[name]) != entry.sha256:
            errors.append(f"sources/{name} has changed since it was catalogued (sha256 does not match)")
    return entries, errors