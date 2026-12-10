# Source and evidence rules

`library_read` may return attachment and paper context fields such as `contentSourceMode` and `mineruCacheDir`. Use those fields to confirm that MinerU indexing exists, then retrieve body evidence through the MCP's bounded `library_retrieve` path. Do not search the Zotero data directory by title or guess a cache directory.

Follow the [source priority](../SKILL.md#source-priority). Name the source actually used for text and figures.

Keep these evidence layers separate:

- metadata: title, authors, year, DOI, Collection membership;
- abstract or retrieved digest;
- MinerU Markdown body;
- PDF body;
- web text;
- figure or table evidence;
- model synthesis or inference.

Use tool-provided `sourceLabel` and `sourceKind`. When quoting, use the returned text. Verify page numbers against the source. A retrieval snippet represents only the coverage returned by the tool.
