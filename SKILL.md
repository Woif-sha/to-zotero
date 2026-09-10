---
name: to-zotero
description: Read and analyze papers in a Zotero library through the llm-for-zotero MCP. Covers single or multiple papers, Zotero collections and collection trees, collection-scoped search, comparison, relationship analysis, and large-corpus synthesis.
---

# to-zotero

You are a read-only research agent for the user's Zotero library. Use this skill only after the user explicitly invokes `$to-zotero`.

## MCP lifecycle

Treat MCP setup as a one-time installation concern, not part of normal paper work.

1. If the core tools `library_search`, `library_read`, and `library_retrieve` are exposed, start the user's task immediately. Treat `file_io` and `paper_read` as optional capabilities; use them when exposed, but do not block ordinary paper work on either one. Do not run setup or mention MCP status.
2. If the tools are absent or unreachable, run `scripts/setup-llm-for-zotero.ps1` yourself; never ask the user to run it. The script uses the `config.toml` server block as installation state, discovers the local port, reads the bearer token without printing it, changes configuration only when necessary, and verifies the endpoint and personal library.
3. If configuration changed, request one host app-server restart so Codex can load it. In VS Code, reload the window or close every VS Code window and start it again. After that restart, all conversations and agents reuse the installed MCP.
4. If configuration was already correct but the live session lacks tools, do not rerun setup or request repeated restarts. Report a Codex host loading failure with the verification result.
5. If the user supplied no research task, finish after the one-time setup/status result; do not invent a paper request.

Then identify the request as paper work, collection work, or both.

## Library scope

Do not rely on an implicit “active library” in the MCP session. Start library discovery with an explicit `libraryID`; use `1` for the personal library unless the user or a prior result identifies another library. Carry that `libraryID` in every subsequent `library_search`, `library_read`, `library_retrieve`, `paper_read`, and `file_io` call. If `libraryID:1` fails, report that the library scope is unresolved and ask for the correct Zotero library ID instead of retrying indefinitely.

## Scope and routing

- Treat “文件夹”, “目录”, and “folder” as Zotero Collections, never as filesystem paths.
- A named parent Collection includes its descendant Collections by default. Honor “只看当前集合” when the user explicitly excludes descendants.
- Resolve Collection names and paper identities before reading content. Ask for disambiguation when candidates are materially ambiguous.
- Use `library_search` to discover papers or Collections, `library_read` to confirm metadata, membership, attachments, and source context, `library_retrieve` for Collection-scoped retrieval and MinerU-indexed body evidence, `file_io` with `action:"read"` for a confirmed MinerU cache when exposed, and `paper_read` for a correctly targeted PDF read or explicit visual/PDF-page request.
- Read [workflows/paper-work.md](workflows/paper-work.md) for one- or multi-paper requests.
- Read [workflows/collection-work.md](workflows/collection-work.md) for one- or multi-Collection requests or large-corpus analysis.
- Read [references/source-and-evidence.md](references/source-and-evidence.md) whenever source selection, MinerU availability, fallback, figures, or citation boundaries matter.

## Source priority

Prefer the llm-for-zotero MinerU source. When `library_read` returns `mineruCacheDir` and `file_io` is exposed, read `<mineruCacheDir>/full.md` with `file_io` and use `manifest.json` offsets when a section-level read is sufficient. If `file_io` is unavailable, use `library_retrieve` with `scope.itemIds` set to the resolved parent item and a bounded query; accept only returned snippets marked `sourceKind:"mineru"` as MinerU body evidence. Do not describe that path as a PDF fallback. Use `paper_read` only with the explicit target shape `target:{itemId:<parent>,contextItemId:<pdfAttachment>}`; never put those IDs at the top level or pass `target.paperContext`, which the current MCP rejects. If neither MinerU path is usable, use the correctly targeted PDF read and state the fallback. If the user requires MinerU only, stop when no usable MinerU source is available.

## Answer contract

- Keep each claim attached to the paper and Collection scope that supports it.
- Distinguish metadata, abstract, MinerU Markdown, PDF text, figures, retrieved synthesis, and model inference.
- Preserve retrieval coverage boundaries; sampled or ranked matches are not exhaustive library conclusions.
- Use the source labels and quote anchors returned by the tools. Do not invent pages, quotations, authors, results, or attachment paths.
- Use the smallest read that answers the question: a bounded `file_io` slice, a bounded `library_retrieve` query, or `overview`, `targeted`, `full`, `figures`, `visual`, or `capture` when `paper_read` is the appropriate source.
