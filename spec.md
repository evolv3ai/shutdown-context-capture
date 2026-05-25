# Shutdown Context Capture

Build a Windows 11 desktop helper app/script that automates evolv3ai's daily reboot/shutdown handoff ritual.

## Problem
The user reboots a Windows 11 PC 1-2 times per day. Before rebooting, they manually open an Obsidian daily journal note and paste short end-of-session summaries from many sources: VS Code terminals, WSL terminals, PowerShell/Windows Terminal sessions, and now Chrome tabs. Then they close each source. The goal is to make this fast and low-friction while preserving enough project context to resume later.

Recent daily-note style examples from the user's vault look like:

```md
[[skillteam6 CLAUDE.md patched in three places]]
[[iii-dash mmca-bridge shipped]]
[[3 commits in skillteam6]]
set up runpodctl in win native
```

```md
[[tweaked runpopd template in metapi]]
[[wired up gsd-2 in wsl]]
[[9 commits in tac-lead-agents wsl]]
[[added file organizer team config]]
NEED TO FINISH EVENTS API!!
```

The app should append compact source-specific summaries to the current daily note and optionally keep raw captured detail under collapsible sections.

## Product name
Suggested repo/app name: `shutdown-context-capture`.

## Technical constraints
- Target OS: Windows 11.
- Prefer an implementation that can be run immediately by a non-developer on Windows.
- Strongly prefer AutoHotkey v2 for the first version because it can enumerate/focus/close Windows apps, read clipboard, send keystrokes, display yes/no/cancel prompts, and bind global hotkeys without requiring a large app framework.
- The repository lives in WSL at `/home/wsladmin/dev/shutdown-context-capture`, but the runtime target is Windows native. If scripts need Windows paths, include clear docs for running from Windows.
- Obsidian vault path must default to `N:\Dropbox\03_Obsidian\00_main`.
- Daily journals folder defaults to `05 Journal\Daily Journals`.
- Daily note filename format defaults to `yy-MM-dd.md`, e.g. `26-05-24.md`.
- Do not require cloud services or external APIs.
- Do not install global npm packages.
- Do not close a source until the user confirms `Yes` or `No` in the prompt. `Cancel` must abort the current item and leave it open.

## Core user flow
1. User triggers a global hotkey before reboot/shutdown.
2. App builds a queue of relevant sources:
   - Windows Terminal / PowerShell / Command Prompt / WSL terminal windows.
   - VS Code windows, including the integrated terminal content if feasible.
   - Chrome browser tabs. Capture at minimum page title + URL; capture selected text or visible/body text if feasible without being invasive.
3. For each source, app focuses it and tries to capture context.
4. App shows a popup: `Log X?` with buttons `Yes | No | Cancel`.
   - `Yes`: append captured summary/context to the daily note, then close the source/tab/window.
   - `No`: do not log, but still close that source/tab/window.
   - `Cancel`: skip logging and do not close that source; abort the sweep or let the user decide in a documented way.
5. App moves to the next source until done.
6. App opens or leaves updated Obsidian note available for review.

## Hotkeys
Implement and document at least three useful hotkeys:
- `Ctrl+Alt+L`: Log/close only the currently active window or Chrome tab.
- `Ctrl+Alt+Shift+L`: Sweep all recognized sources and prompt each one.
- `Ctrl+Alt+O`: Open today's Obsidian daily note.

Also make the popup keyboard-friendly:
- `Y` or Enter activates Yes.
- `N` activates No.
- `Esc` activates Cancel.

## Capture behavior requirements
### Terminal windows
Capture best-effort context:
- Window title.
- Process/app name.
- If feasible, selected/visible terminal text via standard copy keystrokes, clipboard, or UI Automation.
- If full text capture is risky, document the limitation and provide a manual fallback: user can select/copy text first, then trigger active-window log.

### VS Code
Capture:
- VS Code window title/workspace name.
- Active editor title if available from the window title.
- Integrated terminal text if feasible; otherwise, capture currently selected text or clipboard fallback.
- Close VS Code window only after confirmation.

### Chrome tabs
Capture at minimum:
- Tab/window title.
- URL by focusing address bar and copying it.
- Optional: selected text or page text if feasible. Avoid destructive changes. Restore clipboard after capture where practical.
- Close only the current tab after confirmation, not the entire browser window, unless the user configured otherwise.

## Daily note output requirements
- Ensure the daily note directory exists.
- If today's note does not exist, create it.
- Append entries without destroying existing content.
- Format should be concise and Obsidian-friendly.
- For each logged source, append a one-line wikilink-ish summary like `[[<short summary>]]` when possible, plus an optional detail block.
- Include timestamp, source type, title, URL if any, and captured raw text in a collapsible/details-ish Markdown section or clearly separated block.
- Avoid huge dumps: truncate raw captured text to a configurable max length (default 4000-8000 chars).

Example desired output:

```md
[[Chrome: Canonry localhost status page]]

> [!info]- Shutdown Context Capture — 2026-05-24 22:14
> Source: Chrome
> Title: Canonry Dashboard
> URL: http://localhost:4100/
> Summary: Canonry dashboard was open on first site larrysinteriors.com.
> Captured:
> ```text
> ...captured page/title/text truncated...
> ```
```

Markdown must remain valid even if captured text contains triple backticks; escape or fence safely.

## Configuration
Provide a simple config file or top-of-script settings for:
- Vault root path.
- Daily journals relative path.
- Note date format.
- Max raw capture length.
- Whether `No` closes the source (default true).
- Whether Chrome `Yes/No` closes current tab or window (default current tab).
- Optional allow/deny window title patterns.

## Safety/UX requirements
- Prompts must clearly show what will be closed.
- `Cancel` never closes anything.
- Preserve and restore clipboard after capture whenever practical.
- If capture fails, still prompt with title/source so user can decide to close or skip.
- Write an error log next to the script or in `%LOCALAPPDATA%\ShutdownContextCapture\logs`.
- Provide a dry-run/test mode that captures and writes to a test note or displays without closing windows.
- Include a README with installation/run instructions, hotkeys, safety notes, and known limitations.

## Verification requirements
Because Linux/WSL cannot fully exercise Windows GUI automation, include at least:
- Static syntax check instructions for AutoHotkey v2.
- A dry-run mode that can be run without closing anything.
- A small PowerShell helper/test script or documented manual test checklist.
- Unit-testable helper functions if using a language that supports them; otherwise include a parsing/formatting test script that validates note formatting and path generation.

## Out of scope for v1
- Full OCR/screenshot capture.
- AI summarization via API.
- Deep Chrome DevTools Protocol integration unless it is easy and robust.
- Perfect capture of all VS Code integrated terminals; best-effort is acceptable with documented limitations.
- Installer/MSI. A documented `.ahk` script and optional compile instructions are enough.

## Deliverables
- Working Windows automation script/app.
- README.md.
- Example config.
- A test/dry-run script or checklist.
- Git commits made by GSD as it works.
