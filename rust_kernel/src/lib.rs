#![no_std]

use core::panic::PanicInfo;

pub const VECTA_RUST_ABI_VERSION: u32 = 0x0002_0005;

#[no_mangle]
pub extern "C" fn vecta_rust_abi_version() -> u32 {
    VECTA_RUST_ABI_VERSION
}

#[no_mangle]
pub extern "C" fn vecta_rust_checksum(ptr: *const u8, len: usize) -> u32 {
    if ptr.is_null() || len == 0 {
        return 0;
    }
    let mut sum: u32 = 0;
    let mut i = 0;
    while i < len {
        // SAFETY: Caller guarantees ptr is valid for len bytes during ABI call.
        let b = unsafe { *ptr.add(i) } as u32;
        sum = sum.wrapping_add(b);
        i += 1;
    }
    sum
}

#[no_mangle]
pub extern "C" fn vecta_rust_tick(current_calls: u32) -> u32 {
    current_calls.wrapping_add(1)
}

#[panic_handler]
fn panic(_info: &PanicInfo) -> ! {
    loop {}
}
