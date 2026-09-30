#Requires AutoHotkey v2.0
#SingleInstance Force

SendMode "Event"

; --------- Speed tuning ----------
keyDelayMs   := 5      ; delay between keystrokes (SetKeyDelay)
charSleepMs  := 1      ; extra pause after each character (raise if the console drops characters)
focusDelayMs := 800    ; time to click into the noVNC console after the hotkey

; --------- State ----------
typing      := false   ; true from the hotkey until the last character is sent
abortTyping := false

; --------- Hotkeys ----------
; Ctrl+Alt+V: type the clipboard into the active window
^!v:: TypeClipboard()

; Esc: abort. This hotkey is active only while the script types.
; Outside that time, Esc goes to the active program as normal.
#HotIf typing
Esc:: {
    global abortTyping := true
}
#HotIf

; --------- Functions ----------
Flash(msg, ms := 900) {
    ToolTip msg
    SetTimer () => ToolTip(), -ms
}

SendChar(ch) {
    if (ch = "`n") {
        SendEvent "{Enter}"
        return
    }
    ; Raw mode sends each character as its physical key, with Shift when needed.
    ; It also handles ^ + ! # { } and ~, so no lookup table is needed.
    SendEvent "{Raw}" ch
}

TypeClipboard() {
    global typing, abortTyping, keyDelayMs, charSleepMs, focusDelayMs

    if typing
        return

    if !ClipWait(0.3) {
        Flash "Clipboard not ready"
        return
    }
    text := A_Clipboard
    if (Trim(text) = "") {
        Flash "Clipboard empty"
        return
    }

    typing      := true
    abortTyping := false

    try {
        ; Wait until Ctrl and Alt are released, so the console does not see
        ; Ctrl/Alt together with the first characters.
        KeyWait "Ctrl"
        KeyWait "Alt"

        Flash "Typing in " Round(focusDelayMs / 1000, 1) "s... (ESC to abort)", focusDelayMs
        Sleep focusDelayMs

        text := StrReplace(text, "`r`n", "`n")
        text := StrReplace(text, "`r", "`n")

        SetKeyDelay keyDelayMs, 0
        ToolTip "Typing... (ESC to abort)"

        for ch in StrSplit(text) {
            if abortTyping
                break
            SendChar(ch)
            if (charSleepMs > 0)
                Sleep charSleepMs
        }
    } finally {
        typing := false
    }

    Flash(abortTyping ? "ABORTED" : "Done", 700)
}
