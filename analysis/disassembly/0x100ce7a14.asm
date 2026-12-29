// Exact string-reference candidates: [{"string": "timeLastActiveAt", "string_address": "0x103953cd0", "adrp": "0x100ce7a70", "add": "0x100ce7a74", "function_start": "0x100ce7a14", "function_end": "0x100ce7aa4", "bytes": 144}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
100ce7a14:     	mov	x8, #-0x1e00000000000000 ; =-2161727821137838080
100ce7a18:     	ldrb	w9, [x20]
100ce7a1c:     	mov	w10, #0x6469            ; =25705
100ce7a20:     	mov	x11, #0x7461            ; =29793
100ce7a24:     	movk	x11, #0x61, lsl #16
100ce7a28:     	movk	x11, #0xeb00, lsl #48
100ce7a2c:     	mov	x12, #0x6973            ; =26995
100ce7a30:     	movk	x12, #0x6564, lsl #16
100ce7a34:     	movk	x12, #0x6162, lsl #32
100ce7a38:     	movk	x12, #0x4472, lsl #48
100ce7a3c:     	cmp	w9, #0x3
100ce7a40:     	mov	x13, #-0x1c00000000000000 ; =-2017612633061982208
100ce7a44:     	mov	w14, #0x6c73            ; =27763
100ce7a48:     	movk	w14, #0x6775, lsl #16
100ce7a4c:     	mov	x15, #-0x1a00000000000000 ; =-1873497444986126336
100ce7a50:     	mov	x16, #0x7561            ; =30049
100ce7a54:     	movk	x16, #0x6874, lsl #16
100ce7a58:     	movk	x16, #0x726f, lsl #32
100ce7a5c:     	csel	x14, x14, x16, eq
100ce7a60:     	csel	x13, x13, x15, eq
100ce7a64:     	cmp	w9, #0x2
100ce7a68:     	csel	x12, x12, x14, eq
100ce7a6c:     	csel	x11, x11, x13, eq
100ce7a70:     	adrp	x13, 0x103953000 <_xmlXPathRegisterNs+0x103953000>
100ce7a74:     	add	x13, x13, #0xcd0
100ce7a78:     	sub	x13, x13, #0x20
100ce7a7c:     	orr	x13, x13, #0x8000000000000000
100ce7a80:     	mov	x14, #0x10              ; =16
100ce7a84:     	movk	x14, #0xd000, lsl #48
100ce7a88:     	cmp	w9, #0x0
100ce7a8c:     	csel	x10, x10, x14, eq
100ce7a90:     	csel	x8, x8, x13, eq
100ce7a94:     	cmp	w9, #0x1
100ce7a98:     	csel	x0, x12, x10, gt
100ce7a9c:     	csel	x1, x11, x8, gt
100ce7aa0:     	ret
