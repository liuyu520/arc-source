// Exact string-reference candidates: [{"string": "timeLastActiveAt", "string_address": "0x103953cd0", "adrp": "0x100cd4c44", "add": "0x100cd4c48", "function_start": "0x100cd4be8", "function_end": "0x100cd4c78", "bytes": 144}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
100cd4be8:     	ldrb	w8, [x20]
100cd4bec:     	mov	x9, #0x6e65             ; =28261
100cd4bf0:     	movk	x9, #0x4974, lsl #16
100cd4bf4:     	movk	x9, #0x44, lsl #32
100cd4bf8:     	movk	x9, #0xed00, lsl #48
100cd4bfc:     	mov	x10, #0x7261            ; =29281
100cd4c00:     	movk	x10, #0x4463, lsl #16
100cd4c04:     	movk	x10, #0x636f, lsl #32
100cd4c08:     	movk	x10, #0x6d75, lsl #48
100cd4c0c:     	cmp	w8, #0x2
100cd4c10:     	mov	x11, #0x7369            ; =29545
100cd4c14:     	movk	x11, #0x6445, lsl #16
100cd4c18:     	movk	x11, #0x7469, lsl #32
100cd4c1c:     	movk	x11, #0x6261, lsl #48
100cd4c20:     	mov	x12, #0x656c            ; =25964
100cd4c24:     	movk	x12, #0xea00, lsl #48
100cd4c28:     	add	x13, x12, #0x9fa
100cd4c2c:     	mov	x14, #0x7563            ; =30051
100cd4c30:     	movk	x14, #0x7473, lsl #16
100cd4c34:     	movk	x14, #0x6d6f, lsl #32
100cd4c38:     	movk	x14, #0x6e49, lsl #48
100cd4c3c:     	csel	x11, x11, x14, eq
100cd4c40:     	csel	x12, x12, x13, eq
100cd4c44:     	adrp	x13, 0x103953000 <_xmlXPathRegisterNs+0x103953000>
100cd4c48:     	add	x13, x13, #0xcd0
100cd4c4c:     	sub	x13, x13, #0x20
100cd4c50:     	orr	x13, x13, #0x8000000000000000
100cd4c54:     	mov	x14, #0x10              ; =16
100cd4c58:     	movk	x14, #0xd000, lsl #48
100cd4c5c:     	cmp	w8, #0x0
100cd4c60:     	csel	x10, x10, x14, eq
100cd4c64:     	csel	x9, x9, x13, eq
100cd4c68:     	cmp	w8, #0x1
100cd4c6c:     	csel	x0, x11, x10, gt
100cd4c70:     	csel	x1, x12, x9, gt
100cd4c74:     	ret
