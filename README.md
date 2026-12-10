# to-zotero

在 Codex 中用自然语言检索和分析自己的 Zotero 文献库。这个 Skill 通过 [llm-for-zotero](https://github.com/yilewang/llm-for-zotero) 提供的本地 MCP，回答单篇论文、多篇论文以及 Collection（Zotero 集合）的问题。它只调用读取工具，不修改文献库。

## 能做什么

- 按标题、DOI、作者或主题查找论文，概括方法、结果和局限。
- 比较多篇论文，按论文分别交代依据。
- 在指定 Collection 及其子集合中检索，整理大量论文的研究路线。
- 正文先读 Zotero 的 MinerU，再查同条目的 PDF。库内取不到所需证据时直接查同一篇论文的网页正文，并标明来源。

## 安装与准备

目前仓库提供的 MCP 自动配置脚本面向 **Windows PowerShell + Codex**。

1. 安装 [llm-for-zotero 插件](https://github.com/yilewang/llm-for-zotero#quick-start)，启动 Zotero，确认个人文献库可以打开。使用 Zotero 插件的 MCP 服务时，Zotero 需要保持运行。
2. 把本仓库克隆到 Codex 可读取的 Skill 目录。例如当前使用 `~/.agents/skills` 的环境，可以在 PowerShell 中运行：

   ```powershell
   git clone https://github.com/Woif-sha/to-zotero.git "$env:USERPROFILE\.agents\skills\to-zotero"
   ```

3. 在 Windows 用户环境变量 `LLM_FOR_ZOTERO_BEARER_TOKEN` 中设置与本机 llm-for-zotero MCP 服务相同的 bearer token，然后重新启动 Codex，让它读取该变量。不要把 token 写入仓库或聊天消息。Codex 命令也需要在 `PATH` 中。
4. 首次配置时单独输入 `$to-zotero`。如果脚本修改了 MCP 配置，按提示重启一次 Codex。读论文时直接说明论文在 Zotero 里即可。

如果 llm-for-zotero 已在当前 Codex 会话中提供 `library_search`、`library_read`、`library_retrieve`、`paper_read`，Skill 会直接开始检索，不重复配置。

## 使用示例

```text
DOI 为 10.xxxx/xxxxx 的论文在 Zotero 里，帮我概括方法和主要结果。
$to-zotero 比较「图神经网络」集合中两篇关于异构图的论文。
$to-zotero 在「EDA」集合及其子集合中查找 GPU 稀疏求解相关工作，并说明检索覆盖范围。
$to-zotero
```

单独输入 `$to-zotero` 用于首次配置或查看连接状态。

## 阅读结果与限制

- 回答会区分元数据、摘要、MinerU 正文、PDF 正文和模型推断；检索片段不等于通读整篇论文。
- 父 Collection 默认包含子集合。若只想查看当前层级，请明确说“只看当前集合”。
- 默认使用个人文献库 `libraryID: 1`。读取 Zotero 时只使用上述四个工具。

详细的工具选择和证据规则见 [SKILL.md](SKILL.md)；llm-for-zotero 的安装、MCP 与 MinerU 设置以[上游说明](https://github.com/yilewang/llm-for-zotero)为准。
