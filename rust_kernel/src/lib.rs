#![no_std]

use core::sync::atomic::{AtomicU64, Ordering};

static RUST_BRIDGE_TICKS: AtomicU64 = AtomicU64::new(0);

#[no_mangle]
pub extern "C" fn vecta_rust_abi_version() -> u32 {
    0x0002_0005
}

#[no_mangle]
pub extern "C" fn vecta_rust_checksum(ptr: *const u8, len: usize) -> u32 {
    if ptr.is_null() {
        return 0;
    }
    let mut acc: u32 = 0;
    let mut i = 0;
    while i < len {
        unsafe {
            acc = acc.wrapping_add(*ptr.add(i) as u32);
        }
        i += 1;
    }
    acc
}

#[no_mangle]
pub extern "C" fn vecta_rust_bridge_tick() -> u64 {
    RUST_BRIDGE_TICKS.fetch_add(1, Ordering::Relaxed) + 1
}
```[cite: 7]
