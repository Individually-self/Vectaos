; ============================================================================
; VECTA OS - PS/2 Keyboard Scancode Handler (Polling Mode, Set 1)
; Features: A-Z, 0-9, Space, Backspace, Enter
; Connects directly to dispatch_command (from shell_commands.asm)
; ============================================================================

bits 64

section .data
    global cmd_buffer
    cmd_buffer      times 128 db 0     ; user typed command
    cmd_len         dq 0               ; current length

    ; Scancode Set 1 -> ASCII lookup table (lowercase)
    scancode_table:
        db 0,  27, '1','2','3','4','5','6','7','8','9','0','-','=', 8   ; 0x00 - 0x0E (8=Backspace)
        db 9,  'q','w','e','r','t','y','u','i','o','p','[',']', 10      ; 0x0F - 0x1C (10=Enter)
        db 0,  'a','s','d','f','g','h','j','k','l',';',"'",'`', 0       ; 0x1D - 0x2A
        db '\','z','x','c','v','b','n','m',',','.','/', 0, '*', 0, ' '  ; 0x2B - 0x39 (' '=Space)

section .text
    global poll_keyboard
    extern dispatch_command
    extern print_char          ; prints 1 ASCII char in AL
    extern print_string        ; prints null-terminated string in RSI
    extern handle_backspace    ; erases last char on screen

    prompt_str db "vecta:/$ ", 0

; ----------------------------------------------------------------------------
; poll_keyboard
; Call this inside your main OS loop.
; Checks PS/2 status port 0x64 (bit 0 = data ready, bit 5 = 0 for keyboard)
; ----------------------------------------------------------------------------
poll_keyboard:
    in al, 0x64
    test al, 0x01              ; is output buffer full?
    jz .no_key
    test al, 0x20              ; bit 5 == 1 means MOUSE data, skip it!
    jnz .no_key

    in al, 0x60                ; read scancode from keyboard port

    ; Ignore key release events (bit 7 set, e.g., >= 0x80)
    test al, 0x80
    jnz .no_key

    ; Bounds check against our lookup table (0x00 - 0x39)
    cmp al, 0x39
    ja .no_key

    ; Look up ASCII character
    movzx rbx, al
    lea rsi, [rel scancode_table]
    mov al, [rsi + rbx]
    test al, al                ; ignore unmapped keys (0)
    jz .no_key

    ; --- Check Enter (ASCII 10) ---
    cmp al, 10
    je .on_enter

    ; --- Check Backspace (ASCII 8) ---
    cmp al, 8
    je .on_backspace

    ; --- Normal printable character ---
    mov rcx, [rel cmd_len]
    cmp rcx, 126               ; keep room for null terminator
    jge .no_key

    lea rdi, [rel cmd_buffer]
    mov [rdi + rcx], al        ; store char in buffer
    inc rcx
    mov [rel cmd_len], rcx

    call print_char            ; echo char inside SHELL window
    jmp .no_key

.on_backspace:
    mov rcx, [rel cmd_len]
    test rcx, rcx              ; don't delete prompt if buffer is empty
    jz .no_key
    dec rcx
    mov [rel cmd_len], rcx
    lea rdi, [rel cmd_buffer]
    mov byte [rdi + rcx], 0
    call handle_backspace      ; remove last char visually
    jmp .no_key

.on_enter:
    ; Null-terminate command buffer
    mov rcx, [rel cmd_len]
    lea rdi, [rel cmd_buffer]
    mov byte [rdi + rcx], 0

    ; Move to new line
    mov al, 10
    call print_char

    ; Run the command dispatcher!
    lea rsi, [rel cmd_buffer]
    call dispatch_command

    ; Reset buffer and print next prompt
    mov qword [rel cmd_len], 0
    lea rdi, [rel cmd_buffer]
    mov byte [rdi], 0

    lea rsi, [rel prompt_str]
    call print_string

.no_key:
    ret
