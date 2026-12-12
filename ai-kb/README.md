# A/L ICT AI knowledge base (Sprint 2 preparation)

These scripts turn the approved A/L ICT PDFs (syllabus, notes, past papers,
marking schemes) into clean text, one record per page, with the source of
every document recorded. In Sprint 5 the AI assistant (RAG) will create
embeddings from `output/documents.jsonl` and show these sources in its answers.

## Folder rules

| Folder / file        | In GitHub? | What it is                                   |
|----------------------|------------|----------------------------------------------|
| `scripts/`           | yes        | Python scripts                               |
| `catalog.csv`        | yes        | One row per PDF: what it is, where it came from, permission, checksum |
| `requirements.txt`   | yes        | Python packages                              |
| `sources/`           | **no**     | The raw PDFs. Keep them in the shared Drive folder (or a private R2 bucket `alict-kb`). |
| `output/`            | **no**     | Generated `documents.jsonl`                  |

Only add PDFs the team is allowed to use, and write who allowed it in `permission`.

## catalog.csv columns

| Column | Example | Rule |
|---|---|---|
| doc_id | `ict-syllabus-2023` | a-z, 0-9 and `-` only, unique |
| file_name | `ICT Syllabus 2023.pdf` | exactly the name in `sources/` |
| title | `G.C.E. A/L ICT Syllabus 2023` | |
| doc_type | `syllabus` | syllabus, note, past_paper, marking_scheme, textbook, other |
| language | `si` | si, en or ta |
| year | `2023` | optional |
| syllabus_unit | `9` | optional, unit number in the syllabus |
| topic_ids | `4;7` | optional, topic ids from the database, separated by `;` |
| source | `NIE website` | where it came from |
| source_url | `https://...` | optional |
| permission | `Public syllabus document` | why we are allowed to use it |
| collected_by | `member3` | filled in automatically |
| collected_on | `2026-12-11` | filled in automatically |
| sha256 | (long code) | filled in automatically; proves the file has not changed |

## Run it (Windows PowerShell, inside `ai-kb`)

```powershell
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
python scripts/add_to_catalog.py      # adds TODO rows for new PDFs
# open catalog.csv and replace every TODO
python scripts/build_dataset.py       # checks the catalogue, then builds output/documents.jsonl
```

If a PDF changes, delete its row and run `add_to_catalog.py` again.
Scanned PDFs (pictures of pages, no text layer) are marked `"needs_ocr": true`.
OCR is planned for Sprint 5.