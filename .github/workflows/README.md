# 🚀 VECTA OS

**VECTA OS** ek custom microkernel operating system hai jo ek nayi **Flow-Contract Programming Language (`VECTA`)** aur **Rust compiler (`vectac`)** se banaya ja raha hai.

## ✨ Mukhya Features
- **Custom Language (`VECTA`):** `@zone` hardware contracts aur `->` directional data flow syntax.
- **Rust Compiler (`vectac`):** Compile-time bounds checking ke saath direct x86 assembly generation.
- **Bare-Metal Boot:** GRUB Multiboot header ke saath seedha hardware ya QEMU par bootable.
- **Auto ISO Build:** GitHub Actions ke zariye har push par downloadable `vecta_os.iso`.

## 📂 Project Structure
```text
vecta-os/
├── Cargo.toml
├── src/
│   └── main.rs          # VECTA compiler (Rust)
├── kernel.vecta         # OS kernel source code
├── linker.ld            # Memory layout script
├── grub.cfg             # GRUB bootloader config
├── build.sh             # Local ISO build script
└── .github/
    └── workflows/
        └── build-iso.yml # Automated ISO builder
