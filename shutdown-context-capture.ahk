; ============================================================================
; shutdown-context-capture.ahk — AutoHotkey v2
; Capture terminal/editor/browser context before shutdown or reboot.
; ============================================================================
#Requires AutoHotkey v2.0

; ============================================================================
; CONFIG — Adjust these values to match your environment
; ============================================================================

; NOTE: every config value below is declared `global` so it becomes a
; super-global — visible inside all functions. A plain top-level assignment
; in AHK v2 is an ordinary global that functions cannot read without a
; declaration, which would throw "variable has not been assigned a value".

; --- Terminal processes to enumerate for capture ---
global TerminalProcessList := [
    "WindowsTerminal.exe",
    "powershell.exe",
    "pwsh.exe",
    "cmd.exe"
]

; --- VS Code processes to enumerate for capture ---
global VSCodeProcessList := [
    "Code.exe"
]

; --- Chrome browser processes to enumerate for capture ---
global ChromeProcessList := [
    "chrome.exe"
]

; --- Obsidian vault ---
global ObsidianVaultRoot      := "N:\Dropbox\03_Obsidian\00_main"
global DailyJournalsFolder    := "05 Journal\Daily Journals"
global DailyNoteDateFormat    := "yyyy-MM-dd"
global DailyNoteExtension     := ".md"
global ObsidianVaultName      := "00_main"

; --- Capture timing (milliseconds) ---
global CaptureDelayMs         := 300   ; delay after focusing a window before keystrokes
global CapturePostSelectDelayMs := 200 ; delay after Ctrl+A (select all) before Ctrl+C
global CapturePostCopyDelayMs := 200   ; delay after Ctrl+C before reading clipboard
global CaptureRetryCount      := 2     ; retries if clipboard is empty after copy

; --- Max raw capture length for note output ---
global MaxCaptureLength       := 8000

; --- Behavior ---
global CloseOnNo              := true  ; whether "No" in prompt closes the source
global ChromeTabOnly          := true  ; "Yes"/"No" for Chrome closes tab (not window)

; --- Debug / dry-run ---
global DryRunMode             := false                    ; skip close/skip write when true
global ErrorLogEnabled        := true                     ; enable structured error logging
global ErrorLogPath           := EnvGet("LOCALAPPDATA") . "\shutdown-context-capture\error.log"

; ============================================================================
; HOTKEY REGISTRATIONS
; ============================================================================

; Ctrl+Alt+L — Capture the currently active window only
^!l::
{
    captureActiveWindow()
}

; Ctrl+Alt+Shift+L — Sweep all recognized sources
^!+l::
{
    sweepAllSources()
}

; Ctrl+Alt+O — Open today's Obsidian daily note
^!o::
{
    openDailyNote()
}

; ============================================================================
; CLIPBOARD UTILITIES
; ============================================================================

; Save the current clipboard contents to a variable.
; Returns the saved clipboard text.
SaveClipboard()
{
    return A_Clipboard
}

; Restore the clipboard from a previously saved value.
; Parameters:
;   savedClipboard — the value returned by SaveClipboard()
RestoreClipboard(savedClipboard)
{
    A_Clipboard := savedClipboard
}

; ============================================================================
; USER PROMPT
; ============================================================================

; Display a Yes/No/Cancel prompt for the given source title.
; Shows a MsgBox with "YNC" option buttons, titled "Capture Source: <title>".
; Returns the MsgBox result string: "Yes", "No", or "Cancel".
; Parameters:
;     sourceTitle — the name/identifier of the source being captured
;     bodyText   — optional custom message body (default: "Capture context from this source?")
; Returns:
;     One of "Yes", "No", or "Cancel" as a string.
PromptUser(sourceTitle, bodyText := "Capture context from this source?")
{
    ; MsgBox in AHK v2 returns the button name as a plain string
    ; ("Yes" / "No" / "Cancel") — not an object, so do NOT use .Name.
    result := MsgBox(bodyText, "Capture Source: " sourceTitle, "YNC")
    return result
}

; ============================================================================
; ERROR LOGGING
; ============================================================================

; Log a timestamped error message to the error log file.
; Creates the log directory with DirCreate if it doesn't exist.
; Writes a timestamped entry to ErrorLogPath with UTF-8-RAW encoding.
; Only writes if ErrorLogEnabled is true. Silently handles errors.
; Parameters:
;     message — the error message string to log
LogError(message)
{
    if !ErrorLogEnabled
        return

    ; Ensure log directory exists
    SplitPath(ErrorLogPath, , &logDir)
    if !DirExist(logDir)
        DirCreate(logDir)

    ; Build timestamped entry
    timestamp := FormatTime(, "yyyy-MM-dd HH:mm:ss")
    entry := "[" . timestamp . "] " . message . "`n"

    ; Append to log file
    FileAppend(entry, ErrorLogPath, "UTF-8-RAW")
}

; ============================================================================
; TERMINAL WINDOW ENUMERATION
; ============================================================================

; Enumerate all open terminal windows across the configured process types.
; Iterates TerminalProcessList, collects matching HWNDs via WinGetList,
; filters out windows with empty titles, and returns an array of objects
; with hwnd, processName, and windowTitle for each valid window.
EnumTerminalWindows()
{
    windows := []
    for processName in TerminalProcessList
    {
        hwnds := WinGetList("ahk_exe " processName)
        for hwnd in hwnds
        {
            title := WinGetTitle(hwnd)
            if (title != "")
            {
                windows.Push({
                    hwnd: hwnd,
                    processName: processName,
                    windowTitle: title
                })
            }
        }
    }
    return windows
}

; ============================================================================
; VS CODE WINDOW ENUMERATION
; ============================================================================

; Enumerate all open VS Code windows across the configured process types.
; Iterates VSCodeProcessList, collects matching HWNDs via WinGetList,
; filters out windows with empty titles, and returns an array of objects
; with hwnd, processName, and windowTitle for each valid window.
EnumVSCodeWindows()
{
    windows := []
    for processName in VSCodeProcessList
    {
        hwnds := WinGetList("ahk_exe " processName)
        for hwnd in hwnds
        {
            title := WinGetTitle(hwnd)
            if (title != "")
            {
                windows.Push({
                    hwnd: hwnd,
                    processName: processName,
                    windowTitle: title
                })
            }
        }
    }
    return windows
}

; ============================================================================
; CHROME WINDOW ENUMERATION
; ============================================================================

; Enumerate all open Chrome browser windows across the configured process types.
; Iterates ChromeProcessList, collects matching HWNDs via WinGetList,
; filters out windows with empty titles, and returns an array of objects
; with hwnd, processName, and windowTitle for each valid window.
EnumChromeWindows()
{
    windows := []
    for processName in ChromeProcessList
    {
        hwnds := WinGetList("ahk_exe " processName)
        for hwnd in hwnds
        {
            title := WinGetTitle(hwnd)
            if (title != "")
            {
                windows.Push({
                    hwnd: hwnd,
                    processName: processName,
                    windowTitle: title
                })
            }
        }
    }
    return windows
}

; ============================================================================
; CHROME TAB ENUMERATION AND CAPTURE
; ============================================================================

; Capture the URL from the current Chrome tab's omnibox.
; Uses Ctrl+L to focus the omnibox, Ctrl+C to copy the URL, then Escape to
; close the omnibox. Follows the clipboard save/restore pattern from S01.
; Parameters:
;     (none — operates on the currently active Chrome window)
; Returns:
;     The URL string from the omnibox.
CaptureChromeTabUrl()
{
    savedClipboard := SaveClipboard()

    try
    {
        Send("^l")
        Sleep(CaptureDelayMs)
        Send("^c")
        Sleep(CapturePostCopyDelayMs)

        url := A_Clipboard

        if (url = "")
            LogError("CaptureChromeTabUrl: empty URL captured from active Chrome tab")

        Send("{Escape}")
        Sleep(CaptureDelayMs)
    }
    catch Error as err
    {
        LogError("CaptureChromeTabUrl: keystroke simulation failed — " . err.Message)
        url := ""
    }

    RestoreClipboard(savedClipboard)
    return url
}

; Best-effort capture of selected text from the current Chrome tab.
; After URL capture + Escape, sends Ctrl+C and checks whether the clipboard
; contains genuinely selected text (not the saved clipboard or the URL).
; Parameters:
;     url — the URL of the current tab (used to filter out omnibox recapture)
; Returns:
;     Selected text string, or empty string if no selection was detected.
CaptureChromeSelectedText(url)
{
    savedClipboard := SaveClipboard()

    Send("^c")
    Sleep(CapturePostCopyDelayMs)

    selectedText := A_Clipboard

    ; Only use the text if it differs from both the saved clipboard and URL
    if (selectedText = savedClipboard) or (selectedText = url)
        selectedText := ""

    RestoreClipboard(savedClipboard)
    return selectedText
}

; Enumerate all tabs in a Chrome browser window by cycling through them.
; Chrome's multi-process architecture means each tab may be in a separate
; process, so WinGetList returns windows (not tabs). This function uses
; Ctrl+Tab cycling with title+URL tracking to enumerate all open tabs.
; Parameters:
;     hwnd — window handle of the target Chrome window
; Returns:
;     Array of objects with {title, url} for each tab found.
EnumChromeTabs(hwnd)
{
    ; Activate the target window
    WinActivate(hwnd)
    WinWaitActive(hwnd)
    Sleep(CaptureDelayMs)

    tabs := []
    seen := Map()

    loop
    {
        try
        {
            currentTitle := WinGetTitle(hwnd)
            url := CaptureChromeTabUrl()

            ; Use title+URL pair to detect duplicates (handles duplicate titles)
            tabKey := currentTitle . "|||" . url

            ; If we've seen this title+URL pair before, we've completed a full cycle
            if seen.Has(tabKey)
                break

            seen[tabKey] := true
            tabs.Push({title: currentTitle, url: url})

            ; Cycle to the next tab
            Send("^{Tab}")
            Sleep(CaptureDelayMs)

            ; If title didn't change after Ctrl+Tab, this is a single-tab window
            newTitle := WinGetTitle(hwnd)
            if (newTitle = currentTitle)
                break
        }
        catch Error as err
        {
            LogError("EnumChromeTabs: tab cycling failed — " . err.Message)
            break
        }
    }

    return tabs
}

; Parse a VS Code window title into workspace name and optional active editor.
; VS Code window titles follow the format:
;   "[filename - ]workspace - Visual Studio Code"
; Strips the " - Visual Studio Code" suffix, then splits on " - ".
; If there are two parts, the first is the active editor filename and the
; second is the workspace name. If there is one part, it is the workspace.
; Parameters:
;     title — the window title string from WinGetTitle
; Returns:
;     An object with {workspace, activeEditor}. activeEditor is empty string
;     if no editor filename prefix is present.
GetVSCodeWorkspace(title)
{
    suffix := " - Visual Studio Code"
    if (SubStr(title, -StrLen(suffix) + 1) = suffix)
        title := SubStr(title, 1, StrLen(title) - StrLen(suffix))

    parts := StrSplit(title, " - ")
    if (parts.Length = 1)
        return {workspace: parts[1], activeEditor: ""}
    else
        return {workspace: parts[parts.Length], activeEditor: parts[1]}
}

; ============================================================================
; VS CODE TEXT CAPTURE
; ============================================================================

; Capture text from a VS Code integrated terminal window by its HWND.
; Uses Ctrl+` (via vkC0 per D004 to avoid backtick escape issues) to focus
; the terminal panel, then simulates Ctrl+A (select all) and Ctrl+C (copy).
; Retries up to CaptureRetryCount times. If still empty after retries, sends
; Ctrl+` again (terminal may have been toggled closed) and retries once more.
; If the second attempt also fails, returns empty string to trigger editor
; fallback in the handler.
; Parameters:
;     hwnd — window handle of the target VS Code window
; Returns:
;     Captured text string, or empty string on failure after all retries.
CaptureVSCodeTerminalText(hwnd)
{
    savedClipboard := SaveClipboard()

    try
    {
        WinActivate(hwnd)
        WinWaitActive(hwnd)
        Sleep(CaptureDelayMs)

        ; Focus the terminal panel (Ctrl+` via vkC0 per D004)
        Send("^{vkC0}")
        Sleep(CaptureDelayMs)

        ; First attempt: select-all and copy
        text := ""
        maxAttempts := CaptureRetryCount + 1
        loop maxAttempts
        {
            Send("^a")
            Sleep(CapturePostSelectDelayMs)
            Send("^c")
            Sleep(CapturePostCopyDelayMs)

            text := A_Clipboard
            if (text != "")
                break
        }

        ; Second attempt: terminal may have been toggled closed, try again
        if (text = "")
        {
            Send("^{vkC0}")
            Sleep(CaptureDelayMs)

            loop CaptureRetryCount + 1
            {
                Send("^a")
                Sleep(CapturePostSelectDelayMs)
                Send("^c")
                Sleep(CapturePostCopyDelayMs)

                text := A_Clipboard
                if (text != "")
                    break
            }
        }
    }
    catch Error as err
    {
        LogError("CaptureVSCodeTerminalText: keystroke simulation failed for hwnd=" . hwnd . " — " . err.Message)
        text := ""
    }

    RestoreClipboard(savedClipboard)
    return text
}

; Fallback: capture text from a VS Code editor window by its HWND.
; Activates the window and simulates Ctrl+A (select all) then Ctrl+C (copy).
; This captures whatever text is visible in the active editor, used when
; terminal capture fails (e.g. no integrated terminal is open).
; Parameters:
;     hwnd — window handle of the target VS Code window
; Returns:
;     Captured text string, or empty string if the editor had no content.
CaptureVSCodeEditorText(hwnd)
{
    savedClipboard := SaveClipboard()

    WinActivate(hwnd)
    WinWaitActive(hwnd)
    Sleep(CaptureDelayMs)

    try
    {
        Send("^a")
        Sleep(CapturePostSelectDelayMs)
        Send("^c")
        Sleep(CapturePostCopyDelayMs)
    }
    catch Error as err
    {
        LogError("CaptureVSCodeEditorText: keystroke simulation failed for hwnd=" . hwnd . " — " . err.Message)
    }

    text := A_Clipboard
    RestoreClipboard(savedClipboard)
    return text
}

; ============================================================================
; TERMINAL TEXT CAPTURE
; ============================================================================

; Capture text from a terminal window by its HWND.
; Activates the window, simulates Ctrl+A (select all) then Ctrl+C (copy),
; reads the clipboard, and retries up to CaptureRetryCount times if the
; clipboard is empty.  The caller's clipboard is saved and restored.
; Parameters:
;     hwnd — window handle of the target terminal window
; Returns:
;     Captured text string, or empty string on failure after all retries.
CaptureTerminalText(hwnd)
{
    savedClipboard := SaveClipboard()

    WinActivate(hwnd)
    WinWaitActive(hwnd)
    Sleep(CaptureDelayMs)

    text := ""
    maxAttempts := CaptureRetryCount + 1  ; initial + retries
    try
    {
        loop maxAttempts
        {
            Send("^a")
            Sleep(CapturePostSelectDelayMs)
            Send("^c")
            Sleep(CapturePostCopyDelayMs)

            text := A_Clipboard
            if (text != "")
                break
        }
    }
    catch Error as err
    {
        LogError("CaptureTerminalText: keystroke simulation failed for hwnd=" . hwnd . " — " . err.Message)
        text := ""
    }

    RestoreClipboard(savedClipboard)
    return text
}

; ============================================================================
; HOTKEY HANDLERS
; ============================================================================

; Helper: check if a process name is in the recognized terminal list.
; Parameters:
;     procName — process name string (e.g. "powershell.exe")
; Returns:
;     true if procName is found in TerminalProcessList, false otherwise.
IsSupportedTerminal(procName)
{
    for terminal in TerminalProcessList
    {
        if (procName = terminal)
            return true
    }
    return false
}

; Helper: check if a process name is in the recognized VS Code list.
; Parameters:
;     procName — process name string (e.g. "Code.exe")
; Returns:
;     true if procName is found in VSCodeProcessList, false otherwise.
IsSupportedVSCode(procName)
{
    for proc in VSCodeProcessList
    {
        if (procName = proc)
            return true
    }
    return false
}

; Helper: check if a process name is in the recognized Chrome browser list.
; Parameters:
;     procName — process name string (e.g. "chrome.exe")
; Returns:
;     true if procName is found in ChromeProcessList, false otherwise.
IsChromeBrowser(procName)
{
    for proc in ChromeProcessList
    {
        if (procName = proc)
            return true
    }
    return false
}

; Helper: save captured text to a timestamped capture file.
; The file is written to <ScriptDir>\captures\<safeTitle>_<timestamp>.txt.
; Parameters:
;     title — source window title (sanitized for use in a filename)
;     text  — captured text content to save
SaveCaptureToFile(title, text)
{
    timestamp := FormatTime(, "yyyy-MM-dd_HH-mm-ss")
    safeName := RegExReplace(title, "[\\/:*?`"<>|]", "_")
    outDir := A_ScriptDir . "\captures"
    if !DirExist(outDir)
        DirCreate(outDir)
    outFile := outDir . "\" . safeName . "_" . timestamp . ".txt"

    try
    {
        FileAppend(text, outFile, "UTF-8")
    }
    catch Error as err
    {
        LogError("SaveCaptureToFile: failed to write to '" outFile "' — " . err.Message)
    }
    return outFile
}

; ============================================================================
; SOURCE TITLE SANITIZATION
; ============================================================================

; Sanitize a source name for safe display in an Obsidian wikilink.
; Strips trailing process-name annotations (e.g. " (Code.exe)"),
; removes the " - Visual Studio Code" suffix, and trims whitespace.
; Parameters:
;     title — raw source title string (e.g. "MyProject - Visual Studio Code")
; Returns:
;     Clean title string suitable for use in [[wikilink]] markup.
GetSafeSourceTitle(title)
{
    ; Strip " - Visual Studio Code" suffix
    suffix := " - Visual Studio Code"
    if (SubStr(title, -StrLen(suffix) + 1) = suffix)
        title := SubStr(title, 1, StrLen(title) - StrLen(suffix))

    ; Strip trailing process annotations like " (Code.exe)"
    title := RegExReplace(title, " \([^)]+\.exe\)$")

    ; Limit length for wikilink readability
    if (StrLen(title) > 60)
        title := SubStr(title, 1, 57) . "..."

    return Trim(title)
}

; ============================================================================
; CAPTURE HANDLERS
; ============================================================================

; Capture and save the currently active terminal window.
; 1. Retrieves the active window's HWND, title, and process name.
; 2. If the process is not a supported terminal, exits silently (handled in S03/S04).
; 3. Captures text via CaptureTerminalText().
; 4. Prompts the user via PromptUser().
; 5. On "Yes" — saves captured text to file and shows a confirmation tooltip.
; 6. On "No" — closes the source window if CloseOnNo is true, then returns.
; 7. On "Cancel" — returns without further action.
captureActiveWindow()
{
    activeHwnd := WinExist("A")
    if !activeHwnd
        return

    activeTitle := WinGetTitle(activeHwnd)
    activeProc  := WinGetProcessName(activeHwnd)

    ; Check supported source types in order: terminal → VS Code → unsupported
    if IsSupportedTerminal(activeProc)
    {
        capturedText := CaptureTerminalText(activeHwnd)
        if (capturedText = "")
        {
            LogError("captureActiveWindow [terminal]: empty capture from '" activeTitle "' (" activeProc ")")
            MsgBox("No text could be captured from:`n" activeTitle, "Capture Failed", "Icon!")
            return
        }

        response := PromptUser(activeTitle . " (" . activeProc . ")")
        if (response = "Cancel")
            return
        if (response = "No")
        {
            if (CloseOnNo)
            {
                if !DryRunMode
                    WinClose(activeHwnd)
                else
                    ToolTip("DRY RUN: Would close " . activeTitle, 0, 0)
                SetTimer () => ToolTip(), -3000
            }
            return
        }

        ; response = "Yes"
        outFile := SaveCaptureToFile(activeTitle, capturedText)
        if DryRunMode
        {
            ToolTip("DRY RUN: Would append Terminal context to daily note", 0, 0)
            SetTimer () => ToolTip(), -3000
        }
        else
        {
            ToolTip("Captured " . StrLen(capturedText) . " chars → " . outFile, 0, 0)
            SetTimer () => ToolTip(), -3000
            AppendToDailyNote("Terminal", activeTitle, capturedText)
        }
        return
    }

    if IsSupportedVSCode(activeProc)
    {
        ws := GetVSCodeWorkspace(activeTitle)
        capturedText := CaptureVSCodeTerminalText(activeHwnd)
        if (capturedText = "")
            capturedText := CaptureVSCodeEditorText(activeHwnd)

        if (capturedText = "")
        {
            LogError("captureActiveWindow [VSCode]: empty capture from '" activeTitle "' (" activeProc ")")
            MsgBox("No text could be captured from:`n" activeTitle, "Capture Failed", "Icon!")
            return
        }

        ; Use workspace name (not raw title) for the prompt
        promptTitle := ws.activeEditor != "" ? ws.activeEditor . " — " . ws.workspace : ws.workspace
        response := PromptUser(promptTitle . " (" . activeProc . ")")
        if (response = "Cancel")
            return
        if (response = "No")
        {
            if (CloseOnNo)
            {
                if !DryRunMode
                    WinClose(activeHwnd)
                else
                    ToolTip("DRY RUN: Would close " . activeTitle, 0, 0)
                SetTimer () => ToolTip(), -3000
            }
            return
        }

        ; response = "Yes"
        outFile := SaveCaptureToFile(activeTitle, capturedText)
        if DryRunMode
        {
            ToolTip("DRY RUN: Would append VS Code context to daily note", 0, 0)
            SetTimer () => ToolTip(), -3000
        }
        else
        {
            ToolTip("Captured " . StrLen(capturedText) . " chars → " . outFile, 0, 0)
            SetTimer () => ToolTip(), -3000
            AppendToDailyNote("VS Code", promptTitle, capturedText)
        }
        return
    }

    if IsChromeBrowser(activeProc)
    {
        tabs := EnumChromeTabs(activeHwnd)
        if (tabs.Length = 0)
        {
            LogError("captureActiveWindow [Chrome]: no tabs enumerated from '" activeTitle "'")
            MsgBox("No Chrome tabs could be enumerated.", "Capture Failed", "Icon!")
            return
        }

        for i, tab in tabs
        {
            ; Build prompt title and body with URL
            promptTitle  := "Chrome Tab: " . tab.title
            promptBody   := "Capture Chrome tab?" . "`n`nTitle: " . tab.title . "`nURL: " . tab.url
            response := PromptUser(promptTitle, promptBody)

            if (response = "Cancel")
            {
                ; Leave all tabs open, return to original tab
                return
            }

            if (response = "Yes")
            {
                outFile := SaveCaptureToFile(tab.title, "URL: " . tab.url . "`n`nTitle: " . tab.title)
                if DryRunMode
                {
                    ToolTip("DRY RUN: Would append Chrome Tab context to daily note", 0, 0)
                    SetTimer () => ToolTip(), -3000
                }
                else
                {
                    ToolTip("Captured Chrome tab: " . tab.title . " → " . outFile, 0, 0)
                    SetTimer () => ToolTip(), -3000
                    AppendToDailyNote("Chrome Tab", tab.title, "URL: " . tab.url . "`n`nTitle: " . tab.title, tab.url)
                }
            }

            ; response = "No"
            if (response = "No")
            {
                if ChromeTabOnly
                {
                    ; Close current tab (we're on this tab after cycling from EnumChromeTabs)
                    if !DryRunMode
                    {
                        Send("^w")
                        Sleep(CaptureDelayMs)
                    }
                    else
                        ToolTip("DRY RUN: Would close Chrome tab " . tab.title, 0, 0)
                    SetTimer () => ToolTip(), -3000
                }
                else
                {
                    if !DryRunMode
                        WinClose(activeHwnd)
                    else
                        ToolTip("DRY RUN: Would close Chrome window " . activeTitle, 0, 0)
                    SetTimer () => ToolTip(), -3000
                    return
                }
            }

            ; Navigate to next tab (skip if window was closed or this was the last tab)
            if (i < tabs.Length) and WinExist(activeHwnd)
            {
                Send("^{Tab}")
                Sleep(CaptureDelayMs)
            }
        }
        return
    }

    LogError("captureActiveWindow: unsupported source '" activeProc "' from window '" activeTitle "'")
    MsgBox("Unsupported source: " activeProc "`n`nSupported sources: terminals, VS Code, and Chrome.", "Capture Source", "Icon!")
}

; Sweep all recognized terminal windows, capturing each with user prompting.
; 1. Calls EnumTerminalWindows() to discover all open terminal windows.
; 2. For each window: captures text, prompts user, and acts on response.
; 3. If the user answers "Cancel", the sweep stops immediately.
; 4. Empty capture results display a warning but do not stop the sweep.
sweepAllSources()
{
    windows := EnumTerminalWindows()
    windowsToPush := EnumVSCodeWindows()
    for vscodeWin in windowsToPush
        windows.Push(vscodeWin)

    chromeWindows := EnumChromeWindows()

    ; Initialize so the post-loop Cancel check is safe even when the
    ; terminal/VS Code loop never runs (e.g. only Chrome windows are open).
    response := ""

    if (windows.Length = 0) and (chromeWindows.Length = 0)
    {
        LogError("sweepAllSources: no terminal, VS Code, or Chrome windows found")
        MsgBox("No terminal, VS Code, or Chrome windows found.", "Sweep All Sources", "Icon!")
        return
    }

    for win in windows
    {
        ; Dispatch by process type
        if IsSupportedTerminal(win.processName)
        {
            capturedText := CaptureTerminalText(win.hwnd)
        }
        else if IsSupportedVSCode(win.processName)
        {
            capturedText := CaptureVSCodeTerminalText(win.hwnd)
            if (capturedText = "")
                capturedText := CaptureVSCodeEditorText(win.hwnd)
        }
        else
            continue  ; should not happen given our window list

        if (capturedText = "")
        {
            LogError("sweepAllSources: empty capture from '" win.windowTitle "' (" win.processName ")")
            MsgBox("No text could be captured from:`n" win.windowTitle, "Capture Failed", "Icon!")
            continue
        }

        ; Build prompt title
        promptTitle := win.windowTitle
        if IsSupportedVSCode(win.processName)
        {
            ws := GetVSCodeWorkspace(win.windowTitle)
            promptTitle := ws.activeEditor != "" ? ws.activeEditor . " — " . ws.workspace : ws.workspace
        }

        response := PromptUser(promptTitle . " (" . win.processName . ")")
        if (response = "Cancel")
            break
        if (response = "No")
        {
            if (CloseOnNo)
            {
                if !DryRunMode
                    WinClose(win.hwnd)
                else
                    ToolTip("DRY RUN: Would close " . win.windowTitle, 0, 0)
                SetTimer () => ToolTip(), -3000
            }
            continue
        }

        ; response = "Yes"
        outFile := SaveCaptureToFile(win.windowTitle, capturedText)
        sourceType := IsSupportedVSCode(win.processName) ? "VS Code" : "Terminal"
        if DryRunMode
        {
            ToolTip("DRY RUN: Would append " . sourceType . " context to daily note", 0, 0)
            SetTimer () => ToolTip(), -3000
        }
        else
        {
            ToolTip("Captured " . StrLen(capturedText) . " chars from " . win.windowTitle . " → " . outFile, 0, 0)
            SetTimer () => ToolTip(), -3000
            AppendToDailyNote(sourceType, promptTitle, capturedText)
        }
    }

    ; If terminal/VSCode sweep was cancelled, abort Chrome sweep too
    if (response = "Cancel")
        return

    ; --- Chrome window/tab sweep ---
    for cw in chromeWindows
    {
        tabs := EnumChromeTabs(cw.hwnd)
        if (tabs.Length = 0)
            continue

        for tab in tabs
        {
            promptTitle  := "Chrome Tab: " . tab.title
            promptBody   := "Capture Chrome tab?" . "`n`nTitle: " . tab.title . "`nURL: " . tab.url
            response := PromptUser(promptTitle, promptBody)

            if (response = "Cancel")
            {
                ; Cancel breaks Chrome loop and aborts remaining sweep
                return
            }

            if (response = "Yes")
            {
                outFile := SaveCaptureToFile(tab.title, "URL: " . tab.url . "`n`nTitle: " . tab.title)
                if DryRunMode
                {
                    ToolTip("DRY RUN: Would append Chrome Tab context to daily note", 0, 0)
                    SetTimer () => ToolTip(), -3000
                }
                else
                {
                    ToolTip("Captured Chrome tab: " . tab.title . " → " . outFile, 0, 0)
                    SetTimer () => ToolTip(), -3000
                    AppendToDailyNote("Chrome Tab", tab.title, "URL: " . tab.url . "`n`nTitle: " . tab.title, tab.url)
                }
            }

            ; response = "No" — skip this tab, no close during sweep (user may want other tabs)
        }
    }
}

; Helper: generate the full path to today's Obsidian daily note.
; Combines ObsidianVaultRoot, DailyJournalsFolder, today's date formatted
; per DailyNoteDateFormat, and DailyNoteExtension into a single path.
; Returns the full path string.
GetDailyNotePath()
{
    dateStr := FormatTime(, DailyNoteDateFormat)
    return ObsidianVaultRoot . "\" . DailyJournalsFolder . "\" . dateStr . DailyNoteExtension
}

; ============================================================================
; OBSIDIAN DAILY NOTE APPEND
; ============================================================================

; Append captured context to today's Obsidian daily note.
; Builds a formatted markdown block with source-type-specific formatting
; and appends it to the daily note file. Creates the daily note directory
; if it does not exist.
; Parameters:
;     sourceType   — one of "Terminal", "VS Code", or "Chrome"
;     sourceTitle  — display title for the source (used in wikilink)
;     capturedText — the raw captured text content
;     url          — optional URL string (used for Chrome sources)
AppendToDailyNote(sourceType, sourceTitle, capturedText, url := "")
{
    ; Build the H3 timestamp header
    timestamp := FormatTime(, "HH:mm:ss")
    notePath := GetDailyNotePath()

    ; Ensure the daily note directory exists
    SplitPath(notePath, , &noteDir)
    if !DirExist(noteDir)
        DirCreate(noteDir)

    ; Literal ``` Markdown code fence. Built from Chr(96) to avoid AHK v2
    ; backtick-escape pitfalls (a raw ```" sequence escapes the closing quote).
    fence := Chr(96) . Chr(96) . Chr(96)

    ; Build the content block with source-type-specific formatting
    content := "`n`n### [[Context]] captured at " . timestamp . "`n`n"
    safeTitle := GetSafeSourceTitle(sourceTitle)

    if (sourceType = "Terminal")
    {
        ; Terminal: show shell type and session title
        content .= "**Terminal:** [[" . safeTitle . "]]"
        content .= "`n**Type:** " . sourceType

        ; Detect shell flavor from title
        shellHint := "terminal"
        if InStr(sourceTitle, "PowerShell") || InStr(sourceTitle, "pwsh")
            shellHint := "PowerShell"
        else if InStr(sourceTitle, "cmd")
            shellHint := "Command Prompt"
        else if InStr(sourceTitle, "wsl") || InStr(sourceTitle, "WSL")
            shellHint := "WSL"
        content .= "`n**Shell:** " . shellHint
    }
    else if (sourceType = "VS Code")
    {
        ; VS Code: show workspace and editor info
        ws := GetVSCodeWorkspace(sourceTitle)
        content .= "**Editor:** [[" . safeTitle . "]]"
        content .= "`n**Type:** " . sourceType
        if (ws.activeEditor != "")
            content .= "`n**File:** ``" . ws.activeEditor . "``"
        if (ws.workspace != "")
            content .= "`n**Workspace:** " . ws.workspace
    }
    else if (sourceType = "Chrome")
    {
        ; Chrome: show page title and URL prominently
        content .= "**Browser:** [[" . safeTitle . "]]"
        content .= "`n**Type:** " . sourceType
        if (url != "")
            content .= "`n**URL:** " . url
    }
    else
    {
        ; Fallback for any unexpected source type
        content .= "**Source:** [[" . safeTitle . "]] (" . sourceType . ")"
    }

    ; Collapsible details block with raw captured text
    content .= "`n`n<details>`n<summary>Raw Capture</summary>`n`n" . fence . "`n"

    ; Truncate text to MaxCaptureLength
    displayText := SubStr(capturedText, 1, MaxCaptureLength)
    if (StrLen(capturedText) > MaxCaptureLength)
        displayText .= "`n`n*[capture truncated at " . MaxCaptureLength . " characters]*"

    content .= displayText . "`n" . fence . "`n</details>"

    ; Append to daily note with UTF-8-RAW encoding (no BOM)
    try
    {
        FileAppend(content, notePath, "UTF-8-RAW")
    }
    catch Error as err
    {
        LogError("AppendToDailyNote: failed to append to '" notePath "' — " . err.Message)
    }
}

; ============================================================================
; OBSIDIAN DAILY NOTE OPEN
; ============================================================================

; Build and dispatch an obsidian:// URI to open today's daily note.
; Computes the daily note path, derives the vault-relative file path,
; URL-encodes spaces as %20 (AHK has no built-in UrlEncode), builds the
; obsidian:// URI, and dispatches it via Run(). If Run() fails (Obsidian
; not installed or not registered as URI handler), falls back to a ToolTip
; showing the file path.
OpenDailyNoteInObsidian()
{
    notePath := GetDailyNotePath()

    ; Derive vault-relative path by stripping vault root and leading backslash
    relativePath := SubStr(notePath, StrLen(ObsidianVaultRoot) + 2)

    ; Convert backslashes to forward slashes for Obsidian URI
    relativePath := StrReplace(relativePath, "\", "/")

    ; URL-encode spaces (AHK has no built-in UrlEncode)
    relativePath := StrReplace(relativePath, " ", "%20")

    ; Build the obsidian:// URI and dispatch
    try
    {
        Run("obsidian://open?vault=" . ObsidianVaultName . "&file=" . relativePath)
    }
    catch
    {
        ToolTip("Obsidian not found. Daily note path:`n" . notePath, 0, 0)
        SetTimer () => ToolTip(), -5000
    }
}

; ============================================================================
; HOTKEY HANDLERS
; ============================================================================

; Open (or create) today's Obsidian daily note in Obsidian via obsidian://
; URI scheme, or falls back to a ToolTip if Obsidian is not installed.
openDailyNote()
{
    OpenDailyNoteInObsidian()
}