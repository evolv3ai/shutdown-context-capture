# Shutdown Context Capture

A Windows 11 desktop automation script (AutoHotkey v2) that captures end-of-session context from terminals, VS Code, and Chrome browser tabs before shutdown or reboot, and appends structured summaries to your Obsidian daily journal note.

Designed for the daily ritual of preserving project context across reboots — open your sources, trigger the hotkey, confirm each source, and get a formatted Markdown entry added to today's daily note.

## Features

- **Global hotkeys** — capture active window or sweep all recognized sources
- **Multi-source capture** — Windows Terminal, PowerShell, VS Code, and Chrome
- **Interactive prompting** — Yes/No/Cancel for each source before closing
- **Obsidian integration** — appends formatted context to your daily journal note
- **Dry-run mode** — test capture behavior without closing anything or writing notes
- **Clipboard preservation** — saves and restores clipboard during capture operations
- **Structured output** — timestamped, source-labeled Markdown blocks with collapsible raw capture sections

---

## Installation

### Prerequisites

- **Windows 11** (the script targets Win32 API and window enumeration specific to Windows)
- **AutoHotkey v2.0 or later** — download from [autohotkey.com](https://www.autohotkey.com/)

### Steps

1. **Download and install AutoHotkey v2**
   - Visit [autohotkey.com/download/](https://www.autohotkey.com/download/)
   - Download the installer and run it
   - Choose the v2 installation option

2. **Download the script**
   - Save `shutdown-context-capture.ahk` to a folder of your choice (e.g. `C:\Tools\ShutdownContextCapture\`)

3. **Configure vault paths (if needed)**
   - Open the script in any text editor
   - Adjust the `ObsidianVaultRoot` and `DailyJournalsFolder` variables (see [Configuration](#configuration) below)
   - Default values assume your Obsidian vault is at `N:\Dropbox\03_Obsidian\00_main`

4. **Run the script**
   - Double-click `shutdown-context-capture.ahk` in File Explorer
   - An AutoHotkey icon will appear in your system tray — the script is now active

5. **Optional: Run at startup**
   - Press `Win+R`, type `shell:startup`, press Enter
   - Create a shortcut to `shutdown-context-capture.ahk` in the startup folder

---

## Hotkeys

| Hotkey | Action | Description |
|--------|--------|-------------|
| `Ctrl+Alt+L` | Capture active window | Captures context from the currently focused window (terminal, VS Code, or Chrome tab) |
| `Ctrl+Alt+Shift+L` | Sweep all sources | Enumerates all recognized terminal, VS Code, and Chrome windows, then captures each one with individual prompts |
| `Ctrl+Alt+O` | Open daily note | Opens today's Obsidian daily note in Obsidian via the `obsidian://` URI scheme |

### Prompt keyboard shortcuts

When the Yes/No/Cancel prompt appears:

| Key | Action |
|-----|--------|
| `Y` or `Enter` | **Yes** — capture and close |
| `N` | **No** — close without logging |
| `Escape` | **Cancel** — skip this source, leave it open |

---

## Configuration

All configuration is at the top of `shutdown-context-capture.ahk` (lines 10–50). Edit the values in your text editor before running the script.

### Terminal & app process lists

| Variable | Default | Description |
|----------|---------|-------------|
| `TerminalProcessList` | `["WindowsTerminal.exe", "powershell.exe", "pwsh.exe", "cmd.exe"]` | Processes recognized as terminal windows for capture |
| `VSCodeProcessList` | `["Code.exe"]` | Processes recognized as VS Code windows |
| `ChromeProcessList` | `["chrome.exe"]` | Processes recognized as Chrome browser windows |

### Obsidian vault paths

| Variable | Default | Description |
|----------|---------|-------------|
| `ObsidianVaultRoot` | `N:\Dropbox\03_Obsidian\00_main` | Root path to your Obsidian vault |
| `DailyJournalsFolder` | `05 Journal\Daily Journals` | Relative path from vault root to daily journal notes |
| `DailyNoteDateFormat` | `yyyy-MM-dd` | Date format used for daily note filenames (e.g. `26-05-24.md`) |
| `DailyNoteExtension` | `.md` | File extension for daily notes |
| `ObsidianVaultName` | `00_main` | Vault name used in `obsidian://` URI links |

### Capture timing (milliseconds)

| Variable | Default | Description |
|----------|---------|-------------|
| `CaptureDelayMs` | `300` | Delay after focusing a window before sending keystrokes |
| `CapturePostSelectDelayMs` | `200` | Delay after `Ctrl+A` (select all) before `Ctrl+C` (copy) |
| `CapturePostCopyDelayMs` | `200` | Delay after `Ctrl+C` before reading the clipboard |
| `CaptureRetryCount` | `2` | Number of retries if clipboard is empty after copy |

### Output & behavior

| Variable | Default | Description |
|----------|---------|-------------|
| `MaxCaptureLength` | `8000` | Maximum characters of raw captured text written to the daily note |
| `CloseOnNo` | `true` | Whether selecting "No" in the prompt also closes the source window |
| `ChromeTabOnly` | `true` | Whether "Yes"/"No" for Chrome closes only the current tab (vs. the entire window) |
| `DryRunMode` | `false` | When `true`, skips window closing and daily note writing — only simulates actions |
| `ErrorLogEnabled` | `true` | Enables structured error logging to file |
| `ErrorLogPath` | `%LOCALAPPDATA%\shutdown-context-capture\error.log` | File path for error logs |

---

## Dry-Run Mode

Dry-run mode lets you test the capture and prompting flow **without closing any windows** or **writing anything to your Obsidian daily note**. This is useful for:

- First-time setup and testing
- Verifying which windows are recognized
- Checking prompt behavior before using it for real

### How to enable

In `shutdown-context-capture.ahk`, set:

```ahk
DryRunMode := true
```

Save the file and reload the script (right-click the tray icon → Reload This Script).

### What happens in dry-run mode

- Prompts appear normally for each source
- Selecting "Yes" shows a tooltip: `DRY RUN: Would append <type> context to daily note`
- Selecting "No" shows a tooltip: `DRY RUN: Would close <window title>`
- **No windows are closed**
- **No content is written to the daily note**
- Captured text is still saved to the `captures\` folder (if any)

To exit dry-run mode, set `DryRunMode := false` and reload the script.

---

## Safety Notes

### Cancel behavior

- Selecting **Cancel** at any prompt **never closes anything**
- Cancel during **active-window capture** (`Ctrl+Alt+L`) aborts that single capture
- Cancel during **sweep** (`Ctrl+Alt+Shift+L`) aborts the entire sweep — all remaining sources are left open
- Cancel during a **Chrome tab cycle** leaves all tabs open and cycles back to the original tab

### Clipboard preservation

- The script saves the clipboard before any capture operation and restores it afterward
- If a capture fails mid-operation, the clipboard is still restored from the saved copy
- The only time clipboard content is overwritten is during the actual capture (e.g., `Ctrl+C`), and it is restored immediately after reading

### Fallback behavior

- If terminal text capture returns empty content, the script shows a "No text could be captured" warning but does not crash
- If VS Code terminal capture fails, it falls back to capturing the active editor text
- If Obsidian is not installed or the `obsidian://` URI scheme is unregistered, `Ctrl+Alt+O` shows a tooltip with the file path instead

### Error logging

Errors are written to `%LOCALAPPDATA%\shutdown-context-capture\error.log`. Each entry is timestamped. Turn off logging by setting `ErrorLogEnabled := false`.

---

## Obsidian Vault Setup

The script expects your Obsidian vault to have this structure (or you can adjust the variables):

```
N:\Dropbox\03_Obsidian\00_main\          ← ObsidianVaultRoot
├── 05 Journal\Daily Journals\           ← DailyJournalsFolder
│   ├── 25-12-15.md
│   ├── 25-12-16.md
│   └── ...
├── ...
```

### Configuration checklist

1. Verify your vault root path matches `ObsidianVaultRoot`
2. Verify your daily journal folder name matches `DailyJournalsFolder`
3. Verify your daily note filename format matches `DailyNoteDateFormat` (the default `yyyy-MM-dd` matches Obsidian's "Daily notes" core plugin format)
4. The vault name in `ObsidianVaultName` must match the name shown in Obsidian's vault switcher for the `obsidian://` URI link to work

### What each capture looks like in your daily note

Each captured source appends a block like this:

```
### [[Context]] captured at 22:14:00

**Terminal:** [[PowerShell session title]]
**Type:** Terminal
**Shell:** PowerShell

<details>
<summary>Raw Capture</summary>

```
...captured text...
```
</details>
```

The block includes:
- Timestamp of capture
- Source type (Terminal, VS Code, Chrome)
- Source title as an Obsidian wikilink
- Shell detection for terminals (PowerShell, Command Prompt, WSL)
- File/workspace info for VS Code captures
- URL for Chrome tab captures
- Collapsible raw capture section (truncated to `MaxCaptureLength` characters)

---

## File Overview

| File | Description |
|------|-------------|
| `shutdown-context-capture.ahk` | Main AutoHotkey v2 script — the automation script itself |
| `README.md` | This file — installation, configuration, and usage documentation |
| `MANUAL_TEST_CHECKLIST.md` | Manual test scenarios for Windows 11 verification |
| `captures\*.txt` | Captured text files saved during capture operations (created automatically) |
| `%LOCALAPPDATA%\shutdown-context-capture\error.log` | Error log file (created automatically when errors occur) |

---

## Known Limitations

### Chrome tab formatting in daily note

When Chrome tabs are captured during a `Ctrl+Alt+L` active capture, the source type is formatted as `Chrome Tab` (with space) rather than `Chrome` in the daily note output. This is a cosmetic formatting inconsistency in `AppendToDailyNote()` — captured content is identical regardless.

### Duplicate `openDailyNote` definition

The script contains a duplicate definition of the `openDailyNote()` function at the end of the file. Both definitions call `OpenDailyNoteInObsidian()` and are functionally identical. AutoHotkey v2 silently uses the last definition, so behavior is unaffected — the duplicate is a harmless copy-paste artifact.

### VS Code integrated terminal capture reliability

Capturing the VS Code integrated terminal requires the terminal panel to already be open. The script attempts to toggle it open with `` Ctrl+` ``, but this may not work reliably in all VS Code configurations. A fallback captures the active editor text instead.

### Chrome tab enumeration with duplicate titles

If multiple Chrome tabs share the same title and URL (e.g., multiple Gmail tabs), the enumerator may detect the duplicates early and stop cycling prematurely. In practice this is rare.

### Limited AutoHotkey v2 language features

AHK lacks built-in URL encoding and JSON support. URL encoding for the `obsidian://` link only handles space characters — other special characters in vault paths may cause the URI to fail.

---

## Syntax Check (AutoHotkey v2)

To verify the script has no syntax errors:

1. Right-click the script file → **Compile** (if you installed the compiler)
2. Or run from command line:
   ```
   "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" shutdown-context-capture.ahk
   ```
3. If there are syntax errors, AutoHotkey will show an error dialog with the line number

Alternatively, use the Ahk2Exe compiler to produce a standalone `.exe`:
```
"C:\Program Files\AutoHotkey\v2\Compiler\Ahk2Exe.exe" /in shutdown-context-capture.ahk /out shutdown-context-capture.exe
```

---

## License

Provided as-is for personal use within the Evolv3AI workflow.
