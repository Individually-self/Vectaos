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


# VECTA OS

**An original, bare-metal x86_64 operating system with a custom 1024×768 composited pixel GUI and its own Rust-based compiler (`vectac`).**

![Build Status](https://github.com/Individually-self/Vectaos/actions/workflows/build-iso.yml/badge.svg)
![Arch](https://img.shields.io/badge/arch-x86__64-00E5FF)
![Resolution](https://img.shields.io/badge/GUI-1024x768x32-8C7AE6)
![License](https://img.shields.io/badge/license-MIT-2ED573)

<!-- Replace this line with your QEMU screenshot or GIF -->
<!-- ![VECTA OS Desktop](docs/demo.gif) -->

## What Makes VECTA OS Different?
- **Built from Scratch:** No Linux or Windows kernel underneath—boots directly into 64-bit Long Mode via Multiboot.
- **Custom Pixel GUI:** Dark-cyan composited desktop featuring a top capsule bar, floating window frame with controls, and a 5-app dock.
- **Custom Compiler (`vectac`):** Written in Rust to parse `.vecta` layout specifications and emit bare-metal x86_64 NASM assembly.
- **Interactive Input:** Polling-mode PS/2 mouse pointer with click hit-testing and integrated CLI keyboard input.
- **Modular App Vision:** Designed around the custom `.vapp` application format.

## Built-in Apps (v0.7)
| Dock Icon | App | Description |
| :--- | :--- | :--- |
| `SHELL` | VECTA Shell v2.0 | Interactive CLI with `vecta:/$` prompt |
| `WEB` | VECTA Browser v1.2 | Offline local portal (`vecta://`) |
| `CALC` | VECTA Calc | Built-in calculator interface |
| `FILES` | Virtual Filesystem | Preview of `/sys`, `/bin`, and `.vapp` structure |
| `SET` | Control Panel | Theme, input, and display settings |

## Quick Start (Run in QEMU)
1. Download the latest `vecta_os.iso` from the **[Releases](https://github.com/Individually-self/Vectaos/releases)** tab (or the latest **Actions** artifact).
2. Run it in QEMU:
   ```bash
   qemu-system-x86_64 -cdrom vecta_os.iso
