"""
ItemSemanticLab prototype: sentence-embedding similarity matrices for scale items.

reads the item files in data/ and writes cosine-similarity matrices (k x k)
to output/, one per instrument, language and model:

  sim_<instrument>_<lang>_<model>.csv     within-language similarity
  sim_cpc12r_en-de_<model>.csv            cross-language (rows EN, cols DE),
                                          multilingual models only

A model that fails to load is skipped and reported in output/log.txt.
"""
import csv
import os
import sys
import traceback

import numpy as np
from sentence_transformers import SentenceTransformer

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ITEMS = os.path.join(ROOT, "data")
OUT = os.path.join(ROOT, "output")
os.makedirs(OUT, exist_ok=True)

# (short name, Hugging Face id, multilingual?)
MODELS = [
    ("mpnet", "sentence-transformers/all-mpnet-base-v2", False),
    ("multimpnet", "sentence-transformers/paraphrase-multilingual-mpnet-base-v2", True),
    # Fine-tuned on survey items (tagged 'surveybot3000' on the Hub; provenance unverified).
    ("survey3000", "zihoo/all-mpnet-base-v2-survey3000", False),
]


def read_items(fname):
    with open(os.path.join(ITEMS, fname), encoding="utf-8") as f:
        return list(csv.DictReader(f))


def write_matrix(path, mat, row_ids, col_ids):
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["id"] + col_ids)
        for rid, row in zip(row_ids, mat):
            w.writerow([rid] + [f"{x:.6f}" for x in row])


def embed(model, texts):
    return model.encode(texts, normalize_embeddings=True, show_progress_bar=False)


def main():
    spi = read_items("itemsemanticlab_spi.csv")
    cpc = read_items("itemsemanticlab_cpc12r.csv")
    log = []
    for short, hf_id, multilingual in MODELS:
        try:
            model = SentenceTransformer(hf_id)
        except Exception:
            log.append(f"SKIPPED {hf_id}\n{traceback.format_exc()}")
            continue
        ids = [r["id"] for r in spi]
        e = embed(model, [r["text"] for r in spi])
        write_matrix(os.path.join(OUT, f"sim_spi_en_{short}.csv"), e @ e.T, ids, ids)

        ids = [r["id"] for r in cpc]
        e_en = embed(model, [r["text_en"] for r in cpc])
        write_matrix(os.path.join(OUT, f"sim_cpc12r_en_{short}.csv"), e_en @ e_en.T, ids, ids)
        if multilingual:
            e_de = embed(model, [r["text_de"] for r in cpc])
            write_matrix(os.path.join(OUT, f"sim_cpc12r_de_{short}.csv"), e_de @ e_de.T, ids, ids)
            write_matrix(os.path.join(OUT, f"sim_cpc12r_en-de_{short}.csv"), e_en @ e_de.T, ids, ids)
        log.append(f"OK {hf_id} (dim={e_en.shape[1]})")
    with open(os.path.join(OUT, "log.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(log) + "\n")
    print("\n".join(log))
    if not any(line.startswith("OK") for line in log):
        sys.exit(1)


if __name__ == "__main__":
    main()
