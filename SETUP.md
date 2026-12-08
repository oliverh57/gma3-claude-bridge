# Setup

Needs macOS or Windows, grandMA3 onPC 2.3, 2.4 or 2.5, and Python 3 (standard library only).

The plugins and the Python client meet in a mailbox folder inside the MA library:

| OS | MA plugins folder |
| --- | --- |
| macOS | `~/MALightingTechnology/gma3_library/datapools/plugins` |
| Windows | `C:\ProgramData\MALightingTechnology\gma3_library\datapools\plugins` |

The plugins work out which one to use on their own. Everything below must end up in
that folder.

## Quick install

Clone the repo anywhere, then run the installer from the clone:

| OS | Command |
| --- | --- |
| Windows | double-click `install.cmd`, or `powershell -ExecutionPolicy Bypass -File install.ps1` |
| macOS | `./install.sh` |

It finds Python (on Windows it offers to install it with winget), copies the plugins
and scripts into the MA plugins folder, creates the mailbox folders, writes
`.mcp.json` with this machine's paths and shows whether the plugins are running. Run
it again after pulling or editing the repo.

Then do step 4 below in MA and restart Claude Code. The rest of this page covers the
same steps by hand.

## 1. Install Python (Windows only)

macOS already has `python3`. On Windows, the `python` command that comes with the
system only opens the Microsoft Store, so install the real one:

```powershell
winget install --id Python.Python.3.13 --scope user
```

Then open a new terminal so `python` is on the PATH. Check with `python --version`.

## 2. Put the files in the MA plugins folder

**macOS.** If the plugins folder doesn't exist yet, clone straight into it:

```bash
git clone https://github.com/oliverh57/gma3-claude-bridge.git ~/MALightingTechnology/gma3_library/datapools/plugins
```

If that folder already exists, clone somewhere else and copy the files in.

**Windows.** The plugins folder usually exists already and holds other plugins, so
clone somewhere else and copy the files in:

```powershell
git clone https://github.com/oliverh57/gma3-claude-bridge.git
cd gma3-claude-bridge
$plugins = "C:\ProgramData\MALightingTechnology\gma3_library\datapools\plugins"
Copy-Item ClaudeMailbox.lua, ClaudeMailbox.xml, ClaudeMailbox25.lua, ClaudeMailbox25.xml $plugins
Copy-Item claude_mailbox $plugins -Recurse -Force
```

MA and the MCP server run from these copies, not from the clone. After you pull or
edit anything, copy it in again.

## 3. Create the mailbox folders

macOS:

```bash
cd ~/MALightingTechnology/gma3_library/datapools/plugins/claude_mailbox && mkdir -p requests responses archive v25/requests v25/responses v25/archive
```

Windows (PowerShell):

```powershell
cd C:\ProgramData\MALightingTechnology\gma3_library\datapools\plugins\claude_mailbox
foreach ($d in "requests","responses","archive","v25\requests","v25\responses","v25\archive") { New-Item -ItemType Directory -Force $d }
```

## 4. Import and start the plugin in MA

In the Plugins pool, import `ClaudeMailbox` (2.3 or 2.4) or `ClaudeMailbox25` (2.5). Then
on the command line:

```
Plugin "ClaudeMailbox" "start"
```

| Command | Effect |
| --- | --- |
| `Plugin "ClaudeMailbox"` | start, or stop if running |
| `Plugin "ClaudeMailbox" "start"` | start with no confirmation |
| `Plugin "ClaudeMailbox" "confirm"` | start, asking on the console before each request |
| `Plugin "ClaudeMailbox" "stop"` | stop |

For 2.5, use `ClaudeMailbox25` in place of `ClaudeMailbox`.

2.3 and 2.4 both run `ClaudeMailbox` and share its mailbox, so start it in only one of
them at a time. 2.5 has its own mailbox and can run alongside either.

`Plugin "ClaudeMailbox"` with no argument stops the plugin if it's already running.
Use `"start"` or `"confirm"` so you don't stop it by accident.

MA keeps its own copy of the plugin's Lua from when you imported it. After you change
a `.lua` file, stop the plugin and re-import it (or reload it in the plugin editor).

## 5. Check it from a terminal

macOS:

```bash
cd ~/MALightingTechnology/gma3_library/datapools/plugins/claude_mailbox && python3 ma3.py status
```

```bash
python3 ma3.py run -e 'return 1+1'
```

For 2.5, put `MA3_MAILBOX=v25` before each command.

Windows (PowerShell):

```powershell
cd C:\ProgramData\MALightingTechnology\gma3_library\datapools\plugins\claude_mailbox
python ma3.py status
python ma3.py run -e 'return 1+1'
```

For 2.5, run `$env:MA3_MAILBOX="v25"` first.

PowerShell drops the inner double quotes from `-e` arguments, so `-e 'Printf("hi")'`
breaks. Pipe the snippet in instead:

```powershell
'Printf("hi"); return 1+1' | python ma3.py run -
```

`status` should say `plugin: running` with a heartbeat a few seconds old.

## 6. Claude Code

Open Claude Code in the repo. It reads `.mcp.json` there, which registers
`grandma3` (2.3/2.4) and `grandma3-25` (2.5). The paths in it differ on every machine,
so git doesn't track it: the installer writes it. By hand, create it with `command`
set to your Python and the script path set to `ma3_mcp.py` in your MA plugins folder:

```json
{
  "mcpServers": {
    "grandma3": {
      "command": "<python>",
      "args": ["<plugins folder>/claude_mailbox/ma3_mcp.py"]
    },
    "grandma3-25": {
      "command": "<python>",
      "args": ["<plugins folder>/claude_mailbox/ma3_mcp.py"],
      "env": { "MA3_MAILBOX": "v25" }
    }
  }
}
```

| OS | `<python>` | `<plugins folder>` |
| --- | --- | --- |
| macOS | `/opt/homebrew/bin/python3` (or `which python3`) | `/Users/<you>/MALightingTechnology/gma3_library/datapools/plugins` |
| Windows | `C:/Users/<you>/AppData/Local/Programs/Python/Python313/python.exe` (or `(Get-Command python).Source`) | `C:/ProgramData/MALightingTechnology/gma3_library/datapools/plugins` |

Forward slashes work on Windows. Restart Claude Code after you change `.mcp.json`.

## Dashboard (optional)

```bash
python3 claude_mailbox/dashboard/server.py
```

On Windows, use `python` in place of `python3`. Then open http://127.0.0.1:8733. Add
`--no-console` to read the mailbox files only and send nothing to MA.
