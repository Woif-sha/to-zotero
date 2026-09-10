# Paper workflow

Use this workflow for one or more identified papers, including understanding, method or result questions, figures, and paper-to-paper comparison.

## One paper

1. Find the item with `library_search` using DOI, exact title, title plus author, or focused keywords.
2. Use `library_read` to confirm the item, attachment, `itemId`, `contextItemId`, `libraryID`, and `mineruCacheDir`.
3. If `mineruCacheDir` exists and `file_io` is exposed, read `full.md` with `file_io(action:"read")`; use `manifest.json` to narrow the read when possible. If `file_io` is unavailable, use `library_retrieve` with `scope:{libraryID:<id>,itemIds:[<parentId>]}` and a focused query, keeping `maxSnippetPapers:1`, `perPaperTopK:3`, and `maxTotalSnippets:5`; use only snippets whose `sourceKind` is `mineru`. This remains MinerU evidence. Use `paper_read` only with `target:{itemId:<parentId>,contextItemId:<pdfAttachmentId>}` when PDF fallback or explicit visual content is needed. Use `overview` for broad understanding, `targeted` for a section, claim, number, method, dataset, or result, and `full` only when the user asks for the full text.
4. Answer from returned evidence and identify the source type.

## Multiple papers

1. Resolve every paper before deep reading; do not silently choose among materially ambiguous matches.
2. Establish comparison dimensions from the request, such as problem, assumptions, method, data, experiment, result, limitation, or relationship.
3. For each paper, prefer its confirmed MinerU `full.md`; if direct file access is unavailable, retrieve bounded MinerU snippets per paper before synthesizing. Read only the evidence needed for the comparison dimensions, then preserve a paper-by-paper mapping in the answer.
4. Separate direct evidence from synthesis and inference. State when a conclusion is based on metadata or retrieved summaries rather than full text.

Completion means every paper used in the answer has an identified item and source, every requested comparison dimension is addressed or marked unavailable, and no claim exceeds the retrieved evidence.

If a large retrieval response disconnects, retry once with one focused query and the smaller limits above. Do not repeat the same large request or claim evidence that was not returned.
