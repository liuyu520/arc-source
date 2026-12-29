// Exact string-reference candidates: [{"string": "itemWidthFactors", "string_address": "0x103954110", "adrp": "0x100cf073c", "add": "0x100cf0740", "function_start": "0x100cf071c", "function_end": "0x100cf08e4", "bytes": 456}, {"string": "timeLastActiveAt", "string_address": "0x103953cd0", "adrp": "0x100cf0794", "add": "0x100cf0798", "function_start": "0x100cf071c", "function_end": "0x100cf08e4", "bytes": 456}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
100cf071c:     	stp	x22, x21, [sp, #-0x30]!
100cf0720:     	stp	x20, x19, [sp, #0x10]
100cf0724:     	stp	x29, x30, [sp, #0x20]
100cf0728:     	add	x29, sp, #0x20
100cf072c:     	mov	x19, x1
100cf0730:     	mov	x20, x0
100cf0734:     	mov	x21, #0x10              ; =16
100cf0738:     	movk	x21, #0xd000, lsl #48
100cf073c:     	adrp	x8, 0x103954000 <_xmlXPathRegisterNs+0x103954000>
100cf0740:     	add	x8, x8, #0x110
100cf0744:     	sub	x8, x8, #0x20
100cf0748:     	orr	x1, x8, #0x8000000000000000
100cf074c:     	cmp	x0, x21
100cf0750:     	b.ne	0x100cf075c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abdbc>
100cf0754:     	cmp	x1, x19
100cf0758:     	b.eq	0x100cf0778 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abdd8>
100cf075c:     	mov	x0, #0x10               ; =16
100cf0760:     	movk	x0, #0xd000, lsl #48
100cf0764:     	mov	x2, x20
100cf0768:     	mov	x3, x19
100cf076c:     	mov	w4, #0x0                ; =0
100cf0770:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cf0774:     	tbz	w0, #0x0, 0x100cf0794 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abdf4>
100cf0778:     	mov	x0, x19
100cf077c:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cf0780:     	mov	w0, #0x0                ; =0
100cf0784:     	ldp	x29, x30, [sp, #0x20]
100cf0788:     	ldp	x20, x19, [sp, #0x10]
100cf078c:     	ldp	x22, x21, [sp], #0x30
100cf0790:     	ret
100cf0794:     	adrp	x8, 0x103953000 <_xmlXPathRegisterNs+0x103953000>
100cf0798:     	add	x8, x8, #0xcd0
100cf079c:     	sub	x8, x8, #0x20
100cf07a0:     	orr	x1, x8, #0x8000000000000000
100cf07a4:     	cmp	x20, x21
100cf07a8:     	b.ne	0x100cf07b4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abe14>
100cf07ac:     	cmp	x1, x19
100cf07b0:     	b.eq	0x100cf07d0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abe30>
100cf07b4:     	mov	x0, #0x10               ; =16
100cf07b8:     	movk	x0, #0xd000, lsl #48
100cf07bc:     	mov	x2, x20
100cf07c0:     	mov	x3, x19
100cf07c4:     	mov	w4, #0x0                ; =0
100cf07c8:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cf07cc:     	tbz	w0, #0x0, 0x100cf07e0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abe40>
100cf07d0:     	mov	x0, x19
100cf07d4:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cf07d8:     	mov	w0, #0x1                ; =1
100cf07dc:     	b	0x100cf0784 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abde4>
100cf07e0:     	mov	x8, #0x6f66             ; =28518
100cf07e4:     	movk	x8, #0xea00, lsl #48
100cf07e8:     	mov	x0, #0x7563             ; =30051
100cf07ec:     	movk	x0, #0x7473, lsl #16
100cf07f0:     	movk	x0, #0x6d6f, lsl #32
100cf07f4:     	movk	x0, #0x6e49, lsl #48
100cf07f8:     	cmp	x20, x0
100cf07fc:     	b.ne	0x100cf0808 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abe68>
100cf0800:     	cmp	x19, x8
100cf0804:     	b.eq	0x100cf0824 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abe84>
100cf0808:     	mov	x1, #0x6f66             ; =28518
100cf080c:     	movk	x1, #0xea00, lsl #48
100cf0810:     	mov	x2, x20
100cf0814:     	mov	x3, x19
100cf0818:     	mov	w4, #0x0                ; =0
100cf081c:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cf0820:     	tbz	w0, #0x0, 0x100cf0834 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abe94>
100cf0824:     	mov	x0, x19
100cf0828:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cf082c:     	mov	w0, #0x2                ; =2
100cf0830:     	b	0x100cf0784 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abde4>
100cf0834:     	mov	x1, #0x496d             ; =18797
100cf0838:     	movk	x1, #0x44, lsl #16
100cf083c:     	movk	x1, #0xeb00, lsl #48
100cf0840:     	mov	x0, #0x6f66             ; =28518
100cf0844:     	movk	x0, #0x7563, lsl #16
100cf0848:     	movk	x0, #0x4973, lsl #32
100cf084c:     	movk	x0, #0x6574, lsl #48
100cf0850:     	cmp	x20, x0
100cf0854:     	b.ne	0x100cf0860 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abec0>
100cf0858:     	cmp	x19, x1
100cf085c:     	b.eq	0x100cf0874 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abed4>
100cf0860:     	mov	x2, x20
100cf0864:     	mov	x3, x19
100cf0868:     	mov	w4, #0x0                ; =0
100cf086c:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cf0870:     	tbz	w0, #0x0, 0x100cf0884 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abee4>
100cf0874:     	mov	x0, x19
100cf0878:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cf087c:     	mov	w0, #0x3                ; =3
100cf0880:     	b	0x100cf0784 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abde4>
100cf0884:     	adrp	x8, 0x103954000 <_xmlXPathRegisterNs+0x103954000>
100cf0888:     	add	x8, x8, #0x130
100cf088c:     	sub	x8, x8, #0x20
100cf0890:     	orr	x1, x8, #0x8000000000000000
100cf0894:     	add	x0, x21, #0x1
100cf0898:     	cmp	x20, x0
100cf089c:     	b.ne	0x100cf08b8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abf18>
100cf08a0:     	cmp	x1, x19
100cf08a4:     	b.ne	0x100cf08b8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abf18>
100cf08a8:     	mov	x0, x19
100cf08ac:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cf08b0:     	mov	w0, #0x4                ; =4
100cf08b4:     	b	0x100cf0784 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abde4>
100cf08b8:     	mov	x2, x20
100cf08bc:     	mov	x3, x19
100cf08c0:     	mov	w4, #0x0                ; =0
100cf08c4:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cf08c8:     	mov	x20, x0
100cf08cc:     	mov	x0, x19
100cf08d0:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cf08d4:     	tst	w20, #0x1
100cf08d8:     	mov	w8, #0x4                ; =4
100cf08dc:     	cinc	w0, w8, eq
100cf08e0:     	b	0x100cf0784 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3abde4>
