#!/usr/bin/env bash
set -euo pipefail

echo "=== [1/4] Compiling os.vecta with vectac ==="
cargo run --quiet -- os.vecta kernel.asm

echo "=== [1.5/4] Building 64-bit rust_kernel staticlib (optional) ==="
if [ -f rust_kernel/Cargo.toml ]; then
  rustup target add x86_64-unknown-none >/dev/null 2>&1 || true
  cargo build --manifest-path rust_kernel/Cargo.toml --release --target x86_64-unknown-none
fi

echo "=== [2/4] Assembling kernel.asm -> kernel.o ==="
nasm -f elf32 kernel.asm -o kernel.o || {
  echo "--- kernel.asm context around error ---"
  nl -ba kernel.asm | sed -n '10245,10280p' || true
  exit 1
}

echo "=== [3/4] Linking kernel.o -> kernel.bin ==="
ld -m elf_i386 -T linker.ld -o kernel.bin kernel.o

echo "=== [4/4] Packaging bootable vecta_os.iso ==="
rm -rf iso vecta_os.iso
mkdir -p iso/boot/grub
cp kernel.bin iso/boot/kernel.bin
cp grub.cfg iso/boot/grub/grub.cfg
grub-mkrescue -o vecta_os.iso iso

echo "Done! Created: vecta_os.iso"
