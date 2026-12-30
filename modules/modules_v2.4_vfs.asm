; ============================================================================
; VECTA OS v2.4 Module - 32-File Sector-Indexed VFS (ATA PIO LBA28)
; Drop into modules/v2.4_vfs.asm (auto-merged by vectac)
; ============================================================================

; @SECTION:BSS
vfs_mounted:    resb 1
vfs_cur_slot:   resb 1
vfs_line_buf:   resb 96
vfs_name_tmp:   resb 24
vfs_data_tmp:   resb 256
alignb 16
vfs_meta_buf:   resb 1024       ; Sector 16..17: 32 entries x 32 bytes (name[20], start_lba[4], size[4], flags[4])
vfs_sec_tmp:    resb 512

; @SECTION:CMD_TABLE
    dq vfs_cmd_ls,   h_vfs_ls,   0
    dq vfs_cmd_stat, h_vfs_stat, 0
    dq vfs_cmd_app,  h_open,     18

; @SECTION:PREFIX_TABLE
    dq vfs_pfx_write, h_vfs_write
    dq vfs_pfx_read,  h_vfs_read
    dq vfs_pfx_rm,    h_vfs_rm

; @SECTION:RODATA
vfs_cmd_ls:     db "vfs ls", 0
vfs_cmd_stat:   db "vfs stat", 0
vfs_cmd_app:    db "warp files", 0
vfs_pfx_write:  db "vfs write ", 0
vfs_pfx_read:   db "vfs read ", 0
vfs_pfx_rm:     db "vfs rm ", 0

str_t_vfs:      db "VECTA VFS v2.4  [32-FILE LBA28 STORE]", 0
str_vfs_nodisk: db "VFS: NO ATA DISK ATTACHED.", 0
str_vfs_empty:  db "VFS: NO FILES ON DISK.", 0
str_vfs_saved:  db "VFS: FILE WRITTEN TO LBA STORE.", 0
str_vfs_full:   db "VFS: 32-FILE TABLE FULL.", 0
str_vfs_miss:   db "VFS: FILE NOT FOUND.", 0
str_vfs_del:    db "VFS: FILE REMOVED.", 0
str_vfs_hdr:    db "VFS LBA16..  32 SLOTS  USED: ", 0
str_vfs_open_ink: db "OPEN IN INK", 0
str_vfs_del_btn:  db "DELETE", 0
toast_vfs_ok:   db "VFS UPDATED", 0

; @SECTION:INIT
    call vfs_init

; @SECTION:CLICK
    cmp byte [active_app], 18
    jne .not_vfs_app
    mov ecx, eax
    sub ecx, [win_x]
    mov edx, ebx
    sub edx, [win_y]
    ; File rows: y=+96..+352 (8 visible rows x 32px), x=+24..+380
    cmp edx, 96
    jl .vfs_acts
    cmp edx, 352
    jge .vfs_acts
    cmp ecx, 24
    jl .not_vfs_app
    cmp ecx, 380
    jge .not_vfs_app
    sub edx, 96
    mov eax, edx
    xor edx, edx
    mov esi, 32
    div esi
    cmp eax, 8
    jae .not_vfs_app
    mov [vfs_cur_slot], al
    ret
.vfs_acts:
    ; [OPEN IN INK] x=+24..+184, y=+372..+408; [DELETE] x=+200..+320, y=+372..+408
    cmp edx, 372
    jl .not_vfs_app
    cmp edx, 408
    jge .not_vfs_app
    cmp ecx, 24
    jl .not_vfs_app
    cmp ecx, 184
    jl .vfs_btn_ink
    cmp ecx, 200
    jl .not_vfs_app
    cmp ecx, 320
    jge .not_vfs_app
    call vfs_delete_selected
    ret
.vfs_btn_ink:
    call vfs_load_selected_to_ink
    ret
.not_vfs_app:

; @SECTION:APP_DISPATCH
    cmp eax, 18
    je .view_vfs

; @SECTION:VIEWS
.view_vfs:
    mov rsi, str_t_vfs
    mov r8d, [win_x]
    add r8d, 16
    mov r9d, [win_y]
    add r9d, 14
    mov r12d, [theme_accent]
    call draw_string_bb

    ; Header stat line
    call vfs_count_used
    mov rdi, vfs_line_buf
    mov rsi, str_vfs_hdr
    call put_str
    call vfs_put_dec
    mov byte [rdi], 0
    mov r8d, [win_x]
    add r8d, 24
    mov r9d, [win_y]
    add r9d, 56
    mov rsi, vfs_line_buf
    mov r12d, 0x002ED573
    call draw_string_bb

    ; List up to 8 slots
    xor ebx, ebx
.vv_row:
    cmp ebx, 8
    jae .vv_btns
    mov eax, ebx
    shl eax, 5
    lea r13, [vfs_meta_buf + rax]
    mov r8d, [win_x]
    add r8d, 24
    mov eax, ebx
    imul eax, 32
    add eax, [win_y]
    add eax, 96
    mov r9d, eax
    mov r10d, 356
    mov r11d, 28
    mov r12d, [title_bg]
    cmp bl, [vfs_cur_slot]
    jne .vv_box
    mov r12d, [theme_accent]
.vv_box:
    call draw_border_bb
    add r8d, 10
    add r9d, 10
    cmp byte [r13], 0
    jne .vv_name
    mov rsi, str_empty
    mov r12d, 0x00708090
    jmp .vv_draw
.vv_name:
    mov rsi, r13
    mov r12d, 0x00FFFFFF
.vv_draw:
    call draw_string_bb
    inc ebx
    jmp .vv_row

.vv_btns:
    mov r8d, [win_x]
    add r8d, 24
    mov r9d, [win_y]
    add r9d, 372
    mov r10d, 160
    mov r11d, 36
    mov r12d, [title_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
    add r8d, 28
    add r9d, 14
    mov rsi, str_vfs_open_ink
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    mov r8d, [win_x]
    add r8d, 200
    mov r9d, [win_y]
    add r9d, 372
    mov r10d, 120
    mov r11d, 36
    mov r12d, 0x003A121B
    call draw_rect_bb
    mov r12d, 0x00FF4B5C
    call draw_border_bb
    add r8d, 30
    add r9d, 14
    mov rsi, str_vfs_del_btn
    mov r12d, 0x00FFFFFF
    call draw_string_bb
    jmp .rd_menu

; @SECTION:HELPERS
vfs_put_dec:                     ; EAX -> ASCII digits at [RDI++]
    push rax
    push rbx
    push rcx
    push rdx
    mov ebx, 10
    xor ecx, ecx
.vpd_div:
    xor edx, edx
    div ebx
    push rdx
    inc ecx
    test eax, eax
    jnz .vpd_div
.vpd_out:
    pop rax
    add al, '0'
    stosb
    dec ecx
    jnz .vpd_out
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret

vfs_init:
    push rax
    push rcx
    push rdi
    mov byte [vfs_mounted], 0
    mov byte [vfs_cur_slot], 0
    mov rdi, vfs_meta_buf
    mov ecx, 1024
    xor eax, eax
    cld
    rep stosb
    cmp byte [ata_ready], 1
    jne .vi_done
    mov eax, 16
    mov rdi, vfs_meta_buf
    call ata_read_sector
    test eax, eax
    jz .vi_done
    mov eax, 17
    lea rdi, [vfs_meta_buf + 512]
    call ata_read_sector
    test eax, eax
    jz .vi_done
    mov byte [vfs_mounted], 1
.vi_done:
    pop rdi
    pop rcx
    pop rax
    ret

vfs_flush_meta:
    push rax
    push rsi
    cmp byte [ata_ready], 1
    jne .vfm_done
    mov eax, 16
    mov rsi, vfs_meta_buf
    call ata_write_sector
    mov eax, 17
    lea rsi, [vfs_meta_buf + 512]
    call ata_write_sector
.vfm_done:
    pop rsi
    pop rax
    ret

vfs_count_used:                  ; -> EAX = used slots (0..32)
    push rbx
    push rcx
    xor eax, eax
    xor ecx, ecx
.vcu_l:
    mov ebx, ecx
    shl ebx, 5
    cmp byte [vfs_meta_buf + rbx], 0
    je .vcu_n
    inc eax
.vcu_n:
    inc ecx
    cmp ecx, 32
    jb .vcu_l
    pop rcx
    pop rbx
    ret

vfs_find_name:                   ; name_buf -> EAX = slot (0..31) or -1
    push rbx
    push rcx
    push rdi
    push rsi
    xor ecx, ecx
.vfn_l:
    mov ebx, ecx
    shl ebx, 5
    lea rdi, [vfs_meta_buf + rbx]
    cmp byte [rdi], 0
    je .vfn_n
    mov rsi, name_buf
    call main_loop.str_eq
    test eax, eax
    jnz .vfn_hit
.vfn_n:
    inc ecx
    cmp ecx, 32
    jb .vfn_l
    mov eax, -1
    pop rsi
    pop rdi
    pop rcx
    pop rbx
    ret
.vfn_hit:
    mov eax, ecx
    pop rsi
    pop rdi
    pop rcx
    pop rbx
    ret

vfs_find_free:                   ; -> EAX = slot (0..31) or -1
    push rbx
    push rcx
    xor ecx, ecx
.vff_l:
    mov ebx, ecx
    shl ebx, 5
    cmp byte [vfs_meta_buf + rbx], 0
    je .vff_hit
    inc ecx
    cmp ecx, 32
    jb .vff_l
    mov eax, -1
    pop rcx
    pop rbx
    ret
.vff_hit:
    mov eax, ecx
    pop rcx
    pop rbx
    ret

h_vfs_ls:
    cmp byte [ata_ready], 1
    jne .hvl_nodisk
    call vfs_count_used
    test eax, eax
    jz .hvl_empty
    mov rdi, vfs_line_buf
    xor ecx, ecx
    xor edx, edx
.hvl_l:
    mov ebx, ecx
    shl ebx, 5
    cmp byte [vfs_meta_buf + rbx], 0
    je .hvl_n
    lea rsi, [vfs_meta_buf + rbx]
    call put_str
    mov al, ' '
    stosb
    inc edx
    cmp edx, 6
    jae .hvl_end
.hvl_n:
    inc ecx
    cmp ecx, 32
    jb .hvl_l
.hvl_end:
    mov byte [rdi], 0
    mov qword [cli_out1], vfs_line_buf
    ret
.hvl_empty:
    mov qword [cli_out1], str_vfs_empty
    ret
.hvl_nodisk:
    mov qword [cli_out1], str_vfs_nodisk
    ret

h_vfs_stat:
    cmp byte [ata_ready], 1
    jne .hvs_no
    call vfs_count_used
    mov rdi, vfs_line_buf
    mov rsi, str_vfs_hdr
    call put_str
    call vfs_put_dec
    mov byte [rdi], 0
    mov qword [cli_out1], vfs_line_buf
    ret
.hvs_no:
    mov qword [cli_out1], str_vfs_nodisk
    ret

h_vfs_write:
    cmp byte [ata_ready], 1
    jne .hvw_no
    call get_name
    test eax, eax
    jz .hvw_bad
    push rsi
    call vfs_find_name
    cmp eax, -1
    jne .hvw_slot_ok
    call vfs_find_free
    cmp eax, -1
    je .hvw_full_pop
.hvw_slot_ok:
    pop rsi
    mov ebx, eax
    shl ebx, 5
    lea rdi, [vfs_meta_buf + rbx]
    push rdi
    push rax
    call copy_name
    pop rax
    pop rdi
    mov ecx, 18
    add ecx, eax
    mov [rdi + 24], ecx          ; start_lba = 18 + slot
    ; Copy text into vfs_sec_tmp
    push rdi
    mov rdi, vfs_sec_tmp
    mov ecx, 512
    xor eax, eax
    cld
    rep stosb
    mov rdi, vfs_sec_tmp
    xor edx, edx
.hvw_cp:
    lodsb
    test al, al
    jz .hvw_cp_done
    stosb
    inc edx
    cmp edx, 500
    jb .hvw_cp
.hvw_cp_done:
    pop rdi
    mov [rdi + 28], edx          ; size_bytes
    mov dword [rdi + 32], 1      ; flags=used
    mov eax, [rdi + 24]
    mov rsi, vfs_sec_tmp
    call ata_write_sector
    call vfs_flush_meta
    mov rax, toast_vfs_ok
    call show_toast
    mov qword [cli_out1], str_vfs_saved
    ret
.hvw_full_pop:
    pop rsi
    mov qword [cli_out1], str_vfs_full
    ret
.hvw_bad:
    mov qword [cli_out1], msg_noname
    ret
.hvw_no:
    mov qword [cli_out1], str_vfs_nodisk
    ret

h_vfs_read:
    cmp byte [ata_ready], 1
    jne .hvr_no
    call get_name
    test eax, eax
    jz .hvr_miss
    call vfs_find_name
    cmp eax, -1
    je .hvr_miss
    mov ebx, eax
    shl ebx, 5
    mov eax, [vfs_meta_buf + rbx + 24]
    mov rdi, vfs_sec_tmp
    call ata_read_sector
    mov rdi, vfs_data_tmp
    mov rsi, vfs_sec_tmp
    mov ecx, 63
.hvr_cp:
    lodsb
    stosb
    test al, al
    jz .hvr_ok
    dec ecx
    jnz .hvr_cp
    mov byte [rdi], 0
.hvr_ok:
    mov qword [cli_out1], vfs_data_tmp
    ret
.hvr_miss:
    mov qword [cli_out1], str_vfs_miss
    ret
.hvr_no:
    mov qword [cli_out1], str_vfs_nodisk
    ret

h_vfs_rm:
    cmp byte [ata_ready], 1
    jne .hvd_nodisk
    call get_name
    test eax, eax
    jz .hvd_miss
    call vfs_find_name
    cmp eax, -1
    je .hvd_miss
    mov ebx, eax
    shl ebx, 5
    mov byte [vfs_meta_buf + rbx], 0
    mov dword [vfs_meta_buf + rbx + 32], 0
    call vfs_flush_meta
    mov rax, toast_vfs_ok
    call show_toast
    mov qword [cli_out1], str_vfs_del
    ret
.hvd_miss:
    mov qword [cli_out1], str_vfs_miss
    ret
.hvd_nodisk:
    mov qword [cli_out1], str_vfs_nodisk
    ret

vfs_delete_selected:
    cmp byte [ata_ready], 1
    jne .vds_done
    movzx ebx, byte [vfs_cur_slot]
    shl ebx, 5
    mov byte [vfs_meta_buf + rbx], 0
    mov dword [vfs_meta_buf + rbx + 32], 0
    call vfs_flush_meta
    mov rax, toast_vfs_ok
    call show_toast
.vds_done:
    ret

vfs_load_selected_to_ink:
    cmp byte [ata_ready], 1
    jne .vls_done
    movzx ebx, byte [vfs_cur_slot]
    shl ebx, 5
    cmp byte [vfs_meta_buf + rbx], 0
    je .vls_done
    mov eax, [vfs_meta_buf + rbx + 24]
    test eax, eax
    jz .vls_done
    mov rdi, vfs_sec_tmp
    call ata_read_sector
    test eax, eax
    jz .vls_done
    call h_note
    mov rsi, vfs_sec_tmp
    mov rdi, editor_buf
    mov ecx, 256
    cld
    rep movsb
    mov byte [active_app], 3
    mov byte [win_open], 1
    mov rax, toast_vfs_ok
    call show_toast
.vls_done:
    ret
