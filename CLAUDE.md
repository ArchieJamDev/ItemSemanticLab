# ItemSemanticLab — project context for Claude

ItemSemanticLab is a jamovi module by Arquímedes De León Chacón (Archie), part
of his "Lab" suite: AssumptionsLab, EGAnetLab, MokkenLab, PLSsemLab and
FiabilityLab (all at github.com/ArchieJamDev). Status: 0.1.0 in development; the
repository root is the module, laid out like the other suite repositories.

## Goal of v1

Relate the wording of scale items to their psychometric behaviour: how much the
items of one scale resemble each other, to the point of affecting its psychometrics.
Semantic similarity within the scale (matrix, heat map, most similar pairs) is the
main analysis; cross-language similarity is a secondary use. Plus the psychometric link: residual correlations of a CFA computed with lavaan
(local dependence) and DIF (method still to be decided). Design and open
decisions: `docs/DESIGN.md`. Suite rules: `ARCHITECTURE.md`,
`DEVELOPER_GUIDE.md`, `CODE_STYLE.md` (adopted from MokkenLab; helper prefix
`.is_`).

## Non-negotiable philosophy

- Teach, not only compute: every result answers what happened, why, what it
  means and what to do next.
- Academic audience; methodological honesty over convenience.
- Local only: embeddings are computed on the user's computer with edgemodelr and
  a GGUF model; no text leaves the computer and there is no API key. The module
  cannot run in jamovi Cloud, and the interface says so before a model is chosen.
- One model per calculation. A "Semantic model" section (model list, model
  description, download instructions) and a "Data" section (variable boxes,
  item-text box, decisions and the "Activar cálculos" button).

## Rules learned from jamovi's reviews of the earlier modules

Read MokkenLab's ARCHITECTURE.md, DEVELOPER_GUIDE.md and CODE_STYLE.md (copies
are kept by Archie in `Suite LAB/referencia-suite`); they carry every rule in
full.

- One language mechanism: jamovi i18n (`.()` + `jamovi/i18n/es.po`). All yaml
  text is English only. No per-analysis report-language option.
- Plot colours follow jamovi's theme/palette; plot data go through
  `image$state`.
- Category A failures -> `jmvcore::reject()` with the real reason; Category B ->
  the row stays, "Not computable" + specific footnote. Never drop rows.
- Tables keep their shape; data-dependent rows are built in `.run()` because
  `.init()` receives header-only data.
- Package warnings become jamovi notices. Numeric columns follow jamovi's
  decimal and p-value settings.
- Long computations: explicit trigger (here the `Action` button), strict
  `clearWith`, small capped cached results, `private$.checkpoint()` (rethrow its
  restart error from every `tryCatch`), seed exposed and printed.
- Reproducibility record with the equivalent R code.
- Version 1.0.0 for a library submission; module icon; bundled datasets with
  source and licence; Title Case for option boxes.
- `validation/` script checking numerical equivalence with direct edgemodelr and
  lavaan calls, run in CI.

## Findings from the packaging test (Windows 11, jamovi 2.7.41, R 4.5.0)

Full list in DEVELOPER_GUIDE.md §19; record on branch `packaging-test` (tag
`packaging-test-v1`).

- `jmvtools::install()` fails because edgemodelr is not in jamovi's frozen CRAN
  copy for R 4.5.0: build with jamovi-compiler's `--mirror` option.
- jamovi's engine does not pass `LOCALAPPDATA`: rebuild it from `USERPROFILE`
  before `tools::R_user_dir()`.
- Downloads: `.part` + SHA-256 + rename, `.lock` against overlapping downloads;
  free the model context before replacing a file (Windows memory-maps it).
- The `Action` button fires one calculation; results clear when options change.
- `compilerMode: tame` in hand-written `.u.yaml` files.

## Working conventions

- No mention of, or comparison with, other statistical programs in any file of
  the repository, the module texts, commits or releases (the suite's rule;
  see PLSsemLab's CLAUDE.md). Comparisons stay internal and outside GitHub.
- Talk to Archie in Spanish, always with "tú" — never voseo (tenés, podés,
  querés...). Check every -ás/-és/-ís verb before sending.
- Source comments: English first, then a `# ES:` Spanish block.
- Commits only with Archie's authorship (Arquímedes De León Chacón
  <304847229+ArchieJamDev@users.noreply.github.com>), with no Co-Authored-By and
  no Claude-Session lines.
- Models are hosted in a separate repository (releases only); never delete model
  files or releases without asking.
- Keep private users' names out of the repository.
- Validate statements against real runs; do not claim a fix without running it.
