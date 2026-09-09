# Upstream principles used here

This skill follows the read-side principles in llm-for-zotero's agent guidance and instruction contracts:

- treat the Zotero library as the primary source for library and paper questions;
- choose the shortest read that can answer the request;
- use targeted retrieval for methods, results, metrics, datasets, and exact claims;
- use broader aggregation for library or Collection analysis;
- ground answers in returned paper evidence and state uncertainty.

The Codex adaptation adds only local concerns: explicit user invocation, the read-tool allowlist, dynamic MCP setup, explicit library scope, Zotero Collection-tree scope, MinerU-first source selection, and the Codex restart reminder after a newly configured MCP is not visible in the current session.
