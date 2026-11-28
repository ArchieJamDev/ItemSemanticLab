"""Builds Q8_0 GGUF candidates and Python reference matrices for each model.

For every model in data-raw/candidates.tsv:
  1. download the original (pinned to its current commit, weights + tokenizer only),
  2. convert it to GGUF Q8_0 with llama.cpp (or fetch the official GGUF),
  3. compute reference similarity matrices with sentence-transformers,
  4. record file, size, SHA-256, source commit and declared license in gguf/manifest.csv.

Usage: python data-raw/build_models.py <gguf_dir> <ref_dir>
"""
import csv, hashlib, os, shutil, subprocess, sys, traceback
from huggingface_hub import HfApi, hf_hub_download, snapshot_download

gguf_dir, ref_dir = sys.argv[1], sys.argv[2]
os.makedirs(gguf_dir, exist_ok=True); os.makedirs(ref_dir, exist_ok=True)
api = HfApi()

spi = list(csv.DictReader(open("data/itemsemanticlab_spi.csv", encoding="utf-8")))
cpc = list(csv.DictReader(open("data/itemsemanticlab_cpc12r.csv", encoding="utf-8")))
models = list(csv.DictReader(open("data-raw/candidates.tsv", encoding="utf-8"), delimiter="\t"))

KEEP = ["*.json", "*.safetensors", "*.txt", "*.model", "tokenizer*", "sentencepiece*",
        "1_Pooling/*", "2_Dense/*", "2_Normalize/*", "3_Normalize/*"]


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def save(m, ids_a, ids_b, name):
    with open(os.path.join(ref_dir, name), "w", newline="", encoding="utf-8") as h:
        w = csv.writer(h); w.writerow([""] + ids_b)
        for i, row in zip(ids_a, m):
            w.writerow([i] + [f"{x:.6f}" for x in row])


def reference(local_or_id, prefix, short):
    from sentence_transformers import SentenceTransformer
    mdl = SentenceTransformer(local_or_id)
    enc = lambda t: mdl.encode([prefix + s for s in t], normalize_embeddings=True)
    e = enc([r["text"] for r in spi]); ids = [r["id"] for r in spi]
    save(e @ e.T, ids, ids, f"PY_sim_spi_en_{short}.csv")
    en = enc([r["text_en"] for r in cpc]); de = enc([r["text_de"] for r in cpc]); ids = [r["id"] for r in cpc]
    save(en @ en.T, ids, ids, f"PY_sim_cpc12r_en_{short}.csv")
    save(de @ de.T, ids, ids, f"PY_sim_cpc12r_de_{short}.csv")
    save(en @ de.T, ids, ids, f"PY_sim_cpc12r_en-de_{short}.csv")
    return e.shape[1]


rows = []
for m in models:
    hf_id, prefix, source = m["hf_id"], m["prefix"], m["source"]
    short = hf_id.split("/")[-1]
    out = os.path.join(gguf_dir, f"{short}-Q8_0.gguf")
    print(f"\n=== {hf_id} ===", flush=True)
    try:
        info = api.model_info(hf_id)
        commit = info.sha
        lic = (info.card_data or {}).get("license", "") if info.card_data else ""
        if source == "convert":
            files = api.list_repo_files(hf_id, revision=commit)
            has_st = any(f.endswith(".safetensors") and "/" not in f for f in files)
            keep = KEEP if has_st else KEEP + ["pytorch_model.bin"]
            local = snapshot_download(hf_id, revision=commit, local_dir=f"hf/{short}", allow_patterns=keep)
            subprocess.run([sys.executable, "data-raw/convert_patched.py", "llama.cpp", local,
                            "--outtype", "q8_0", "--outfile", out], check=True)
            dim = reference(local, prefix, short)
            shutil.rmtree(local, ignore_errors=True)
            gguf_repo, gguf_commit = "", ""
        else:
            gguf_repo, gguf_file = source.split(":")
            gguf_commit = api.model_info(gguf_repo).sha
            p = hf_hub_download(gguf_repo, gguf_file, revision=gguf_commit, local_dir="hf_gguf")
            shutil.move(p, out)
            dim = reference(hf_id, prefix, short)
        rows.append(dict(model=short, hf_id=hf_id, hf_commit=commit, gguf_repo=gguf_repo,
                         gguf_commit=gguf_commit, file=os.path.basename(out),
                         size_mb=round(os.path.getsize(out) / 2**20, 1), sha256=sha256(out),
                         license=lic, prefix=prefix, dim=dim, status="ok"))
    except Exception as e:
        traceback.print_exc()
        rows.append(dict(model=short, hf_id=hf_id, status=f"FAILED: {type(e).__name__}: {e}"[:300]))
    subprocess.run(["df", "-h", "."])

fields = ["model", "hf_id", "hf_commit", "gguf_repo", "gguf_commit", "file", "size_mb",
          "sha256", "license", "prefix", "dim", "status"]
for d in (gguf_dir, ref_dir):
    with open(os.path.join(d, "manifest.csv"), "w", newline="", encoding="utf-8") as h:
        w = csv.DictWriter(h, fieldnames=fields); w.writeheader(); w.writerows(rows)
for r in rows:
    print(r.get("model"), r.get("size_mb"), r.get("license"), r.get("status"))
