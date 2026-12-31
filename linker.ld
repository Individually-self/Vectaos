ENTRY(_start)

SECTIONS
{
    . = 1M;

    .text ALIGN(4096) :
    {
        *(.multiboot)
        *(.text)
        *(.text.*)
    } :text

    .rodata ALIGN(4096) :
    {
        *(.rodata)
        *(.rodata.*)
    } :rodata

    .data ALIGN(4096) :
    {
        *(.data)
        *(.data.*)
    } :data

    .bss ALIGN(4096) :
    {
        __bss_start = .;
        *(COMMON)
        *(.bss)
        *(.bss.*)
        __bss_end = .;
    } :data

    /DISCARD/ :
    {
        *(.comment)
        *(.note.GNU-stack)
        *(.eh_frame)
    }
}

PHDRS
{
    text   PT_LOAD FLAGS(5); /* PF_R | PF_X */
    rodata PT_LOAD FLAGS(4); /* PF_R */
    data   PT_LOAD FLAGS(6); /* PF_R | PF_W */
}
