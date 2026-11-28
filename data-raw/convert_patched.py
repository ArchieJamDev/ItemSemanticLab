"""Runs llama.cpp's convert_hf_to_gguf.py with a vocabulary fallback for BERT-type models.

Some multilingual sentence-transformers keep BERT weights but use the XLM-RoBERTa
SentencePiece tokenizer (e.g. paraphrase-multilingual-MiniLM-L12-v2, multilingual-e5-small),
or a WordPiece tokenizer whose hash is not in llama.cpp's list (LaBSE). The stock converter
stops with "BPE pre-tokenizer was not recognized". This wrapper:
  * uses llama.cpp's own XLM-RoBERTa SentencePiece vocab writer when the tokenizer is XLM-R;
  * otherwise retries the WordPiece path with the default pre-tokenizer.
Weights are converted unchanged (no position-embedding offset, as in the original BERT model).

Usage: python data-raw/convert_patched.py <llama.cpp dir> <converter args...>
"""
import json, sys
from pathlib import Path

llama_dir = Path(sys.argv[1]).resolve()
sys.path.insert(0, str(llama_dir)); sys.path.insert(0, str(llama_dir / "gguf-py"))
import conversion.bert as bert  # noqa: E402

_orig = bert.BertModel.set_vocab


def set_vocab(self):
    cfg = self.dir_model / "tokenizer_config.json"
    tok_class = json.loads(cfg.read_text(encoding="utf-8")).get("tokenizer_class", "") if cfg.is_file() else ""
    if "XLMRoberta" in tok_class:
        print(f"[convert_patched] {tok_class}: using SentencePiece (XLM-R) vocabulary", flush=True)
        return self._xlmroberta_set_vocab()
    try:
        return _orig(self)
    except NotImplementedError:
        print("[convert_patched] unknown pre-tokenizer hash: using 'default' (WordPiece)", flush=True)
        self.get_vocab_base_pre = lambda tokenizer: "default"
        return _orig(self)


bert.BertModel.set_vocab = set_vocab
sys.argv = [str(llama_dir / "convert_hf_to_gguf.py")] + sys.argv[2:]
import convert_hf_to_gguf  # noqa: E402
convert_hf_to_gguf.main()
