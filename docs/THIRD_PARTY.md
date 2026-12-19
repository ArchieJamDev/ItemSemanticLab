# Third-party components

ItemSemanticLab is distributed under the GNU General Public License v3.0 or later.
The compiled module (`.jmo`) bundles the following third-party components. The
files that the build needs are stored in this repository, so that the module
builds from a fresh clone.

## multilingual-e5-small (embedding model)

- Used by the Semantic Similarity analysis as its included model, so that the
  analysis runs without downloading anything.
- Model: `intfloat/multilingual-e5-small` (commit
  `614241f622f53c4eeff9890bdc4f31cfecc418b3`), by Liang Wang, Nan Yang, Xiaolong
  Huang, Linjun Yang, Rangan Majumder and Furu Wei. MIT licence (see
  `inst/models/LICENSE-multilingual-e5-small.txt`).
- File: `inst/models/multilingual-e5-small-Q8_0-tokens-Q5_0.gguf`, one GGUF file of
  96,439,392 bytes (96.4 MB, 92.0 MiB), SHA-256
  `c254f5a5d55dcbbe13e4ceb2b06f73446f2ab11981289b2ff705661c976d47e8`. The weights of
  the transformer layers are quantised to Q8_0 and the token embedding table
  (`token_embd`, 250,037 tokens × 384 dimensions) to Q5_0. The module checks the
  SHA-256 before the first use in each session and loads the file where it is
  installed.
- Derived from the file used until 1.2.0, `multilingual-e5-small-Q8_0.gguf` (the
  model converted to GGUF with Q8_0 quantisation, 132,440,576 bytes, SHA-256
  `c7ee8051558801010dbd24cac87008283e859c208741929651fff3ebe3b29425`, the same file
  that versions 1.0.0 to 1.0.4 downloaded), with llama.cpp `llama-quantize`
  (commit `603610e`):
  `llama-quantize --allow-requantize --token-embedding-type q5_0 multilingual-e5-small-Q8_0.gguf multilingual-e5-small-Q8_0-tokens-Q5_0.gguf Q8_0`.
  The layers stay as they were; only the token table is quantised again.
  Quantisation is deterministic, so the same command gives the same SHA-256.
- Why: the jamovi Library accepts a bundled model as one GGUF file of less than
  100 MB, and GitHub does not accept files of more than 100 MB. The token table
  alone is 97 MiB in Q8_0. `docs/MODEL.md` gives the reasons for this
  quantisation and how much it changes the results.

## multilingual-MiniLMv2-L12-mnli-xnli (natural language inference model)

- Used by the membership judgement (NLI), only when that option is on.
- Model: `MoritzLaurer/multilingual-MiniLMv2-L12-mnli-xnli` (commit
  `0d55db361c5f291640208c51ff8c181146aa8eff`), fine-tuned on MultiNLI and XNLI by
  Moritz Laurer from multilingual-MiniLM-L12 (Microsoft Corporation). MIT licence (see
  `inst/models/LICENSE-multilingual-MiniLMv2-L12-mnli-xnli.txt`).
- File: `inst/models/multilingual-MiniLMv2-L12-mnli-xnli-Q8_0-tokens-Q5_0.gguf`, the
  encoder of the model (XLM-RoBERTa architecture, CLS pooling), one GGUF file of
  96,427,712 bytes (96.4 MB, 92.0 MiB), SHA-256
  `ee440c96f248431851e20efe8e69729f564ef257d4dd5da8d3e48c0f4a167d2a`. The transformer
  layers are quantised to Q8_0 and the token embedding table (`token_embd`) to Q5_0.
  The module checks the SHA-256 before the first use in each session.
- Derived from `multilingual-MiniLMv2-L12-mnli-xnli-Q8_0.gguf` (the encoder converted
  to GGUF with Q8_0 quantisation, 132,423,872 bytes, SHA-256
  `bf8aa9b1a1ad1b58f99055e8624e78d3fee7aab163af4201445cc4214405d0e9`) with llama.cpp
  `llama-quantize` (commit `603610e`):
  `llama-quantize --allow-requantize --token-embedding-type q5_0 multilingual-MiniLMv2-L12-mnli-xnli-Q8_0.gguf multilingual-MiniLMv2-L12-mnli-xnli-Q8_0-tokens-Q5_0.gguf Q8_0`.
  The same reasons as for the embedding model apply (one file of less than 100 MB).
- Classification head: `multilingual-MiniLMv2-L12-mnli-xnli-head.rds`, the weights of its classification
  head (dense 384 x 384, output 3 x 384, and the label order), unchanged, SHA-256
  `268403d169b8cf9ea0fe2c0acbcd0095ef66fa39c580c8eac526e7b59bef8cfe`. How they were
  made and checked: docs/MODEL.md.


## Ace editor, through the npm package `brace`

- Stored in `jamovi/js/node_modules/brace` (the same arrangement as Rj and SEMLj).

- Used by `jamovi/js/items-editor.js` for the editor of the item texts.
- Package: `brace` 0.11.1, a browserify-compatible build of the Ace editor.
  Copyright 2013 Thorsten Lorenz. MIT licence.
- Ace: Ajax.org B.V. and contributors. BSD-3-Clause licence.
- Source of the build: `https://registry.npmjs.org/brace/-/brace-0.11.1.tgz`
  (SHA-1 `4896fcc9d544eef45f4bb7660db320d3b379fe58`, SHA-512 integrity
  `Fc8Ne62jJlKHiG/ajlonC4Sd66Pq68fFwK4ihJGNZpGqboc324SQk+lRvMzpPRuJOmfrJefdG8/7JdWX4bzJ2Q==`),
  verified before use.

`jamovi/js/node_modules/brace` holds the files of that tarball that the editor
uses: `package.json`, `LICENSE`, `README.md`, `index.js` (Ace with the text mode
and the default theme) and `mode/text.js`, unchanged. To refresh them, unpack the
tarball and copy those files (the `package/` folder of the tarball is the
content of `node_modules/brace`).

## Pattern of the editor

jamovi has no multi-line text control. The idea of a custom control that holds a
code editor follows the modules that offer syntax editors (SEMLj, by M. Gallucci,
S. Jentschke and J. Marôco, and jamovi's Rj). No code of those modules is copied.

## Example data with a licence of their own

The datasets of the Data Library (`data/`) are described in `data/README.md`. One of them
carries a licence that asks for attribution:

- `data/itemsemanticlab_aot_sjt.csv`, `data/itemsemanticlab_aot_sjt_boxes.csv` and
  `docs/examples/aot-sjt_*.txt`: the scenarios and options of the AOT-SJT, from Table A1 of
  Erceg, N., Vrhovnik, A., Galić, Z., & Ružojčić, M. (2025), *Judgment and Decision Making, 20*,
  e32, https://doi.org/10.1017/jdm.2025.10008. © The Author(s), 2025, Creative Commons
  Attribution 4.0 (https://creativecommons.org/licenses/by/4.0/). Changes are listed in
  `data/README.md`.
