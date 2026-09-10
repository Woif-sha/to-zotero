# Source and evidence rules

`library_read` may return attachment and paper context fields such as `contentSourceMode` and `mineruCacheDir`. Use those fields to decide the source. Once a cache directory is returned, `file_io(action:"read")` on its `full.md` is the MCP-backed evidence path; do not search the Zotero data directory by title or guess a cache directory.

Use this priority:

1. The confirmed MinerU cache's `full.md` read through `file_io`.
2. Bounded `library_retrieve` snippets whose returned `sourceKind` is `mineru`.
3. The matching PDF source when both MinerU paths are absent or unusable.
4. An explicit evidence gap when none of these sources is available.

Say which source was used. If the user says MinerU only, stop at step 1 when it is unavailable. A figure request may use the tool's figure or visual mode; do not promise that every visual result came from a MinerU image unless the tool identifies that source.

Keep these evidence layers separate:

- metadata: title, authors, year, DOI, Collection membership;
- abstract or retrieved digest;
- MinerU Markdown body;
- PDF body;
- figure or table evidence;
- model synthesis or inference.

Use tool-provided `sourceLabel`, `sourceKind`, and quote anchors. Page numbers or quotations require returned evidence; never manufacture them. A retrieval snippet is not a complete-paper read; preserve its returned coverage boundary.
