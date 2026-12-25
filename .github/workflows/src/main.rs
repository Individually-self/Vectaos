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
        r#"; Generated automatically by vectac (VECTA Rust Compiler)
bits 32

section .multiboot
    align 4
    dd 0x1BADB002              ; Multiboot magic number
    dd 0x00000000              ; Flags
    dd -(0x1BADB002 + 0x0)     ; Checksum

section .text
global start
start:
    cli

    mov edi, 0xB8000
    mov ecx, 80 * 25
    mov ax, 0x0720
    rep stosw

    ; --- Compiled VECTA Circuits ---
{}
.halt:
    hlt
    jmp .halt
"#,
        asm_body
    );

    fs::write(&args[2], full_asm).expect("Failed to write output assembly");
    println!("Compiled {} -> {} successfully.", args[1], args[2]);
}
