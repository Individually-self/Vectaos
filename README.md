<div align="center">

# ⚡ VECTA OS

**An original, bare-metal x86_64 operating system with a custom 1024×768 composited pixel GUI, powered by the VECTA Flow-Contract Language and its Rust compiler (`vectac`).**

[![Build Status](https://github.com/Individually-self/Vectaos/actions/workflows/build-iso.yml/badge.svg)](https://github.com/Individually-self/Vectaos/actions/workflows/build-iso.yml)
![Arch](https://img.shields.io/badge/Arch-x86__64_Long_Mode-00E5FF?style=flat-square&logo=intel&logoColor=white)
![GUI](https://img.shields.io/badge/GUI-1024×768×32_Pixel-8C7AE6?style=flat-square)
![Compiler](https://img.shields.io/badge/Compiler-vectac_(Rust)-DEA584?style=flat-square&logo=rust&logoColor=white)
![License](https://img.shields.io/badge/License-MIT-2ED573?style=flat-square)

[**📥 Download Latest ISO**](https://github.com/Individually-self/Vectaos/releases) · [**⚙️ Actions Builds**](https://github.com/Individually-self/Vectaos/actions) · [**🐞 Report Issue**](https://github.com/Individually-self/Vectaos/issues)

<br />

<!-- Replace this comment once you add your QEMU screenshot or GIF to docs/demo.gif -->
<!-- <img src="docs/demo.gif" alt="VECTA OS v0.7 Desktop Demo" width="760" /> -->

</div>

---

## 🧠 What is VECTA OS?

**VECTA OS** is a custom bare-metal operating system built from scratch—**zero Linux or Windows kernel underneath**. It introduces a **Flow-Contract Programming Language (VECTA)** and its custom Rust compiler (**`vectac`**), booting straight into **64-bit Long Mode** with a custom dark-cyan pixel desktop.

> *Ek original microkernel OS jo apni nayi Flow-Contract language (`VECTA`), Rust compiler (`vectac`), aur khud ke 1024×768 graphical interface ke saath zero se design kiya gaya hai.*

---

## ✨ Key Features

| Feature | Details |
| :--- | :--- |
| **🧬 VECTA Language** | Hardware `@zone` contracts and directional `->` data-flow syntax for explicit memory layout. |
| **🦀 Rust Compiler (`vectac`)** | Parses `.vecta` specs with compile-time bounds checking and emits bare-metal **x86_64 NASM assembly**. |
| **🖥️ Custom 1024×768 Pixel GUI** | Dark-cyan composited desktop with a top capsule bar, floating window frame, shadows, and a 5-app dock. |
| **🖱️ Interactive Input** | Polling-mode **PS/2 mouse pointer** with click hit-testing alongside live keyboard CLI input. |
| **🚀 Bare-Metal Boot** | GRUB Multiboot header booting directly on real x86_64 hardware or **QEMU**. |
| **📦 Auto ISO CI/CD** | GitHub Actions automatically compiles and packages a downloadable `vecta_os.iso` on every push. |
| **🧩 `.vapp` Vision** | Architected around a modular, custom `.vapp` application format. |

---

## 🖥️ Built-in App Suite (`v0.7`)

| Dock Icon | App | Description |
| :---: | :--- | :--- |
| `SHELL` | **VECTA Shell v2.0** | Interactive CLI featuring the `vecta:/$` prompt |
| `WEB` | **VECTA Browser v1.2** | Offline local portal interface (`vecta://`) |
| `CALC` | **VECTA Calc** | Built-in scientific calculator layout |
| `FILES` | **Virtual Filesystem** | Preview of `/sys`, `/bin`, and `.vapp` package layout |
| `SET` | **Control Panel** | System theme, input devices, and display status |

---

## 📂 Project Structure

```text
Vectaos/
├── Cargo.toml                  # Rust compiler crate configuration
├── src/
│   └── main.rs                 # vectac compiler (Rust) + x86_64 kernel emitter
├── kernel.vecta                # VECTA OS kernel source (Flow-Contract syntax)
├── linker.ld                   # Memory layout script
├── grub.cfg                    # GRUB bootloader configuration (1024x768x32)
├── build.sh                    # Local ISO build script
└── .github/
    └── workflows/
        └── build-iso.yml       # Automated GitHub Actions ISO builder

        🚀 Quick Start (Run in QEMU)
Download the latest vecta_os.iso from Releases (or the latest green build under Actions → Artifacts).

Boot it directly in QEMU:

Bash
qemu-system-x86_64 -cdrom vecta_os.iso
Click inside the QEMU window to move the mouse cursor and switch between apps on the bottom dock.

🛠️ Build from Source (Linux / WSL)
Bash
# 1. Clone the repository
git clone [https://github.com/Individually-self/Vectaos.git](https://github.com/Individually-self/Vectaos.git)
cd Vectaos

# 2. Run the build script (requires Rust/Cargo, NASM, ld, and grub-mkrescue)
chmod +x build.sh
./build.sh

# 3. Boot the generated ISO
qemu-system-x86_64 -cdrom vecta_os.iso
🗺️ Roadmap
[x] 64-bit Long Mode boot & identity paging

[x] 1024×768 32-bit RGB linear framebuffer

[x] 8×8 bitmap font renderer & PS/2 mouse cursor

[x] 5-app clickable dock & integrated shell window

[ ] Full A–Z scancode mapping & live CLI command execution

[ ] True window dragging, resizing & multitasking

[ ] Migrate kernel modules to no_std Rust

[ ] FAT32 / VECTA FS & external .vapp application loader

🤝 Contributing
Contributions are welcome! Whether it's a new driver, font improvement, bug fix, or documentation update:

Fork the repository.

Create a feature branch (git checkout -b feat/my-driver).

Commit your changes and push.

Open a Pull Request — GitHub Actions will automatically verify that vecta_os.iso still builds cleanly.

Built from scratch by @Individually-self

If you find VECTA OS interesting, consider giving the repo a ⭐!

Quick Tip for Maximum Impact
Record a short 5–10 second GIF in QEMU showing the boot → mouse movement → clicking the 5 dock apps, save it as docs/demo.gif, and uncomment the <img src="docs/demo.gif" ... /> line near the top. A live visual right under the badges makes a huge difference for stars and contributors.
