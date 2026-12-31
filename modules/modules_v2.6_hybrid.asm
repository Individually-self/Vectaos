; ============================================================================
; VECTA OS v2.6 Module - Hybrid ABI Telemetry & Control Scaffold
; Drop into modules/v2.6_hybrid.asm (auto-merged by vectac)
; ============================================================================

; @SECTION:BSS
v26_hybrid_ready:   resb 1
v26_hybrid_ticks:   resd 1
v26_hybrid_state:   resd 1
v26_num_buf:        resb 24

; @SECTION:CMD_TABLE
    dq v26_cmd_hybrid, h_open, 20

; @SECTION:RODATA
v26_cmd_hybrid:     db "warp hybrid", 0
str_t_hybrid26:     db "VECTA HYBRID v2.6  [ABI STAGING]", 0
str_h26_b1:         db "BRIDGE: v2.5 -> v2.6 RUST ABI CONTRACT", 0
str_h26_b2:         db "LINK: elf_i386 BASE | x86_64-unknown-none STAGED", 0
str_h26_lbl_ticks:  db "TICKS:    ", 0
str_h26_lbl_state:  db "STATE:    ", 0
str_h26_btn:        db "STEP HYBRID TICK", 0
toast_h26:          db "HYBRID TICK UPDATED", 0
h26_dec_tbl:        db "0123456789", 0

; @SECTION:INIT
    call vecta_hybrid26_init

; @SECTION:CLICK
    cmp byte [active_app], 20
    jne .not_hybrid26_app
    mov ecx, eax
    sub ecx, [win_x]
    mov edx, ebx
    sub edx, [win_y]
    cmp ecx, 24
    jl .not_hybrid26_app
    cmp ecx, 244
    jge .not_hybrid26_app
    cmp edx, 232
    jl .not_hybrid26_app
    cmp edx, 270
    jge .not_hybrid26_app
    call vecta_hybrid26_step
.not_hybrid26_app:

; @SECTION:APP_DISPATCH
    cmp eax, 20
    je .view_hybrid26

; @SECTION:VIEWS
.view_hybrid26:
    mov rsi, str_t_hybrid26
    mov r8d, [win_x]
    add r8d, 16
    mov r9d, [win_y]
    add r9d, 14
    mov r12d, [theme_accent]
    call draw_string_bb

    mov r8d, [win_x]
    add r8d, 24
    mov r9d, [win_y]
    add r9d, 62
    mov rsi, str_h26_b1
    mov r12d, 0x002ED573
    call draw_string_bb

    add r9d, 28
    mov rsi, str_h26_b2
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    ; Tick counter
    mov r8d, [win_x]
    add r8d, 24
    add r9d, 36
    mov rsi, str_h26_lbl_ticks
    mov r12d, [theme_accent]
    call draw_string_bb
    mov eax, [v26_hybrid_ticks]
    mov rdi, v26_num_buf
    call h26_put_dec
    mov byte [rdi], 0
    mov r8d, [win_x]
    add r8d, 150
    mov rsi, v26_num_buf
    mov r12d, 0x00FFA502
    call draw_string_bb

    ; State code
    mov r8d, [win_x]
    add r8d, 24
    add r9d, 28
    mov rsi, str_h26_lbl_state
    mov r12d, [theme_accent]
    call draw_string_bb
    mov eax, [v26_hybrid_state]
    mov rdi, v26_num_buf
    call h26_put_dec
    mov byte [rdi], 0
    mov r8d, [win_x]
    add r8d, 150
    mov rsi, v26_num_buf
    mov r12d, 0x002ED573
    call draw_string_bb

    ; Clickable button
    mov r8d, [win_x]
    add r8d, 24
    mov r9d, [win_y]
    add r9d, 232
    mov r10d, 220
    mov r11d, 38
    mov r12d, [title_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
    add r8d, 22
    add r9d, 14
    mov rsi, str_h26_btn
    mov r12d, 0x00FFFFFF
    call draw_string_bb
    jmp .rd_menu

; @SECTION:HELPERS
h26_put_dec:
    push rax
    push rbx
    push rcx
    push rdx
    mov ebx, 10
    xor ecx, ecx
.h26_div:
    xor edx, edx
    div ebx
    push rdx
    inc ecx
    test eax, eax
    jnz .h26_div
.h26_out:
    pop rax
    add al, '0'
    stosb
    dec ecx
    jnz .h26_out
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret

vecta_hybrid26_init:
    push rax
    mov byte [v26_hybrid_ready], 1
    mov dword [v26_hybrid_ticks], 0
    mov dword [v26_hybrid_state], 1
    pop rax
    ret

vecta_hybrid26_step:
    push rax
    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    inc dword [v26_hybrid_ticks]
    mov eax, [v26_hybrid_ticks]
    and eax, 1
    add eax, 1
    mov [v26_hybrid_state], eax
    mov eax, 1480
    mov ebx, 4
    call play_tone
    mov rax, toast_h26
    call show_toast
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret
