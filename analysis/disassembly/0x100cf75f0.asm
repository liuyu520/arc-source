// Exact string-reference candidates: [{"string": "timeLastActiveAt", "string_address": "0x103953cd0", "adrp": "0x100cf760c", "add": "0x100cf7610", "function_start": "0x100cf75f0", "function_end": "0x100cf7670", "bytes": 128}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
100cf75f0:     	sub	sp, sp, #0x70
100cf75f4:     	stp	x20, x19, [sp, #0x50]
100cf75f8:     	stp	x29, x30, [sp, #0x60]
100cf75fc:     	add	x29, sp, #0x60
100cf7600:     	ldrb	w19, [x20]
100cf7604:     	add	x8, sp, #0x8
100cf7608:     	bl	0x1035ab4a0 <_xmlXPathRegisterNs+0x1035ab4a0>
100cf760c:     	adrp	x8, 0x103953000 <_xmlXPathRegisterNs+0x103953000>
100cf7610:     	add	x8, x8, #0xcd0
100cf7614:     	sub	x8, x8, #0x20
100cf7618:     	orr	x8, x8, #0x8000000000000000
100cf761c:     	cmp	w19, #0x1
100cf7620:     	mov	x9, #0x6174             ; =24948
100cf7624:     	movk	x9, #0x5462, lsl #16
100cf7628:     	movk	x9, #0x7079, lsl #32
100cf762c:     	movk	x9, #0x65, lsl #48
100cf7630:     	mov	x10, #0x10              ; =16
100cf7634:     	movk	x10, #0xd000, lsl #48
100cf7638:     	csel	x1, x10, x9, eq
100cf763c:     	mov	x9, #-0x1900000000000000 ; =-1801439850948198400
100cf7640:     	csel	x19, x8, x9, eq
100cf7644:     	add	x0, sp, #0x8
100cf7648:     	mov	x2, x19
100cf764c:     	bl	0x1035a7d80 <_xmlXPathRegisterNs+0x1035a7d80>
100cf7650:     	mov	x0, x19
100cf7654:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cf7658:     	add	x20, sp, #0x8
100cf765c:     	bl	0x1035ab4f4 <_xmlXPathRegisterNs+0x1035ab4f4>
100cf7660:     	ldp	x29, x30, [sp, #0x60]
100cf7664:     	ldp	x20, x19, [sp, #0x50]
100cf7668:     	add	sp, sp, #0x70
100cf766c:     	ret
