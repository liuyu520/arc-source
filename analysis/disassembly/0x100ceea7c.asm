// Exact string-reference candidates: [{"string": "itemWidthFactors", "string_address": "0x103954110", "adrp": "0x100ceeaf0", "add": "0x100ceeaf4", "function_start": "0x100ceea7c", "function_end": "0x100ceeb34", "bytes": 184}, {"string": "timeLastActiveAt", "string_address": "0x103953cd0", "adrp": "0x100ceeb08", "add": "0x100ceeb0c", "function_start": "0x100ceea7c", "function_end": "0x100ceeb34", "bytes": 184}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
100ceea7c:     	ldrb	w8, [x20]
100ceea80:     	mov	x9, #0x6f66             ; =28518
100ceea84:     	movk	x9, #0xea00, lsl #48
100ceea88:     	mov	x10, #0x7563            ; =30051
100ceea8c:     	movk	x10, #0x7473, lsl #16
100ceea90:     	movk	x10, #0x6d6f, lsl #32
100ceea94:     	movk	x10, #0x6e49, lsl #48
100ceea98:     	mov	x11, #0x496d            ; =18797
100ceea9c:     	movk	x11, #0x44, lsl #16
100ceeaa0:     	movk	x11, #0xeb00, lsl #48
100ceeaa4:     	mov	x12, #0x6f66            ; =28518
100ceeaa8:     	movk	x12, #0x7563, lsl #16
100ceeaac:     	movk	x12, #0x4973, lsl #32
100ceeab0:     	movk	x12, #0x6574, lsl #48
100ceeab4:     	adrp	x13, 0x103954000 <_xmlXPathRegisterNs+0x103954000>
100ceeab8:     	add	x13, x13, #0x130
100ceeabc:     	sub	x13, x13, #0x20
100ceeac0:     	orr	x13, x13, #0x8000000000000000
100ceeac4:     	mov	x14, #0x10              ; =16
100ceeac8:     	movk	x14, #0xd000, lsl #48
100ceeacc:     	orr	x14, x14, #0x1
100ceead0:     	cmp	w8, #0x3
100ceead4:     	csel	x12, x12, x14, eq
100ceead8:     	csel	x11, x11, x13, eq
100ceeadc:     	cmp	w8, #0x2
100ceeae0:     	csel	x10, x10, x12, eq
100ceeae4:     	csel	x9, x9, x11, eq
100ceeae8:     	mov	x11, #0x10              ; =16
100ceeaec:     	movk	x11, #0xd000, lsl #48
100ceeaf0:     	adrp	x12, 0x103954000 <_xmlXPathRegisterNs+0x103954000>
100ceeaf4:     	add	x12, x12, #0x110
100ceeaf8:     	sub	x12, x12, #0x20
100ceeafc:     	orr	x12, x12, #0x8000000000000000
100ceeb00:     	mov	x13, #0x10              ; =16
100ceeb04:     	movk	x13, #0xd000, lsl #48
100ceeb08:     	adrp	x14, 0x103953000 <_xmlXPathRegisterNs+0x103953000>
100ceeb0c:     	add	x14, x14, #0xcd0
100ceeb10:     	sub	x14, x14, #0x20
100ceeb14:     	orr	x14, x14, #0x8000000000000000
100ceeb18:     	cmp	w8, #0x0
100ceeb1c:     	csel	x11, x11, x13, eq
100ceeb20:     	csel	x12, x12, x14, eq
100ceeb24:     	cmp	w8, #0x1
100ceeb28:     	csel	x0, x10, x11, gt
100ceeb2c:     	csel	x1, x9, x12, gt
100ceeb30:     	ret
