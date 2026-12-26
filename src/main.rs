use std::collections::HashMap;
use std::env;
use std::fs;

#[derive(Debug)]
struct Zone {
    start_addr: u64,
    end_addr: u64,
    cols: u64,
}

fn parse_hex(s: &str) -> u64 {
    let cleaned = s.trim().trim_start_matches("0x").trim_start_matches("0X");
    u64::from_str_radix(cleaned, 16).expect("Invalid hex number")
}

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.len() < 3 {
        eprintln!("Usage: vectac <input.vecta> <output.asm>");
        std::process::exit(1);
    }

    let source = fs::read_to_string(&args[1]).expect("Failed to read .vecta file");
    let mut zones: HashMap<String, Zone> = HashMap::new();
    let mut asm_body = String::new();

    let mut current_zone_name: Option<String> = None;
    let mut current_start = 0u64;
    let mut current_end = 0u64;
    let mut current_cols = 80u64;

    for raw_line in source.lines() {
        let line = raw_line.trim();
        if line.is_empty() || line.starts_with("//") {
            continue;
        }

        if line.starts_with("@zone ") {
            let parts: Vec<&str> = line.split_whitespace().collect();
            let name = parts[1].to_string();
            let range_start = line.find('[').expect("Missing '['") + 1;
            let range_end = line.find(']').expect("Missing ']'");
            let range_parts: Vec<&str> = line[range_start..range_end].split("..").collect();

            current_start = parse_hex(range_parts[0]);
            current_end = parse_hex(range_parts[1]);
            current_zone_name = Some(name);
            continue;
        }

        if let Some(ref zname) = current_zone_name {
            if line.starts_with("layout:") && line.contains("grid(") {
                let g_start = line.find("grid(").unwrap() + 5;
                let g_end = line.find(')').unwrap();
                let dims: Vec<&str> = line[g_start..g_end].split(',').collect();
                current_cols = dims[0].trim().parse().expect("Invalid grid cols");
            } else if line == "}" {
                zones.insert(
                    zname.clone(),
                    Zone {
                        start_addr: current_start,
                        end_addr: current_end,
                        cols: current_cols,
                    },
                );
                current_zone_name = None;
            }
            continue;
        }

        if line.contains("->") && line.contains("| color(") {
            let arrow_split: Vec<&str> = line.split("->").collect();
            let lhs = arrow_split[0].trim();
            let rhs = arrow_split[1].trim();

            let ch_start = lhs.find('\'').expect("Missing character literal") + 1;
            let ch = lhs.as_bytes()[ch_start];

            let c_start = lhs.find("color(").unwrap() + 6;
            let c_end = lhs[c_start..].find(')').unwrap() + c_start;
            let color = parse_hex(&lhs[c_start..c_end]);

            let b_start = rhs.find('[').expect("Missing '[' in target");
            let b_end = rhs.find(']').expect("Missing ']' in target");
            let zone_name = rhs[..b_start].trim();
            let coords: Vec<&str> = rhs[b_start + 1..b_end].split(',').collect();
            let x: u64 = coords[0].trim().parse().expect("Invalid x coord");
            let y: u64 = coords[1].trim().parse().expect("Invalid y coord");

            let zone = zones
                .get(zone_name)
                .unwrap_or_else(|| panic!("Unknown @zone: {}", zone_name));

            let addr = zone.start_addr + (y * zone.cols + x) * 2;
            if addr + 2 > zone.end_addr {
                panic!(
                    "VECTA Contract Violation: {}[{}, {}] exceeds zone bounds!",
                    zone_name, x, y
                );
            }

            let cell_value = (color << 8) | (ch as u64);
            asm_body.push_str(&format!(
                "    mov word [0x{:X}], 0x{:04X} ; '{}' @ ({},{})\n",
                addr, cell_value, ch as char, x, y
            ));
        }
    }

    let full_asm = format!(
        r#"; Generated automatically by vectac (VECTA Rust Compiler) - 64-bit x86_64 Shell Edition
bits 32

section .multiboot
    align 4
    dd 0x1BADB002              ; Multiboot magic number
    dd 0x00000000              ; Flags
    dd -(0x1BADB002 + 0x0)     ; Checksum

section .bss
    align 4096
p4_table:
    resb 4096
p3_table:
    resb 4096
p2_table:
    resb 4096
stack_bottom:
    resb 16384
stack_top:
cmd_buf:
    resb 64
cmd_len:
    resq 1
cursor_pos:
    resq 1

section .rodata
gdt64:
    dq 0
.code: equ $ - gdt64
    dq (1<<43) | (1<<44) | (1<<47) | (1<<53)
.pointer:
    dw $ - gdt64 - 1
    dq gdt64

scancode_table:
    db 0, 27, '1','2','3','4','5','6','7','8','9','0','-','=', 8, 9
    db 'q','w','e','r','t','y','u','i','o','p','[',']', 10, 0
    db 'a','s','d','f','g','h','j','k','l',';', 39, '`', 0, '\'
    db 'z','x','c','v','b','n','m',',','.','/', 0, '*', 0, ' '
    times 128 - ($ - scancode_table) db 0

msg_prompt: db "VECTA> ", 0
msg_help_cmd: db "help", 0
msg_clear_cmd: db "clear", 0
msg_about_cmd: db "about", 0
msg_reboot_cmd: db "reboot", 0

msg_help_out: db "Commands: help, clear, about, reboot", 0
msg_about_out: db "VECTA OS x86_64 Microkernel Shell v0.2 (Compiled by vectac)", 0
msg_unknown: db "Unknown command. Type 'help'.", 0

section .text
global start
start:
    cli
    mov esp, stack_top

    mov eax, p3_table
    or eax, 0b11
    mov [p4_table], eax

    mov eax, p2_table
    or eax, 0b11
    mov [p3_table], eax

    mov eax, 0b10000011
    mov [p2_table], eax

    mov eax, p4_table
    mov cr3, eax

    mov eax, cr4
    or eax, 1 << 5
    mov cr4, eax

    mov ecx, 0xC0000080
    rdmsr
    or eax, 1 << 8
    wrmsr

    mov eax, cr0
    or eax, 1 << 31
    mov cr0, eax

    lgdt [gdt64.pointer]
    jmp gdt64.code:long_mode_start

bits 64
long_mode_start:
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax

    call clear_screen

    ; --- Compiled VECTA Circuits (Banner at row 0) ---
{}
    ; Start shell on row 2
    mov qword [cursor_pos], 160
    call print_prompt

shell_loop:
    call read_key          ; Returns ASCII in AL
    cmp al, 10             ; Enter key?
    je .handle_enter
    cmp al, 8              ; Backspace key?
    je .handle_backspace

    ; Ignore non-printable or full buffer
    cmp qword [cmd_len], 62
    jge shell_loop
    cmp al, 32
    jl shell_loop

    ; Store char in buffer and print
    mov rbx, [cmd_len]
    mov [cmd_buf + rbx], al
    inc rbx
    mov [cmd_len], rbx
    mov ah, 0x0F
    call print_char
    jmp shell_loop

.handle_backspace:
    mov rbx, [cmd_len]
    test rbx, rbx
    jz shell_loop
    dec rbx
    mov [cmd_len], rbx
    dec qword [cursor_pos]
    mov rdi, [cursor_pos]
    shl rdi, 1
    add rdi, 0xB8000
    mov word [rdi], 0x0720
    jmp shell_loop

.handle_enter:
    ; Null-terminate command buffer
    mov rbx, [cmd_len]
    mov byte [cmd_buf + rbx], 0
    call print_newline

    test rbx, rbx
    jz .reset_prompt

    ; Check: help
    mov rsi, cmd_buf
    mov rdi, msg_help_cmd
    call strcmp
    test rax, rax
    jnz .do_help

    ; Check: clear
    mov rsi, cmd_buf
    mov rdi, msg_clear_cmd
    call strcmp
    test rax, rax
    jnz .do_clear

    ; Check: about
    mov rsi, cmd_buf
    mov rdi, msg_about_cmd
    call strcmp
    test rax, rax
    jnz .do_about

    ; Check: reboot
    mov rsi, cmd_buf
    mov rdi, msg_reboot_cmd
    call strcmp
    test rax, rax
    jnz .do_reboot

    ; Unknown command
    mov rsi, msg_unknown
    mov ah, 0x0C
    call print_string
    call print_newline
    jmp .reset_prompt

.do_help:
    mov rsi, msg_help_out
    mov ah, 0x0B
    call print_string
    call print_newline
    jmp .reset_prompt

.do_about:
    mov rsi, msg_about_out
    mov ah, 0x0A
    call print_string
    call print_newline
    jmp .reset_prompt

.do_clear:
    call clear_screen
    mov qword [cursor_pos], 0
    jmp .reset_prompt

.do_reboot:
    mov al, 0xFE
    out 0x64, al
    hlt

.reset_prompt:
    mov qword [cmd_len], 0
    call print_prompt
    jmp shell_loop

; --- Helpers ---
clear_screen:
    mov rdi, 0xB8000
    mov rcx, 80 * 25
    mov ax, 0x0720
    rep stosw
    ret

print_prompt:
    mov rsi, msg_prompt
    mov ah, 0x0E
    call print_string
    ret

print_string:
.loop:
    lodsb
    test al, al
    jz .done
    call print_char
    jmp .loop
.done:
    ret

print_char:
    push rbx
    push rdi
    mov rbx, [cursor_pos]
    cmp rbx, 80 * 25
    jl .ok
    call clear_screen
    xor rbx, rbx
.ok:
    mov rdi, rbx
    shl rdi, 1
    add rdi, 0xB8000
    mov [rdi], ax
    inc rbx
    mov [cursor_pos], rbx
    pop rdi
    pop rbx
    ret

print_newline:
    push rax
    push rbx
    push rdx
    mov rax, [cursor_pos]
    xor rdx, rdx
    mov rbx, 80
    div rbx
    inc rax
    mul rbx
    cmp rax, 80 * 25
    jl .nl_ok
    call clear_screen
    xor rax, rax
.nl_ok:
    mov [cursor_pos], rax
    pop rdx
    pop rbx
    pop rax
    ret

read_key:
.wait:
    in al, 0x64
    test al, 1
    jz .wait
    in al, 0x60
    test al, 0x80          ; Ignore key release (break codes)
    jnz .wait
    movzx rbx, al
    mov al, [scancode_table + rbx]
    test al, al
    jz .wait
    ret

strcmp:
.loop:
    mov al, [rsi]
    mov bl, [rdi]
    cmp al, bl
    jne .not_equal
    test al, al
    jz .equal
    inc rsi
    inc rdi
    jmp .loop
.not_equal:
    xor rax, rax
    ret
.equal:
    mov rax, 1
    ret
"#,
        asm_body
    );

    fs::write(&args[2], full_asm).expect("Failed to write output assembly");
    println!("Compiled {} -> {} successfully.", args[1], args[2]);
}
