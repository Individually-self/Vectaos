#!/usr/bin/env bash
set -euo pipefail

echo "=== [1/4] Compiling kernel.vecta with vectac ==="
cargo run --quiet -- kernel.vecta kernel.asm

echo "=== [2/4] Assembling NASM files -> .o ==="
nasm -f elf32 kernel.asm -o kernel.o
nasm -f elf32 shell_commands.asm -o shell_commands.o
nasm -f elf32 keyboard_handler.asm -o keyboard_handler.o

echo "=== [3/4] Linking object files -> kernel.bin ==="
ld -m elf_i386 -T linker.ld -o kernel.bin kernel.o shell_commands.o keyboard_handler.o

echo "=== [4/4] Packaging bootable vecta_os.iso ==="
rm -rf iso vecta_os.iso
mkdir -p iso/boot/grub
cp kernel.bin iso/boot/kernel.bin
cp grub.cfg iso/boot/grub/grub.cfg
grub-mkrescue -o vecta_os.iso iso

echo "Done! Created: vecta_os.iso"
