; ============================================================================
; VECTA OS v2.3 Module - Modern Windows/Linux Desktop GUI Overhaul
; Drop into modules/v2.3_gui.asm (auto-merged by vectac)
; ============================================================================

; @SECTION:BSS
gui_sel_icon:   resb 1          ; 0..7 selected desktop icon, 255=none
gui_time_str:   resb 16         ; "HH:MM:SS"
gui_date_str:   resb 16         ; "DD/MM/20YY"

; @SECTION:RODATA
str_gui_start:    db "START", 0
str_gui_sm_hdr:   db "VECTA OS v2.3  |  APPLICATIONS & SYSTEM", 0
str_gui_col_l:    db "APPLICATIONS", 0
str_gui_col_r:    db "QUICK ACTIONS", 0
str_gui_pwr_rbt:  db "REBOOT", 0
str_gui_pwr_off:  db "SHUTDOWN", 0
str_gui_nic_ok:   db "NET:ON", 0
str_gui_nic_no:   db "NET:--", 0
str_gui_spk_on:   db "SPK", 0
str_gui_spk_off:  db "MUTE", 0
str_snap_l:       db "<", 0
str_snap_c:       db "C", 0
str_snap_r:       db ">", 0
toast_snap_l:     db "WINDOW SNAPPED LEFT", 0
toast_snap_r:     db "WINDOW SNAPPED RIGHT", 0
toast_snap_c:     db "WINDOW CENTERED", 0

; 8 Desktop Shortcut Icons: (label_ptr, icon_ptr, color, app_id) -> 24 bytes each
gui_desk_icons:
    dq dsk_l0, icon_shell, 0x0000E5FF, 0
    dq dsk_l1, icon_files, 0x00FFA502, 2
    dq dsk_l2, icon_calc,  0x002ED573, 1
    dq dsk_l3, icon_edit,  0x008C7AE6, 3
    dq dsk_l4, icon_shell, 0x0038BDF8, 13
    dq dsk_l5, icon_edit,  0x00FF6B9D, 12
    dq dsk_l6, icon_set,   0x002ED573, 14
    dq dsk_l7, icon_set,   0x00FF4B5C, 11

dsk_l0: db "VEX", 0
dsk_l1: db "VAULT", 0
dsk_l2: db "CALC", 0
dsk_l3: db "INK", 0
dsk_l4: db "WEB", 0
dsk_l5: db "CANVAS", 0
dsk_l6: db "NET", 0
dsk_l7: db "PANEL", 0

; 7 Pinned Taskbar Tabs: (label_ptr, app_id) -> 16 bytes each
gui_tb_tabs:
    dq dsk_l0, 0
    dq dsk_l2, 1
    dq dsk_l1, 2
    dq dsk_l3, 3
    dq dsk_l4, 13
    dq dsk_l6, 14
    dq dsk_l7, 11

; Start Menu Left Column (12 Apps): (label_ptr, app_id) -> 16 bytes each
gui_sm_left:
    dq sml_0,  0
    dq sml_1,  1
    dq sml_2,  2
    dq sml_3,  3
    dq sml_4,  4
    dq sml_5,  5
    dq sml_6,  13
    dq sml_7,  12
    dq sml_8,  14
    dq sml_9,  15
    dq sml_10, 16
    dq sml_11, 17

sml_0:  db "VEX TERMINAL", 0
sml_1:  db "CALCULATOR", 0
sml_2:  db "VAULT NOTES", 0
sml_3:  db "INK EDITOR", 0
sml_4:  db "SYSTEM INFO", 0
sml_5:  db "COMMAND DECK", 0
sml_6:  db "VECTA WEB", 0
sml_7:  db "CANVAS PAINT", 0
sml_8:  db "VECTA NET v2.1", 0
sml_9:  db "CHRONO TIMER", 0
sml_10: db "HEX INSPECTOR", 0
sml_11: db "SYS MONITOR", 0

; Start Menu Right Column (8 Quick Actions): (label_ptr, handler, arg) -> 24 bytes each
gui_sm_right:
    dq smr_0, h_open,    11
    dq smr_1, h_open,    10
    dq smr_2, h_open,    7
    dq smr_3, h_open,    8
    dq smr_4, h_open,    9
    dq smr_5, h_seal,    0
    dq smr_6, h_wake,    0
    dq smr_7, h_refresh, 0

smr_0: db "CONTROL PANEL", 0
smr_1: db "RIG HARDWARE", 0
smr_2: db "ECHO TRAIL", 0
smr_3: db "PULSE CORE", 0
smr_4: db "SPARK CATCH", 0
smr_5: db "SEAL VAULT", 0
smr_6: db "WAKE VAULT", 0
smr_7: db "REFRESH DESKTOP", 0

; @SECTION:INIT
    mov byte [gui_sel_icon], 255

; @SECTION:DESKTOP_BG
    call gui_render_desktop_icons
    call gui_render_taskbar
    jmp .rd_win_chk

; @SECTION:WIN_CHROME
    call gui_render_snap_buttons

; @SECTION:START_MENU
    call gui_render_start_menu
    jmp .rd_ctx

; @SECTION:GUI_CLICK
    ; 1. Modern 2-Column Start Menu hit test (if open)
    cmp byte [menu_open], 1
    jne .gui_chk_tb
    mov byte [menu_open], 0
    cmp eax, 6
    jl .gui_sm_miss
    cmp eax, 454
    jge .gui_sm_miss
    cmp ebx, 264
    jl .gui_sm_miss
    cmp ebx, 716
    jge .gui_sm_miss
    ; Power bar at y=668..706
    cmp ebx, 668
    jl .gui_sm_cols
    cmp eax, 224
    jl .gui_sm_rbt
    jmp h_halt
.gui_sm_rbt:
    jmp h_reboot
.gui_sm_cols:
    ; Columns start at y=318, row height=28
    mov edx, ebx
    sub edx, 318
    jl .gui_done_click
    cmp eax, 232
    jge .gui_sm_rcol
    ; Left column (12 apps)
    mov eax, edx
    xor edx, edx
    mov ecx, 28
    div ecx
    cmp eax, 12
    jae .gui_done_click
    shl eax, 4
    mov al, [gui_sm_left + rax + 8]
    jmp h_open
.gui_sm_rcol:
    ; Right column (8 actions)
    mov eax, edx
    xor edx, edx
    mov ecx, 28
    div ecx
    cmp eax, 8
    jae .gui_done_click
    imul eax, eax, 24
    mov esi, eax
    mov rax, [gui_sm_right + rsi + 16]
    jmp [gui_sm_right + rsi + 8]
.gui_sm_miss:
    mov eax, [mouse_x]
    mov ebx, [mouse_y]

.gui_chk_tb:
    ; 2. Full-Width Bottom Taskbar (y=720..768)
    cmp ebx, 720
    jl .gui_chk_snap
    ; Start button: x=6..106
    cmp eax, 106
    jg .gui_tb_tabs_chk
    cmp eax, 6
    jl .gui_done_click
    xor byte [menu_open], 1
    ret
.gui_tb_tabs_chk:
    ; Center Pinned App Tabs: x=120..750 (7 tabs x 90px)
    cmp eax, 120
    jl .gui_done_click
    cmp eax, 750
    jge .gui_tb_tray
    sub eax, 120
    xor edx, edx
    mov ecx, 90
    div ecx
    cmp eax, 7
    jae .gui_done_click
    shl eax, 4
    mov dl, [gui_tb_tabs + rax + 8]
    cmp byte [win_open], 1
    jne .gui_tb_open
    cmp [active_app], dl
    jne .gui_tb_open
    mov byte [win_open], 0       ; Toggle minimize if already focused
    ret
.gui_tb_open:
    mov [active_app], dl
    mov byte [win_open], 1
    mov byte [dragging], 0
    ret
.gui_tb_tray:
    ; Right System Tray: NIC (768..838), Speaker (844..904), Clock (910..1018)
    cmp eax, 768
    jl .gui_done_click
    cmp eax, 838
    jl .gui_tray_nic
    cmp eax, 844
    jl .gui_done_click
    cmp eax, 904
    jl .gui_tray_spk
    cmp eax, 910
    jl .gui_done_click
    ; Clock -> Control Panel Time tab
    mov byte [panel_tab], 1
    mov byte [active_app], 11
    mov byte [win_open], 1
    ret
.gui_tray_nic:
    mov byte [active_app], 14
    mov byte [win_open], 1
    ret
.gui_tray_spk:
    xor byte [tone_on], 1
    cmp byte [tone_on], 1
    jne .gui_done_click
    mov eax, 1356
    mov ebx, 5
    call play_tone
    ret

.gui_chk_snap:
    ; 3. Window Snap buttons in title bar (if window open)
    cmp byte [win_open], 1
    jne .gui_chk_icons
    mov edx, ebx
    sub edx, [win_y]
    cmp edx, 10
    jl .gui_chk_win_in
    cmp edx, 28
    jg .gui_chk_win_in
    ; Snap Left [<] at win_x + win_w - 156..138
    mov ecx, [win_x]
    add ecx, [win_w]
    sub ecx, 156
    cmp eax, ecx
    jl .gui_chk_win_in
    add ecx, 18
    cmp eax, ecx
    jle .gui_do_snap_l
    ; Snap Center [C] at win_x + win_w - 132..114
    add ecx, 6
    cmp eax, ecx
    jl .gui_chk_win_in
    add ecx, 18
    cmp eax, ecx
    jle .gui_do_snap_c
    ; Snap Right [>] at win_x + win_w - 108..90
    add ecx, 6
    cmp eax, ecx
    jl .gui_chk_win_in
    add ecx, 18
    cmp eax, ecx
    jle .gui_do_snap_r
    jmp .gui_chk_win_in
.gui_do_snap_l:
    mov byte [win_max], 0
    mov dword [win_x], 6
    mov dword [win_y], 8
    mov dword [win_w], 504
    mov dword [win_h], 704
    mov rax, toast_snap_l
    jmp show_toast
.gui_do_snap_r:
    mov byte [win_max], 0
    mov dword [win_x], 514
    mov dword [win_y], 8
    mov dword [win_w], 504
    mov dword [win_h], 704
    mov rax, toast_snap_r
    jmp show_toast
.gui_do_snap_c:
    mov byte [win_max], 0
    mov dword [win_x], 180
    mov dword [win_y], 90
    mov dword [win_w], 660
    mov dword [win_h], 460
    mov rax, toast_snap_c
    jmp show_toast

.gui_chk_win_in:
    ; If click is inside open window bounds, fall through to base.asm app/window handlers
    mov ecx, [win_x]
    cmp eax, ecx
    jl .gui_chk_icons
    add ecx, [win_w]
    cmp eax, ecx
    jge .gui_chk_icons
    mov edx, [win_y]
    cmp ebx, edx
    jl .gui_chk_icons
    add edx, [win_h]
    cmp ebx, edx
    jl .gui_fallthrough

.gui_chk_icons:
    ; 4. Desktop Icons Grid (2 cols x 4 rows: x=22/114, y=24/110/196/282, w=78, h=74)
    cmp eax, 22
    jl .gui_deselect
    cmp eax, 192
    jge .gui_deselect
    cmp ebx, 24
    jl .gui_deselect
    cmp ebx, 368
    jge .gui_deselect
    ; Determine col (0 or 1)
    xor r8d, r8d
    cmp eax, 100
    jl .gui_ic_row
    cmp eax, 114
    jl .gui_deselect
    mov r8d, 1
.gui_ic_row:
    mov eax, ebx
    sub eax, 24
    xor edx, edx
    mov ecx, 86
    div ecx
    cmp edx, 74
    jae .gui_deselect
    cmp eax, 4
    jae .gui_deselect
    shl eax, 1
    add eax, r8d                 ; icon index 0..7
    cmp al, [gui_sel_icon]
    je .gui_ic_launch
    mov [gui_sel_icon], al       ; First click selects
    ret
.gui_ic_launch:
    mov byte [gui_sel_icon], 255
    imul eax, eax, 32
    mov al, [gui_desk_icons + rax + 24]
    jmp h_open
.gui_deselect:
    mov byte [gui_sel_icon], 255
.gui_done_click:
    ret
.gui_fallthrough:

; @SECTION:HELPERS
; ---------------------------------------------------------
; v2.3 Modern Desktop GUI Renderers
; ---------------------------------------------------------
gui_render_desktop_icons:
    push rax
    push rbx
    push rcx
    push rdx
    push rsi
    push r8
    push r9
    push r10
    push r11
    push r12
    xor ebx, ebx                 ; icon index 0..7
.gdi_loop:
    mov eax, ebx
    and eax, 1
    imul eax, 92
    add eax, 22
    mov r8d, eax                 ; x
    mov eax, ebx
    shr eax, 1
    imul eax, 86
    add eax, 24
    mov r9d, eax                 ; y

    ; Selection highlight box
    cmp bl, [gui_sel_icon]
    jne .gdi_no_sel
    mov r10d, 78
    mov r11d, 74
    mov r12d, [title_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
.gdi_no_sel:
    ; Icon badge background
    push r8
    push r9
    add r8d, 21
    add r9d, 10
    mov r10d, 36
    mov r11d, 36
    mov r12d, [dock_bg]
    call draw_rect_bb
    mov r12d, 0x0024385E
    call draw_border_bb
    ; Draw 16x16 icon centered inside badge
    add r8d, 10
    add r9d, 10
    imul eax, ebx, 32
    mov rsi, [gui_desk_icons + rax + 8]
    mov r12d, [gui_desk_icons + rax + 16]
    call draw_icon16_bb
    pop r9
    pop r8

    ; Draw label centered under icon
    push r8
    push r9
    imul eax, ebx, 32
    mov rsi, [gui_desk_icons + rax]
    add r8d, 14
    add r9d, 54
    mov r12d, 0x00FFFFFF
    call draw_string_bb
    pop r9
    pop r8

    inc ebx
    cmp ebx, 8
    jb .gdi_loop

    pop r12
    pop r11
    pop r10
    pop r9
    pop r8
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret

gui_build_tray_clock:
    push rax
    push rdi
    call build_clock
    ; Format gui_time_str = HH:MM:SS
    mov rdi, gui_time_str
    mov eax, [loc_h]
    call put2
    mov al, ':'
    stosb
    mov eax, [loc_m]
    call put2
    mov al, ':'
    stosb
    mov eax, [loc_s]
    call put2
    mov byte [rdi], 0
    ; Format gui_date_str = DD/MM/20YY
    mov rdi, gui_date_str
    mov eax, [loc_d]
    call put2
    mov al, '/'
    stosb
    mov eax, [loc_mo]
    call put2
    mov al, '/'
    stosb
    mov al, '2'
    stosb
    mov al, '0'
    stosb
    mov eax, [loc_y]
    call put2
    mov byte [rdi], 0
    pop rdi
    pop rax
    ret

gui_render_taskbar:
    push rax
    push rbx
    push rcx
    push rdx
    push rsi
    push r8
    push r9
    push r10
    push r11
    push r12

    ; Full-width taskbar background (0, 720, 1024, 48)
    xor r8d, r8d
    mov r9d, 720
    mov r10d, 1024
    mov r11d, 48
    mov r12d, [dock_bg]
    call draw_rect_bb
    ; Top accent hairline
    mov r11d, 2
    mov r12d, [theme_accent]
    call draw_rect_bb

    ; Left: START button (6, 728, 100, 34)
    mov r8d, 6
    mov r9d, 728
    mov r10d, 100
    mov r11d, 34
    mov r12d, [title_bg]
    cmp byte [menu_open], 1
    jne .gtb_st_bg
    mov r12d, [theme_accent]
.gtb_st_bg:
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
    mov rsi, icon_shell
    add r8d, 10
    add r9d, 9
    mov r12d, 0x00FFFFFF
    cmp byte [menu_open], 1
    jne .gtb_st_ic
    mov r12d, 0x00000000
.gtb_st_ic:
    call draw_icon16_bb
    add r8d, 24
    add r9d, 4
    mov rsi, str_gui_start
    call draw_string_bb

    ; Center: 7 Pinned App Tabs (x=120 + i*90, y=728, w=84, h=34)
    xor ebx, ebx
.gtb_tab_l:
    imul eax, ebx, 90
    add eax, 120
    mov r8d, eax
    mov r9d, 728
    mov r10d, 84
    mov r11d, 34
    mov eax, ebx
    shl eax, 4
    mov dl, [gui_tb_tabs + rax + 8]
    mov r12d, [win_bg]
    cmp byte [win_open], 1
    jne .gtb_t_bg
    cmp [active_app], dl
    jne .gtb_t_bg
    mov r12d, [title_bg]
.gtb_t_bg:
    call draw_rect_bb
    mov r12d, 0x0024385E
    cmp byte [win_open], 1
    jne .gtb_t_bdr
    cmp [active_app], dl
    jne .gtb_t_bdr
    mov r12d, [theme_accent]
.gtb_t_bdr:
    call draw_border_bb
    ; Bottom active underline bar
    cmp byte [win_open], 1
    jne .gtb_t_lbl
    cmp [active_app], dl
    jne .gtb_t_lbl
    push r9
    push r11
    add r9d, 31
    mov r11d, 3
    mov r12d, [theme_accent]
    call draw_rect_bb
    pop r11
    pop r9
.gtb_t_lbl:
    mov eax, ebx
    shl eax, 4
    mov rsi, [gui_tb_tabs + rax]
    add r8d, 14
    add r9d, 13
    mov r12d, 0x00FFFFFF
    call draw_string_bb
    inc ebx
    cmp ebx, 7
    jb .gtb_tab_l

    ; Right System Tray: NIC pill (768, 728, 70, 34)
    mov r8d, 768
    mov r9d, 728
    mov r10d, 70
    mov r11d, 34
    mov r12d, [title_bg]
    call draw_rect_bb
    mov r12d, 0x00FFA502
    mov rsi, str_gui_nic_no
    cmp byte [nic_present], 0
    je .gtb_nic_d
    mov r12d, 0x002ED573
    mov rsi, str_gui_nic_ok
.gtb_nic_d:
    call draw_border_bb
    add r8d, 8
    add r9d, 13
    call draw_string_bb

    ; Speaker pill (844, 728, 60, 34)
    mov r8d, 844
    mov r9d, 728
    mov r10d, 60
    mov r11d, 34
    mov r12d, [title_bg]
    call draw_rect_bb
    mov r12d, 0x00FF4B5C
    mov rsi, str_gui_spk_off
    cmp byte [tone_on], 1
    jne .gtb_spk_d
    mov r12d, [theme_accent]
    mov rsi, str_gui_spk_on
.gtb_spk_d:
    call draw_border_bb
    add r8d, 12
    add r9d, 13
    call draw_string_bb

    ; Stacked 2-line Time + Date widget (914..1016)
    call gui_build_tray_clock
    mov r8d, 922
    mov r9d, 728
    mov rsi, gui_time_str
    mov r12d, 0x00FFFFFF
    call draw_string_bb
    mov r8d, 914
    mov r9d, 746
    mov rsi, gui_date_str
    mov r12d, [theme_accent]
    call draw_string_bb

    pop r12
    pop r11
    pop r10
    pop r9
    pop r8
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret

gui_render_snap_buttons:
    push rax
    push r8
    push r9
    push r10
    push r11
    push r12
    push rsi
    ; Subtle titlebar separator line
    mov r8d, [win_x]
    mov r9d, [win_y]
    add r9d, 36
    mov r10d, [win_w]
    mov r11d, 1
    mov r12d, [theme_accent]
    call draw_rect_bb

    ; Snap Left [<] at win_x + win_w - 156, y + 10
    mov r8d, [win_x]
    add r8d, [win_w]
    sub r8d, 156
    mov r9d, [win_y]
    add r9d, 10
    mov r10d, 18
    mov r11d, 16
    mov r12d, [dock_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
    add r8d, 5
    add r9d, 4
    mov rsi, str_snap_l
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    ; Snap Center [C] at win_x + win_w - 132
    add r8d, 19
    sub r9d, 4
    mov r12d, [dock_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
    add r8d, 5
    add r9d, 4
    mov rsi, str_snap_c
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    ; Snap Right [>] at win_x + win_w - 108
    add r8d, 19
    sub r9d, 4
    mov r12d, [dock_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
    add r8d, 5
    add r9d, 4
    mov rsi, str_snap_r
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    pop rsi
    pop r12
    pop r11
    pop r10
    pop r9
    pop r8
    pop rax
    ret

gui_render_start_menu:
    push rax
    push rbx
    push rcx
    push rdx
    push rsi
    push r8
    push r9
    push r10
    push r11
    push r12

    ; Drop shadow
    mov r8d, 12
    mov r9d, 270
    mov r10d, 448
    mov r11d, 452
    mov r12d, 0x00020408
    call draw_rect_bb

    ; Main panel (6, 264, 448, 452)
    mov r8d, 6
    mov r9d, 264
    mov r12d, [dock_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb

    ; Header strip
    mov r11d, 32
    mov r12d, [title_bg]
    call draw_rect_bb
    mov r8d, 18
    mov r9d, 276
    mov rsi, str_gui_sm_hdr
    mov r12d, [theme_accent]
    call draw_string_bb

    ; Column headers
    mov r8d, 18
    mov r9d, 304
    mov rsi, str_gui_col_l
    mov r12d, 0x00A0B8D0
    call draw_string_bb
    mov r8d, 242
    mov rsi, str_gui_col_r
    call draw_string_bb

    ; Vertical divider
    mov r8d, 232
    mov r9d, 300
    mov r10d, 1
    mov r11d, 360
    mov r12d, [title_bg]
    call draw_rect_bb

    ; Left column: 12 Applications
    xor ebx, ebx
.gsm_l_loop:
    mov r8d, 18
    imul eax, ebx, 28
    add eax, 324
    mov r9d, eax
    mov eax, ebx
    shl eax, 4
    mov rsi, [gui_sm_left + rax]
    mov r12d, 0x00FFFFFF
    call draw_string_bb
    inc ebx
    cmp ebx, 12
    jb .gsm_l_loop

    ; Right column: 8 Quick Actions
    xor ebx, ebx
.gsm_r_loop:
    mov r8d, 242
    imul eax, ebx, 28
    add eax, 324
    mov r9d, eax
    imul eax, ebx, 24
    mov rsi, [gui_sm_right + rax]
    mov r12d, 0x00E0F7FF
    call draw_string_bb
    inc ebx
    cmp ebx, 8
    jb .gsm_r_loop

    ; Bottom Power Bar (y=668, h=38)
    mov r8d, 18
    mov r9d, 668
    mov r10d, 200
    mov r11d, 36
    mov r12d, [title_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
    add r8d, 70
    add r9d, 14
    mov rsi, str_gui_pwr_rbt
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    mov r8d, 242
    mov r9d, 668
    mov r10d, 200
    mov r11d, 36
    mov r12d, 0x003A121B
    call draw_rect_bb
    mov r12d, 0x00FF4B5C
    call draw_border_bb
    add r8d, 62
    add r9d, 14
    mov rsi, str_gui_pwr_off
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    pop r12
    pop r11
    pop r10
    pop r9
    pop r8
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret
