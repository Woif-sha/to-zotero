# Collection workflow

Use this workflow when the user names one or more Zotero Collections, asks for a topic search inside them, or asks for analysis of many papers.

## Scope

Resolve each Collection with `library_search` and `library_read`. Treat a parent Collection as including descendants unless the user says to use only the current level. Keep the Collection name, `collectionID`, `libraryID`, and descendant scope attached to subsequent retrieval.

## Search and synthesis

1. Use `library_retrieve` with the resolved `libraryID` and Collection scope for topic search, ranking, aggregation, or large-corpus questions.
2. Preserve the returned coverage boundary, `paperMatches`, and synthesis digest. Do not describe ranked or sampled matches as exhaustive.
3. For a manageable set, use `library_read` to obtain each paper's `mineruCacheDir`, then read the relevant `full.md` files with `file_io(action:"read")`; use `paper_read` only for PDF fallback or explicit visual requests. For a large set, use retrieval to identify representative or high-relevance papers before deeper reads.
4. For multiple Collections, analyze each scope separately before comparing them. Report the scope behind every group of findings.

## Output

Use a compact table or grouped sections when it clarifies relationships between Collections, papers, methods, or themes. State which findings come from collection-level retrieval and which come from paper text. Mention unsearched descendants or unavailable evidence when they affect the conclusion.

Completion means the Collection scope is explicit, the retrieval boundary is preserved, representative deep reads are identified, and the conclusion does not claim more coverage than the tools returned.
