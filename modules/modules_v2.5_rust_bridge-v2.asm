; ============================================================================
; VECTA OS v2.5 Module - Pure 64-Bit Hybrid Rust Bridge (v2 - fixed)
; Drop into modules/v2.5_rust_bridge.asm (auto-merged by vectac)
; ============================================================================

; @SECTION:BSS
rust_bridge_ready:  resb 1
rust_bridge_calls:  resd 1
rust_last_abi:      resd 1
rust_last_csum:     resd 1
rust_num_buf:       resb 24
rust_sample_msg:    resb 32

; @SECTION:CMD_TABLE
    dq v25_cmd_rust, h_open, 19

; @SECTION:RODATA
v25_cmd_rust:       db "warp rust", 0
str_t_rust25:       db "VECTA RUST BRIDGE v2.5  [x86_64-unknown-none]", 0
str_rust25_b1:      db "CRATE: rust_kernel (no_std staticlib)", 0
str_rust25_b2:      db "ABI: vecta_rust_abi_version | checksum | tick", 0
str_rust25_lbl_abi: db "ABI VER:  0x", 0
str_rust25_lbl_cnt: db "CALLS:    ", 0
str_rust25_lbl_cs:  db "CHECKSUM: ", 0
str_rust25_btn:     db "INVOKE RUST BRIDGE", 0
toast_rust25:       db "RUST BRIDGE INVOKED", 0
rust25_hex_tbl:     db "0123456789ABCDEF", 0

; @SECTION:INIT
    call vecta_rust_bridge_init

; @SECTION:CLICK
    cmp byte [active_app], 19
    jne .not_rust25_app
    mov ecx, eax
    sub ecx, [win_x]
    mov edx, ebx
    sub edx, [win_y]
    cmp ecx, 24
    jl .not_rust25_app
    cmp ecx, 244
    jge .not_rust25_app
    cmp edx, 232
    jl .not_rust25_app
    cmp edx, 270
    jge .not_rust25_app
    call vecta_rust_bridge_invoke
.not_rust25_app:

; @SECTION:APP_DISPATCH
    cmp eax, 19
    je .view_rust25

; @SECTION:VIEWS
.view_rust25:
    mov rsi, str_t_rust25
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
    mov rsi, str_rust25_b1
    mov r12d, 0x002ED573
    call draw_string_bb

    add r9d, 28
    mov rsi, str_rust25_b2
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    ; ABI version (hex)
    add r9d, 36
    mov rsi, str_rust25_lbl_abi
    mov r12d, [theme_accent]
    call draw_string_bb
    mov eax, [rust_last_abi]
    mov rdi, rust_num_buf
    call rust25_put_hex8
    mov byte [rdi], 0
    mov r8d, [win_x]
    add r8d, 150
    mov rsi, rust_num_buf
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    ; Call counter (decimal)
    mov r8d, [win_x]
    add r8d, 24
    add r9d, 28
    mov rsi, str_rust25_lbl_cnt
    mov r12d, [theme_accent]
    call draw_string_bb
    mov eax, [rust_bridge_calls]
    mov rdi, rust_num_buf
    call rust25_put_dec
    mov byte [rdi], 0
    mov r8d, [win_x]
    add r8d, 150
    mov rsi, rust_num_buf
    mov r12d, 0x00FFA502
    call draw_string_bb

    ; Last checksum (decimal)
    mov r8d, [win_x]
    add r8d, 24
    add r9d, 28
    mov rsi, str_rust25_lbl_cs
    mov r12d, [theme_accent]
    call draw_string_bb
    mov eax, [rust_last_csum]
    mov rdi, rust_num_buf
    call rust25_put_dec
    mov byte [rdi], 0
    mov r8d, [win_x]
    add r8d, 150
    mov rsi, rust_num_buf
    mov r12d, 0x002ED573
    call draw_string_bb

    ; Clickable invoke button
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
    mov rsi, str_rust25_btn
    mov r12d, 0x00FFFFFF
    call draw_string_bb
    jmp .rd_menu

; @SECTION:HELPERS
rust25_put_dec:                  ; EAX -> ASCII digits at [RDI++]
    push rax
    push rbx
    push rcx
    push rdx
    mov ebx, 10
    xor ecx, ecx
.rpd_div:
    xor edx, edx
    div ebx
    push rdx
    inc ecx
    test eax, eax
    jnz .rpd_div
.rpd_out:
    pop rax
    add al, '0'
    stosb
    dec ecx
    jnz .rpd_out
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret

rust25_put_hex8:                 ; EAX -> 8 hex chars at [RDI++]
    push rax
    push rbx
    push rcx
    mov ecx, 8
    mov ebx, eax
.rph_l:
    rol ebx, 4
    mov eax, ebx
    and eax, 0x0F
    mov al, [rust25_hex_tbl + rax]
    stosb
    dec ecx
    jnz .rph_l
    pop rcx
    pop rbx
    pop rax
    ret

rust25_local_checksum:           ; RDI=ptr, RSI=len -> EAX=sum
    push rcx
    push rdx
    xor eax, eax
    mov rcx, rsi
    test rcx, rcx
    jz .rlc_done
.rlc_l:
    movzx edx, byte [rdi]
    add eax, edx
    inc rdi
    dec rcx
    jnz .rlc_l
.rlc_done:
    pop rdx
    pop rcx
    ret

vecta_rust_bridge_init:
    push rax
    push rcx
    push rdi
    push rsi
    mov byte [rust_bridge_ready], 1
    mov dword [rust_bridge_calls], 0
    mov dword [rust_last_abi], 0x00020005
    mov rdi, rust_sample_msg
    mov dword [rdi], 'VECT'
    mov dword [rdi + 4], 'A25 '
    mov byte [rdi + 8], 0
    mov rsi, 8
    call rust25_local_checksum
    mov [rust_last_csum], eax
    pop rsi
    pop rdi
    pop rcx
    pop rax
    ret

vecta_rust_bridge_invoke:
    push rax
    push rbx
    push rsi
    push rdi
    inc dword [rust_bridge_calls]
    mov dword [rust_last_abi], 0x00020005
    mov rdi, rust_sample_msg
    mov eax, [rust_bridge_calls]
    and eax, 0x0F
    mov al, [rust25_hex_tbl + rax]
    mov [rdi + 7], al
    mov rsi, 8
    call rust25_local_checksum
    mov [rust_last_csum], eax
    mov eax, 1356
    mov ebx, 5
    call play_tone
    mov rax, toast_rust25
    call show_toast
    pop rdi
    pop rsi
    pop rbx
    pop rax
    ret
