# Manual Test Checklist — Shutdown Context Capture

> **Target:** `shutdown-context-capture.ahk` (AutoHotkey v2)
> **Platform:** Windows 11
> **See also:** [README.md](./README.md) for installation instructions, configuration reference, and hotkey table.

---

## Before You Begin

1. Install AutoHotkey v2 (see [README.md](./README.md#installation)).
2. Configure `ObsidianVaultRoot` and `DailyJournalsFolder` in the script to match your environment.
3. Run the static syntax check below to verify the script has no errors.
4. Have a **terminal window**, a **VS Code window**, and a **Chrome browser** with at least one tab open for the hotkey tests.

---

## 1. Static Syntax Check

Verify the script compiles without syntax errors.

### Preconditions
- AutoHotkey v2 installed at `C:\Program Files\AutoHotkey\v2\`
- `shutdown-context-capture.ahk` saved to disk

### Steps
1. Open a Command Prompt or PowerShell terminal.
2. Run:
   ```
   "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /iLib NUL shutdown-context-capture.ahk
   ```
   (The `/iLib NUL` flag performs a syntax check without executing the script.)

### Expected Observations
- Command completes silently with no error output.
- Exit code is 0.
- If there are syntax errors, AutoHotkey displays an error dialog with the offending line number.

> **Alternative:** Run the script directly: `"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" shutdown-context-capture.ahk` — if syntax is clean, the script starts and shows an AutoHotkey tray icon.

---

## 2. Ctrl+Alt+L — Active Terminal Window

Capture context from a focused terminal window.

### Preconditions
- Script is running (tray icon visible).
- A **Windows Terminal** or **PowerShell** window is open and focused.

### Steps
1. Ensure the terminal window has some visible output (e.g. run `dir` or `ls`).
2. Press `Ctrl+Alt+L`.
3. In the prompt dialog that appears, observe the source title and press **Y** (Yes).

### Expected Observations
- Prompt dialog appears with title containing the terminal window name and process name (e.g. `WindowsTerminal.exe`).
- After selecting Yes, a tooltip briefly appears: `Captured X chars → captures\<title>_<timestamp>.txt`.
- A `.txt` capture file is created in the `captures\` subdirectory with the terminal text.
- The terminal window closes after capture.
- If `DryRunMode` is enabled, the tooltip reads `DRY RUN: Would append Terminal context to daily note` and the terminal window remains open.

---

## 3. Ctrl+Alt+L — Active VS Code Window

Capture context from a focused VS Code window.

### Preconditions
- Script is running (tray icon visible).
- VS Code is open with at least one project/workspace loaded.
- The VS Code window is the active (focused) window.

### Steps
1. Ensure the VS Code integrated terminal has some visible output, or an editor tab is open with content.
2. Press `Ctrl+Alt+L`.
3. In the prompt dialog, press **Y** (Yes).

### Expected Observations
- Prompt dialog appears with the workspace name (and active editor filename if applicable).
- The script attempts to capture the integrated terminal first; if the terminal is not open, it falls back to capturing the active editor text.
- A capture file is written to `captures\`.
- The VS Code window closes.
- Tooltip confirms capture with character count.

---

## 4. Ctrl+Alt+L — Active Chrome Tab

Capture context from a focused Chrome browser window.

### Preconditions
- Script is running (tray icon visible).
- Chrome is open with at least one tab loaded.
- The Chrome window is the active (focused) window.

### Steps
1. Navigate to a distinct page in Chrome (e.g. `https://example.com`).
2. Press `Ctrl+Alt+L`.
3. Wait for the script to cycle through tabs.
4. For the first tab prompt, press **Y** (Yes).
5. For subsequent tab prompts (if multiple tabs), press **N** (No) or **Escape** (Cancel).

### Expected Observations
- The script enumerates all Chrome tabs in the active window.
- For each tab, a prompt appears showing the tab title and URL.
- Selecting Yes captures the tab URL and title to a file and appends a Chrome entry to the daily note.
- Selecting No closes the current tab (if `ChromeTabOnly` is true) or the entire window (if `ChromeTabOnly` is false).
- Selecting Cancel stops the tab cycle immediately, leaving all remaining tabs open.
- The URL is captured from the Chrome omnibox using `Ctrl+L` → `Ctrl+C`.

---

## 5. Ctrl+Alt+Shift+L — Full Sweep (All Sources)

Sweep all recognized terminal, VS Code, and Chrome windows.

### Preconditions
- Script is running.
- At least one terminal window, one VS Code window, and one Chrome window (with ≥1 tab) are open.

### Steps
1. Press `Ctrl+Alt+Shift+L`.
2. For each detected terminal window, observe the prompt and press **Y** (Yes) for the first one.
3. For subsequent terminal/VS Code prompts, press **Y** or **N** as desired.
4. If you reach Chrome tab prompts, press **Y** for a tab, then **Escape** to cancel remaining Chrome tabs.

### Expected Observations
- The script discovers all terminal windows first (per `TerminalProcessList`), then VS Code windows, then Chrome windows.
- Each terminal and VS Code window is prompted individually.
- After all terminal/VS Code windows are handled, Chrome tab enumeration begins.
- Selecting Cancel at any prompt stops the remaining sweep immediately.
- If no supported windows are found, a dialog reads: `No terminal, VS Code, or Chrome windows found.`

---

## 6. Ctrl+Alt+O — Open Obsidian Daily Note

Open today's Obsidian daily note via the `obsidian://` URI scheme.

### Preconditions
- Script is running.
- Obsidian is installed with the vault configured at `ObsidianVaultRoot` (default: `N:\Dropbox\03_Obsidian\00_main`).
- The vault name matches `ObsidianVaultName` (default: `00_main`).

### Steps
1. Press `Ctrl+Alt+O`.

### Expected Observations
- Obsidian opens (or comes to the foreground) and navigates to today's daily note.
- The daily note file path is built from `ObsidianVaultRoot` + `DailyJournalsFolder` + today's date (formatted per `DailyNoteDateFormat`) + `.md`.
- If Obsidian is not installed or the `obsidian://` URI scheme is unregistered, a tooltip appears showing the file path instead of opening Obsidian.

> **Note:** URL encoding in the script only handles spaces (`%20`). Other special characters in the vault path may cause the URI to fail.

---

## 7. Dry-Run Mode Verification

Test that dry-run mode prevents all destructive actions (window closing, note writing).

### Preconditions
- Script file is editable in a text editor.
- At least one terminal or VS Code window is open.

### Steps
1. Open `shutdown-context-capture.ahk` in a text editor.
2. Set `DryRunMode := true` in the config section (around line 46).
3. Save the file and reload the script (right-click tray icon → **Reload This Script**).
4. Open a terminal window with some content and press `Ctrl+Alt+L`.
5. In the prompt, press **Y** (Yes).
6. Observe the tooltip.
7. Press `Ctrl+Alt+Shift+L` and test with both Yes and No responses.
8. **Restore** `DryRunMode := false` and reload the script after testing.

### Expected Observations
- When answering Yes: tooltip reads `DRY RUN: Would append Terminal context to daily note` — **no** terminal window closes, **no** capture file is written, **no** daily note is modified.
- When answering No: tooltip reads `DRY RUN: Would close <window title>` — the source window remains open.
- Capture text is still saved to the `captures\` folder (if any).
- The script otherwise behaves identically to normal mode — prompts appear, clipboard is preserved, all logic runs.

---

## 8. Cancel Button Behavior

Verify that Cancel (Escape) leaves all windows and tabs untouched.

### Preconditions
- Script is running in normal mode (`DryRunMode := false`).
- A terminal window and a Chrome window (with ≥2 tabs) are open.

### Steps
1. Press `Ctrl+Alt+L` with the terminal window focused.
2. On the prompt, press **Escape** (Cancel).
3. Verify the terminal window is still open.
4. Press `Ctrl+Alt+L` with the Chrome window focused.
5. Wait for the first tab prompt and press **Escape** (Cancel).
6. Press `Ctrl+Alt+Shift+L`.
7. When the first terminal prompt appears, press **Escape** (Cancel).

### Expected Observations
- Cancel during active-window capture (`Ctrl+Alt+L`): the capture is aborted, the source window remains open, and no file is saved.
- Cancel during Chrome tab cycle: all tabs remain open, the browser cycles back to the original tab, and no Chrome entries are written.
- Cancel during sweep (`Ctrl+Alt+Shift+L`): the entire sweep stops immediately. All remaining unprocessed sources are left untouched.
- No error logs are generated for a cancelled capture.

---

## 9. No Button Behavior (CloseOnNo = true / false)

Test how the "No" response behaves with both `CloseOnNo` settings.

### Preconditions
- Script is running.
- Two terminal windows are open.

### Part A — CloseOnNo = true (default)
1. Verify `CloseOnNo := true` in the script config (line 49).
2. Press `Ctrl+Alt+L` with a terminal window focused.
3. On the prompt, press **N** (No).

#### Expected (CloseOnNo = true)
- The terminal window **closes**.
- No capture file is written.
- No daily note entry is created.

### Part B — CloseOnNo = false
1. Set `CloseOnNo := false` and reload the script.
2. Press `Ctrl+Alt+L` with the second terminal window focused.
3. On the prompt, press **N** (No).

#### Expected (CloseOnNo = false)
- The terminal window **remains open**.
- No capture file is written.
- No daily note entry is created.
- **Restore** `CloseOnNo := true` after testing.

---

## 10. Error Log Creation Test

Verify that errors are logged to the error log file.

### Preconditions
- Script is running.
- `ErrorLogEnabled` is set to `true` (default).
- Config variable paths that are deliberately wrong (see steps).

### Steps
1. Open the script and temporarily set `ObsidianVaultRoot` to a non-existent path (e.g. `Z:\Nonexistent\Vault`).
2. Reload the script.
3. Press `Ctrl+Alt+L` with a terminal window focused and answer **Y** (Yes).
4. The daily note append will fail because the vault path does not exist.
5. Navigate to `%LOCALAPPDATA%\shutdown-context-capture\error.log` and open the file.
6. **Restore** the correct `ObsidianVaultRoot` and reload the script.

### Expected Observations
- The `error.log` file exists at `%LOCALAPPDATA%\shutdown-context-capture\error.log`.
- The file contains at least one timestamped entry (e.g. `[2025-12-26 14:30:00] AppendToDailyNote: failed to append to 'Z:\Nonexistent\...' — ...`).
- Each entry is formatted as: `[YYYY-MM-DD HH:mm:ss] <message>`.
- The log directory is created automatically if it does not exist.
- If `ErrorLogEnabled` is set to `false`, no log file is created.

> **Note:** Error logging covers: empty captures, keystroke simulation failures, file write failures, unsupported source types, and Chrome tab enumeration failures.

---

## 11. Config Variable Change Test

Verify that changing key configuration variables affects script behavior.

### Preconditions
- Script is running.
- Script file is editable in a text editor.

### Part A — Change ObsidianVaultRoot
1. Change `ObsidianVaultRoot` to point to a different Obsidian vault root.
2. Reload the script.
3. Press `Ctrl+Alt+O` — the daily note should open in the new vault.

### Part B — Change DailyJournalsFolder
1. Change `DailyJournalsFolder` to a different subfolder (e.g. `06 Journal\Daily`).
2. Reload the script.
3. Press `Ctrl+Alt+L` with a terminal focused, answer Yes — the daily note entry should be written to the new folder path.

### Part C — Change MaxCaptureLength
1. Set `MaxCaptureLength := 100` (very short).
2. Reload the script.
3. Press `Ctrl+Alt+L` with a terminal that has significant output, answer Yes.
4. Check the daily note — the raw capture section should be truncated at 100 characters.
5. **Restore** `MaxCaptureLength := 8000` after testing.

### Part D — Change ChromeTabOnly
1. Set `ChromeTabOnly := false`.
2. Reload the script.
3. Press `Ctrl+Alt+L` with a Chrome window focused.
4. On the first tab prompt, press **N** (No).

#### Expected
- With `ChromeTabOnly := false`, pressing No closes the **entire Chrome window** (not just the current tab).
- **Restore** `ChromeTabOnly := true` after testing.

### Expected Observations (all parts)
- Each config change produces the corresponding behavioral change without errors.
- The script does not crash or show unexpected dialogs after config changes.
- Reloading the script (tray icon → Reload This Script) applies changes immediately.

---

## Known Cosmetic Issues

### Duplicate `openDailyNote()` function definition

The script contains a duplicate definition of the `openDailyNote()` function near the end of the file (last ~10 lines). Both definitions call `OpenDailyNoteInObsidian()` and are functionally identical. AutoHotkey v2 silently uses the last definition, so behavior is unaffected — the duplicate is a harmless copy-paste artifact.

This does not affect any test scenario in this checklist.

---

## Test Log

| # | Scenario | Date | Tester | Result (Pass/Fail) | Notes |
|---|----------|------|--------|--------------------|-------|
| 1 | Static Syntax Check | | | | |
| 2 | Ctrl+Alt+L — Terminal | | | | |
| 3 | Ctrl+Alt+L — VS Code | | | | |
| 4 | Ctrl+Alt+L — Chrome Tab | | | | |
| 5 | Ctrl+Alt+Shift+L — Full Sweep | | | | |
| 6 | Ctrl+Alt+O — Open Daily Note | | | | |
| 7 | Dry-Run Mode | | | | |
| 8 | Cancel Button Behavior | | | | |
| 9 | No Button (CloseOnNo) | | | | |
| 10 | Error Log Creation | | | | |
| 11 | Config Variable Change | | | | |
