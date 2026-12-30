// ============================================================================
// VECTA OS - Modular Auto-Merger Compiler (vectac)
//
// Reads:
//   1. <input.vecta>    (@zone metadata)
//   2. kernel/base.asm  (base v2.0 kernel with ; @HOOK:<NAME> markers)
//   3. modules/*.asm    (alphabetical; each file uses ; @SECTION:<NAME> blocks)
//
// Writes the merged NASM assembly to <output.asm>.
// ============================================================================

use std::collections::HashMap;
use std::env;
use std::fs;
use std::path::Path;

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

fn parse_vecta_zones(source: &str) -> String {
    let mut zones: HashMap<String, Zone> = HashMap::new();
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
        }
    }

    let mut zone_meta = String::new();
    for (name, z) in &zones {
        zone_meta.push_str(&format!(
            "; @zone {} [0x{:X}..0x{:X}] cols={}\n",
            name, z.start_addr, z.end_addr, z.cols
        ));
    }
    zone_meta
}

fn load_modules(dir: &str) -> (HashMap<String, String>, usize) {
    let mut sections: HashMap<String, String> = HashMap::new();
    let mut count = 0usize;
    let path = Path::new(dir);
    if !path.exists() || !path.is_dir() {
        return (sections, 0);
    }

    let mut entries: Vec<_> = fs::read_dir(path)
        .expect("Failed to read modules/ directory")
        .filter_map(|e| e.ok())
        .map(|e| e.path())
        .filter(|p| p.extension().and_then(|s| s.to_str()) == Some("asm"))
        .collect();
    entries.sort();

    for mod_path in entries {
        let content = fs::read_to_string(&mod_path)
            .unwrap_or_else(|_| panic!("Failed to read module {:?}", mod_path));
        let mod_name = mod_path
            .file_name()
            .and_then(|s| s.to_str())
            .unwrap_or("unknown");
        let mut current_sec: Option<String> = None;

        for line in content.lines() {
            let trimmed = line.trim();
            if let Some(rest) = trimmed.strip_prefix("; @SECTION:") {
                let sec_name = rest.trim().to_uppercase();
                let entry = sections.entry(sec_name.clone()).or_default();
                entry.push_str(&format!("; --- module: {} [{}] ---\n", mod_name, sec_name));
                current_sec = Some(sec_name);
            } else if let Some(ref sec_name) = current_sec {
                let entry = sections.entry(sec_name.clone()).or_default();
                entry.push_str(line);
                entry.push('\n');
            }
        }
        count += 1;
        println!("  + Loaded module: {}", mod_name);
    }
    (sections, count)
}

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.len() < 3 {
        eprintln!("Usage: vectac <input.vecta> <output.asm>");
        std::process::exit(1);
    }

    let vecta_src = fs::read_to_string(&args[1]).expect("Failed to read .vecta file");
    let zone_meta = parse_vecta_zones(&vecta_src);

    let base_asm = fs::read_to_string("kernel/base.asm")
        .expect("Failed to read kernel/base.asm — make sure kernel/base.asm exists");

    let (sections, mod_count) = load_modules("modules");

    let mut merged = String::with_capacity(base_asm.len() + 65536);
    merged.push_str(&zone_meta);

    for line in base_asm.lines() {
        let trimmed = line.trim();
        if let Some(rest) = trimmed.strip_prefix("; @HOOK:") {
            let hook_name = rest.trim().to_uppercase();
            if let Some(code) = sections.get(&hook_name) {
                merged.push_str(code);
            }
        } else {
            merged.push_str(line);
            merged.push('\n');
        }
    }

    fs::write(&args[2], merged).expect("Failed to write output assembly");
    println!(
        "Compiled {} + kernel/base.asm + {} module(s) -> {} successfully.",
        args[1], mod_count, args[2]
    );
}
