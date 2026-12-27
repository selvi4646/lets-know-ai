import json
import sqlite3
from pathlib import Path

DATA_DIR = Path("data")
DB_PATH = Path("legal_db.sqlite")

files = [
    "bns_sections.json",
    "bnss_sections.json",
    "bsa_sections.json",
]

conn = sqlite3.connect(DB_PATH)
cur = conn.cursor()

cur.execute("DROP TABLE IF EXISTS sections")
cur.execute("""
CREATE TABLE sections (
    chunk_id TEXT PRIMARY KEY,
    act TEXT,
    chapter TEXT,
    section_number TEXT,
    section_title TEXT,
    text TEXT,
    source_label TEXT
)
""")

# Fast offline search-kaga FTS5 table
cur.execute("DROP TABLE IF EXISTS sections_fts")
cur.execute("""
CREATE VIRTUAL TABLE sections_fts USING fts5(
    chunk_id UNINDEXED,
    act,
    section_number,
    section_title,
    text,
    content='sections',
    content_rowid='rowid'
)
""")

total = 0
for fname in files:
    fpath = DATA_DIR / fname
    if not fpath.exists():
        print(f"Skipping missing file: {fpath}")
        continue
    with open(fpath, "r", encoding="utf-8") as f:
        items = json.load(f)
    for item in items:
        cur.execute("""
            INSERT OR REPLACE INTO sections
            (chunk_id, act, chapter, section_number, section_title, text, source_label)
            VALUES (?, ?, ?, ?, ?, ?, ?)
        """, (
            item.get("chunk_id", ""),
            item.get("act", ""),
            item.get("chapter", ""),
            str(item.get("section_number", "")),
            item.get("section_title", ""),
            item.get("text", ""),
            item.get("source_label", ""),
        ))
        total += 1

cur.execute("""
INSERT INTO sections_fts(rowid, chunk_id, act, section_number, section_title, text)
SELECT rowid, chunk_id, act, section_number, section_title, text FROM sections
""")

conn.commit()
conn.close()
print(f"Done! {total} sections saved to {DB_PATH.resolve()}")