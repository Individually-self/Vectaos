; ============================================================================
; VECTA Shell v2.0 - Command Dispatcher (x86_64 NASM)
; Assumes:
;   - print_string    : prints null-terminated string pointed to by RSI
;   - clear_shell_ui  : clears the shell window & resets text cursor to top
; ============================================================================

bits 64

section .data
    cmd_help        db "help", 0
    cmd_clear       db "clear", 0
    cmd_about       db "about", 0
    cmd_echo        db "echo ", 0      ; note trailing space for argument
    cmd_reboot      db "reboot", 0

    msg_help        db "Commands: help, clear, about, echo <text>, reboot", 10, 0
    msg_about       db "VECTA OS v0.7 (x86_64) | Bare-metal GUI + vectac compiler", 10, 0
    msg_reboot      db "Rebooting VECTA OS...", 10, 0
    msg_unknown     db "Unknown command. Type 'help' for a list of commands.", 10, 0
    msg_newline     db 10, 0

section .text
    global dispatch_command
    extern print_string
    extern clear_shell_ui

; ----------------------------------------------------------------------------
; dispatch_command
; Input:  RSI = pointer to null-terminated command buffer (cmd_buffer)
; ----------------------------------------------------------------------------
dispatch_command:
    push rbx
    push r12
    mov r12, rsi                ; save original input buffer pointer

    ; Skip empty input (just Enter pressed)
    cmp byte [r12], 0
    je .done

    ; --- 1. Check "help" ---
    mov rsi, r12
    lea rdi, [rel cmd_help]
    call str_eq
    test eax, eax
    jnz .do_help

    ; --- 2. Check "clear" ---
    mov rsi, r12
    lea rdi, [rel cmd_clear]
    call str_eq
    test eax, eax
    jnz .do_clear

    ; --- 3. Check "about" ---
    mov rsi, r12
    lea rdi, [rel cmd_about]
    call str_eq
    test eax, eax
    jnz .do_about

    ; --- 4. Check "echo <text>" ---
    mov rsi, r12
    lea rdi, [rel cmd_echo]
    call str_starts_with
    test eax, eax
    jnz .do_echo

    ; --- 5. Check "reboot" ---
    mov rsi, r12
    lea rdi, [rel cmd_reboot]
    call str_eq
    test eax, eax
    jnz .do_reboot

    ; --- Unknown command fallback ---
    lea rsi, [rel msg_unknown]
    call print_string
    jmp .done

.do_help:
    lea rsi, [rel msg_help]
    call print_string
    jmp .done

.do_clear:
    call clear_shell_ui
    jmp .done

.do_about:
    lea rsi, [rel msg_about]
    call print_string
    jmp .done

.do_echo:
    lea rsi, [r12 + 5]          ; skip "echo " (5 bytes)
    call print_string
    lea rsi, [rel msg_newline]
    call print_string
    jmp .done

.do_reboot:
    lea rsi, [rel msg_reboot]
    call print_string
    cli                         ; disable interrupts
.wait_kbc:
    in al, 0x64                 ; read PS/2 controller status port
    test al, 0x02               ; check if input buffer is clear
    jnz .wait_kbc
    mov al, 0xFE                ; CPU reset pulse command
    out 0x64, al
.halt_loop:
    hlt
    jmp .halt_loop

.done:
    pop r12
    pop rbx
    ret

; ----------------------------------------------------------------------------
; str_eq: compares two null-terminated strings
; Input:  RSI = str1, RDI = str2
; Output: EAX = 1 if equal, 0 otherwise
; ----------------------------------------------------------------------------
str_eq:
    push rsi
    push rdi
.loop:
    mov al, [rsi]
    mov bl, [rdi]
    cmp al, bl
    jne .not_equal
    test al, al                 ; both reached null terminator
    jz .equal
    inc rsi
    inc rdi
    jmp .loop
.equal:
    mov eax, 1
    jmp .end
.not_equal:
    xor eax, eax
.end:
    pop rdi
    pop rsi
    ret

; ----------------------------------------------------------------------------
; str_starts_with: checks if str1 starts with prefix str2
; Input:  RSI = str1, RDI = prefix
; Output: EAX = 1 if str1 starts with prefix, 0 otherwise
; ----------------------------------------------------------------------------
str_starts_with:
    push rsi
    push rdi
.loop:
    mov bl, [rdi]
    test bl, bl                 ; reached end of prefix -> match!
    jz .match
    mov al, [rsi]
    cmp al, bl
    jne .no_match
    inc rsi
    inc rdi
    jmp .loop
.match:
    mov eax, 1
    jmp .end
.no_match:
    xor eax, eax
.end:
    pop rdi
    pop rsi
    ret
