# Upstream principles used here

This skill follows the read-side principles in llm-for-zotero's agent guidance and instruction contracts:

- treat the Zotero library as the primary source for library and paper questions;
- choose the shortest read that can answer the request;
- use targeted retrieval for methods, results, metrics, datasets, and exact claims;
- use broader aggregation for library or Collection analysis;
- ground answers in returned paper evidence and state uncertainty.

The Codex adaptation adds Zotero-triggered invocation, explicit setup, library and Collection scope, and Zotero-first source selection.
