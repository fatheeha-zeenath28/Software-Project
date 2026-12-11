# A/L ICT AI knowledge base (Sprint 2 preparation)

These scripts turn the approved A/L ICT PDFs (syllabus, notes, past papers,
marking schemes) into clean text, one record per page. In Sprint 5 the AI
assistant (RAG) will create embeddings from `output/documents.jsonl`.

## Folder rules

| Folder / file        | In GitHub? | What it is                                   |
|----------------------|------------|----------------------------------------------|
| `scripts/`           | yes        | Python scripts                               |
| `requirements.txt`   | yes        | Python packages                              |
| `sources/`           | **no**     | The raw PDFs. Keep them in the shared Drive folder (or a private R2 bucket `alict-kb`). |
| `output/`            | **no**     | Generated `documents.jsonl`                  |

Only add PDFs the team is allowed to use.

## Run it (Windows PowerShell, inside `ai-kb`)

```powershell
python -m venv .venv
.venv\Scripts\activate
pip install -r requirements.txt
python scripts/extract_text.py sources/<one-file>.pdf   # check one file
python scripts/build_dataset.py                          # build output/documents.jsonl
```

Scanned PDFs (pictures of pages, no text layer) are marked `"needs_ocr": true`.
OCR is planned for Sprint 5.