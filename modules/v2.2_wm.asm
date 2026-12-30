; ============================================================================
; VECTA OS v2.2 Module - CHRONO (Stopwatch) + HEX (RAM/Disk Inspector) + MONITOR
; Drop into modules/v2.2_tools.asm (auto-merged by vectac)
; ============================================================================

; @SECTION:BSS
; CHRONO (App 15) state
chr_running:    resb 1
chr_start_tick: resq 1
chr_accum:      resq 1
chr_laps:       resq 5
chr_lap_cnt:    resb 1
chr_str:        resb 32
chr_lap_str:    resb 32

; HEX Inspector (App 16) state
hex_mode:       resb 1          ; 0=RAM, 1=ATA DISK
hex_addr:       resq 1          ; Current RAM address
hex_lba:        resd 1          ; Current ATA LBA sector
hex_disk_ok:    resb 1
hex_line:       resb 64
alignb 16
hex_sec_buf:    resb 512

; MONITOR (App 17) state
mon_prev_keys:  resq 1
mon_prev_mouse: resq 1

; @SECTION:CMD_TABLE
    dq t_cmd_chrono, h_open, 15
    dq t_cmd_hex, h_open, 16
    dq t_cmd_mon, h_open, 17

; @SECTION:RODATA
t_cmd_chrono:     db "warp chrono", 0
t_cmd_hex:        db "warp hex", 0
t_cmd_mon:        db "warp mon", 0

str_t_chrono:     db "VECTA CHRONO  [100 HZ STOPWATCH & LAPS]", 0
str_chr_start:    db "START", 0
str_chr_pause:    db "PAUSE", 0
str_chr_lap:      db "LAP", 0
str_chr_reset:    db "RESET", 0
str_chr_laps_hdr: db "RECORDED LAPS (MAX 5):", 0
str_chr_nolap:    db "NO LAPS RECORDED YET.", 0
toast_lap:        db "LAP RECORDED", 0

str_t_hex:        db "VECTA HEX  [LIVE RAM & ATA SECTOR INSPECTOR]", 0
str_hex_ram:      db "MODE: RAM", 0
str_hex_disk:     db "MODE: ATA DISK", 0
str_hex_prev:     db "< PREV", 0
str_hex_next:     db "NEXT >", 0
str_hex_read:     db "RELOAD", 0
str_hex_hdr:      db "OFFSET   00 01 02 03 04 05 06 07  ASCII", 0
str_hex_noata:    db "NO ATA DISK ATTACHED - SWITCH TO RAM MODE.", 0
str_hex_ram_lbl:  db "RAM ADDR: 0x", 0
str_hex_lba_lbl:  db "ATA LBA SECTOR: ", 0

str_t_mon:        db "VECTA MONITOR  [LIVE SYSTEM TELEMETRY]", 0
str_mon_cpu:      db "PIT UPTIME TICKS:", 0
str_mon_kbd:      db "KEYBOARD IRQS:", 0
str_mon_mse:      db "MOUSE PACKETS:", 0
str_mon_net:      db "E1000 TX+RX PKTS:", 0
str_mon_ram:      db "MEMORY ALLOCATED:", 0
str_mon_hint:     db "LIVE 100 HZ TELEMETRY - MOVE MOUSE OR TYPE TO SEE BARS", 0

; @SECTION:INIT
    call v22_tools_init

; @SECTION:CLICK
    ; App 15: CHRONO clicks
    cmp byte [active_app], 15
    jne .not_chrono_app
    mov ecx, eax
    sub ecx, [win_x]
    mov edx, ebx
    sub edx, [win_y]
    ; Buttons at y=+134..+170: [START/PAUSE] x=+24..+164, [LAP] x=+180..+300, [RESET] x=+316..+436
    cmp edx, 134
    jl .not_chrono_app
    cmp edx, 170
    jge .not_chrono_app
    cmp ecx, 24
    jl .not_chrono_app
    cmp ecx, 164
    jl .chr_btn_tog
    cmp ecx, 180
    jl .not_chrono_app
    cmp ecx, 300
    jl .chr_btn_lap
    cmp ecx, 316
    jl .not_chrono_app
    cmp ecx, 436
    jge .not_chrono_app
    call chrono_reset
    ret
.chr_btn_tog:
    call chrono_toggle
    ret
.chr_btn_lap:
    call chrono_record_lap
    ret
.not_chrono_app:

    ; App 16: HEX Inspector clicks
    mov eax, [mouse_x]
    mov ebx, [mouse_y]
    cmp byte [active_app], 16
    jne .not_hex_app
    mov ecx, eax
    sub ecx, [win_x]
    mov edx, ebx
    sub edx, [win_y]
    ; Controls at y=+52..+84: [MODE] x=+24..+184, [PREV] x=+200..+296, [NEXT] x=+312..+408, [RELOAD] x=+424..+520
    cmp edx, 52
    jl .not_hex_app
    cmp edx, 84
    jge .not_hex_app
    cmp ecx, 24
    jl .not_hex_app
    cmp ecx, 184
    jl .hex_btn_mode
    cmp ecx, 200
    jl .not_hex_app
    cmp ecx, 296
    jl .hex_btn_prev
    cmp ecx, 312
    jl .not_hex_app
    cmp ecx, 408
    jl .hex_btn_next
    cmp ecx, 424
    jl .not_hex_app
    cmp ecx, 520
    jge .not_hex_app
    call hex_reload_disk
    ret
.hex_btn_mode:
    xor byte [hex_mode], 1
    cmp byte [hex_mode], 1
    jne .hex_m_done
    call hex_reload_disk
.hex_m_done:
    ret
.hex_btn_prev:
    cmp byte [hex_mode], 1
    je .hex_p_disk
    cmp qword [hex_addr], 64
    jb .hex_p_done
    sub qword [hex_addr], 64
.hex_p_done:
    ret
.hex_p_disk:
    cmp dword [hex_lba], 0
    je .hex_p_done
    dec dword [hex_lba]
    call hex_reload_disk
    ret
.hex_btn_next:
    cmp byte [hex_mode], 1
    je .hex_n_disk
    add qword [hex_addr], 64
    ret
.hex_n_disk:
    inc dword [hex_lba]
    call hex_reload_disk
    ret
.not_hex_app:

; @SECTION:APP_DISPATCH
    cmp eax, 15
    je .view_chrono
    cmp eax, 16
    je .view_hex
    cmp eax, 17
    je .view_mon

; @SECTION:VIEWS
.view_chrono:
    mov rsi, str_t_chrono
    mov r8d, [win_x]
    add r8d, 16
    mov r9d, [win_y]
    add r9d, 14
    mov r12d, [theme_accent]
    call draw_string_bb

    ; Timer display box: x=+24, y=+54, w=412, h=64
    mov r8d, [win_x]
    add r8d, 24
    mov r9d, [win_y]
    add r9d, 54
    mov r10d, 412
    mov r11d, 64
    mov r12d, 0x000A101E
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb

    call chrono_get_ticks
    mov rdi, chr_str
    call chrono_format_time
    mov r8d, [win_x]
    add r8d, 164
    mov r9d, [win_y]
    add r9d, 82
    mov rsi, chr_str
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    ; Buttons at y=+134: START/PAUSE, LAP, RESET
    mov r8d, [win_x]
    add r8d, 24
    mov r9d, [win_y]
    add r9d, 134
    mov r10d, 140
    mov r11d, 36
    mov r12d, [title_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
    add r8d, 44
    add r9d, 14
    mov rsi, str_chr_start
    cmp byte [chr_running], 1
    jne .vc_st_d
    mov rsi, str_chr_pause
.vc_st_d:
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    mov r8d, [win_x]
    add r8d, 180
    mov r9d, [win_y]
    add r9d, 134
    mov r10d, 120
    mov r11d, 36
    mov r12d, [title_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
    add r8d, 44
    add r9d, 14
    mov rsi, str_chr_lap
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    mov r8d, [win_x]
    add r8d, 316
    mov r9d, [win_y]
    add r9d, 134
    mov r10d, 120
    mov r11d, 36
    mov r12d, 0x003A121B
    call draw_rect_bb
    mov r12d, 0x00FF4B5C
    call draw_border_bb
    add r8d, 36
    add r9d, 14
    mov rsi, str_chr_reset
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    ; Laps list
    mov r8d, [win_x]
    add r8d, 24
    mov r9d, [win_y]
    add r9d, 196
    mov rsi, str_chr_laps_hdr
    mov r12d, 0x00A0B8D0
    call draw_string_bb
    add r9d, 28
    cmp byte [chr_lap_cnt], 0
    jne .vc_draw_laps
    mov rsi, str_chr_nolap
    mov r12d, 0x00FFFFFF
    call draw_string_bb
    jmp .rd_menu
.vc_draw_laps:
    xor ebx, ebx
.vc_lap_l:
    movzx ecx, byte [chr_lap_cnt]
    cmp ebx, ecx
    jae .rd_menu
    mov rdi, chr_lap_str
    mov al, '#'
    stosb
    mov al, bl
    add al, '1'
    stosb
    mov al, ' '
    stosb
    stosb
    mov rax, [chr_laps + rbx*8]
    call chrono_format_time
    mov rsi, chr_lap_str
    mov r12d, 0x002ED573
    call draw_string_bb
    add r9d, 26
    inc ebx
    jmp .vc_lap_l

.view_hex:
    mov rsi, str_t_hex
    mov r8d, [win_x]
    add r8d, 16
    mov r9d, [win_y]
    add r9d, 14
    mov r12d, [theme_accent]
    call draw_string_bb

    ; Top toolbar buttons at y=+52
    mov r8d, [win_x]
    add r8d, 24
    mov r9d, [win_y]
    add r9d, 52
    mov r10d, 160
    mov r11d, 32
    mov r12d, [title_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
    add r8d, 14
    add r9d, 12
    mov rsi, str_hex_ram
    cmp byte [hex_mode], 1
    jne .vh_md_d
    mov rsi, str_hex_disk
.vh_md_d:
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    mov r8d, [win_x]
    add r8d, 200
    mov r9d, [win_y]
    add r9d, 52
    mov r10d, 96
    mov r11d, 32
    mov r12d, [title_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
    add r8d, 20
    add r9d, 12
    mov rsi, str_hex_prev
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    mov r8d, [win_x]
    add r8d, 312
    mov r9d, [win_y]
    add r9d, 52
    mov r10d, 96
    mov r11d, 32
    mov r12d, [title_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
    add r8d, 20
    add r9d, 12
    mov rsi, str_hex_next
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    mov r8d, [win_x]
    add r8d, 424
    mov r9d, [win_y]
    add r9d, 52
    mov r10d, 96
    mov r11d, 32
    mov r12d, [title_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
    add r8d, 20
    add r9d, 12
    mov rsi, str_hex_read
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    ; Info line at y=+98
    mov r8d, [win_x]
    add r8d, 24
    mov r9d, [win_y]
    add r9d, 98
    cmp byte [hex_mode], 1
    je .vh_info_disk
    mov rdi, hex_line
    mov rsi, str_hex_ram_lbl
    call put_str
    mov rax, [hex_addr]
    shr eax, 16
    call put_hex4
    mov rax, [hex_addr]
    call put_hex4
    mov byte [rdi], 0
    mov rsi, hex_line
    mov r12d, 0x002ED573
    call draw_string_bb
    jmp .vh_table
.vh_info_disk:
    cmp byte [ata_ready], 1
    je .vh_d_ok
    mov rsi, str_hex_noata
    mov r12d, 0x00FF4B5C
    call draw_string_bb
    jmp .rd_menu
.vh_d_ok:
    mov rdi, hex_line
    mov rsi, str_hex_lba_lbl
    call put_str
    mov eax, [hex_lba]
    call net_put_dec
    mov byte [rdi], 0
    mov rsi, hex_line
    mov r12d, 0x00FFA502
    call draw_string_bb

.vh_table:
    mov r8d, [win_x]
    add r8d, 24
    mov r9d, [win_y]
    add r9d, 124
    mov rsi, str_hex_hdr
    mov r12d, 0x00A0B8D0
    call draw_string_bb
    add r9d, 26

    ; Source pointer in r13
    mov r13, [hex_addr]
    cmp byte [hex_mode], 1
    jne .vh_rows
    mov r13, hex_sec_buf
.vh_rows:
    xor ebx, ebx                 ; row 0..7 (8 rows x 8 bytes = 64 bytes)
.vh_row_l:
    cmp ebx, 8
    jae .rd_menu
    mov rdi, hex_line
    mov eax, ebx
    shl eax, 3
    call put_hex4
    mov al, ':'
    stosb
    mov al, ' '
    stosb
    stosb
    stosb
    ; 8 hex bytes
    xor ecx, ecx
.vh_b_l:
    mov eax, ebx
    shl eax, 3
    add eax, ecx
    mov al, [r13 + rax]
    call put_hex2
    mov al, ' '
    stosb
    inc ecx
    cmp ecx, 8
    jb .vh_b_l
    mov al, ' '
    stosb
    ; 8 ASCII chars
    xor ecx, ecx
.vh_a_l:
    mov eax, ebx
    shl eax, 3
    add eax, ecx
    mov al, [r13 + rax]
    cmp al, 32
    jb .vh_dot
    cmp al, 126
    ja .vh_dot
    jmp .vh_put_a
.vh_dot:
    mov al, '.'
.vh_put_a:
    stosb
    inc ecx
    cmp ecx, 8
    jb .vh_a_l
    mov byte [rdi], 0
    mov rsi, hex_line
    mov r12d, 0x00FFFFFF
    call draw_string_bb
    add r9d, 26
    inc ebx
    jmp .vh_row_l

.view_mon:
    mov rsi, str_t_mon
    mov r8d, [win_x]
    add r8d, 16
    mov r9d, [win_y]
    add r9d, 14
    mov r12d, [theme_accent]
    call draw_string_bb

    mov r8d, [win_x]
    add r8d, 24
    mov r9d, [win_y]
    add r9d, 60
    mov rsi, str_mon_hint
    mov r12d, 0x00A0B8D0
    call draw_string_bb

    ; Bar 1: PIT Ticks (cyclic 0..480)
    mov r9d, [win_y]
    add r9d, 100
    mov rsi, str_mon_cpu
    mov r12d, 0x00FFFFFF
    call draw_string_bb
    add r9d, 18
    mov rax, [ticks]
    shr rax, 2
    and eax, 0xFF
    imul eax, 2
    add eax, 20
    mov r12d, [theme_accent]
    call mon_draw_bar

    ; Bar 2: Keyboard IRQs
    add r9d, 44
    mov rsi, str_mon_kbd
    mov r12d, 0x00FFFFFF
    call draw_string_bb
    add r9d, 18
    mov rax, [key_count]
    imul eax, 12
    cmp eax, 560
    jbe .vm_b2
    mov eax, 560
.vm_b2:
    add eax, 8
    mov r12d, 0x002ED573
    call mon_draw_bar

    ; Bar 3: Mouse Packets
    add r9d, 44
    mov rsi, str_mon_mse
    mov r12d, 0x00FFFFFF
    call draw_string_bb
    add r9d, 18
    mov rax, [mouse_count]
    shr eax, 1
    cmp eax, 560
    jbe .vm_b3
    mov eax, 560
.vm_b3:
    add eax, 8
    mov r12d, 0x00FFA502
    call mon_draw_bar

    ; Bar 4: E1000 Network Packets
    add r9d, 44
    mov rsi, str_mon_net
    mov r12d, 0x00FFFFFF
    call draw_string_bb
    add r9d, 18
    mov eax, [net_tx_cnt]
    add eax, [net_rx_cnt]
    imul eax, 20
    cmp eax, 560
    jbe .vm_b4
    mov eax, 560
.vm_b4:
    add eax, 8
    mov r12d, 0x008C7AE6
    call mon_draw_bar

    ; Bar 5: RAM
    add r9d, 44
    mov rsi, str_mon_ram
    mov r12d, 0x00FFFFFF
    call draw_string_bb
    add r8d, 170
    mov rsi, ram_str
    mov r12d, [theme_accent]
    call draw_string_bb
    sub r8d, 170
    add r9d, 18
    mov eax, 420
    mov r12d, 0x00FF4B5C
    call mon_draw_bar
    jmp .rd_menu

; @SECTION:HELPERS
v22_tools_init:
    mov byte [chr_running], 0
    mov qword [chr_start_tick], 0
    mov qword [chr_accum], 0
    mov byte [chr_lap_cnt], 0
    mov byte [hex_mode], 0
    mov qword [hex_addr], 0x00100000
    mov dword [hex_lba], 0
    mov byte [hex_disk_ok], 0
    ret

chrono_get_ticks:                ; Returns RAX = total elapsed ticks (100 Hz)
    mov rax, [chr_accum]
    cmp byte [chr_running], 1
    jne .cgt_done
    add rax, [ticks]
    sub rax, [chr_start_tick]
.cgt_done:
    ret

chrono_toggle:
    cmp byte [chr_running], 1
    je .ct_pause
    mov rax, [ticks]
    mov [chr_start_tick], rax
    mov byte [chr_running], 1
    ret
.ct_pause:
    call chrono_get_ticks
    mov [chr_accum], rax
    mov byte [chr_running], 0
    ret

chrono_reset:
    mov byte [chr_running], 0
    mov qword [chr_accum], 0
    mov byte [chr_lap_cnt], 0
    ret

chrono_record_lap:
    movzx ecx, byte [chr_lap_cnt]
    cmp ecx, 5
    jae .crl_done
    call chrono_get_ticks
    mov [chr_laps + rcx*8], rax
    inc byte [chr_lap_cnt]
    mov eax, 1356
    mov ebx, 5
    call play_tone
    mov rax, toast_lap
    call show_toast
.crl_done:
    ret

chrono_format_time:              ; RAX=ticks (100Hz), RDI=out -> "MM:SS.CC\0"
    push rax
    push rbx
    push rdx
    xor edx, edx
    mov ebx, 100
    div rbx                      ; RAX=total_secs, RDX=centisecs
    push rdx
    xor edx, edx
    mov ebx, 60
    div rbx                      ; RAX=mins, RDX=secs
    call put2
    mov al, ':'
    stosb
    mov eax, edx
    call put2
    mov al, '.'
    stosb
    pop rax
    call put2
    mov byte [rdi], 0
    pop rdx
    pop rbx
    pop rax
    ret

hex_reload_disk:
    cmp byte [ata_ready], 1
    jne .hrd_no
    mov eax, [hex_lba]
    mov rdi, hex_sec_buf
    call ata_read_sector
    mov [hex_disk_ok], al
    ret
.hrd_no:
    mov byte [hex_disk_ok], 0
    ret

mon_draw_bar:                    ; R8D=x, R9D=y, EAX=width, R12D=color
    push r10
    push r11
    push r12
    mov r10d, 580
    mov r11d, 20
    mov r12d, 0x000A101E
    call draw_rect_bb
    pop r12
    push r12
    mov r10d, eax
    cmp r10d, 580
    jbe .mdb_ok
    mov r10d, 580
.mdb_ok:
    call draw_rect_bb
    pop r12
    pop r11
    pop r10
    ret
