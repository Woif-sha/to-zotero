---
name: to-zotero
description: Read papers the user says are in Zotero, answer follow-ups about known Zotero papers, and search or analyze Zotero collections. Use for requests like “这篇 Zotero 里有，帮我看看” or “看 Zotero 的 MIS 文件夹”.
---

# to-zotero

Use the user's Zotero library read-only. Reuse the confirmed Zotero item for follow-up questions.

## MCP lifecycle

For research requests, start with the chat's Zotero tools. If a needed tool is missing, get the configured loopback endpoint and bearer-token environment variable with `codex mcp get llm_for_zotero --json`. Before connecting and for each direct call, require `enabled` to be `true`, the target tool to be included in `enabled_tools` if that list is set, and the target tool to be absent from `disabled_tools`. Keep the credential out of output. Initialize the MCP session (`initialize`, then `notifications/initialized`) and try the needed read-only `tools/call` once. Continue through that endpoint if it works. If direct access is disallowed or unavailable, or the call fails, follow the source priority below using the remaining enabled tools.

For a standalone `$to-zotero` or an explicit setup request, report status if the tools are available. Otherwise run `scripts/setup-llm-for-zotero.ps1` and report the result. Request one host restart if the script changed the configuration.

## Library scope

Pass an explicit `libraryID` to each Zotero call. Use `1` for the personal library unless the user or a prior result identifies another library.

## Scope and routing

- Treat “文件夹”, “目录”, and “folder” as Zotero Collections, never as filesystem paths.
- A named parent Collection includes its descendant Collections by default. Honor “只看当前集合” when the user explicitly excludes descendants.
- Resolve Collection names and paper identities before reading content. Ask for disambiguation when candidates are materially ambiguous.
- Use `library_search` to discover papers or Collections, `library_read` to confirm metadata, membership, attachments, and source context, `library_retrieve` for Collection-scoped retrieval and MinerU-indexed body evidence, and `paper_read` for a correctly targeted PDF read or explicit visual/PDF-page request.
- Read [workflows/paper-work.md](workflows/paper-work.md) for one- or multi-paper requests.
- Read [workflows/collection-work.md](workflows/collection-work.md) for one- or multi-Collection requests or large-corpus analysis.
- Read [references/source-and-evidence.md](references/source-and-evidence.md) whenever source selection, MinerU availability, fallback, figures, or citation boundaries matter.

## Source priority

For a Zotero paper question, start with Zotero. Retrieve MinerU text for the resolved parent item with `library_retrieve` and use snippets marked `sourceKind:"mineru"`. Read the same record's PDF if MinerU lacks the needed evidence. If Zotero is unavailable or neither library source answers the question, search the web directly for the same paper and cite the web source. Honor explicit source limits, such as MinerU only.

## Answer contract

- Keep each claim attached to the paper and Collection scope that supports it.
- Distinguish metadata, abstract, MinerU Markdown, PDF text, figures, retrieved synthesis, and model inference.
- Preserve retrieval coverage boundaries; sampled or ranked matches are not exhaustive library conclusions.
- Lead with the answer and name the relevant paper, figure, or table. When a key conclusion needs direct textual support, quote one short excerpt in a Markdown blockquote. Provide links to Markdown line numbers or PDFs only when explicitly requested.
- For a figure, read the matched PDF with `mode:"figures"` and its `figureLabels`. Use the same verified local image path for the Markdown preview and the original-image link on the next line.
- Use the smallest read that answers the question: a bounded `library_retrieve` query, or `overview`, `targeted`, `full`, `figures`, `visual`, or `capture` when `paper_read` is the appropriate source.
