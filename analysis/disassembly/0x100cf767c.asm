// Exact string-reference candidates: [{"string": "timeLastActiveAt", "string_address": "0x103953cd0", "adrp": "0x100cf7680", "add": "0x100cf7684", "function_start": "0x100cf767c", "function_end": "0x100cf76c0", "bytes": 68}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
100cf767c:     	ldrb	w9, [x20]
100cf7680:     	adrp	x10, 0x103953000 <_xmlXPathRegisterNs+0x103953000>
100cf7684:     	add	x10, x10, #0xcd0
100cf7688:     	sub	x10, x10, #0x20
100cf768c:     	orr	x10, x10, #0x8000000000000000
100cf7690:     	cmp	w9, #0x1
100cf7694:     	mov	x9, #0x6174             ; =24948
100cf7698:     	movk	x9, #0x5462, lsl #16
100cf769c:     	movk	x9, #0x7079, lsl #32
100cf76a0:     	movk	x9, #0x65, lsl #48
100cf76a4:     	mov	x11, #0x10              ; =16
100cf76a8:     	movk	x11, #0xd000, lsl #48
100cf76ac:     	csel	x9, x11, x9, eq
100cf76b0:     	mov	x11, #-0x1900000000000000 ; =-1801439850948198400
100cf76b4:     	csel	x10, x10, x11, eq
100cf76b8:     	stp	x9, x10, [x8]
100cf76bc:     	ret
