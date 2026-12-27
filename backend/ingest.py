import json
import pickle
from pathlib import Path

from rank_bm25 import BM25Okapi

BASE_DIR = Path(__file__).resolve().parent
DATA_DIR = BASE_DIR / "data"
VECTOR_DIR = BASE_DIR / "vector_store"


def split_text(text: str, chunk_size: int = 1200, overlap: int = 200) -> list[str]:
    if len(text) <= chunk_size:
        return [text]
    chunks = []
    start = 0
    while start < len(text):
        end = start + chunk_size
        chunks.append(text[start:end])
        if end >= len(text):
            break
        start = end - overlap
    return chunks


def load_legal_chunks() -> list[dict]:
    all_chunks: list[dict] = []
    json_files = sorted(DATA_DIR.glob("*.json"))

    if not json_files:
        raise FileNotFoundError(f"No .json files found in {DATA_DIR}")

    for file_path in json_files:
        with open(file_path, "r", encoding="utf-8") as f:
            raw = json.load(f)

        if isinstance(raw, dict):
            records = raw.get("rows") or raw.get("data") or []
        elif isinstance(raw, list):
            records = raw
        else:
            records = []

        for idx, item in enumerate(records):
            if not isinstance(item, dict):
                continue

            act = str(item.get("act") or file_path.stem.replace("_sections", "").upper())
            sec_num = str(item.get("section_number") or item.get("section") or "")
            sec_title = str(item.get("section_title") or item.get("title") or "")
            chapter = str(item.get("chapter") or "")
            source_label = str(item.get("source_label") or f"{act} Section {sec_num}".strip())
            text = str(item.get("text") or item.get("content") or "").strip()

            if not text:
                continue

            enriched_text = (
                f"Act: {act}\n"
                f"Section: {sec_num} - {sec_title}\n"
                f"Chapter: {chapter}\n"
                f"Reference: {source_label}\n"
                f"Provisions:\n{text}"
            )

            for c_idx, chunk_text in enumerate(split_text(enriched_text)):
                all_chunks.append(
                    {
                        "id": f"{file_path.stem}_{idx}_{c_idx}",
                        "text": chunk_text,
                        "metadata": {
                            "source_file": file_path.name,
                            "act": act,
                            "section_number": sec_num,
                            "section_title": sec_title,
                            "chapter": chapter,
                            "source_label": source_label,
                        },
                    }
                )

    return all_chunks


def main():
    print("1. Loading BNS, BNSS, BSA JSON files...")
    chunks = load_legal_chunks()
    print(f"   Total chunks prepared: {len(chunks)}")

    VECTOR_DIR.mkdir(parents=True, exist_ok=True)
    index_path = VECTOR_DIR / "legal_index.pkl"

    with open(index_path, "wb") as f:
        pickle.dump({"chunks": chunks, "embeddings": []}, f)

    print(f"2. Saved all {len(chunks)} chunks to {index_path}")
    print("SUCCESS! Local legal index ready (0 embedding API quota used).")


if __name__ == "__main__":
    main()