# Source and evidence rules

`library_read` may return attachment and paper context fields such as `contentSourceMode` and `mineruCacheDir`. Use those fields to confirm that MinerU indexing exists, then retrieve body evidence through the MCP's bounded `library_retrieve` path. Do not search the Zotero data directory by title or guess a cache directory.

Use this priority:

1. Bounded `library_retrieve` snippets whose returned `sourceKind` is `mineru`.
2. The matching PDF source when MinerU retrieval is absent or unusable.
3. An explicit evidence gap when neither source is available.

Say which source was used. If the user says MinerU only, stop at step 1 when it is unavailable. A figure request may use the tool's figure or visual mode; do not promise that every visual result came from a MinerU image unless the tool identifies that source.

Keep these evidence layers separate:

- metadata: title, authors, year, DOI, Collection membership;
- abstract or retrieved digest;
- MinerU Markdown body;
- PDF body;
- figure or table evidence;
- model synthesis or inference.

Use tool-provided `sourceLabel`, `sourceKind`, and quote anchors. Page numbers or quotations require returned evidence; never manufacture them. A retrieval snippet is not a complete-paper read; preserve its returned coverage boundary.
