# Item Semantic Lab

Item Semantic Lab has one analysis, **Semantic Similarity**, under Item
Semantic Lab in the Analyses ribbon, in the *Similarity* group of its menu. It shows how much the items of a scale
resemble each other in meaning, from their wording alone, and sets that next to
the psychometrics of the scale: the residual correlations of a factor model and
differential item functioning.

With the definitions of the constructs, written apart from the items, it also
places each definition as an anchor on the networks, compares every item with
every definition (semantic confusion matrix and candidates for misassignment),
checks whether each facet of a definition has a close item of its factor
(coverage) and whether two definitions are too close (discrimination). An
optional membership judgement by natural language inference reads each item
against the facets of the definitions and says whether it implies or
contradicts them.

See [Semantic Similarity](semsim.md) for what it does, its options and how to
read every table and plot. Short teaching guides, each headed *Guide: ...*, can
also be shown in the results with *How to read each table* and *About your
choices* under Report Content; both are off by default.

The language models run on your own computer and are part of the module: an
embedding model (multilingual-e5-small) and, for the membership judgement, a
natural language inference model (multilingual MiniLMv2), each one file of
96.4 MB. The item texts are never sent anywhere, and nothing is downloaded.
