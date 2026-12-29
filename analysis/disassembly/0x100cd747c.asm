// Exact string-reference candidates: [{"string": "timeLastActiveAt", "string_address": "0x103953cd0", "adrp": "0x100cd7494", "add": "0x100cd7498", "function_start": "0x100cd747c", "function_end": "0x100cd7548", "bytes": 204}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
100cd747c:     	ldrb	w8, [x20]
100cd7480:     	mov	x9, #-0x1900000000000000 ; =-1801439850948198400
100cd7484:     	mov	x10, #0x6165            ; =24933
100cd7488:     	movk	x10, #0x6573, lsl #16
100cd748c:     	movk	x10, #0x496c, lsl #32
100cd7490:     	movk	x10, #0x44, lsl #48
100cd7494:     	adrp	x11, 0x103953000 <_xmlXPathRegisterNs+0x103953000>
100cd7498:     	add	x11, x11, #0xcd0
100cd749c:     	sub	x11, x11, #0x20
100cd74a0:     	orr	x11, x11, #0x8000000000000000
100cd74a4:     	mov	x12, #0x10              ; =16
100cd74a8:     	movk	x12, #0xd000, lsl #48
100cd74ac:     	cmp	w8, #0x4
100cd74b0:     	mov	x13, #0x6f66            ; =28518
100cd74b4:     	movk	x13, #0xea00, lsl #48
100cd74b8:     	mov	x14, #0x7563            ; =30051
100cd74bc:     	movk	x14, #0x7473, lsl #16
100cd74c0:     	movk	x14, #0x6d6f, lsl #32
100cd74c4:     	movk	x14, #0x6e49, lsl #48
100cd74c8:     	mov	x15, #0x44              ; =68
100cd74cc:     	movk	x15, #0xe900, lsl #48
100cd74d0:     	mov	x16, #0x7263            ; =29283
100cd74d4:     	movk	x16, #0x6165, lsl #16
100cd74d8:     	movk	x16, #0x6f74, lsl #32
100cd74dc:     	movk	x16, #0x4972, lsl #48
100cd74e0:     	csel	x14, x14, x16, eq
100cd74e4:     	csel	x13, x13, x15, eq
100cd74e8:     	cmp	w8, #0x3
100cd74ec:     	csel	x12, x12, x14, eq
100cd74f0:     	csel	x11, x11, x13, eq
100cd74f4:     	cmp	w8, #0x1
100cd74f8:     	mov	x13, #0x7574            ; =30068
100cd74fc:     	movk	x13, #0x73, lsl #16
100cd7500:     	movk	x13, #0xeb00, lsl #48
100cd7504:     	mov	x14, #0x6873            ; =26739
100cd7508:     	movk	x14, #0x7261, lsl #16
100cd750c:     	movk	x14, #0x5365, lsl #32
100cd7510:     	movk	x14, #0x6174, lsl #48
100cd7514:     	mov	x15, #-0x1b00000000000000 ; =-1945555039024054272
100cd7518:     	mov	x16, #0x6974            ; =26996
100cd751c:     	movk	x16, #0x6c74, lsl #16
100cd7520:     	movk	x16, #0x65, lsl #32
100cd7524:     	csel	x14, x14, x16, eq
100cd7528:     	csel	x13, x13, x15, eq
100cd752c:     	cmp	w8, #0x0
100cd7530:     	csel	x10, x10, x14, eq
100cd7534:     	csel	x9, x9, x13, eq
100cd7538:     	cmp	w8, #0x2
100cd753c:     	csel	x0, x12, x10, gt
100cd7540:     	csel	x1, x11, x9, gt
100cd7544:     	ret
