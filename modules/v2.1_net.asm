; ============================================================================
; VECTA OS v2.1 Module - Intel E1000 NIC Driver + ARP/IPv4/ICMP/TCP-HTTP
; Drop into modules/v2.1_net.asm (auto-merged by vectac)
; ============================================================================

; @SECTION:BSS
alignb 16
e1000_rx_desc:  resb 128          ; 8 RX descriptors x 16 bytes
e1000_tx_desc:  resb 128          ; 8 TX descriptors x 16 bytes
alignb 16
e1000_rx_bufs:  resb 16384        ; 8 x 2048 bytes
e1000_tx_bufs:  resb 16384        ; 8 x 2048 bytes
e1000_bar0:     resq 1
e1000_ready:    resb 1
e1000_rx_cur:   resd 1
e1000_tx_cur:   resd 1
net_mac:        resb 6
net_gw_mac:     resb 6
net_gw_ok:      resb 1
net_tx_cnt:     resd 1
net_rx_cnt:     resd 1
net_icmp_seq:   resw 1
net_mac_str:    resb 24
net_line1:      resb 64
net_line2:      resb 64
net_pkt_tmp:    resb 256
net_http_buf:   resb 512
net_http_stat:  resb 64
net_tcp_seq:    resd 1
net_tcp_ack:    resd 1
net_tcp_sport:  resw 1
net_target_ip:  resd 1

; @SECTION:CMD_TABLE
    dq net_cmd_link, h_netlink, 0
    dq net_cmd_app, h_open, 14

; @SECTION:PREFIX_TABLE
    dq net_pfx_beacon, h_beacon
    dq net_pfx_fetch, h_fetch

; @SECTION:RODATA
net_cmd_link:     db "netlink", 0
net_cmd_app:      db "warp net", 0
net_pfx_beacon:   db "beacon ", 0
net_pfx_fetch:    db "fetch ", 0

str_t_net:        db "VECTA NET v2.1  [E1000 + PING + HTTP]", 0
str_net_nonic:    db "E1000 NIC NOT FOUND (LAUNCH WITH -device e1000).", 0
str_net_mac_lbl:  db "MAC: ", 0
str_net_ip_lbl:   db "  IP: 10.0.2.15", 0
str_net_gw_lbl:   db "GW: 10.0.2.2  TX: ", 0
str_net_rx_lbl:   db "  RX: ", 0
str_net_badip:    db "INVALID IP. USE: BEACON 10.0.2.2", 0
str_net_arpfail:  db "ARP TIMEOUT - NO REPLY FROM TARGET.", 0
str_net_pingok:   db "BEACON REPLY OK! RTT TICKS: ", 0
str_net_pingto:   db "BEACON TIMEOUT - NO ICMP REPLY.", 0
str_net_btn_ping: db "PING 10.0.2.2", 0
str_net_btn_http: db "HTTP GET 10.0.2.2:8000", 0
str_net_http_ok:  db "HTTP 200 / RESPONSE RECEIVED:", 0
str_net_http_to:  db "HTTP TIMEOUT (START: python -m http.server 8000)", 0
str_net_http_req: db "GET / HTTP/1.0", 13, 10, "Host: 10.0.2.2", 13, 10, 13, 10, 0
toast_ping_ok:    db "BEACON REPLY RECEIVED", 0
toast_http_ok:    db "HTTP RESPONSE LOADED", 0

; @SECTION:INIT
    call e1000_init

; @SECTION:CLICK
    cmp byte [active_app], 14
    jne .not_net_app
    mov ecx, eax
    sub ecx, [win_x]
    mov edx, ebx
    sub edx, [win_y]
    ; Buttons at y=+130..+166: [PING 10.0.2.2] x=+24..+204, [HTTP GET] x=+224..+464
    cmp edx, 130
    jl .not_net_app
    cmp edx, 166
    jge .not_net_app
    cmp ecx, 24
    jl .not_net_app
    cmp ecx, 204
    jl .net_btn_ping
    cmp ecx, 224
    jl .not_net_app
    cmp ecx, 464
    jge .not_net_app
    mov eax, 0x0A000202
    call net_http_get_ip
    ret
.net_btn_ping:
    mov eax, 0x0A000202
    call net_do_beacon_ip
    ret
.not_net_app:

; @SECTION:APP_DISPATCH
    cmp eax, 14
    je .view_net

; @SECTION:VIEWS
.view_net:
    mov rsi, str_t_net
    mov r8d, [win_x]
    add r8d, 16
    mov r9d, [win_y]
    add r9d, 14
    mov r12d, [theme_accent]
    call draw_string_bb
    call net_build_status_lines
    mov r8d, [win_x]
    add r8d, 24
    mov r9d, [win_y]
    add r9d, 58
    mov rsi, net_line1
    mov r12d, 0x002ED573
    cmp byte [e1000_ready], 1
    je .vn_l1
    mov r12d, 0x00FFA502
.vn_l1:
    call draw_string_bb
    add r9d, 26
    mov rsi, net_line2
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    ; Buttons: PING 10.0.2.2 & HTTP GET 10.0.2.2:8000
    mov r8d, [win_x]
    add r8d, 24
    mov r9d, [win_y]
    add r9d, 130
    mov r10d, 180
    mov r11d, 36
    mov r12d, [title_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
    add r8d, 24
    add r9d, 14
    mov rsi, str_net_btn_ping
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    mov r8d, [win_x]
    add r8d, 224
    mov r9d, [win_y]
    add r9d, 130
    mov r10d, 240
    mov r11d, 36
    mov r12d, [title_bg]
    call draw_rect_bb
    mov r12d, [theme_accent]
    call draw_border_bb
    add r8d, 18
    add r9d, 14
    mov rsi, str_net_btn_http
    mov r12d, 0x00FFFFFF
    call draw_string_bb

    ; Output box: x=+24, y=+184, w=608, h=244
    mov r8d, [win_x]
    add r8d, 24
    mov r9d, [win_y]
    add r9d, 184
    mov r10d, 608
    mov r11d, 244
    mov r12d, 0x000A101E
    call draw_rect_bb
    mov r12d, [title_bg]
    call draw_border_bb

    mov r8d, [win_x]
    add r8d, 36
    mov r9d, [win_y]
    add r9d, 200
    mov rsi, net_http_stat
    mov r12d, [theme_accent]
    call draw_string_bb
    add r9d, 28
    mov rsi, net_http_buf
    mov r12d, 0x00FFFFFF
    call draw_string_bb
    jmp .rd_menu

; @SECTION:HELPERS
; ---------------------------------------------------------
; PCI Write32 + Intel E1000 NIC Driver (8086:100E)
; ---------------------------------------------------------
pci_write32:                     ; EAX=slot, EBX=reg, ECX=value
    push rdx
    shl eax, 11
    or eax, 0x80000000
    and ebx, 0xFC
    or eax, ebx
    mov dx, 0xCF8
    out dx, eax
    mov dx, 0xCFC
    mov eax, ecx
    out dx, eax
    pop rdx
    ret

e1000_init:
    push rax
    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    mov byte [e1000_ready], 0
    mov byte [net_gw_ok], 0
    mov dword [net_tx_cnt], 0
    mov dword [net_rx_cnt], 0
    mov word [net_icmp_seq], 1
    mov word [net_tcp_sport], 49152
    mov byte [net_http_stat], 0
    mov byte [net_http_buf], 0
    cmp byte [nic_present], 1
    jne .e1_done

    ; Locate E1000 slot in pci_devs
    xor ebx, ebx
.e1_find:
    cmp ebx, [pci_count]
    jae .e1_done
    mov eax, ebx
    shl eax, 3
    cmp word [pci_devs + rax + 4], 0x8086
    jne .e1_next
    cmp word [pci_devs + rax + 6], 0x100E
    je .e1_found
.e1_next:
    inc ebx
    jmp .e1_find

.e1_found:
    movzx r12d, byte [pci_devs + rax]  ; PCI slot

    ; Enable Bus Master (bit 2) + Memory Space (bit 1) in PCI Command reg 0x04
    mov eax, r12d
    mov ebx, 0x04
    call pci_read32
    or eax, 0x06
    mov ecx, eax
    mov eax, r12d
    mov ebx, 0x04
    call pci_write32

    ; Read BAR0 (reg 0x10)
    mov eax, r12d
    mov ebx, 0x10
    call pci_read32
    and eax, 0xFFFFFFF0
    cmp eax, 0xC0000000
    jb .e1_done
    mov [e1000_bar0], rax
    mov rdi, rax

    ; Reset E1000 (CTRL.RST = 1<<26)
    mov dword [rdi + 0x0000], 0x04000000
    mov ecx, 50000
.e1_rst_wait:
    dec ecx
    jnz .e1_rst_wait
    ; Set Link Up (SLU=0x40) | Auto-Speed (ASDE=0x20)
    mov dword [rdi + 0x0000], 0x00000060
    ; Disable interrupts (IMC)
    mov dword [rdi + 0x00D8], 0xFFFFFFFF

    ; Read 6-byte MAC from RAL (0x5400) & RAH (0x5404)
    mov eax, [rdi + 0x5400]
    mov [net_mac], eax
    mov eax, [rdi + 0x5404]
    mov [net_mac + 4], ax
    call net_format_mac

    ; Clear MTA (0x5200..0x53FC)
    xor ecx, ecx
.e1_mta:
    mov dword [rdi + 0x5200 + rcx*4], 0
    inc ecx
    cmp ecx, 128
    jb .e1_mta

    ; Setup 8 RX descriptors
    xor ecx, ecx
.e1_rx_init:
    mov eax, ecx
    shl eax, 11                  ; * 2048
    lea rsi, [e1000_rx_bufs + rax]
    mov eax, ecx
    shl eax, 4                   ; * 16
    mov [e1000_rx_desc + rax], rsi
    mov qword [e1000_rx_desc + rax + 8], 0
    inc ecx
    cmp ecx, 8
    jb .e1_rx_init

    mov rax, e1000_rx_desc
    mov [rdi + 0x2800], eax      ; RDBAL
    mov dword [rdi + 0x2804], 0  ; RDBAH
    mov dword [rdi + 0x2808], 128 ; RDLEN (8*16)
    mov dword [rdi + 0x2810], 0  ; RDH
    mov dword [rdi + 0x2818], 7  ; RDT
    mov dword [e1000_rx_cur], 0
    mov dword [rdi + 0x0100], 0x0400801E ; RCTL: EN|SBP|UPE|MPE|BAM|SECRC

    ; Setup 8 TX descriptors
    xor ecx, ecx
.e1_tx_init:
    mov eax, ecx
    shl eax, 11
    lea rsi, [e1000_tx_bufs + rax]
    mov eax, ecx
    shl eax, 4
    mov [e1000_tx_desc + rax], rsi
    mov qword [e1000_tx_desc + rax + 8], 0
    mov byte [e1000_tx_desc + rax + 12], 1 ; DD=1
    inc ecx
    cmp ecx, 8
    jb .e1_tx_init

    mov rax, e1000_tx_desc
    mov [rdi + 0x3800], eax      ; TDBAL
    mov dword [rdi + 0x3804], 0  ; TDBAH
    mov dword [rdi + 0x3808], 128 ; TDLEN
    mov dword [rdi + 0x3810], 0  ; TDH
    mov dword [rdi + 0x3818], 0  ; TDT
    mov dword [e1000_tx_cur], 0
    mov dword [rdi + 0x0400], 0x010400FA ; TCTL: EN|PSP|CT=0xF|COLD=0x40
    mov dword [rdi + 0x0410], 0x0060200A ; TIPG

    mov byte [e1000_ready], 1
.e1_done:
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret

net_format_mac:
    push rax
    push rcx
    push rdi
    mov rdi, net_mac_str
    xor ecx, ecx
.nfm_l:
    mov al, [net_mac + rcx]
    call put_hex2
    inc ecx
    cmp ecx, 6
    jae .nfm_end
    mov al, ':'
    stosb
    jmp .nfm_l
.nfm_end:
    mov byte [rdi], 0
    pop rdi
    pop rcx
    pop rax
    ret

e1000_send_pkt:                  ; RSI=buf, ECX=len -> EAX=1 ok
    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    cmp byte [e1000_ready], 1
    jne .es_fail
    cmp ecx, 2000
    ja .es_fail
    mov ebx, [e1000_tx_cur]
    mov eax, ebx
    shl eax, 11
    lea rdi, [e1000_tx_bufs + rax]
    push rcx
    cld
    rep movsb
    pop rcx
    mov eax, ebx
    shl eax, 4
    lea rdx, [e1000_tx_desc + rax]
    mov [rdx + 8], cx            ; length
    mov byte [rdx + 10], 0       ; cso
    mov byte [rdx + 11], 0x0B    ; cmd: EOP|IFCS|RS
    mov byte [rdx + 12], 0       ; status=0
    inc ebx
    and ebx, 7
    mov [e1000_tx_cur], ebx
    mov rdi, [e1000_bar0]
    mov [rdi + 0x3818], ebx      ; write TDT
    inc dword [net_tx_cnt]
    mov ecx, 200000
.es_wait:
    test byte [rdx + 12], 1      ; DD bit
    jnz .es_ok
    dec ecx
    jnz .es_wait
.es_ok:
    mov eax, 1
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    ret
.es_fail:
    xor eax, eax
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    ret

e1000_poll_rx:                   ; Returns EAX=len (0 if none), RSI=pkt ptr
    push rbx
    push rdx
    push rdi
    cmp byte [e1000_ready], 1
    jne .er_none
    mov ebx, [e1000_rx_cur]
    mov eax, ebx
    shl eax, 4
    lea rdx, [e1000_rx_desc + rax]
    test byte [rdx + 12], 1      ; DD bit set?
    jz .er_none
    movzx eax, word [rdx + 8]    ; packet length
    mov byte [rdx + 12], 0       ; clear status
    mov edi, ebx
    shl edi, 11
    lea rsi, [e1000_rx_bufs + rdi]
    mov rdi, [e1000_bar0]
    mov [rdi + 0x2818], ebx      ; return desc to RDT
    inc ebx
    and ebx, 7
    mov [e1000_rx_cur], ebx
    inc dword [net_rx_cnt]
    pop rdi
    pop rdx
    pop rbx
    ret
.er_none:
    xor eax, eax
    pop rdi
    pop rdx
    pop rbx
    ret

; ---------------------------------------------------------
; Checksum, IP Parser & Decimal Formatter
; ---------------------------------------------------------
net_ip_checksum:                 ; RSI=buf, ECX=bytes -> AX=checksum (big-endian)
    push rbx
    push rcx
    push rsi
    xor eax, eax
.nics_l:
    cmp ecx, 2
    jb .nics_odd
    movzx ebx, word [rsi]
    add eax, ebx
    add rsi, 2
    sub ecx, 2
    jmp .nics_l
.nics_odd:
    test ecx, ecx
    jz .nics_fold
    movzx ebx, byte [rsi]
    add eax, ebx
.nics_fold:
    mov ebx, eax
    shr ebx, 16
    and eax, 0xFFFF
    add eax, ebx
    mov ebx, eax
    shr ebx, 16
    add eax, ebx
    not ax
    pop rsi
    pop rcx
    pop rbx
    ret

net_put_dec:                     ; EAX=u32, RDI=out -> advances RDI
    push rax
    push rbx
    push rcx
    push rdx
    mov rbx, 10
    xor ecx, ecx
.npd_div:
    xor edx, edx
    div rbx
    push rdx
    inc ecx
    test rax, rax
    jnz .npd_div
.npd_out:
    pop rax
    add al, '0'
    stosb
    dec ecx
    jnz .npd_out
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret

net_parse_ip:                    ; RSI=str -> EAX=host-order IPv4, EDX=1 ok
    push rbx
    push rcx
    push rsi
    xor ebx, ebx                 ; result
    xor ecx, ecx                 ; octet count (0..3)
.npi_oct:
    xor eax, eax
    xor edx, edx                 ; digit count
.npi_dig:
    movzx r8d, byte [rsi]
    cmp r8b, '0'
    jb .npi_sep
    cmp r8b, '9'
    ja .npi_sep
    imul eax, 10
    sub r8b, '0'
    add eax, r8d
    inc rsi
    inc edx
    jmp .npi_dig
.npi_sep:
    test edx, edx
    jz .npi_bad
    cmp eax, 255
    ja .npi_bad
    shl ebx, 8
    or ebx, eax
    inc ecx
    cmp ecx, 4
    je .npi_done
    cmp byte [rsi], '.'
    jne .npi_bad
    inc rsi
    jmp .npi_oct
.npi_done:
    mov eax, ebx
    mov edx, 1
    pop rsi
    pop rcx
    pop rbx
    ret
.npi_bad:
    xor eax, eax
    xor edx, edx
    pop rsi
    pop rcx
    pop rbx
    ret

; ---------------------------------------------------------
; ARP Resolve & ICMP Beacon (Ping)
; ---------------------------------------------------------
net_arp_resolve:                 ; EAX=target IP (host order) -> EAX=1 ok
    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    mov [net_target_ip], eax
    mov rdi, net_pkt_tmp
    ; Eth dst = FF:FF:FF:FF:FF:FF
    mov al, 0xFF
    mov ecx, 6
    cld
    rep stosb
    ; Eth src = net_mac
    mov rsi, net_mac
    mov ecx, 6
    rep movsb
    ; EtherType = 0x0806 (ARP)
    mov word [rdi], 0x0608
    add rdi, 2
    ; ARP header: HTYPE=1, PTYPE=0x0800, HLEN=6, PLEN=4, OPER=1 (Req)
    mov word [rdi], 0x0100
    mov word [rdi + 2], 0x0008
    mov byte [rdi + 4], 6
    mov byte [rdi + 5], 4
    mov word [rdi + 6], 0x0100
    add rdi, 8
    ; SHA = net_mac
    mov rsi, net_mac
    mov ecx, 6
    rep movsb
    ; SPA = 10.0.2.15
    mov dword [rdi], 0x0F02000A
    add rdi, 4
    ; THA = 00:00:00:00:00:00
    xor eax, eax
    mov ecx, 6
    rep stosb
    ; TPA = target IP (big-endian)
    mov eax, [net_target_ip]
    bswap eax
    mov [rdi], eax

    mov rsi, net_pkt_tmp
    mov ecx, 42
    call e1000_send_pkt

    ; Poll for ARP reply up to 150 ticks (~1.5s)
    mov rbx, [ticks]
    add rbx, 150
.nar_poll:
    call e1000_poll_rx
    test eax, eax
    jz .nar_wait
    cmp word [rsi + 12], 0x0608  ; ARP?
    jne .nar_wait
    cmp word [rsi + 20], 0x0200  ; Reply (2)?
    jne .nar_wait
    ; Copy sender MAC (offset 22..27)
    add rsi, 22
    mov rdi, net_gw_mac
    mov ecx, 6
    cld
    rep movsb
    mov byte [net_gw_ok], 1
    mov eax, 1
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    ret
.nar_wait:
    cmp [ticks], rbx
    jb .nar_poll
    xor eax, eax
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    ret

net_do_beacon_ip:                ; EAX=target IP (host order)
    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    cmp byte [e1000_ready], 1
    jne .ndb_nonic
    mov [net_target_ip], eax
    cmp byte [net_gw_ok], 1
    je .ndb_send
    call net_arp_resolve
    test eax, eax
    jz .ndb_arpfail
.ndb_send:
    mov rdi, net_pkt_tmp
    mov rsi, net_gw_mac
    mov ecx, 6
    cld
    rep movsb
    mov rsi, net_mac
    mov ecx, 6
    rep movsb
    mov word [rdi], 0x0008       ; IPv4 (0x0800)
    add rdi, 2
    ; IPv4 header (20 bytes)
    mov byte [rdi], 0x45         ; Ver=4, IHL=5
    mov byte [rdi + 1], 0        ; TOS
    mov word [rdi + 2], 0x1C00   ; Total len = 28 (20 IP + 8 ICMP)
    mov word [rdi + 4], 0x3412   ; ID
    mov word [rdi + 6], 0        ; Flags/Frag
    mov byte [rdi + 8], 64       ; TTL
    mov byte [rdi + 9], 1        ; Proto = ICMP
    mov word [rdi + 10], 0       ; Checksum placeholder
    mov dword [rdi + 12], 0x0F02000A ; Src = 10.0.2.15
    mov eax, [net_target_ip]
    bswap eax
    mov [rdi + 16], eax          ; Dst
    mov rsi, rdi
    mov ecx, 20
    call net_ip_checksum
    mov [rdi + 10], ax
    add rdi, 20
    ; ICMP Echo Request (8 bytes)
    mov byte [rdi], 8            ; Type = Echo Request
    mov byte [rdi + 1], 0        ; Code = 0
    mov word [rdi + 2], 0        ; Checksum placeholder
    mov word [rdi + 4], 0x5645   ; ID = "EV"
    mov ax, [net_icmp_seq]
    inc word [net_icmp_seq]
    xchg al, ah
    mov [rdi + 6], ax
    mov rsi, rdi
    mov ecx, 8
    call net_ip_checksum
    mov [rdi + 2], ax

    mov r14, [ticks]             ; start tick
    mov rsi, net_pkt_tmp
    mov ecx, 42
    call e1000_send_pkt

    mov rbx, r14
    add rbx, 150
.ndb_poll:
    call e1000_poll_rx
    test eax, eax
    jz .ndb_wait
    cmp word [rsi + 12], 0x0008  ; IPv4?
    jne .ndb_wait
    cmp byte [rsi + 23], 1       ; ICMP?
    jne .ndb_wait
    cmp byte [rsi + 34], 0       ; Echo Reply (type 0)?
    jne .ndb_wait
    mov rax, [ticks]
    sub rax, r14
    mov rdi, net_http_stat
    mov rsi, str_net_pingok
    call put_str
    call net_put_dec
    mov byte [rdi], 0
    mov qword [cli_out1], net_http_stat
    mov qword [cli_out2], out_wipe2
    mov rax, toast_ping_ok
    call show_toast
    jmp .ndb_done
.ndb_wait:
    cmp [ticks], rbx
    jb .ndb_poll
    mov rdi, net_http_stat
    mov rsi, str_net_pingto
    call put_str
    mov byte [rdi], 0
    mov qword [cli_out1], str_net_pingto
    jmp .ndb_done
.ndb_arpfail:
    mov qword [cli_out1], str_net_arpfail
    jmp .ndb_done
.ndb_nonic:
    mov qword [cli_out1], str_net_nonic
.ndb_done:
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    ret

h_beacon:
    call net_parse_ip
    test edx, edx
    jz .hb_bad
    jmp net_do_beacon_ip
.hb_bad:
    mov qword [cli_out1], str_net_badip
    ret

; ---------------------------------------------------------
; Minimal TCP/HTTP GET Client (Port 8000)
; ---------------------------------------------------------
net_send_tcp:                    ; AL=flags, RSI=payload, ECX=payload_len
    push rax
    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    mov r12b, al                 ; flags
    mov r13, rsi                 ; payload ptr
    mov r14d, ecx                ; payload len

    mov rdi, net_pkt_tmp
    mov rsi, net_gw_mac
    mov ecx, 6
    cld
    rep movsb
    mov rsi, net_mac
    mov ecx, 6
    rep movsb
    mov word [rdi], 0x0008       ; IPv4
    add rdi, 2
    ; IPv4 header
    mov byte [rdi], 0x45
    mov byte [rdi + 1], 0
    mov eax, 40
    add eax, r14d
    xchg al, ah
    mov [rdi + 2], ax            ; Total length
    mov word [rdi + 4], 0x7856
    mov word [rdi + 6], 0
    mov byte [rdi + 8], 64
    mov byte [rdi + 9], 6        ; Proto = TCP
    mov word [rdi + 10], 0
    mov dword [rdi + 12], 0x0F02000A
    mov eax, [net_target_ip]
    bswap eax
    mov [rdi + 16], eax
    mov rsi, rdi
    mov ecx, 20
    call net_ip_checksum
    mov [rdi + 10], ax
    add rdi, 20

    ; TCP header (20 bytes)
    mov r15, rdi                 ; save TCP header ptr
    mov ax, [net_tcp_sport]
    xchg al, ah
    mov [rdi], ax                ; src port
    mov word [rdi + 2], 0x401F   ; dst port = 8000 (0x1F40)
    mov eax, [net_tcp_seq]
    bswap eax
    mov [rdi + 4], eax
    mov eax, [net_tcp_ack]
    bswap eax
    mov [rdi + 8], eax
    mov byte [rdi + 12], 0x50    ; data offset = 5 (20 bytes)
    mov [rdi + 13], r12b         ; flags
    mov word [rdi + 14], 0x0010  ; window = 4096
    mov word [rdi + 16], 0       ; checksum placeholder
    mov word [rdi + 18], 0       ; urg ptr
    add rdi, 20
    test r14d, r14d
    jz .nst_csum
    mov rsi, r13
    mov ecx, r14d
    rep movsb
.nst_csum:
    ; TCP pseudo-header + segment checksum
    xor eax, eax
    add eax, 0x020A              ; 10.0
    add eax, 0x0F02              ; 2.15
    mov edx, [net_target_ip]
    bswap edx
    movzx ebx, dx
    add eax, ebx
    shr edx, 16
    add eax, edx
    add eax, 0x0600              ; proto 6
    mov ebx, 20
    add ebx, r14d
    xchg bl, bh
    add eax, ebx
    mov rsi, r15
    mov ecx, 20
    add ecx, r14d
.nst_c1:
    cmp ecx, 2
    jb .nst_codd
    movzx ebx, word [rsi]
    add eax, ebx
    add rsi, 2
    sub ecx, 2
    jmp .nst_c1
.nst_codd:
    test ecx, ecx
    jz .nst_cfold
    movzx ebx, byte [rsi]
    add eax, ebx
.nst_cfold:
    mov ebx, eax
    shr ebx, 16
    and eax, 0xFFFF
    add eax, ebx
    mov ebx, eax
    shr ebx, 16
    add eax, ebx
    not ax
    mov [r15 + 16], ax

    mov rsi, net_pkt_tmp
    mov ecx, 54
    add ecx, r14d
    call e1000_send_pkt
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret

net_http_get_ip:                 ; EAX=target IP (host order)
    push rax
    push rbx
    push rcx
    push rdx
    push rsi
    push rdi
    cmp byte [e1000_ready], 1
    jne .nhg_nonic
    mov [net_target_ip], eax
    cmp byte [net_gw_ok], 1
    je .nhg_syn
    call net_arp_resolve
    test eax, eax
    jz .nhg_to
.nhg_syn:
    inc word [net_tcp_sport]
    mov dword [net_tcp_seq], 1000
    mov dword [net_tcp_ack], 0
    mov al, 0x02                 ; SYN
    xor ecx, ecx
    call net_send_tcp

    ; Wait for SYN-ACK
    mov rbx, [ticks]
    add rbx, 180
.nhg_w_sa:
    call e1000_poll_rx
    test eax, eax
    jz .nhg_sa_n
    cmp word [rsi + 12], 0x0008
    jne .nhg_sa_n
    cmp byte [rsi + 23], 6       ; TCP
    jne .nhg_sa_n
    test byte [rsi + 47], 0x12   ; SYN+ACK
    jz .nhg_sa_n
    mov eax, [rsi + 38]          ; server seq
    bswap eax
    inc eax
    mov [net_tcp_ack], eax
    inc dword [net_tcp_seq]
    ; Send ACK + HTTP GET
    mov al, 0x18                 ; PSH+ACK
    mov rsi, str_net_http_req
    mov ecx, 36
    call net_send_tcp
    add dword [net_tcp_seq], 36
    jmp .nhg_w_data
.nhg_sa_n:
    cmp [ticks], rbx
    jb .nhg_w_sa
    jmp .nhg_to

.nhg_w_data:
    mov rbx, [ticks]
    add rbx, 200
.nhg_wd_l:
    call e1000_poll_rx
    test eax, eax
    jz .nhg_wd_n
    cmp word [rsi + 12], 0x0008
    jne .nhg_wd_n
    cmp byte [rsi + 23], 6
    jne .nhg_wd_n
    cmp eax, 56
    jbe .nhg_wd_n
    ; Copy first 58 printable bytes of TCP payload into net_http_buf
    add rsi, 54
    mov rdi, net_http_buf
    mov ecx, 58
.nhg_cp:
    lodsb
    cmp al, 13
    je .nhg_done_cp
    cmp al, 10
    je .nhg_done_cp
    cmp al, 32
    jb .nhg_sp
    cmp al, 126
    ja .nhg_sp
    stosb
    jmp .nhg_cn
.nhg_sp:
    mov al, ' '
    stosb
.nhg_cn:
    dec ecx
    jnz .nhg_cp
.nhg_done_cp:
    mov byte [rdi], 0
    mov rdi, net_http_stat
    mov rsi, str_net_http_ok
    call put_str
    mov byte [rdi], 0
    mov qword [cli_out1], net_http_stat
    mov qword [cli_out2], net_http_buf
    mov rax, toast_http_ok
    call show_toast
    jmp .nhg_done
.nhg_wd_n:
    cmp [ticks], rbx
    jb .nhg_wd_l
.nhg_to:
    mov rdi, net_http_stat
    mov rsi, str_net_http_to
    call put_str
    mov byte [rdi], 0
    mov qword [cli_out1], str_net_http_to
    jmp .nhg_done
.nhg_nonic:
    mov qword [cli_out1], str_net_nonic
.nhg_done:
    pop rdi
    pop rsi
    pop rdx
    pop rcx
    pop rbx
    pop rax
    ret

h_fetch:
    call net_parse_ip
    test edx, edx
    jz .hf_bad
    jmp net_http_get_ip
.hf_bad:
    mov qword [cli_out1], str_net_badip
    ret

net_build_status_lines:
    push rax
    push rsi
    push rdi
    cmp byte [e1000_ready], 1
    jne .nbs_no
    mov rdi, net_line1
    mov rsi, str_net_mac_lbl
    call put_str
    mov rsi, net_mac_str
    call put_str
    mov rsi, str_net_ip_lbl
    call put_str
    mov byte [rdi], 0
    mov rdi, net_line2
    mov rsi, str_net_gw_lbl
    call put_str
    mov eax, [net_tx_cnt]
    call net_put_dec
    mov rsi, str_net_rx_lbl
    call put_str
    mov eax, [net_rx_cnt]
    call net_put_dec
    mov byte [rdi], 0
    jmp .nbs_done
.nbs_no:
    mov rdi, net_line1
    mov rsi, str_net_nonic
    call put_str
    mov byte [rdi], 0
    mov byte [net_line2], 0
.nbs_done:
    pop rdi
    pop rsi
    pop rax
    ret

h_netlink:
    call net_build_status_lines
    mov qword [cli_out1], net_line1
    mov qword [cli_out2], net_line2
    ret
