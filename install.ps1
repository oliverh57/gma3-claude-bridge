# Installs the grandMA3 Claude bridge on Windows.
#
#   powershell -ExecutionPolicy Bypass -File install.ps1         (or double-click install.cmd)
#   powershell -ExecutionPolicy Bypass -File install.ps1 -Yes    install Python without asking
#
# Run it again after pulling or editing the repo: it copies the latest files into MA.
# Needs no admin rights.

param([switch]$Yes)

$ErrorActionPreference = "Stop"
$Repo = $PSScriptRoot
$Library = Join-Path $env:ProgramData "MALightingTechnology\gma3_library"
$Plugins = Join-Path $Library "datapools\plugins"
$Mailbox = Join-Path $Plugins "claude_mailbox"

function Write-Step($text) { Write-Host "`n== $text" -ForegroundColor Cyan }

# A real Python prints its own path. The Microsoft Store placeholder prints nothing.
function Find-Python {
    $candidates = @()
    foreach ($name in "py", "python", "python3") {
        $cmd = Get-Command $name -ErrorAction SilentlyContinue
        if ($cmd) { $candidates += , @($cmd.Source, $(if ($name -eq "py") { "-3" } else { $null })) }
    }
    foreach ($dir in Get-ChildItem "$env:LOCALAPPDATA\Programs\Python\Python3*" -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending) {
        $candidates += , @((Join-Path $dir.FullName "python.exe"), $null)
    }
    foreach ($c in $candidates) {
        if (-not (Test-Path $c[0])) { continue }
        try {
            $argList = @()
            if ($c[1]) { $argList += $c[1] }
            $argList += "-c", "import sys; assert sys.version_info >= (3, 8); print(sys.executable)"
            $exe = & $c[0] @argList 2>$null
            if ($LASTEXITCODE -eq 0 -and $exe -and (Test-Path $exe)) { return $exe.Trim() }
        } catch { }
    }
    return $null
}

Write-Step "Python"
$Python = Find-Python
if (-not $Python) {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        throw "No Python 3 found and winget is not available. Install Python 3 from python.org, then run this again."
    }
    if (-not $Yes) {
        $answer = Read-Host "Python 3 is not installed. Install Python 3.13 for this user with winget? [Y/n]"
        if ($answer -and $answer -notmatch "^[Yy]") { throw "Python is required. Nothing was installed." }
    }
    winget install --id Python.Python.3.13 --scope user --silent --accept-package-agreements --accept-source-agreements
    $Python = Find-Python
    if (-not $Python) { throw "Python installed, but it could not be found. Open a new terminal and run this again." }
}
Write-Host "Using $Python"

Write-Step "MA library"
if (-not (Test-Path $Library)) {
    throw "No grandMA3 library at $Library. Install grandMA3 onPC and start it once, then run this again."
}
New-Item -ItemType Directory -Force $Plugins | Out-Null
Write-Host $Plugins

Write-Step "Copying files"
$files = @(
    "ClaudeMailbox.lua", "ClaudeMailbox.xml", "ClaudeMailbox25.lua", "ClaudeMailbox25.xml",
    "claude_mailbox\ma3.py", "claude_mailbox\ma3_mcp.py",
    "claude_mailbox\dashboard\index.html", "claude_mailbox\dashboard\server.py"
)
foreach ($f in $files) {
    $target = Join-Path $Plugins $f
    New-Item -ItemType Directory -Force (Split-Path $target) | Out-Null
    Copy-Item (Join-Path $Repo $f) $target -Force
    Write-Host "  $f"
}

Write-Step "Mailbox folders"
foreach ($d in "requests", "responses", "archive", "v25\requests", "v25\responses", "v25\archive") {
    New-Item -ItemType Directory -Force (Join-Path $Mailbox $d) | Out-Null
}
Write-Host $Mailbox

Write-Step "Claude Code (.mcp.json)"
$server = (Join-Path $Mailbox "ma3_mcp.py") -replace "\\", "/"
$py = $Python -replace "\\", "/"
$writer = @'
import json, sys
path, python, server = sys.argv[1:]
config = {"mcpServers": {
    "grandma3": {"command": python, "args": [server]},
    "grandma3-25": {"command": python, "args": [server], "env": {"MA3_MAILBOX": "v25"}},
}}
with open(path, "w", newline="\n") as f:
    f.write(json.dumps(config, indent=2) + "\n")
'@
# Run from a file: Windows PowerShell mangles quotes in arguments passed to programs.
$script = Join-Path $env:TEMP "gma3_write_mcp.py"
[IO.File]::WriteAllText($script, $writer, (New-Object Text.UTF8Encoding $false))
& $Python $script (Join-Path $Repo ".mcp.json") $py $server
$code = $LASTEXITCODE
Remove-Item $script
if ($code -ne 0) { throw "Could not write .mcp.json" }
Write-Host "Wrote $(Join-Path $Repo '.mcp.json')"

Write-Step "Plugin status"
foreach ($box in @(@{ Name = "2.5 (ClaudeMailbox25)"; Value = "v25" }, @{ Name = "2.3/2.4 (ClaudeMailbox)"; Value = "" })) {
    $env:MA3_MAILBOX = $box.Value
    $status = & $Python (Join-Path $Mailbox "ma3.py") status 2>&1 | Select-Object -First 1
    Write-Host ("  {0}: {1}" -f $box.Name, $status)
}
Remove-Item Env:MA3_MAILBOX -ErrorAction SilentlyContinue

Write-Host @"

Done. In grandMA3 onPC:
  1. In the Plugins pool, import ClaudeMailbox25 (2.5) or ClaudeMailbox (2.3/2.4).
     If it was imported before, stop it and re-import so MA picks up the new Lua.
  2. On the command line: Plugin "ClaudeMailbox25" "start"   (or "confirm" to approve each request)
Then restart Claude Code in this folder so it loads .mcp.json.
"@ -ForegroundColor Green
