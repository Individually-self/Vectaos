#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT_DIR"

VEC_INPUT="${1:-os.vecta}"
ASM_OUT="${2:-kernel.asm}"
OBJ_OUT="${3:-kernel.o}"
BIN_OUT="${4:-kernel.bin}"
ISO_OUT="${5:-vecta_os.iso}"
LINKER_LD="${6:-linker.ld}"
GRUB_CFG="${7:-grub.cfg}"
RUST_TARGET="x86_64-unknown-none"
RUST_LIB="rust_kernel/target/${RUST_TARGET}/release/libvecta_rust_kernel.a"

echo "=== [1/5] Compiling ${VEC_INPUT} -> ${ASM_OUT} with vectac ==="
if [ ! -f "$VEC_INPUT" ]; then
  touch "$VEC_INPUT"
fi
cargo run --quiet -- "$VEC_INPUT" "$ASM_OUT"

echo "=== [2/5] Static hook & module sanity check ==="
python3 - <<'PY'
import glob, re, sys

asm_path = "kernel.asm"
with open(asm_path, "r", encoding="utf-8", errors="replace") as f:
    lines = f.read().splitlines()

print(f"Merged lines: {len(lines)}")
if not any("VECTA: BOOT OK" in l for l in lines):
    print("WARN: 'VECTA: BOOT OK' string not found in kernel.asm")

# Detect duplicate global labels
globals_seen = {}
dups = []
for i, raw in enumerate(lines, 1):
    code = raw.split(";")[0].strip()
    m = re.match(r'^([A-Za-z_][A-Za-z0-9_]*):', code)
    if m:
        lbl = m.group(1)
        if lbl in globals_seen:
            dups.append((lbl, globals_seen[lbl], i))
        globals_seen[lbl] = i

if dups:
    print("ERROR: Duplicate global labels:", dups)
    sys.exit(1)

# Warn if v2.4 is loaded under two different filenames
mods = sorted(glob.glob("modules/*.asm"))
v24_mods = [m for m in mods if "2.4" in m or "vfs" in m]
if len(v24_mods) > 1:
    print("WARN: Multiple VFS/v2.4 modules detected:", v24_mods)
PY

echo "=== [3/5] Building optional 64-bit rust_kernel staticlib ==="
if [ -f "rust_kernel/Cargo.toml" ]; then
  if command -v rustup >/dev/null 2>&1; then
    rustup target add "$RUST_TARGET" >/dev/null 2>&1 || true
  fi
  cargo build --manifest-path rust_kernel/Cargo.toml --release --target "$RUST_TARGET"
else
  echo "Skipping rust_kernel (rust_kernel/Cargo.toml not present)."
fi

echo "=== [4/5] Assembling ${ASM_OUT} -> ${OBJ_OUT} ==="
if ! nasm -f elf32 "$ASM_OUT" -o "$OBJ_OUT"; then
  echo "=== NASM failed; showing context around error lines ==="
  grep -n "error:" -B 0 -A 0 /dev/null 2>/dev/null || true
  # Print last error line numbers if piped/captured by caller, else show tail
  nl -ba "$ASM_OUT" | sed -n '10245,10280p' || true
  exit 1
fi

echo "=== [5/5] Linking ${OBJ_OUT} -> ${BIN_OUT} & packaging ${ISO_OUT} ==="
# NOTE: libvecta_rust_kernel.a is x86_64-unknown-none; do NOT pass it to elf_i386 ld
# until kernel.asm / linker.ld switches to 64-bit object linking.
ld -m elf_i386 -T "$LINKER_LD" -o "$BIN_OUT" "$OBJ_OUT"

rm -rf iso "$ISO_OUT"
mkdir -p iso/boot/grub
cp "$BIN_OUT" "iso/boot/${BIN_OUT}"
cp "$GRUB_CFG" iso/boot/grub/grub.cfg
grub-mkrescue -o "$ISO_OUT" iso

echo "Done! Created: ${ISO_OUT}"
