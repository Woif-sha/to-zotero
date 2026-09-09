# Source and evidence rules

`library_read` may return attachment and paper context fields such as `contentSourceMode` and `mineruCacheDir`. Use those fields to decide the source; do not search the Zotero data directory by title and do not open cache files as a substitute for MCP evidence.

Use this priority:

1. `mineru` or `markdown` source returned by llm-for-zotero.
2. The matching PDF source when MinerU is absent or unusable.
3. An explicit evidence gap when neither source is available.

Say which source was used. If the user says MinerU only, stop at step 1 when it is unavailable. A figure request may use the tool's figure or visual mode; do not promise that every visual result came from a MinerU image unless the tool identifies that source.

Keep these evidence layers separate:

- metadata: title, authors, year, DOI, Collection membership;
- abstract or retrieved digest;
- MinerU Markdown body;
- PDF body;
- figure or table evidence;
- model synthesis or inference.

Use tool-provided `sourceLabel` and quote anchors. Page numbers or quotations require returned evidence; never manufacture them.
