// Exact string-reference candidates: [{"string": "timeLastActiveAt", "string_address": "0x103953cd0", "adrp": "0x100cf752c", "add": "0x100cf7530", "function_start": "0x100cf750c", "function_end": "0x100cf7590", "bytes": 132}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
100cf750c:     	sub	sp, sp, #0x70
100cf7510:     	stp	x20, x19, [sp, #0x50]
100cf7514:     	stp	x29, x30, [sp, #0x60]
100cf7518:     	add	x29, sp, #0x60
100cf751c:     	ldrb	w19, [x20]
100cf7520:     	add	x8, sp, #0x8
100cf7524:     	mov	x0, #0x0                ; =0
100cf7528:     	bl	0x1035ab4a0 <_xmlXPathRegisterNs+0x1035ab4a0>
100cf752c:     	adrp	x8, 0x103953000 <_xmlXPathRegisterNs+0x103953000>
100cf7530:     	add	x8, x8, #0xcd0
100cf7534:     	sub	x8, x8, #0x20
100cf7538:     	orr	x8, x8, #0x8000000000000000
100cf753c:     	cmp	w19, #0x1
100cf7540:     	mov	x9, #0x6174             ; =24948
100cf7544:     	movk	x9, #0x5462, lsl #16
100cf7548:     	movk	x9, #0x7079, lsl #32
100cf754c:     	movk	x9, #0x65, lsl #48
100cf7550:     	mov	x10, #0x10              ; =16
100cf7554:     	movk	x10, #0xd000, lsl #48
100cf7558:     	csel	x1, x10, x9, eq
100cf755c:     	mov	x9, #-0x1900000000000000 ; =-1801439850948198400
100cf7560:     	csel	x19, x8, x9, eq
100cf7564:     	add	x0, sp, #0x8
100cf7568:     	mov	x2, x19
100cf756c:     	bl	0x1035a7d80 <_xmlXPathRegisterNs+0x1035a7d80>
100cf7570:     	mov	x0, x19
100cf7574:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cf7578:     	add	x20, sp, #0x8
100cf757c:     	bl	0x1035ab4f4 <_xmlXPathRegisterNs+0x1035ab4f4>
100cf7580:     	ldp	x29, x30, [sp, #0x60]
100cf7584:     	ldp	x20, x19, [sp, #0x50]
100cf7588:     	add	sp, sp, #0x70
100cf758c:     	ret
