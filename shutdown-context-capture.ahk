; ============================================================================
; shutdown-context-capture.ahk — AutoHotkey v2
; Capture terminal/editor/browser context before shutdown or reboot.
; ============================================================================
#Requires AutoHotkey v2.0

; ============================================================================
; CONFIG — Adjust these values to match your environment
; ============================================================================

; --- Terminal processes to enumerate for capture ---
TerminalProcessList := [
    "WindowsTerminal.exe",
    "powershell.exe",
    "pwsh.exe",
    "cmd.exe"
]

; --- Obsidian vault ---
ObsidianVaultRoot      := "N:\Dropbox\03_Obsidian\00_main"
DailyJournalsFolder    := "05 Journal\Daily Journals"
DailyNoteDateFormat    := "yy-MM-dd"
DailyNoteExtension     := ".md"

; --- Capture timing (milliseconds) ---
CaptureDelayMs         := 300   ; delay after focusing a window before keystrokes
CapturePostSelectDelayMs := 200 ; delay after Ctrl+A (select all) before Ctrl+C
CapturePostCopyDelayMs := 200   ; delay after Ctrl+C before reading clipboard
CaptureRetryCount      := 2     ; retries if clipboard is empty after copy

; --- Max raw capture length for note output ---
MaxCaptureLength       := 8000

; --- Behavior ---
CloseOnNo              := true  ; whether "No" in prompt closes the source
ChromeTabOnly          := true  ; "Yes"/"No" for Chrome closes tab (not window)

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
; Returns:
;     One of "Yes", "No", or "Cancel" as a string.
PromptUser(sourceTitle)
{
    result := MsgBox("Capture context from this source?", "Capture Source: " sourceTitle, "YNC")
    return result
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

    RestoreClipboard(savedClipboard)
    return text
}

; ============================================================================
; STUB HANDLERS — Implemented in subsequent tasks
; ============================================================================

; Capture and log the currently active terminal/editor/browser window.
captureActiveWindow()
{
    ; T05 will implement this.
}

; Sweep all recognized terminal windows, capture each, and prompt the user.
sweepAllSources()
{
    ; T05 will implement this.
}

; Open (or create) today's Obsidian daily note.
openDailyNote()
{
    ; T05 will implement this.
}