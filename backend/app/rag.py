import pickle
import re
from pathlib import Path
from typing import Any

from rank_bm25 import BM25Okapi

BASE_DIR = Path(__file__).resolve().parent.parent
VECTOR_DIR = BASE_DIR / "vector_store"
FULL_INDEX_PATH = VECTOR_DIR / "legal_index.pkl"
CHECKPOINT_PATH = VECTOR_DIR / "embed_checkpoint.pkl"

from ingest import load_legal_chunks  # noqa: E402


def tokenize(text: str) -> list[str]:
    return re.findall(r"[a-zA-Z0-9_]+|[\u0B80-\u0BFF]+", text.lower())


class HybridLegalRetriever:
    def __init__(self, top_k: int = 6):
        self.top_k = top_k
        self.chunks: list[dict[str, Any]] = []
        self.embeddings: list[list[float]] = []
        self.bm25: BM25Okapi | None = None
        self._load_index()

    def _load_index(self) -> None:
        all_chunks = load_legal_chunks()

        if FULL_INDEX_PATH.exists():
            with open(FULL_INDEX_PATH, "rb") as f:
                data = pickle.load(f)
            self.chunks = data.get("chunks") or all_chunks
            self.embeddings = data.get("embeddings") or []
        elif CHECKPOINT_PATH.exists():
            with open(CHECKPOINT_PATH, "rb") as f:
                ckpt = pickle.load(f)
            emb_list = ckpt.get("embeddings", [])
            self.chunks = all_chunks[: len(emb_list)] if emb_list else all_chunks
            self.embeddings = emb_list
        else:
            self.chunks = all_chunks
            self.embeddings = []

        tokenized_corpus = [tokenize(c["text"]) for c in self.chunks]
        self.bm25 = BM25Okapi(tokenized_corpus)

    def retrieve(self, query: str, act_filter: str | None = None, top_k: int | None = None) -> list[dict[str, Any]]:
        k = top_k or self.top_k

        q_tokens = tokenize(query)
        q_set = set(q_tokens)
        bm25_scores = self.bm25.get_scores(q_tokens) if self.bm25 else [0.0] * len(self.chunks)

        # Lexical + section/act boost score
        lex_scores: list[float] = []
        for c in self.chunks:
            c_tokens = set(tokenize(c["text"]))
            overlap = len(q_set & c_tokens) / max(len(q_set), 1)
            meta = c.get("metadata", {})
            sec_num = str(meta.get("section_number", "")).lower()
            act_name = str(meta.get("act", "")).lower()

            boost = 0.0
            if sec_num and re.search(rf"\b{re.escape(sec_num)}\b", query.lower()):
                boost += 0.35
            if act_name and any(part in query.lower() for part in act_name.split()):
                boost += 0.15

            lex_scores.append(overlap + boost)

        max_bm25 = max(bm25_scores) if max(bm25_scores) > 0 else 1.0
        max_lex = max(lex_scores) if max(lex_scores) > 0 else 1.0

        scored_items: list[tuple[float, int]] = []
        for idx, chunk in enumerate(self.chunks):
            if act_filter:
                chunk_act = str(chunk["metadata"].get("act", "")).lower()
                if act_filter.lower() not in chunk_act:
                    continue

            norm_b = bm25_scores[idx] / max_bm25
            norm_l = lex_scores[idx] / max_lex
            hybrid_score = (0.65 * norm_b) + (0.35 * norm_l)
            scored_items.append((hybrid_score, idx))

        scored_items.sort(key=lambda x: x[0], reverse=True)

        results: list[dict[str, Any]] = []
        for score, idx in scored_items[:k]:
            item = dict(self.chunks[idx])
            item["score"] = round(float(score), 4)
            results.append(item)

        return results