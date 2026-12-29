// Exact string-reference candidates: [{"string": "timeLastActiveAt", "string_address": "0x103953cd0", "adrp": "0x100cf76c4", "add": "0x100cf76c8", "function_start": "0x100cf76c0", "function_end": "0x100cf7700", "bytes": 64}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
100cf76c0:     	ldrb	w8, [x20]
100cf76c4:     	adrp	x9, 0x103953000 <_xmlXPathRegisterNs+0x103953000>
100cf76c8:     	add	x9, x9, #0xcd0
100cf76cc:     	sub	x9, x9, #0x20
100cf76d0:     	orr	x9, x9, #0x8000000000000000
100cf76d4:     	cmp	w8, #0x1
100cf76d8:     	mov	x8, #0x6174             ; =24948
100cf76dc:     	movk	x8, #0x5462, lsl #16
100cf76e0:     	movk	x8, #0x7079, lsl #32
100cf76e4:     	movk	x8, #0x65, lsl #48
100cf76e8:     	mov	x10, #0x10              ; =16
100cf76ec:     	movk	x10, #0xd000, lsl #48
100cf76f0:     	csel	x0, x10, x8, eq
100cf76f4:     	mov	x8, #-0x1900000000000000 ; =-1801439850948198400
100cf76f8:     	csel	x1, x9, x8, eq
100cf76fc:     	ret
