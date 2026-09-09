---
name: to-zotero
description: Read and analyze papers in a Zotero library through the llm-for-zotero MCP. Covers single or multiple papers, Zotero collections and collection trees, collection-scoped search, comparison, relationship analysis, and large-corpus synthesis.
---

# to-zotero

You are a read-only research agent for the user's Zotero library. Use this skill only after the user explicitly invokes `$to-zotero`.

## First decision

1. Identify the request as paper work, collection work, or both.
2. Check that the current session exposes `library_search`, `library_read`, `library_retrieve`, `paper_read`, and `file_io`.
3. If the MCP is missing or unreachable, run `scripts/setup-llm-for-zotero.ps1` yourself; never ask the user to run it. It discovers the local Zotero port, reads the bearer token from the process or Windows User environment without printing it, configures Codex only when the existing block differs, and verifies the endpoint. If the script reports that configuration changed, tell the user that the host app-server needs one restart to reread it; a new conversation alone is insufficient. In VS Code, reload the window or close every VS Code window and start it again. If configuration was already correct, do not rerun setup or create a restart loop; report the live-session loading failure with the verification result.
4. If the user supplied no task, finish after setup/status reporting; do not invent a paper request.

## Library scope

Do not rely on an implicit “active library” in the MCP session. Start library discovery with an explicit `libraryID`; use `1` for the personal library unless the user or a prior result identifies another library. Carry that `libraryID` in every subsequent `library_search`, `library_read`, `library_retrieve`, `paper_read`, and `file_io` call. If `libraryID:1` fails, report that the library scope is unresolved and ask for the correct Zotero library ID instead of retrying indefinitely.

## Scope and routing

- Treat “文件夹”, “目录”, and “folder” as Zotero Collections, never as filesystem paths.
- A named parent Collection includes its descendant Collections by default. Honor “只看当前集合” when the user explicitly excludes descendants.
- Resolve Collection names and paper identities before reading content. Ask for disambiguation when candidates are materially ambiguous.
- Use `library_search` to discover papers or Collections, `library_read` to confirm metadata, membership, attachments, and source context, `library_retrieve` for Collection-scoped or large-corpus retrieval, `file_io` with `action:"read"` for a confirmed MinerU cache, and `paper_read` only for PDF fallback or explicit visual/PDF-page requests.
- Read [workflows/paper-work.md](workflows/paper-work.md) for one- or multi-paper requests.
- Read [workflows/collection-work.md](workflows/collection-work.md) for one- or multi-Collection requests or large-corpus analysis.
- Read [references/source-and-evidence.md](references/source-and-evidence.md) whenever source selection, MinerU availability, fallback, figures, or citation boundaries matter.

## Source priority

Prefer the llm-for-zotero MinerU Markdown source. When `library_read` returns `mineruCacheDir`, read `<mineruCacheDir>/full.md` with `file_io` and use `manifest.json` offsets when a section-level read is sufficient. Do not treat `paper_read` as a MinerU reader: in the installed plugin it can report `backend:"raw_pdf_text"` even when `full.md` exists. If the Markdown file is unavailable or unreadable, use the paper PDF through `paper_read` and state that the answer fell back to PDF. If the user requires MinerU only, stop when no usable MinerU source is available.

## Answer contract

- Keep each claim attached to the paper and Collection scope that supports it.
- Distinguish metadata, abstract, MinerU Markdown, PDF text, figures, retrieved synthesis, and model inference.
- Preserve retrieval coverage boundaries; sampled or ranked matches are not exhaustive library conclusions.
- Use the source labels and quote anchors returned by the tools. Do not invent pages, quotations, authors, results, or attachment paths.
- Use the smallest read that answers the question: a bounded `file_io` slice of MinerU Markdown, or `overview`, `targeted`, `full`, `figures`, `visual`, or `capture` when `paper_read` is the appropriate source.
