[CmdletBinding()]
param(
  [switch]$SkipCodexConfig,
  [int]$LibraryID = 1
)

$ErrorActionPreference = "Stop"
$defaultPort = 23119
$serverName = "llm_for_zotero"
$coreTools = @("library_search", "library_read", "library_retrieve")
$optionalTools = @("paper_read", "file_io")
$configuredTools = @($coreTools + $optionalTools)

function Get-ProfilePrefs {
  $profileRoot = Join-Path $env:APPDATA "Zotero\Zotero\Profiles"
  if (-not (Test-Path -LiteralPath $profileRoot)) { return $null }
  $profiles = Get-ChildItem -LiteralPath $profileRoot -Directory -Force -ErrorAction SilentlyContinue
  foreach ($profile in $profiles) {
    $prefsPath = Join-Path $profile.FullName "prefs.js"
    if (Test-Path -LiteralPath $prefsPath) {
      return [pscustomobject]@{ Path = $prefsPath; Text = Get-Content -Raw -LiteralPath $prefsPath }
    }
  }
  return $null
}

function Get-PrefString([string]$text, [string]$key) {
  $escapedKey = [regex]::Escape($key)
  $match = [regex]::Match($text, ('user_pref\("' + $escapedKey + '",\s*"([^"]*)"\)'))
  if ($match.Success) { return $match.Groups[1].Value }
  return $null
}

$profilePrefs = Get-ProfilePrefs
if ($null -eq $profilePrefs) { throw "Zotero profile prefs.js was not found. Start Zotero once, then retry." }

$dataDir = Get-PrefString $profilePrefs.Text "extensions.zotero.dataDir"
if ([string]::IsNullOrWhiteSpace($dataDir)) { $dataDir = Join-Path $env:USERPROFILE "Zotero" }
$dataDir = $dataDir -replace '\\{2,}', '\'
$portText = Get-PrefString $profilePrefs.Text "extensions.zotero.httpServer.port"
$port = $defaultPort
if ($portText -match '^\d+$' -and [int]$portText -gt 0) { $port = [int]$portText }
$url = "http://127.0.0.1:$port/llm-for-zotero/mcp"

$mineruRoot = Join-Path $dataDir "llm-for-zotero-mineru"
$storageRoot = Join-Path $dataDir "storage"
$mineruCount = if (Test-Path -LiteralPath $mineruRoot) { @(Get-ChildItem -LiteralPath $mineruRoot -Recurse -File -Filter "full.md" -ErrorAction SilentlyContinue).Count } else { 0 }
$pdfCount = if (Test-Path -LiteralPath $storageRoot) { @(Get-ChildItem -LiteralPath $storageRoot -Recurse -File -Filter "*.pdf" -ErrorAction SilentlyContinue).Count } else { 0 }

Write-Output "Zotero data directory: $dataDir"
Write-Output "MCP endpoint: $url"
Write-Output "MinerU full.md files: $mineruCount"
Write-Output "PDF attachments: $pdfCount"

$tokenSource = "Process"
if ([string]::IsNullOrWhiteSpace($env:LLM_FOR_ZOTERO_BEARER_TOKEN)) {
  $userToken = [Environment]::GetEnvironmentVariable("LLM_FOR_ZOTERO_BEARER_TOKEN", "User")
  if (-not [string]::IsNullOrWhiteSpace($userToken)) {
    # Make the user-scoped value available to curl and the child codex process.
    # This does not alter the user's persistent environment or print the token.
    $env:LLM_FOR_ZOTERO_BEARER_TOKEN = $userToken
    $tokenSource = "User"
  }
}
if ([string]::IsNullOrWhiteSpace($env:LLM_FOR_ZOTERO_BEARER_TOKEN)) {
  throw "LLM_FOR_ZOTERO_BEARER_TOKEN is not set in the process or User environment. Set it for the Windows user, then fully restart Codex. The token is never printed or stored by this script."
}
Write-Output "Bearer token: available from $tokenSource environment scope."

$configChanged = $false
if (-not $SkipCodexConfig) {
  $codex = Get-Command codex -ErrorAction SilentlyContinue
  if ($null -eq $codex) { throw "The codex command was not found on PATH." }
  $codexHomePath = if ([string]::IsNullOrWhiteSpace($env:CODEX_HOME)) { Join-Path $env:USERPROFILE ".codex" } else { $env:CODEX_HOME }
  $configPath = Join-Path $codexHomePath "config.toml"
  $block = "[mcp_servers.$serverName]`r`nurl = `"$url`"`r`nbearer_token_env_var = `"LLM_FOR_ZOTERO_BEARER_TOKEN`"`r`nenabled_tools = [" + (($configuredTools | ForEach-Object { '"' + $_ + '"' }) -join ", ") + "]`r`n"
  $pattern = '(?ms)^\[mcp_servers\.' + [regex]::Escape($serverName) + '\]\r?\n.*?(?=^\[|\z)'
  $configText = if (Test-Path -LiteralPath $configPath) { Get-Content -Raw -LiteralPath $configPath } else { "" }
  $currentBlock = [regex]::Match($configText, $pattern).Value
  $normalize = { param([string]$value) $value.Trim().Replace("`r`n", "`n").Replace("`r", "`n") }
  $configurationMatches = -not [string]::IsNullOrWhiteSpace($currentBlock) -and (& $normalize $currentBlock) -eq (& $normalize $block)

  if ($configurationMatches) {
    Write-Output "Codex MCP configuration already correct; config.toml was not changed."
  } else {
    $existing = & codex mcp get $serverName 2>$null
    if ($LASTEXITCODE -eq 0) { & codex mcp remove $serverName | Out-Null }
    & codex mcp add $serverName --url $url --bearer-token-env-var LLM_FOR_ZOTERO_BEARER_TOKEN | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "Failed to add the Codex MCP server." }

    $configText = if (Test-Path -LiteralPath $configPath) { Get-Content -Raw -LiteralPath $configPath } else { "" }
    if ([regex]::IsMatch($configText, $pattern)) {
      $configText = [regex]::Replace($configText, $pattern, $block)
    } else {
      $configText = $configText.TrimEnd() + "`r`n`r`n" + $block
    }
    Set-Content -LiteralPath $configPath -Value $configText -NoNewline
    $configChanged = $true
    Write-Output "Codex MCP configuration updated for $serverName."
  }
}

function Invoke-McpJson([string]$body, [switch]$AllowEmpty) {
  $requestPath = Join-Path ([IO.Path]::GetTempPath()) ("to-zotero-request-" + [guid]::NewGuid().ToString("N") + ".json")
  [IO.File]::WriteAllText($requestPath, $body, (New-Object System.Text.UTF8Encoding($false)))
  $curlArgs = @(
    "-sS", "--max-time", "15", "-X", "POST",
    "-H", "Authorization: Bearer $($env:LLM_FOR_ZOTERO_BEARER_TOKEN)",
    "-H", "Content-Type: application/json",
    "-H", "Accept: application/json, text/event-stream",
    "--data-binary", "@$requestPath", $url
  )
  try {
    $raw = & curl.exe @curlArgs 2>$null
    if ($LASTEXITCODE -ne 0) { throw "MCP endpoint request failed. Start Zotero and verify the llm-for-zotero MCP endpoint." }
    $rawText = ($raw -join "`n").Trim()
    if ([string]::IsNullOrWhiteSpace($rawText)) {
      if ($AllowEmpty) { return $null }
      throw "MCP endpoint returned an empty response."
    }
    try { return ($rawText | ConvertFrom-Json) }
    catch { throw "MCP endpoint returned invalid JSON." }
  } finally {
    Remove-Item -LiteralPath $requestPath -Force -ErrorAction SilentlyContinue
  }
}

function Send-McpNotification([string]$body) {
  $requestPath = Join-Path ([IO.Path]::GetTempPath()) ("to-zotero-request-" + [guid]::NewGuid().ToString("N") + ".json")
  [IO.File]::WriteAllText($requestPath, $body, (New-Object System.Text.UTF8Encoding($false)))
  $curlArgs = @(
    "-sS", "--max-time", "15", "-X", "POST",
    "-H", "Authorization: Bearer $($env:LLM_FOR_ZOTERO_BEARER_TOKEN)",
    "-H", "Content-Type: application/json",
    "-H", "Accept: application/json, text/event-stream",
    "--data-binary", "@$requestPath", $url
  )
  try {
    & curl.exe @curlArgs 1>$null 2>$null
    if ($LASTEXITCODE -ne 0) { throw "MCP initialization notification failed." }
  } finally {
    Remove-Item -LiteralPath $requestPath -Force -ErrorAction SilentlyContinue
  }
}

$initialize = '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"to-zotero-setup","version":"1.0.0"}}}'
$initResponse = Invoke-McpJson $initialize
if ($null -eq $initResponse.result.serverInfo) { throw "MCP initialize did not return server information." }

$initialized = '{"jsonrpc":"2.0","method":"notifications/initialized","params":{}}'
Send-McpNotification $initialized

$listRequest = '{"jsonrpc":"2.0","id":2,"method":"tools/list","params":{}}'
$listResponse = Invoke-McpJson $listRequest
$toolNames = @($listResponse.result.tools | ForEach-Object { $_.name })
$missingCore = @($coreTools | Where-Object { $_ -notin $toolNames })
if ($missingCore.Count -gt 0) { throw "MCP connected, but core tools are missing: $($missingCore -join ', ')" }
$availableOptional = @($optionalTools | Where-Object { $_ -in $toolNames })
$missingOptional = @($optionalTools | Where-Object { $_ -notin $toolNames })

$libraryProbeRequest = '{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"library_search","arguments":{"entity":"libraries","mode":"list","libraryID":' + $LibraryID + '}}}'
$libraryProbe = Invoke-McpJson $libraryProbeRequest
$libraryProbeText = $libraryProbe.result.content[0].text | ConvertFrom-Json
if (-not $libraryProbeText.ok) { throw "MCP tools are available, but libraryID $LibraryID could not be opened. Pass -LibraryID with a valid Zotero library ID." }
$libraryName = $libraryProbeText.result.results[0].name

Write-Output "MCP initialize: OK ($($initResponse.result.serverInfo.name))"
Write-Output "Core tools: OK ($($coreTools -join ', '))"
Write-Output "Optional tools exposed: $($availableOptional -join ', ')"
if ($missingOptional.Count -gt 0) { Write-Output "Optional tools not exposed: $($missingOptional -join ', '); MinerU indexed retrieval remains available through library_retrieve." }
Write-Output "Library scope: OK (libraryID $LibraryID, $libraryName)"
Write-Output "Endpoint verification: OK"
if ($configChanged) {
  Write-Output "Configuration changed. Fully restart the Codex host once so its app-server rereads config.toml; a new conversation alone is insufficient."
} elseif (-not $SkipCodexConfig) {
  Write-Output "Configuration was already correct. Do not rerun setup; no config.toml restart cycle was introduced."
}
