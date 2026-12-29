// Exact string-reference candidates: [{"string": "timeLastActiveAt", "string_address": "0x103953cd0", "adrp": "0x100cf75a0", "add": "0x100cf75a4", "function_start": "0x100cf7590", "function_end": "0x100cf75f0", "bytes": 96}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
100cf7590:     	stp	x20, x19, [sp, #-0x20]!
100cf7594:     	stp	x29, x30, [sp, #0x10]
100cf7598:     	add	x29, sp, #0x10
100cf759c:     	ldrb	w8, [x20]
100cf75a0:     	adrp	x9, 0x103953000 <_xmlXPathRegisterNs+0x103953000>
100cf75a4:     	add	x9, x9, #0xcd0
100cf75a8:     	sub	x9, x9, #0x20
100cf75ac:     	orr	x9, x9, #0x8000000000000000
100cf75b0:     	cmp	w8, #0x1
100cf75b4:     	mov	x8, #0x6174             ; =24948
100cf75b8:     	movk	x8, #0x5462, lsl #16
100cf75bc:     	movk	x8, #0x7079, lsl #32
100cf75c0:     	movk	x8, #0x65, lsl #48
100cf75c4:     	mov	x10, #0x10              ; =16
100cf75c8:     	movk	x10, #0xd000, lsl #48
100cf75cc:     	csel	x1, x10, x8, eq
100cf75d0:     	mov	x8, #-0x1900000000000000 ; =-1801439850948198400
100cf75d4:     	csel	x19, x9, x8, eq
100cf75d8:     	mov	x2, x19
100cf75dc:     	bl	0x1035a7d80 <_xmlXPathRegisterNs+0x1035a7d80>
100cf75e0:     	mov	x0, x19
100cf75e4:     	ldp	x29, x30, [sp, #0x10]
100cf75e8:     	ldp	x20, x19, [sp], #0x20
100cf75ec:     	b	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
