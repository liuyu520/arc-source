// Exact string-reference candidates: [{"string": "Auto archived %d tabs", "string_address": "0x1039a8210", "adrp": "0x1018c5944", "add": "0x1018c5948", "function_start": "0x1018c57b4", "function_end": "0x1018c8e00", "bytes": 13900}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
1018c57b4:     	stp	x28, x27, [sp, #-0x60]!
1018c57b8:     	stp	x26, x25, [sp, #0x10]
1018c57bc:     	stp	x24, x23, [sp, #0x20]
1018c57c0:     	stp	x22, x21, [sp, #0x30]
1018c57c4:     	stp	x20, x19, [sp, #0x40]
1018c57c8:     	stp	x29, x30, [sp, #0x50]
1018c57cc:     	add	x29, sp, #0x50
1018c57d0:     	sub	sp, sp, #0x90
1018c57d4:     	stp	x2, x4, [x29, #-0x90]
1018c57d8:     	stp	x3, x1, [x29, #-0xa0]
1018c57dc:     	stur	x0, [x29, #-0x80]
1018c57e0:     	stur	x8, [x29, #-0x68]
1018c57e4:     	mov	x0, #0x0                ; =0
1018c57e8:     	bl	0x1035a316c <_xmlXPathRegisterNs+0x1035a316c>
1018c57ec:     	stur	x0, [x29, #-0x70]
1018c57f0:     	ldur	x8, [x0, #-0x8]
1018c57f4:     	mov	x28, x8
1018c57f8:     	ldr	x25, [x8, #0x40]
1018c57fc:     	mov	x9, x25
1018c5800:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
1018c5804:     	ldr	x16, [x16, #0x308]
1018c5808:     	blr	x16
1018c580c:     	mov	x8, sp
1018c5810:     	add	x9, x25, #0xf
1018c5814:     	and	x12, x9, #0xfffffffffffffff0
1018c5818:     	sub	x19, x8, x12
1018c581c:     	mov	sp, x19
1018c5820:     	mov	x9, x25
1018c5824:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
1018c5828:     	ldr	x16, [x16, #0x308]
1018c582c:     	blr	x16
1018c5830:     	mov	x8, sp
1018c5834:     	sub	x8, x8, x12
1018c5838:     	mov	x24, x8
1018c583c:     	mov	sp, x8
1018c5840:     	mov	x0, #0x0                ; =0
1018c5844:     	bl	0x1018ca1ac <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8580c>
1018c5848:     	mov	x23, x0
1018c584c:     	ldur	x22, [x0, #-0x8]
1018c5850:     	ldr	x26, [x22, #0x40]
1018c5854:     	mov	x9, x26
1018c5858:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
1018c585c:     	ldr	x16, [x16, #0x308]
1018c5860:     	blr	x16
1018c5864:     	mov	x8, sp
1018c5868:     	add	x9, x26, #0xf
1018c586c:     	and	x12, x9, #0xfffffffffffffff0
1018c5870:     	sub	x27, x8, x12
1018c5874:     	mov	sp, x27
1018c5878:     	mov	x9, x26
1018c587c:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
1018c5880:     	ldr	x16, [x16, #0x308]
1018c5884:     	blr	x16
1018c5888:     	mov	x8, sp
1018c588c:     	sub	x21, x8, x12
1018c5890:     	mov	sp, x21
1018c5894:     	mov	x0, x20
1018c5898:     	mov	x1, x21
1018c589c:     	bl	0x1018c1878 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf7ced8>
1018c58a0:     	mov	x0, x21
1018c58a4:     	mov	x1, x23
1018c58a8:     	bl	0x1035ae794 <_xmlXPathRegisterNs+0x1035ae794>
1018c58ac:     	mov	w8, w0
1018c58b0:     	adrp	x9, 0x1018c8000 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83660>
1018c58b4:     	add	x9, x9, #0xe00
1018c58b8:     	adr	x10, 0x1018c58b8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf80f18>
1018c58bc:     	ldrsw	x11, [x9, x8, lsl #2]
1018c58c0:     	add	x10, x10, x11
1018c58c4:     	br	x10
1018c58c8:     	mov	x20, #0x0               ; =0
1018c58cc:     	mov	x23, #0x0               ; =0
1018c58d0:     	mov	x24, #0x0               ; =0
1018c58d4:     	mov	w8, #0x0                ; =0
1018c58d8:     	mov	x26, #0x0               ; =0
1018c58dc:     	mov	x22, #0x0               ; =0
1018c58e0:     	ldp	x25, x27, [x21]
1018c58e4:     	b	0x1018c867c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83cdc>
1018c58e8:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c58ec:     	add	x8, x8, #0x2e0
1018c58f0:     	sub	x20, x8, #0x20
1018c58f4:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c58f8:     	add	x8, x8, #0x300
1018c58fc:     	sub	x8, x8, #0x20
1018c5900:     	orr	x21, x8, #0x8000000000000000
1018c5904:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c5908:     	ldr	x0, [x8, #0xc28]
1018c590c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c5910:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c5914:     	mov	x29, x29
1018c5918:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c591c:     	mov	x19, x0
1018c5920:     	mov	w8, #0xd                ; =13
1018c5924:     	mov	x9, #0x10               ; =16
1018c5928:     	movk	x9, #0xd000, lsl #48
1018c592c:     	str	x21, [sp, #-0x10]!
1018c5930:     	orr	x0, x9, x8
1018c5934:     	orr	x1, x20, #0x8000000000000000
1018c5938:     	add	x7, x9, #0x34
1018c593c:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c5940:     	ldr	x22, [x21]
1018c5944:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c5948:     	add	x8, x8, #0x210
1018c594c:     	sub	x20, x8, #0x20
1018c5950:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c5954:     	add	x8, x8, #0x230
1018c5958:     	sub	x8, x8, #0x20
1018c595c:     	orr	x21, x8, #0x8000000000000000
1018c5960:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c5964:     	ldr	x0, [x8, #0xc28]
1018c5968:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c596c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c5970:     	mov	x29, x29
1018c5974:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c5978:     	mov	x19, x0
1018c597c:     	mov	w8, #0x5                ; =5
1018c5980:     	mov	x9, #0x10               ; =16
1018c5984:     	movk	x9, #0xd000, lsl #48
1018c5988:     	str	x21, [sp, #-0x10]!
1018c598c:     	orr	x0, x9, x8
1018c5990:     	orr	x1, x20, #0x8000000000000000
1018c5994:     	add	x7, x9, #0x19
1018c5998:     	mov	x2, #0x0                ; =0
1018c599c:     	mov	x3, #0x0                ; =0
1018c59a0:     	mov	x4, x19
1018c59a4:     	mov	x5, #0x0                ; =0
1018c59a8:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c59ac:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c59b0:     	add	sp, sp, #0x10
1018c59b4:     	mov	x20, x0
1018c59b8:     	mov	x21, x1
1018c59bc:     	mov	x0, x19
1018c59c0:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c59c4:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c59c8:     	add	x0, x0, #0x580
1018c59cc:     	adrp	x1, 0x10373d000 <_xmlXPathRegisterNs+0x10373d000>
1018c59d0:     	add	x1, x1, #0x1f0
1018c59d4:     	bl	0x100005134 <__text+0x1ffc>
1018c59d8:     	mov	w1, #0x48               ; =72
1018c59dc:     	mov	w2, #0x7                ; =7
1018c59e0:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c59e4:     	mov	x2, x0
1018c59e8:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018c59ec:     	ldr	q0, [x8, #0xf20]
1018c59f0:     	adrp	x8, 0x104165000 <_xmlXPathRegisterNs+0x104165000>
1018c59f4:     	ldr	x8, [x8, #0x4c0]
1018c59f8:     	str	q0, [x0, #0x10]
1018c59fc:     	adrp	x9, 0x104165000 <_xmlXPathRegisterNs+0x104165000>
1018c5a00:     	ldr	x9, [x9, #0x528]
1018c5a04:     	stp	x8, x9, [x0, #0x38]
1018c5a08:     	str	x22, [x0, #0x20]
1018c5a0c:     	mov	x0, x20
1018c5a10:     	mov	x1, x21
1018c5a14:     	b	0x1018c7a28 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83088>
1018c5a18:     	ldr	x19, [x21, #0x8]
1018c5a1c:     	ldp	x0, x1, [x21, #0x18]
1018c5a20:     	ldp	x2, x3, [x21, #0x28]
1018c5a24:     	ldp	x24, x28, [x21, #0x38]
1018c5a28:     	ldp	x27, x23, [x21, #0x48]
1018c5a2c:     	bl	0x10000825c <__text+0x5124>
1018c5a30:     	mov	x0, x19
1018c5a34:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c5a38:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c5a3c:     	add	x8, x8, #0xfb0
1018c5a40:     	sub	x20, x8, #0x20
1018c5a44:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c5a48:     	add	x8, x8, #0xfd0
1018c5a4c:     	sub	x8, x8, #0x20
1018c5a50:     	orr	x21, x8, #0x8000000000000000
1018c5a54:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c5a58:     	ldr	x0, [x8, #0xc28]
1018c5a5c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c5a60:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c5a64:     	mov	x29, x29
1018c5a68:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c5a6c:     	mov	x19, x0
1018c5a70:     	mov	x8, #0x10               ; =16
1018c5a74:     	movk	x8, #0xd000, lsl #48
1018c5a78:     	mov	w9, #0x47               ; =71
1018c5a7c:     	str	x21, [sp, #-0x10]!
1018c5a80:     	orr	x0, x8, #0x1
1018c5a84:     	orr	x1, x20, #0x8000000000000000
1018c5a88:     	orr	x7, x8, x9
1018c5a8c:     	mov	x2, #0x0                ; =0
1018c5a90:     	mov	x3, #0x0                ; =0
1018c5a94:     	mov	x4, x19
1018c5a98:     	mov	x5, #0x0                ; =0
1018c5a9c:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c5aa0:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c5aa4:     	add	sp, sp, #0x10
1018c5aa8:     	mov	x20, x0
1018c5aac:     	mov	x25, x1
1018c5ab0:     	mov	x0, x19
1018c5ab4:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c5ab8:     	mov	x26, #0x0               ; =0
1018c5abc:     	mov	x22, #0x0               ; =0
1018c5ac0:     	and	x19, x25, #0xffffffffffffff00
1018c5ac4:     	mov	w8, #0x2                ; =2
1018c5ac8:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c5acc:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c5ad0:     	add	x8, x8, #0xfe0
1018c5ad4:     	sub	x20, x8, #0x20
1018c5ad8:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c5adc:     	add	x8, x8, #0x0
1018c5ae0:     	sub	x8, x8, #0x20
1018c5ae4:     	orr	x21, x8, #0x8000000000000000
1018c5ae8:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c5aec:     	ldr	x0, [x8, #0xc28]
1018c5af0:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c5af4:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c5af8:     	mov	x29, x29
1018c5afc:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c5b00:     	mov	x19, x0
1018c5b04:     	mov	w8, #0x5                ; =5
1018c5b08:     	mov	x9, #0x10               ; =16
1018c5b0c:     	movk	x9, #0xd000, lsl #48
1018c5b10:     	str	x21, [sp, #-0x10]!
1018c5b14:     	orr	x0, x9, x8
1018c5b18:     	orr	x1, x20, #0x8000000000000000
1018c5b1c:     	add	x7, x9, #0x31
1018c5b20:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c5b24:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c5b28:     	add	x8, x8, #0x590
1018c5b2c:     	sub	x20, x8, #0x20
1018c5b30:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c5b34:     	add	x8, x8, #0x5b0
1018c5b38:     	sub	x8, x8, #0x20
1018c5b3c:     	orr	x21, x8, #0x8000000000000000
1018c5b40:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c5b44:     	ldr	x0, [x8, #0xc28]
1018c5b48:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c5b4c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c5b50:     	mov	x29, x29
1018c5b54:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c5b58:     	mov	x19, x0
1018c5b5c:     	mov	x8, #0x10               ; =16
1018c5b60:     	movk	x8, #0xd000, lsl #48
1018c5b64:     	str	x21, [sp, #-0x10]!
1018c5b68:     	orr	x0, x8, #0xf
1018c5b6c:     	orr	x1, x20, #0x8000000000000000
1018c5b70:     	add	x7, x8, #0x32
1018c5b74:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c5b78:     	mov	x22, #0x6f00            ; =28416
1018c5b7c:     	movk	x22, #0x6b6f, lsl #16
1018c5b80:     	movk	x22, #0x616d, lsl #32
1018c5b84:     	movk	x22, #0x6b72, lsl #48
1018c5b88:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c5b8c:     	add	x8, x8, #0x2b0
1018c5b90:     	sub	x8, x8, #0x20
1018c5b94:     	orr	x20, x8, #0x8000000000000000
1018c5b98:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c5b9c:     	ldr	x0, [x8, #0xc28]
1018c5ba0:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c5ba4:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c5ba8:     	mov	x29, x29
1018c5bac:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c5bb0:     	mov	x19, x0
1018c5bb4:     	mov	w8, #0x42               ; =66
1018c5bb8:     	mov	x9, #0x10               ; =16
1018c5bbc:     	movk	x9, #0xd000, lsl #48
1018c5bc0:     	str	x20, [sp, #-0x10]!
1018c5bc4:     	mov	x1, #0x6120             ; =24864
1018c5bc8:     	movk	x1, #0x6464, lsl #16
1018c5bcc:     	movk	x1, #0x6465, lsl #32
1018c5bd0:     	movk	x1, #0xee00, lsl #48
1018c5bd4:     	orr	x0, x22, x8
1018c5bd8:     	add	x7, x9, #0x1b
1018c5bdc:     	mov	x2, #0x0                ; =0
1018c5be0:     	mov	x3, #0x0                ; =0
1018c5be4:     	mov	x4, x19
1018c5be8:     	mov	x5, #0x0                ; =0
1018c5bec:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c5bf0:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c5bf4:     	add	sp, sp, #0x10
1018c5bf8:     	mov	x25, x0
1018c5bfc:     	mov	x27, x1
1018c5c00:     	mov	x0, x19
1018c5c04:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c5c08:     	mov	x23, #0x0               ; =0
1018c5c0c:     	mov	x24, #0x0               ; =0
1018c5c10:     	mov	w8, #0x0                ; =0
1018c5c14:     	and	x19, x25, #0xffffffffffffff00
1018c5c18:     	adrp	x28, 0x104167000 <_xmlXPathRegisterNs+0x104167000>
1018c5c1c:     	ldr	x28, [x28, #0x650]
1018c5c20:     	mov	x20, #0x662e            ; =26158
1018c5c24:     	movk	x20, #0x6c69, lsl #16
1018c5c28:     	movk	x20, #0x6c, lsl #32
1018c5c2c:     	movk	x20, #0xed00, lsl #48
1018c5c30:     	mov	w26, #0x62              ; =98
1018c5c34:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c5c38:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c5c3c:     	add	x8, x8, #0x500
1018c5c40:     	sub	x8, x8, #0x20
1018c5c44:     	orr	x20, x8, #0x8000000000000000
1018c5c48:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c5c4c:     	ldr	x0, [x8, #0xc28]
1018c5c50:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c5c54:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c5c58:     	mov	x29, x29
1018c5c5c:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c5c60:     	mov	x19, x0
1018c5c64:     	mov	x8, #0x10               ; =16
1018c5c68:     	movk	x8, #0xd000, lsl #48
1018c5c6c:     	str	x20, [sp, #-0x10]!
1018c5c70:     	mov	x0, #0x6e49             ; =28233
1018c5c74:     	movk	x0, #0x6976, lsl #16
1018c5c78:     	movk	x0, #0x6574, lsl #32
1018c5c7c:     	movk	x0, #0x6320, lsl #48
1018c5c80:     	mov	x1, #0x706f             ; =28783
1018c5c84:     	movk	x1, #0x6569, lsl #16
1018c5c88:     	movk	x1, #0x2164, lsl #32
1018c5c8c:     	movk	x1, #0xee00, lsl #48
1018c5c90:     	add	x7, x8, #0x32
1018c5c94:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c5c98:     	ldrb	w0, [x21]
1018c5c9c:     	bl	0x1018c92a4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84904>
1018c5ca0:     	mov	x25, x0
1018c5ca4:     	mov	x27, x1
1018c5ca8:     	mov	x23, #0x0               ; =0
1018c5cac:     	mov	x24, #0x0               ; =0
1018c5cb0:     	mov	w8, #0x0                ; =0
1018c5cb4:     	and	x19, x0, #0xffffffffffffff00
1018c5cb8:     	mov	w9, #0x4c               ; =76
1018c5cbc:     	mov	x10, #0x20              ; =32
1018c5cc0:     	movk	x10, #0xe900, lsl #48
1018c5cc4:     	orr	x20, x10, x9
1018c5cc8:     	mov	x22, #0x6f00            ; =28416
1018c5ccc:     	movk	x22, #0x746c, lsl #16
1018c5cd0:     	movk	x22, #0x662e, lsl #32
1018c5cd4:     	movk	x22, #0x6c69, lsl #48
1018c5cd8:     	adrp	x28, 0x104167000 <_xmlXPathRegisterNs+0x104167000>
1018c5cdc:     	ldr	x28, [x28, #0x650]
1018c5ce0:     	mov	w26, #0x62              ; =98
1018c5ce4:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c5ce8:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c5cec:     	add	x8, x8, #0x810
1018c5cf0:     	sub	x20, x8, #0x20
1018c5cf4:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c5cf8:     	add	x8, x8, #0x850
1018c5cfc:     	sub	x8, x8, #0x20
1018c5d00:     	orr	x21, x8, #0x8000000000000000
1018c5d04:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c5d08:     	ldr	x0, [x8, #0xc28]
1018c5d0c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c5d10:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c5d14:     	mov	x29, x29
1018c5d18:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c5d1c:     	mov	x19, x0
1018c5d20:     	mov	w8, #0x26               ; =38
1018c5d24:     	mov	x9, #0x10               ; =16
1018c5d28:     	movk	x9, #0xd000, lsl #48
1018c5d2c:     	str	x21, [sp, #-0x10]!
1018c5d30:     	orr	x0, x9, x8
1018c5d34:     	orr	x1, x20, #0x8000000000000000
1018c5d38:     	orr	x7, x9, #0x40
1018c5d3c:     	mov	x2, #0x0                ; =0
1018c5d40:     	mov	x3, #0x0                ; =0
1018c5d44:     	mov	x4, x19
1018c5d48:     	mov	x5, #0x0                ; =0
1018c5d4c:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c5d50:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c5d54:     	add	sp, sp, #0x10
1018c5d58:     	mov	x25, x0
1018c5d5c:     	mov	x27, x1
1018c5d60:     	mov	x0, x19
1018c5d64:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c5d68:     	mov	x23, #0x0               ; =0
1018c5d6c:     	mov	x24, #0x0               ; =0
1018c5d70:     	mov	w8, #0x0                ; =0
1018c5d74:     	and	x19, x25, #0xffffffffffffff00
1018c5d78:     	mov	x9, #0x6c69             ; =27753
1018c5d7c:     	movk	x9, #0x65, lsl #16
1018c5d80:     	movk	x9, #0xeb00, lsl #48
1018c5d84:     	sub	x20, x9, #0x904
1018c5d88:     	mov	x22, #0x7500            ; =29952
1018c5d8c:     	movk	x22, #0x7a7a, lsl #16
1018c5d90:     	movk	x22, #0x656c, lsl #32
1018c5d94:     	movk	x22, #0x6970, lsl #48
1018c5d98:     	adrp	x28, 0x104167000 <_xmlXPathRegisterNs+0x104167000>
1018c5d9c:     	ldr	x28, [x28, #0x650]
1018c5da0:     	mov	w26, #0x70              ; =112
1018c5da4:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c5da8:     	ldp	x0, x22, [x21, #0x8]
1018c5dac:     	ldr	x19, [x21, #0x18]
1018c5db0:     	ldrb	w20, [x21, #0x20]
1018c5db4:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c5db8:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c5dbc:     	add	x8, x8, #0x260
1018c5dc0:     	sub	x8, x8, #0x20
1018c5dc4:     	orr	x21, x8, #0x8000000000000000
1018c5dc8:     	mov	x8, #-0x2000000000000000 ; =-2305843009213693952
1018c5dcc:     	cmp	w20, #0x1
1018c5dd0:     	b.ne	0x1018c850c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83b6c>
1018c5dd4:     	stp	xzr, x8, [x29, #-0x60]
1018c5dd8:     	sub	x20, x29, #0x60
1018c5ddc:     	mov	w0, #0x12               ; =18
1018c5de0:     	bl	0x1035a9fac <_xmlXPathRegisterNs+0x1035a9fac>
1018c5de4:     	ldur	x0, [x29, #-0x58]
1018c5de8:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c5dec:     	mov	x23, #0x10              ; =16
1018c5df0:     	movk	x23, #0xd000, lsl #48
1018c5df4:     	stp	x23, x21, [x29, #-0x60]
1018c5df8:     	mov	x0, x22
1018c5dfc:     	mov	x1, x19
1018c5e00:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018c5e04:     	mov	x0, x19
1018c5e08:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c5e0c:     	ldp	x19, x20, [x29, #-0x60]
1018c5e10:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c5e14:     	add	x8, x8, #0x2e0
1018c5e18:     	sub	x8, x8, #0x20
1018c5e1c:     	orr	x22, x8, #0x8000000000000000
1018c5e20:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c5e24:     	ldr	x0, [x8, #0xc28]
1018c5e28:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c5e2c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c5e30:     	mov	x29, x29
1018c5e34:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c5e38:     	mov	x21, x0
1018c5e3c:     	str	x22, [sp, #-0x10]!
1018c5e40:     	add	x7, x23, #0x32
1018c5e44:     	b	0x1018c859c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83bfc>
1018c5e48:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c5e4c:     	add	x8, x8, #0x350
1018c5e50:     	sub	x20, x8, #0x20
1018c5e54:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c5e58:     	add	x8, x8, #0x390
1018c5e5c:     	sub	x8, x8, #0x20
1018c5e60:     	orr	x21, x8, #0x8000000000000000
1018c5e64:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c5e68:     	ldr	x0, [x8, #0xc28]
1018c5e6c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c5e70:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c5e74:     	mov	x29, x29
1018c5e78:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c5e7c:     	mov	x19, x0
1018c5e80:     	mov	x8, #0x12               ; =18
1018c5e84:     	movk	x8, #0x1000, lsl #48
1018c5e88:     	str	x21, [sp, #-0x10]!
1018c5e8c:     	add	x0, x8, #0x22
1018c5e90:     	orr	x1, x20, #0x8000000000000000
1018c5e94:     	add	x7, x8, #0x3c
1018c5e98:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c5e9c:     	adrp	x1, 0x1018ca000 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf85660>
1018c5ea0:     	add	x1, x1, #0x1ac
1018c5ea4:     	mov	x0, x21
1018c5ea8:     	bl	0x100008314 <__text+0x51dc>
1018c5eac:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c5eb0:     	add	x8, x8, #0x130
1018c5eb4:     	sub	x20, x8, #0x20
1018c5eb8:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c5ebc:     	add	x8, x8, #0x150
1018c5ec0:     	sub	x8, x8, #0x20
1018c5ec4:     	orr	x21, x8, #0x8000000000000000
1018c5ec8:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c5ecc:     	ldr	x0, [x8, #0xc28]
1018c5ed0:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c5ed4:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c5ed8:     	mov	x29, x29
1018c5edc:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c5ee0:     	mov	x19, x0
1018c5ee4:     	mov	x8, #0x10               ; =16
1018c5ee8:     	movk	x8, #0xd000, lsl #48
1018c5eec:     	str	x21, [sp, #-0x10]!
1018c5ef0:     	orr	x0, x8, #0x1
1018c5ef4:     	orr	x1, x20, #0x8000000000000000
1018c5ef8:     	add	x7, x8, #0x18
1018c5efc:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c5f00:     	ldp	x19, x22, [x21]
1018c5f04:     	ldr	x21, [x21, #0x10]
1018c5f08:     	mov	x8, #-0x2000000000000000 ; =-2305843009213693952
1018c5f0c:     	stp	xzr, x8, [x29, #-0x60]
1018c5f10:     	sub	x20, x29, #0x60
1018c5f14:     	mov	w0, #0x1b               ; =27
1018c5f18:     	bl	0x1035a9fac <_xmlXPathRegisterNs+0x1035a9fac>
1018c5f1c:     	ldur	x0, [x29, #-0x58]
1018c5f20:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c5f24:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c5f28:     	add	x8, x8, #0x1c0
1018c5f2c:     	sub	x8, x8, #0x20
1018c5f30:     	orr	x8, x8, #0x8000000000000000
1018c5f34:     	mov	w9, #0xb                ; =11
1018c5f38:     	mov	x23, #0x10              ; =16
1018c5f3c:     	movk	x23, #0xd000, lsl #48
1018c5f40:     	orr	x9, x23, x9
1018c5f44:     	stp	x9, x8, [x29, #-0x60]
1018c5f48:     	mov	x0, x19
1018c5f4c:     	mov	x1, x22
1018c5f50:     	mov	x2, x21
1018c5f54:     	bl	0x10097dff8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x39658>
1018c5f58:     	mov	x19, x0
1018c5f5c:     	mov	x22, x1
1018c5f60:     	mov	x0, x21
1018c5f64:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c5f68:     	mov	x0, x19
1018c5f6c:     	mov	x1, x22
1018c5f70:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018c5f74:     	mov	x0, x22
1018c5f78:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c5f7c:     	mov	w0, #0x2e               ; =46
1018c5f80:     	mov	x1, #-0x1f00000000000000 ; =-2233785415175766016
1018c5f84:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018c5f88:     	ldp	x19, x20, [x29, #-0x60]
1018c5f8c:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c5f90:     	add	x8, x8, #0x1e0
1018c5f94:     	sub	x8, x8, #0x20
1018c5f98:     	orr	x22, x8, #0x8000000000000000
1018c5f9c:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c5fa0:     	ldr	x0, [x8, #0xc28]
1018c5fa4:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c5fa8:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c5fac:     	mov	x29, x29
1018c5fb0:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c5fb4:     	mov	x21, x0
1018c5fb8:     	str	x22, [sp, #-0x10]!
1018c5fbc:     	add	x7, x23, #0x19
1018c5fc0:     	b	0x1018c859c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83bfc>
1018c5fc4:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c5fc8:     	add	x8, x8, #0x510
1018c5fcc:     	sub	x20, x8, #0x20
1018c5fd0:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c5fd4:     	add	x8, x8, #0x540
1018c5fd8:     	sub	x8, x8, #0x20
1018c5fdc:     	orr	x21, x8, #0x8000000000000000
1018c5fe0:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c5fe4:     	ldr	x0, [x8, #0xc28]
1018c5fe8:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c5fec:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c5ff0:     	mov	x29, x29
1018c5ff4:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c5ff8:     	mov	x19, x0
1018c5ffc:     	mov	x8, #0x10               ; =16
1018c6000:     	movk	x8, #0xd000, lsl #48
1018c6004:     	str	x21, [sp, #-0x10]!
1018c6008:     	add	x0, x8, #0x1e
1018c600c:     	orr	x1, x20, #0x8000000000000000
1018c6010:     	add	x7, x8, #0x3d
1018c6014:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c6018:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c601c:     	add	x8, x8, #0xe20
1018c6020:     	sub	x8, x8, #0x20
1018c6024:     	orr	x20, x8, #0x8000000000000000
1018c6028:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c602c:     	ldr	x0, [x8, #0xc28]
1018c6030:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6034:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6038:     	mov	x29, x29
1018c603c:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6040:     	mov	x19, x0
1018c6044:     	mov	x8, #0x10               ; =16
1018c6048:     	movk	x8, #0xd000, lsl #48
1018c604c:     	str	x20, [sp, #-0x10]!
1018c6050:     	mov	x0, #0x6f43             ; =28483
1018c6054:     	movk	x0, #0x6970, lsl #16
1018c6058:     	movk	x0, #0x6465, lsl #32
1018c605c:     	movk	x0, #0x4920, lsl #48
1018c6060:     	mov	x1, #0x616d             ; =24941
1018c6064:     	movk	x1, #0x6567, lsl #16
1018c6068:     	movk	x1, #0xec00, lsl #48
1018c606c:     	orr	x7, x8, #0x20
1018c6070:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c6074:     	ldr	x26, [x21]
1018c6078:     	ldrb	w8, [x21, #0x8]
1018c607c:     	cmp	w8, #0x1
1018c6080:     	b.ne	0x1018c85d8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c38>
1018c6084:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c6088:     	ldr	x0, [x8, #0xc28]
1018c608c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6090:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6094:     	mov	x29, x29
1018c6098:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c609c:     	mov	x19, x0
1018c60a0:     	cmp	x26, #0x1
1018c60a4:     	b.le	0x1018c8934 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83f94>
1018c60a8:     	cmp	x26, #0x2
1018c60ac:     	b.eq	0x1018c8bec <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8424c>
1018c60b0:     	cmp	x26, #0x3
1018c60b4:     	b.ne	0x1018c8c28 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84288>
1018c60b8:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c60bc:     	add	x8, x8, #0xa00
1018c60c0:     	sub	x8, x8, #0x20
1018c60c4:     	adrp	x9, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c60c8:     	add	x9, x9, #0xa60
1018c60cc:     	sub	x9, x9, #0x20
1018c60d0:     	orr	x9, x9, #0x8000000000000000
1018c60d4:     	mov	w10, #0x2a              ; =42
1018c60d8:     	mov	x11, #0x10              ; =16
1018c60dc:     	movk	x11, #0xd000, lsl #48
1018c60e0:     	str	x9, [sp, #-0x10]!
1018c60e4:     	orr	x0, x11, #0x40
1018c60e8:     	orr	x1, x8, #0x8000000000000000
1018c60ec:     	orr	x7, x11, x10
1018c60f0:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c60f4:     	mov	x26, x28
1018c60f8:     	ldr	x20, [x28, #0x20]
1018c60fc:     	mov	x0, x24
1018c6100:     	mov	x1, x21
1018c6104:     	ldur	x22, [x29, #-0x70]
1018c6108:     	mov	x2, x22
1018c610c:     	blr	x20
1018c6110:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c6114:     	add	x8, x8, #0xf90
1018c6118:     	sub	x8, x8, #0x20
1018c611c:     	orr	x21, x8, #0x8000000000000000
1018c6120:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c6124:     	ldr	x0, [x8, #0xc28]
1018c6128:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c612c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6130:     	mov	x29, x29
1018c6134:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6138:     	mov	x19, x0
1018c613c:     	mov	x8, #0x10               ; =16
1018c6140:     	movk	x8, #0xd000, lsl #48
1018c6144:     	str	x21, [sp, #-0x10]!
1018c6148:     	mov	x0, #0x6f43             ; =28483
1018c614c:     	movk	x0, #0x6970, lsl #16
1018c6150:     	movk	x0, #0x6465, lsl #32
1018c6154:     	movk	x0, #0x4e20, lsl #48
1018c6158:     	mov	x1, #0x746f             ; =29807
1018c615c:     	movk	x1, #0x2065, lsl #16
1018c6160:     	movk	x1, #0x5255, lsl #32
1018c6164:     	movk	x1, #0xef4c, lsl #48
1018c6168:     	add	x7, x8, #0x32
1018c616c:     	b	0x1018c6a48 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf820a8>
1018c6170:     	ldp	x19, x21, [x21]
1018c6174:     	mov	x8, #-0x2000000000000000 ; =-2305843009213693952
1018c6178:     	stp	xzr, x8, [x29, #-0x60]
1018c617c:     	sub	x20, x29, #0x60
1018c6180:     	mov	w0, #0x21               ; =33
1018c6184:     	bl	0x1035a9fac <_xmlXPathRegisterNs+0x1035a9fac>
1018c6188:     	ldur	x0, [x29, #-0x58]
1018c618c:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c6190:     	mov	x8, #0x6553             ; =25939
1018c6194:     	movk	x8, #0x7261, lsl #16
1018c6198:     	movk	x8, #0x6863, lsl #32
1018c619c:     	movk	x8, #0x20, lsl #48
1018c61a0:     	mov	x9, #-0x1900000000000000 ; =-1801439850948198400
1018c61a4:     	stp	x8, x9, [x29, #-0x60]
1018c61a8:     	mov	x0, x19
1018c61ac:     	mov	x1, x21
1018c61b0:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018c61b4:     	mov	x0, x21
1018c61b8:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c61bc:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c61c0:     	add	x8, x8, #0xc50
1018c61c4:     	sub	x8, x8, #0x20
1018c61c8:     	mov	x9, #0x10               ; =16
1018c61cc:     	movk	x9, #0xd000, lsl #48
1018c61d0:     	orr	x0, x9, #0x8
1018c61d4:     	orr	x1, x8, #0x8000000000000000
1018c61d8:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018c61dc:     	mov	x20, #0x0               ; =0
1018c61e0:     	mov	x23, #0x0               ; =0
1018c61e4:     	mov	x24, #0x0               ; =0
1018c61e8:     	mov	w8, #0x0                ; =0
1018c61ec:     	mov	x26, #0x0               ; =0
1018c61f0:     	mov	x22, #0x0               ; =0
1018c61f4:     	ldp	x25, x27, [x29, #-0x60]
1018c61f8:     	b	0x1018c867c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83cdc>
1018c61fc:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c6200:     	add	x8, x8, #0x110
1018c6204:     	sub	x20, x8, #0x20
1018c6208:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c620c:     	add	x8, x8, #0x60
1018c6210:     	sub	x8, x8, #0x20
1018c6214:     	orr	x21, x8, #0x8000000000000000
1018c6218:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c621c:     	ldr	x0, [x8, #0xc28]
1018c6220:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6224:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6228:     	mov	x29, x29
1018c622c:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6230:     	mov	x19, x0
1018c6234:     	mov	x8, #0x10               ; =16
1018c6238:     	movk	x8, #0xd000, lsl #48
1018c623c:     	str	x21, [sp, #-0x10]!
1018c6240:     	orr	x1, x20, #0x8000000000000000
1018c6244:     	add	x7, x8, #0x52
1018c6248:     	b	0x1018c8630 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c90>
1018c624c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c6250:     	add	x8, x8, #0xda0
1018c6254:     	sub	x8, x8, #0x20
1018c6258:     	orr	x20, x8, #0x8000000000000000
1018c625c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c6260:     	add	x8, x8, #0xdc0
1018c6264:     	sub	x8, x8, #0x20
1018c6268:     	orr	x21, x8, #0x8000000000000000
1018c626c:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c6270:     	ldr	x0, [x8, #0xc28]
1018c6274:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6278:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c627c:     	mov	x29, x29
1018c6280:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6284:     	mov	x19, x0
1018c6288:     	mov	x8, #0x10               ; =16
1018c628c:     	movk	x8, #0xd000, lsl #48
1018c6290:     	str	x21, [sp, #-0x10]!
1018c6294:     	mov	x0, #0x6146             ; =24902
1018c6298:     	movk	x0, #0x6c69, lsl #16
1018c629c:     	movk	x0, #0x6465, lsl #32
1018c62a0:     	movk	x0, #0x7420, lsl #48
1018c62a4:     	mov	x1, #0x206f             ; =8303
1018c62a8:     	movk	x1, #0x6153, lsl #16
1018c62ac:     	movk	x1, #0x6576, lsl #32
1018c62b0:     	movk	x1, #0xee00, lsl #48
1018c62b4:     	add	x7, x8, #0x19
1018c62b8:     	mov	x2, #0x0                ; =0
1018c62bc:     	mov	x3, #0x0                ; =0
1018c62c0:     	mov	x4, x19
1018c62c4:     	mov	x5, #0x0                ; =0
1018c62c8:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c62cc:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c62d0:     	add	sp, sp, #0x10
1018c62d4:     	mov	x25, x0
1018c62d8:     	mov	x27, x1
1018c62dc:     	mov	x0, x19
1018c62e0:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c62e4:     	mov	x23, #0x0               ; =0
1018c62e8:     	mov	x24, #0x0               ; =0
1018c62ec:     	mov	w8, #0x0                ; =0
1018c62f0:     	and	x19, x25, #0xffffffffffffff00
1018c62f4:     	mov	x22, #-0x3000000000000000 ; =-3458764513820540928
1018c62f8:     	adrp	x28, 0x104167000 <_xmlXPathRegisterNs+0x104167000>
1018c62fc:     	ldr	x28, [x28, #0x650]
1018c6300:     	mov	w26, #0x12              ; =18
1018c6304:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c6308:     	mov	x20, #0x10              ; =16
1018c630c:     	movk	x20, #0xd000, lsl #48
1018c6310:     	ldrb	w8, [x21]
1018c6314:     	cmp	w8, #0x1
1018c6318:     	b.ne	0x1018c85ec <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c4c>
1018c631c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c6320:     	add	x8, x8, #0x130
1018c6324:     	sub	x8, x8, #0x20
1018c6328:     	orr	x21, x8, #0x8000000000000000
1018c632c:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c6330:     	ldr	x0, [x8, #0xc28]
1018c6334:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6338:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c633c:     	mov	x29, x29
1018c6340:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6344:     	mov	x19, x0
1018c6348:     	str	x21, [sp, #-0x10]!
1018c634c:     	mov	x0, #0x694c             ; =26956
1018c6350:     	movk	x0, #0x6b6e, lsl #16
1018c6354:     	movk	x0, #0x6320, lsl #32
1018c6358:     	movk	x0, #0x706f, lsl #48
1018c635c:     	mov	x1, #0x6569             ; =25961
1018c6360:     	movk	x1, #0x2164, lsl #16
1018c6364:     	movk	x1, #0xec00, lsl #48
1018c6368:     	add	x7, x20, #0x26
1018c636c:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c6370:     	ldp	x20, x24, [x21]
1018c6374:     	ldp	x23, x22, [x21, #0x10]
1018c6378:     	ldrb	w8, [x21, #0x20]
1018c637c:     	cmp	w8, #0x1
1018c6380:     	b.le	0x1018c877c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ddc>
1018c6384:     	cmp	w8, #0x2
1018c6388:     	b.eq	0x1018c8894 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ef4>
1018c638c:     	cmp	w8, #0x3
1018c6390:     	b.ne	0x1018c89ac <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8400c>
1018c6394:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c6398:     	add	x8, x8, #0xab0
1018c639c:     	sub	x21, x8, #0x20
1018c63a0:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c63a4:     	add	x8, x8, #0xb20
1018c63a8:     	sub	x8, x8, #0x20
1018c63ac:     	orr	x25, x8, #0x8000000000000000
1018c63b0:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c63b4:     	ldr	x0, [x8, #0xc28]
1018c63b8:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c63bc:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c63c0:     	mov	x29, x29
1018c63c4:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c63c8:     	mov	x19, x0
1018c63cc:     	mov	w8, #0x25               ; =37
1018c63d0:     	mov	x9, #0x10               ; =16
1018c63d4:     	movk	x9, #0xd000, lsl #48
1018c63d8:     	str	x25, [sp, #-0x10]!
1018c63dc:     	add	x0, x9, #0x5b
1018c63e0:     	orr	x1, x21, #0x8000000000000000
1018c63e4:     	orr	x7, x9, x8
1018c63e8:     	mov	x2, #0x0                ; =0
1018c63ec:     	mov	x3, #0x0                ; =0
1018c63f0:     	mov	x4, x19
1018c63f4:     	mov	x5, #0x0                ; =0
1018c63f8:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c63fc:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c6400:     	add	sp, sp, #0x10
1018c6404:     	mov	x25, x0
1018c6408:     	mov	x27, x1
1018c640c:     	mov	x0, x19
1018c6410:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c6414:     	mov	x0, x20
1018c6418:     	mov	x1, x24
1018c641c:     	mov	x2, x23
1018c6420:     	mov	x3, x22
1018c6424:     	mov	w4, #0x3                ; =3
1018c6428:     	bl	0x10008970c <__text+0x865d4>
1018c642c:     	b	0x1018c8664 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83cc4>
1018c6430:     	ldp	x22, x23, [x21]
1018c6434:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c6438:     	add	x8, x8, #0x1e0
1018c643c:     	sub	x20, x8, #0x20
1018c6440:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c6444:     	add	x8, x8, #0x200
1018c6448:     	sub	x8, x8, #0x20
1018c644c:     	orr	x21, x8, #0x8000000000000000
1018c6450:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c6454:     	ldr	x0, [x8, #0xc28]
1018c6458:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c645c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6460:     	mov	x29, x29
1018c6464:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6468:     	mov	x19, x0
1018c646c:     	mov	w8, #0x9                ; =9
1018c6470:     	mov	x9, #0x12               ; =18
1018c6474:     	movk	x9, #0x1000, lsl #48
1018c6478:     	mov	x10, #0x10              ; =16
1018c647c:     	movk	x10, #0xd000, lsl #48
1018c6480:     	str	x21, [sp, #-0x10]!
1018c6484:     	orr	x0, x9, x8
1018c6488:     	orr	x1, x20, #0x8000000000000000
1018c648c:     	add	x7, x10, #0x31
1018c6490:     	b	0x1018c6b54 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf821b4>
1018c6494:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c6498:     	add	x8, x8, #0x30
1018c649c:     	sub	x20, x8, #0x20
1018c64a0:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c64a4:     	add	x8, x8, #0x60
1018c64a8:     	sub	x8, x8, #0x20
1018c64ac:     	orr	x21, x8, #0x8000000000000000
1018c64b0:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c64b4:     	ldr	x0, [x8, #0xc28]
1018c64b8:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c64bc:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c64c0:     	mov	x29, x29
1018c64c4:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c64c8:     	mov	x19, x0
1018c64cc:     	mov	x8, #0x10               ; =16
1018c64d0:     	movk	x8, #0xd000, lsl #48
1018c64d4:     	str	x21, [sp, #-0x10]!
1018c64d8:     	add	x0, x8, #0x1a
1018c64dc:     	orr	x1, x20, #0x8000000000000000
1018c64e0:     	add	x7, x8, #0x52
1018c64e4:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c64e8:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c64ec:     	add	x8, x8, #0x670
1018c64f0:     	sub	x20, x8, #0x20
1018c64f4:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c64f8:     	add	x8, x8, #0x640
1018c64fc:     	sub	x8, x8, #0x20
1018c6500:     	orr	x21, x8, #0x8000000000000000
1018c6504:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c6508:     	ldr	x0, [x8, #0xc28]
1018c650c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6510:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6514:     	mov	x29, x29
1018c6518:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c651c:     	mov	x19, x0
1018c6520:     	mov	x8, #0x10               ; =16
1018c6524:     	movk	x8, #0xd000, lsl #48
1018c6528:     	str	x21, [sp, #-0x10]!
1018c652c:     	add	x0, x8, #0x1b
1018c6530:     	b	0x1018c7040 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf826a0>
1018c6534:     	mov	x20, #0x636f            ; =25455
1018c6538:     	movk	x20, #0xea00, lsl #48
1018c653c:     	mov	x26, x28
1018c6540:     	ldr	x8, [x28, #0x20]
1018c6544:     	mov	x0, x24
1018c6548:     	mov	x1, x21
1018c654c:     	ldur	x22, [x29, #-0x70]
1018c6550:     	mov	x2, x22
1018c6554:     	blr	x8
1018c6558:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c655c:     	add	x8, x8, #0xee0
1018c6560:     	sub	x8, x8, #0x20
1018c6564:     	orr	x21, x8, #0x8000000000000000
1018c6568:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c656c:     	ldr	x0, [x8, #0xc28]
1018c6570:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6574:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6578:     	mov	x29, x29
1018c657c:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6580:     	mov	x19, x0
1018c6584:     	mov	w8, #0x25               ; =37
1018c6588:     	mov	x9, #0x10               ; =16
1018c658c:     	movk	x9, #0xd000, lsl #48
1018c6590:     	str	x21, [sp, #-0x10]!
1018c6594:     	mov	x0, #0x6f43             ; =28483
1018c6598:     	movk	x0, #0x6970, lsl #16
1018c659c:     	movk	x0, #0x6465, lsl #32
1018c65a0:     	movk	x0, #0x4620, lsl #48
1018c65a4:     	mov	x1, #0x6c69             ; =27753
1018c65a8:     	movk	x1, #0x65, lsl #16
1018c65ac:     	movk	x1, #0xeb00, lsl #48
1018c65b0:     	orr	x7, x9, x8
1018c65b4:     	mov	x2, #0x0                ; =0
1018c65b8:     	mov	x3, #0x0                ; =0
1018c65bc:     	mov	x4, x19
1018c65c0:     	mov	x5, #0x0                ; =0
1018c65c4:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c65c8:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c65cc:     	add	sp, sp, #0x10
1018c65d0:     	mov	x25, x0
1018c65d4:     	mov	x27, x1
1018c65d8:     	mov	x0, x19
1018c65dc:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c65e0:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c65e4:     	add	x0, x0, #0x590
1018c65e8:     	adrp	x1, 0x10373c000 <_xmlXPathRegisterNs+0x10373c000>
1018c65ec:     	add	x1, x1, #0xaf8
1018c65f0:     	bl	0x100005134 <__text+0x1ffc>
1018c65f4:     	mov	w1, #0x58               ; =88
1018c65f8:     	mov	w2, #0x7                ; =7
1018c65fc:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c6600:     	mov	x28, x0
1018c6604:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018c6608:     	ldr	q0, [x8, #0xf20]
1018c660c:     	stur	q0, [x29, #-0x80]
1018c6610:     	str	q0, [x0, #0x10]
1018c6614:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c6618:     	add	x0, x0, #0x598
1018c661c:     	adrp	x1, 0x10373c000 <_xmlXPathRegisterNs+0x10373c000>
1018c6620:     	add	x1, x1, #0xb00
1018c6624:     	bl	0x100005134 <__text+0x1ffc>
1018c6628:     	ldr	x8, [x26, #0x48]
1018c662c:     	ldrb	w9, [x26, #0x50]
1018c6630:     	add	x10, x9, #0x20
1018c6634:     	bic	x21, x10, x9
1018c6638:     	add	x1, x21, x8
1018c663c:     	orr	x2, x9, #0x7
1018c6640:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c6644:     	mov	x19, x0
1018c6648:     	ldur	q0, [x29, #-0x80]
1018c664c:     	str	q0, [x0, #0x10]
1018c6650:     	ldr	x8, [x26, #0x10]
1018c6654:     	add	x0, x0, x21
1018c6658:     	mov	x1, x24
1018c665c:     	mov	x2, x22
1018c6660:     	blr	x8
1018c6664:     	str	x19, [x28, #0x20]
1018c6668:     	movi.2d	v0, #0000000000000000
1018c666c:     	stur	q0, [x28, #0x28]
1018c6670:     	stur	q0, [x28, #0x38]
1018c6674:     	stur	q0, [x28, #0x41]
1018c6678:     	ldr	x8, [x26, #0x8]
1018c667c:     	mov	x0, x24
1018c6680:     	mov	x1, x22
1018c6684:     	blr	x8
1018c6688:     	mov	x23, #0x0               ; =0
1018c668c:     	mov	x24, #0x0               ; =0
1018c6690:     	mov	w8, #0x0                ; =0
1018c6694:     	and	x19, x25, #0xffffffffffffff00
1018c6698:     	mov	x22, #0x6f00            ; =28416
1018c669c:     	movk	x22, #0x2e63, lsl #16
1018c66a0:     	movk	x22, #0x6e6f, lsl #32
1018c66a4:     	movk	x22, #0x642e, lsl #48
1018c66a8:     	mov	w26, #0x64              ; =100
1018c66ac:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c66b0:     	mov	x26, x28
1018c66b4:     	ldr	x8, [x28, #0x20]
1018c66b8:     	stur	x24, [x29, #-0xa8]
1018c66bc:     	mov	x0, x24
1018c66c0:     	mov	x1, x21
1018c66c4:     	ldur	x2, [x29, #-0x70]
1018c66c8:     	blr	x8
1018c66cc:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c66d0:     	add	x8, x8, #0x3c0
1018c66d4:     	sub	x8, x8, #0x20
1018c66d8:     	orr	x20, x8, #0x8000000000000000
1018c66dc:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c66e0:     	add	x8, x8, #0x3e0
1018c66e4:     	sub	x8, x8, #0x20
1018c66e8:     	orr	x22, x8, #0x8000000000000000
1018c66ec:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c66f0:     	ldr	x0, [x8, #0xc28]
1018c66f4:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c66f8:     	mov	x19, x0
1018c66fc:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6700:     	mov	x29, x29
1018c6704:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6708:     	mov	x21, x0
1018c670c:     	mov	x23, #0x10              ; =16
1018c6710:     	movk	x23, #0xd000, lsl #48
1018c6714:     	str	x22, [sp, #-0x10]!
1018c6718:     	mov	x0, #0x6f43             ; =28483
1018c671c:     	movk	x0, #0x6970, lsl #16
1018c6720:     	movk	x0, #0x6465, lsl #32
1018c6724:     	movk	x0, #0x4c20, lsl #48
1018c6728:     	mov	x1, #0x6e69             ; =28265
1018c672c:     	movk	x1, #0x6b, lsl #16
1018c6730:     	movk	x1, #0xeb00, lsl #48
1018c6734:     	add	x7, x23, #0x3b
1018c6738:     	mov	x2, #0x0                ; =0
1018c673c:     	mov	x3, #0x0                ; =0
1018c6740:     	mov	x4, x21
1018c6744:     	mov	x5, #0x0                ; =0
1018c6748:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c674c:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c6750:     	add	sp, sp, #0x10
1018c6754:     	mov	x25, x0
1018c6758:     	mov	x27, x1
1018c675c:     	mov	x0, x21
1018c6760:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c6764:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c6768:     	add	x8, x8, #0x430
1018c676c:     	sub	x8, x8, #0x20
1018c6770:     	orr	x21, x8, #0x8000000000000000
1018c6774:     	mov	x0, x19
1018c6778:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c677c:     	mov	x29, x29
1018c6780:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6784:     	mov	x19, x0
1018c6788:     	mov	x8, #0x636f             ; =25455
1018c678c:     	movk	x8, #0xea00, lsl #48
1018c6790:     	str	x21, [sp, #-0x10]!
1018c6794:     	mov	x0, #0x6957             ; =26967
1018c6798:     	movk	x0, #0x6874, lsl #16
1018c679c:     	movk	x0, #0x5120, lsl #32
1018c67a0:     	movk	x0, #0x6f75, lsl #48
1018c67a4:     	add	x1, x8, #0x205
1018c67a8:     	add	x7, x23, #0x36
1018c67ac:     	mov	x2, #0x0                ; =0
1018c67b0:     	mov	x3, #0x0                ; =0
1018c67b4:     	mov	x4, x19
1018c67b8:     	mov	x5, #0x0                ; =0
1018c67bc:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c67c0:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c67c4:     	add	sp, sp, #0x10
1018c67c8:     	mov	x23, x0
1018c67cc:     	mov	x24, x1
1018c67d0:     	mov	x0, x19
1018c67d4:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c67d8:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c67dc:     	add	x0, x0, #0x590
1018c67e0:     	adrp	x1, 0x10373c000 <_xmlXPathRegisterNs+0x10373c000>
1018c67e4:     	add	x1, x1, #0xaf8
1018c67e8:     	bl	0x100005134 <__text+0x1ffc>
1018c67ec:     	mov	w1, #0x58               ; =88
1018c67f0:     	mov	w2, #0x7                ; =7
1018c67f4:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c67f8:     	mov	x28, x0
1018c67fc:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018c6800:     	ldr	q0, [x8, #0xf20]
1018c6804:     	stur	q0, [x29, #-0x80]
1018c6808:     	str	q0, [x0, #0x10]
1018c680c:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c6810:     	add	x0, x0, #0x598
1018c6814:     	adrp	x1, 0x10373c000 <_xmlXPathRegisterNs+0x10373c000>
1018c6818:     	add	x1, x1, #0xb00
1018c681c:     	bl	0x100005134 <__text+0x1ffc>
1018c6820:     	ldr	x8, [x26, #0x48]
1018c6824:     	ldrb	w9, [x26, #0x50]
1018c6828:     	add	x10, x9, #0x20
1018c682c:     	bic	x21, x10, x9
1018c6830:     	add	x1, x21, x8
1018c6834:     	orr	x2, x9, #0x7
1018c6838:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c683c:     	mov	x19, x0
1018c6840:     	ldur	q0, [x29, #-0x80]
1018c6844:     	str	q0, [x0, #0x10]
1018c6848:     	ldr	x8, [x26, #0x10]
1018c684c:     	add	x0, x0, x21
1018c6850:     	ldur	x21, [x29, #-0xa8]
1018c6854:     	mov	x1, x21
1018c6858:     	ldur	x22, [x29, #-0x70]
1018c685c:     	mov	x2, x22
1018c6860:     	blr	x8
1018c6864:     	str	x19, [x28, #0x20]
1018c6868:     	movi.2d	v0, #0000000000000000
1018c686c:     	stur	q0, [x28, #0x28]
1018c6870:     	stur	q0, [x28, #0x38]
1018c6874:     	stur	q0, [x28, #0x41]
1018c6878:     	ldr	x8, [x26, #0x8]
1018c687c:     	mov	x0, x21
1018c6880:     	mov	x1, x22
1018c6884:     	blr	x8
1018c6888:     	mov	w8, #0x0                ; =0
1018c688c:     	and	x19, x25, #0xffffffffffffff00
1018c6890:     	mov	x22, #-0x3000000000000000 ; =-3458764513820540928
1018c6894:     	mov	w26, #0x11              ; =17
1018c6898:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c689c:     	ldp	x0, x19, [x21]
1018c68a0:     	mov	x8, #0x6f43             ; =28483
1018c68a4:     	movk	x8, #0x6970, lsl #16
1018c68a8:     	movk	x8, #0x6465, lsl #32
1018c68ac:     	movk	x8, #0x20, lsl #48
1018c68b0:     	mov	x9, #-0x1900000000000000 ; =-1801439850948198400
1018c68b4:     	stp	x8, x9, [x29, #-0x60]
1018c68b8:     	sub	x20, x29, #0x60
1018c68bc:     	mov	x1, x19
1018c68c0:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018c68c4:     	mov	x0, x19
1018c68c8:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c68cc:     	mov	w0, #0x5520             ; =21792
1018c68d0:     	movk	w0, #0x4c52, lsl #16
1018c68d4:     	mov	x1, #-0x1c00000000000000 ; =-2017612633061982208
1018c68d8:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018c68dc:     	ldp	x19, x20, [x29, #-0x60]
1018c68e0:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c68e4:     	add	x8, x8, #0xdf0
1018c68e8:     	sub	x8, x8, #0x20
1018c68ec:     	orr	x22, x8, #0x8000000000000000
1018c68f0:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c68f4:     	ldr	x0, [x8, #0xc28]
1018c68f8:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c68fc:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6900:     	mov	x29, x29
1018c6904:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6908:     	mov	x21, x0
1018c690c:     	mov	x8, #0x10               ; =16
1018c6910:     	movk	x8, #0xd000, lsl #48
1018c6914:     	str	x22, [sp, #-0x10]!
1018c6918:     	add	x7, x8, #0x1d
1018c691c:     	b	0x1018c859c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83bfc>
1018c6920:     	mov	x26, x28
1018c6924:     	ldr	x20, [x28, #0x20]
1018c6928:     	mov	x0, x24
1018c692c:     	mov	x1, x21
1018c6930:     	ldur	x22, [x29, #-0x70]
1018c6934:     	mov	x2, x22
1018c6938:     	blr	x20
1018c693c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c6940:     	add	x8, x8, #0xd70
1018c6944:     	sub	x8, x8, #0x20
1018c6948:     	orr	x21, x8, #0x8000000000000000
1018c694c:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c6950:     	ldr	x0, [x8, #0xc28]
1018c6954:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6958:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c695c:     	mov	x29, x29
1018c6960:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6964:     	mov	x19, x0
1018c6968:     	mov	x8, #0x10               ; =16
1018c696c:     	movk	x8, #0xd000, lsl #48
1018c6970:     	str	x21, [sp, #-0x10]!
1018c6974:     	mov	x0, #0x6f43             ; =28483
1018c6978:     	movk	x0, #0x6970, lsl #16
1018c697c:     	movk	x0, #0x6465, lsl #32
1018c6980:     	movk	x0, #0x4620, lsl #48
1018c6984:     	mov	x1, #0x6c69             ; =27753
1018c6988:     	movk	x1, #0x65, lsl #16
1018c698c:     	movk	x1, #0xeb00, lsl #48
1018c6990:     	add	x7, x8, #0x1a
1018c6994:     	b	0x1018c6a48 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf820a8>
1018c6998:     	adrp	x1, 0x1018ca000 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf85660>
1018c699c:     	add	x1, x1, #0x1ac
1018c69a0:     	mov	x0, x21
1018c69a4:     	bl	0x100008314 <__text+0x51dc>
1018c69a8:     	mov	x20, #0x0               ; =0
1018c69ac:     	mov	x27, #0x0               ; =0
1018c69b0:     	mov	x23, #0x0               ; =0
1018c69b4:     	mov	x24, #0x0               ; =0
1018c69b8:     	mov	x28, #0x0               ; =0
1018c69bc:     	mov	x25, #0x0               ; =0
1018c69c0:     	mov	x19, #0x0               ; =0
1018c69c4:     	mov	x26, #0x0               ; =0
1018c69c8:     	mov	x22, #0x0               ; =0
1018c69cc:     	mov	w8, #0x5                ; =5
1018c69d0:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c69d4:     	mov	x26, x28
1018c69d8:     	ldr	x20, [x28, #0x20]
1018c69dc:     	mov	x0, x24
1018c69e0:     	mov	x1, x21
1018c69e4:     	ldur	x22, [x29, #-0x70]
1018c69e8:     	mov	x2, x22
1018c69ec:     	blr	x20
1018c69f0:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c69f4:     	add	x8, x8, #0xea0
1018c69f8:     	sub	x8, x8, #0x20
1018c69fc:     	orr	x21, x8, #0x8000000000000000
1018c6a00:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c6a04:     	ldr	x0, [x8, #0xc28]
1018c6a08:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6a0c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6a10:     	mov	x29, x29
1018c6a14:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6a18:     	mov	x19, x0
1018c6a1c:     	mov	w8, #0x24               ; =36
1018c6a20:     	mov	x9, #0x10               ; =16
1018c6a24:     	movk	x9, #0xd000, lsl #48
1018c6a28:     	str	x21, [sp, #-0x10]!
1018c6a2c:     	mov	x0, #0x6f43             ; =28483
1018c6a30:     	movk	x0, #0x6970, lsl #16
1018c6a34:     	movk	x0, #0x6465, lsl #32
1018c6a38:     	movk	x0, #0x5520, lsl #48
1018c6a3c:     	orr	x7, x9, x8
1018c6a40:     	mov	x1, #0x4c52             ; =19538
1018c6a44:     	movk	x1, #0xea00, lsl #48
1018c6a48:     	mov	x2, #0x0                ; =0
1018c6a4c:     	mov	x3, #0x0                ; =0
1018c6a50:     	mov	x4, x19
1018c6a54:     	mov	x5, #0x0                ; =0
1018c6a58:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c6a5c:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c6a60:     	add	sp, sp, #0x10
1018c6a64:     	mov	x25, x0
1018c6a68:     	mov	x27, x1
1018c6a6c:     	mov	x0, x19
1018c6a70:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c6a74:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c6a78:     	add	x0, x0, #0x590
1018c6a7c:     	adrp	x1, 0x10373c000 <_xmlXPathRegisterNs+0x10373c000>
1018c6a80:     	add	x1, x1, #0xaf8
1018c6a84:     	bl	0x100005134 <__text+0x1ffc>
1018c6a88:     	mov	w1, #0x58               ; =88
1018c6a8c:     	mov	w2, #0x7                ; =7
1018c6a90:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c6a94:     	mov	x28, x0
1018c6a98:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018c6a9c:     	ldr	q0, [x8, #0xf20]
1018c6aa0:     	stur	q0, [x29, #-0x80]
1018c6aa4:     	str	q0, [x0, #0x10]
1018c6aa8:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c6aac:     	add	x0, x0, #0x598
1018c6ab0:     	adrp	x1, 0x10373c000 <_xmlXPathRegisterNs+0x10373c000>
1018c6ab4:     	add	x1, x1, #0xb00
1018c6ab8:     	bl	0x100005134 <__text+0x1ffc>
1018c6abc:     	ldr	x8, [x26, #0x48]
1018c6ac0:     	ldrb	w9, [x26, #0x50]
1018c6ac4:     	add	x10, x9, #0x20
1018c6ac8:     	bic	x21, x10, x9
1018c6acc:     	add	x1, x21, x8
1018c6ad0:     	orr	x2, x9, #0x7
1018c6ad4:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c6ad8:     	mov	x19, x0
1018c6adc:     	ldur	q0, [x29, #-0x80]
1018c6ae0:     	str	q0, [x0, #0x10]
1018c6ae4:     	add	x0, x0, x21
1018c6ae8:     	mov	x1, x24
1018c6aec:     	mov	x2, x22
1018c6af0:     	b	0x1018c78f0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf82f50>
1018c6af4:     	ldp	x22, x23, [x21]
1018c6af8:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c6afc:     	add	x8, x8, #0x250
1018c6b00:     	sub	x20, x8, #0x20
1018c6b04:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c6b08:     	add	x8, x8, #0x270
1018c6b0c:     	sub	x8, x8, #0x20
1018c6b10:     	orr	x21, x8, #0x8000000000000000
1018c6b14:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c6b18:     	ldr	x0, [x8, #0xc28]
1018c6b1c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6b20:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6b24:     	mov	x29, x29
1018c6b28:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6b2c:     	mov	x19, x0
1018c6b30:     	mov	x8, #0x12               ; =18
1018c6b34:     	movk	x8, #0x1000, lsl #48
1018c6b38:     	mov	w9, #0x2d               ; =45
1018c6b3c:     	mov	x10, #0x10              ; =16
1018c6b40:     	movk	x10, #0xd000, lsl #48
1018c6b44:     	str	x21, [sp, #-0x10]!
1018c6b48:     	orr	x0, x8, #0x4
1018c6b4c:     	orr	x1, x20, #0x8000000000000000
1018c6b50:     	orr	x7, x10, x9
1018c6b54:     	mov	x2, #0x0                ; =0
1018c6b58:     	mov	x3, #0x0                ; =0
1018c6b5c:     	mov	x4, x19
1018c6b60:     	mov	x5, #0x0                ; =0
1018c6b64:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c6b68:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c6b6c:     	add	sp, sp, #0x10
1018c6b70:     	mov	x20, x0
1018c6b74:     	mov	x21, x1
1018c6b78:     	mov	x0, x19
1018c6b7c:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c6b80:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c6b84:     	add	x0, x0, #0x580
1018c6b88:     	adrp	x1, 0x10373d000 <_xmlXPathRegisterNs+0x10373d000>
1018c6b8c:     	add	x1, x1, #0x1f0
1018c6b90:     	bl	0x100005134 <__text+0x1ffc>
1018c6b94:     	mov	w1, #0x48               ; =72
1018c6b98:     	mov	w2, #0x7                ; =7
1018c6b9c:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c6ba0:     	mov	x19, x0
1018c6ba4:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018c6ba8:     	ldr	q0, [x8, #0xf20]
1018c6bac:     	str	q0, [x0, #0x10]
1018c6bb0:     	adrp	x8, 0x104164000 <_xmlXPathRegisterNs+0x104164000>
1018c6bb4:     	ldr	x8, [x8, #0xe78]
1018c6bb8:     	str	x8, [x0, #0x38]
1018c6bbc:     	bl	0x1018c8f28 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84588>
1018c6bc0:     	str	x0, [x19, #0x40]
1018c6bc4:     	stp	x22, x23, [x19, #0x20]
1018c6bc8:     	mov	x0, x20
1018c6bcc:     	mov	x1, x21
1018c6bd0:     	mov	x2, x19
1018c6bd4:     	b	0x1018c7a28 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83088>
1018c6bd8:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c6bdc:     	add	x8, x8, #0x6a0
1018c6be0:     	sub	x20, x8, #0x20
1018c6be4:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c6be8:     	add	x8, x8, #0x6c0
1018c6bec:     	sub	x8, x8, #0x20
1018c6bf0:     	orr	x21, x8, #0x8000000000000000
1018c6bf4:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c6bf8:     	ldr	x0, [x8, #0xc28]
1018c6bfc:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6c00:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6c04:     	mov	x29, x29
1018c6c08:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6c0c:     	mov	x19, x0
1018c6c10:     	mov	w8, #0x25               ; =37
1018c6c14:     	mov	x9, #0x10               ; =16
1018c6c18:     	movk	x9, #0xd000, lsl #48
1018c6c1c:     	str	x21, [sp, #-0x10]!
1018c6c20:     	orr	x1, x20, #0x8000000000000000
1018c6c24:     	orr	x7, x9, x8
1018c6c28:     	mov	x0, #0x12               ; =18
1018c6c2c:     	movk	x0, #0x1000, lsl #48
1018c6c30:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c6c34:     	ldr	x21, [x21]
1018c6c38:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c6c3c:     	add	x8, x8, #0xc0
1018c6c40:     	sub	x20, x8, #0x20
1018c6c44:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c6c48:     	add	x8, x8, #0xe0
1018c6c4c:     	sub	x8, x8, #0x20
1018c6c50:     	orr	x22, x8, #0x8000000000000000
1018c6c54:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c6c58:     	ldr	x0, [x8, #0xc28]
1018c6c5c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6c60:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6c64:     	mov	x29, x29
1018c6c68:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6c6c:     	mov	x19, x0
1018c6c70:     	mov	x8, #0x10               ; =16
1018c6c74:     	movk	x8, #0xd000, lsl #48
1018c6c78:     	str	x22, [sp, #-0x10]!
1018c6c7c:     	orr	x0, x8, #0x1
1018c6c80:     	orr	x1, x20, #0x8000000000000000
1018c6c84:     	add	x7, x8, #0x3a
1018c6c88:     	mov	x2, #0x0                ; =0
1018c6c8c:     	mov	x3, #0x0                ; =0
1018c6c90:     	mov	x4, x19
1018c6c94:     	mov	x5, #0x0                ; =0
1018c6c98:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c6c9c:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c6ca0:     	add	sp, sp, #0x10
1018c6ca4:     	mov	x25, x0
1018c6ca8:     	mov	x27, x1
1018c6cac:     	mov	x0, x19
1018c6cb0:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c6cb4:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c6cb8:     	add	x0, x0, #0x590
1018c6cbc:     	adrp	x1, 0x10373c000 <_xmlXPathRegisterNs+0x10373c000>
1018c6cc0:     	add	x1, x1, #0xaf8
1018c6cc4:     	bl	0x100005134 <__text+0x1ffc>
1018c6cc8:     	mov	w1, #0x58               ; =88
1018c6ccc:     	mov	w2, #0x7                ; =7
1018c6cd0:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c6cd4:     	mov	x28, x0
1018c6cd8:     	mov	x20, #0x0               ; =0
1018c6cdc:     	mov	x23, #0x0               ; =0
1018c6ce0:     	mov	x24, #0x0               ; =0
1018c6ce4:     	mov	w8, #0x0                ; =0
1018c6ce8:     	mov	x26, #0x0               ; =0
1018c6cec:     	mov	x22, #0x0               ; =0
1018c6cf0:     	adrp	x9, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018c6cf4:     	ldr	q0, [x9, #0xf20]
1018c6cf8:     	str	q0, [x0, #0x10]
1018c6cfc:     	str	x21, [x0, #0x20]
1018c6d00:     	b	0x1018c6d8c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf823ec>
1018c6d04:     	ldrb	w1, [x21]
1018c6d08:     	ldr	x19, [x21, #0x8]
1018c6d0c:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c6d10:     	add	x8, x8, #0x480
1018c6d14:     	sub	x8, x8, #0x20
1018c6d18:     	orr	x8, x8, #0x8000000000000000
1018c6d1c:     	mov	w9, #0x5                ; =5
1018c6d20:     	mov	x10, #0x10              ; =16
1018c6d24:     	movk	x10, #0xd000, lsl #48
1018c6d28:     	orr	x9, x10, x9
1018c6d2c:     	cmp	w1, #0x0
1018c6d30:     	csel	x26, x9, xzr, ne
1018c6d34:     	csel	x20, x8, xzr, ne
1018c6d38:     	mov	x0, x19
1018c6d3c:     	bl	0x1018c8f68 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf845c8>
1018c6d40:     	mov	x25, x0
1018c6d44:     	mov	x27, x1
1018c6d48:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c6d4c:     	add	x0, x0, #0x590
1018c6d50:     	adrp	x1, 0x10373c000 <_xmlXPathRegisterNs+0x10373c000>
1018c6d54:     	add	x1, x1, #0xaf8
1018c6d58:     	bl	0x100005134 <__text+0x1ffc>
1018c6d5c:     	mov	w1, #0x58               ; =88
1018c6d60:     	mov	w2, #0x7                ; =7
1018c6d64:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c6d68:     	mov	x28, x0
1018c6d6c:     	mov	x23, #0x0               ; =0
1018c6d70:     	mov	x24, #0x0               ; =0
1018c6d74:     	mov	w8, #0x0                ; =0
1018c6d78:     	adrp	x9, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018c6d7c:     	ldr	q0, [x9, #0xf20]
1018c6d80:     	str	q0, [x0, #0x10]
1018c6d84:     	str	x19, [x0, #0x20]
1018c6d88:     	and	x22, x26, #0xf000000000000000
1018c6d8c:     	movi.2d	v0, #0000000000000000
1018c6d90:     	stur	q0, [x0, #0x28]
1018c6d94:     	and	x19, x25, #0xffffffffffffff00
1018c6d98:     	stur	q0, [x0, #0x38]
1018c6d9c:     	stur	q0, [x0, #0x41]
1018c6da0:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c6da4:     	ldp	x20, x19, [x21]
1018c6da8:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c6dac:     	add	x8, x8, #0x460
1018c6db0:     	sub	x21, x8, #0x20
1018c6db4:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c6db8:     	add	x8, x8, #0x410
1018c6dbc:     	sub	x8, x8, #0x20
1018c6dc0:     	orr	x23, x8, #0x8000000000000000
1018c6dc4:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c6dc8:     	ldr	x0, [x8, #0xc28]
1018c6dcc:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6dd0:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6dd4:     	mov	x29, x29
1018c6dd8:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6ddc:     	mov	x22, x0
1018c6de0:     	mov	w8, #0xb                ; =11
1018c6de4:     	mov	x9, #0x10               ; =16
1018c6de8:     	movk	x9, #0xd000, lsl #48
1018c6dec:     	str	x23, [sp, #-0x10]!
1018c6df0:     	orr	x0, x9, x8
1018c6df4:     	orr	x1, x21, #0x8000000000000000
1018c6df8:     	add	x7, x9, #0x35
1018c6dfc:     	b	0x1018c797c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf82fdc>
1018c6e00:     	ldrb	w20, [x21]
1018c6e04:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c6e08:     	ldr	x0, [x8, #0xc28]
1018c6e0c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6e10:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6e14:     	mov	x29, x29
1018c6e18:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6e1c:     	mov	x19, x0
1018c6e20:     	cmp	w20, #0x1
1018c6e24:     	b.gt	0x1018c86d0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83d30>
1018c6e28:     	cbnz	w20, 0x1018c881c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83e7c>
1018c6e2c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c6e30:     	add	x8, x8, #0x4f0
1018c6e34:     	sub	x8, x8, #0x20
1018c6e38:     	adrp	x9, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c6e3c:     	add	x9, x9, #0x510
1018c6e40:     	sub	x9, x9, #0x20
1018c6e44:     	orr	x9, x9, #0x8000000000000000
1018c6e48:     	mov	w10, #0x9               ; =9
1018c6e4c:     	mov	x11, #0x12              ; =18
1018c6e50:     	movk	x11, #0x1000, lsl #48
1018c6e54:     	mov	w12, #0x2f              ; =47
1018c6e58:     	mov	x13, #0x10              ; =16
1018c6e5c:     	movk	x13, #0xd000, lsl #48
1018c6e60:     	str	x9, [sp, #-0x10]!
1018c6e64:     	orr	x0, x11, x10
1018c6e68:     	orr	x1, x8, #0x8000000000000000
1018c6e6c:     	orr	x7, x13, x12
1018c6e70:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c6e74:     	ldp	x0, x25, [x21, #0x8]
1018c6e78:     	ldr	x27, [x21, #0x18]
1018c6e7c:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c6e80:     	b	0x1018c8664 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83cc4>
1018c6e84:     	ldp	x22, x23, [x21]
1018c6e88:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c6e8c:     	add	x8, x8, #0x2b0
1018c6e90:     	sub	x20, x8, #0x20
1018c6e94:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c6e98:     	add	x8, x8, #0x2d0
1018c6e9c:     	sub	x8, x8, #0x20
1018c6ea0:     	orr	x21, x8, #0x8000000000000000
1018c6ea4:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c6ea8:     	ldr	x0, [x8, #0xc28]
1018c6eac:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6eb0:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6eb4:     	mov	x29, x29
1018c6eb8:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6ebc:     	mov	x19, x0
1018c6ec0:     	mov	w8, #0x2a               ; =42
1018c6ec4:     	mov	x9, #0x10               ; =16
1018c6ec8:     	movk	x9, #0xd000, lsl #48
1018c6ecc:     	str	x21, [sp, #-0x10]!
1018c6ed0:     	orr	x1, x20, #0x8000000000000000
1018c6ed4:     	orr	x7, x9, x8
1018c6ed8:     	mov	x0, #0x12               ; =18
1018c6edc:     	movk	x0, #0x1000, lsl #48
1018c6ee0:     	mov	x2, #0x0                ; =0
1018c6ee4:     	mov	x3, #0x0                ; =0
1018c6ee8:     	mov	x4, x19
1018c6eec:     	mov	x5, #0x0                ; =0
1018c6ef0:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c6ef4:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c6ef8:     	add	sp, sp, #0x10
1018c6efc:     	mov	x20, x0
1018c6f00:     	mov	x21, x1
1018c6f04:     	mov	x0, x19
1018c6f08:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c6f0c:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c6f10:     	add	x0, x0, #0x580
1018c6f14:     	adrp	x1, 0x10373d000 <_xmlXPathRegisterNs+0x10373d000>
1018c6f18:     	add	x1, x1, #0x1f0
1018c6f1c:     	bl	0x100005134 <__text+0x1ffc>
1018c6f20:     	mov	w1, #0x48               ; =72
1018c6f24:     	mov	w2, #0x7                ; =7
1018c6f28:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c6f2c:     	mov	x19, x0
1018c6f30:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018c6f34:     	ldr	q0, [x8, #0xf20]
1018c6f38:     	str	q0, [x0, #0x10]
1018c6f3c:     	adrp	x8, 0x104164000 <_xmlXPathRegisterNs+0x104164000>
1018c6f40:     	ldr	x8, [x8, #0xe78]
1018c6f44:     	str	x8, [x0, #0x38]
1018c6f48:     	bl	0x1018c8f28 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84588>
1018c6f4c:     	str	x0, [x19, #0x40]
1018c6f50:     	stp	x22, x23, [x19, #0x20]
1018c6f54:     	mov	x0, x20
1018c6f58:     	mov	x1, x21
1018c6f5c:     	mov	x2, x19
1018c6f60:     	bl	0x1035a7b10 <_xmlXPathRegisterNs+0x1035a7b10>
1018c6f64:     	mov	x25, x0
1018c6f68:     	mov	x27, x1
1018c6f6c:     	mov	x0, x21
1018c6f70:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c6f74:     	mov	x23, #0x0               ; =0
1018c6f78:     	mov	x24, #0x0               ; =0
1018c6f7c:     	mov	w8, #0x0                ; =0
1018c6f80:     	and	x19, x25, #0xffffffffffffff00
1018c6f84:     	mov	x22, #0x6f00            ; =28416
1018c6f88:     	movk	x22, #0x646c, lsl #16
1018c6f8c:     	movk	x22, #0x7265, lsl #32
1018c6f90:     	adrp	x28, 0x104167000 <_xmlXPathRegisterNs+0x104167000>
1018c6f94:     	ldr	x28, [x28, #0x650]
1018c6f98:     	mov	x20, #-0x1a00000000000000 ; =-1873497444986126336
1018c6f9c:     	mov	w26, #0x66              ; =102
1018c6fa0:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c6fa4:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c6fa8:     	add	x8, x8, #0x910
1018c6fac:     	sub	x20, x8, #0x20
1018c6fb0:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c6fb4:     	add	x8, x8, #0x940
1018c6fb8:     	sub	x8, x8, #0x20
1018c6fbc:     	orr	x21, x8, #0x8000000000000000
1018c6fc0:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c6fc4:     	ldr	x0, [x8, #0xc28]
1018c6fc8:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c6fcc:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c6fd0:     	mov	x29, x29
1018c6fd4:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c6fd8:     	mov	x19, x0
1018c6fdc:     	mov	x8, #0x10               ; =16
1018c6fe0:     	movk	x8, #0xd000, lsl #48
1018c6fe4:     	str	x21, [sp, #-0x10]!
1018c6fe8:     	add	x0, x8, #0x16
1018c6fec:     	orr	x1, x20, #0x8000000000000000
1018c6ff0:     	add	x7, x8, #0x35
1018c6ff4:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c6ff8:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c6ffc:     	add	x8, x8, #0x600
1018c7000:     	sub	x20, x8, #0x20
1018c7004:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c7008:     	add	x8, x8, #0x640
1018c700c:     	sub	x8, x8, #0x20
1018c7010:     	orr	x21, x8, #0x8000000000000000
1018c7014:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c7018:     	ldr	x0, [x8, #0xc28]
1018c701c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c7020:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7024:     	mov	x29, x29
1018c7028:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c702c:     	mov	x19, x0
1018c7030:     	mov	x8, #0x10               ; =16
1018c7034:     	movk	x8, #0xd000, lsl #48
1018c7038:     	str	x21, [sp, #-0x10]!
1018c703c:     	orr	x0, x8, #0x20
1018c7040:     	orr	x1, x20, #0x8000000000000000
1018c7044:     	add	x7, x8, #0x1e
1018c7048:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c704c:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c7050:     	add	x8, x8, #0x700
1018c7054:     	sub	x20, x8, #0x20
1018c7058:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c705c:     	add	x8, x8, #0x720
1018c7060:     	sub	x8, x8, #0x20
1018c7064:     	orr	x21, x8, #0x8000000000000000
1018c7068:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c706c:     	ldr	x0, [x8, #0xc28]
1018c7070:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c7074:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7078:     	mov	x29, x29
1018c707c:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c7080:     	mov	x19, x0
1018c7084:     	mov	x8, #0x10               ; =16
1018c7088:     	movk	x8, #0xd000, lsl #48
1018c708c:     	mov	w9, #0x48               ; =72
1018c7090:     	b	0x1018c8210 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83870>
1018c7094:     	mov	x26, x28
1018c7098:     	ldr	x20, [x28, #0x20]
1018c709c:     	mov	x0, x24
1018c70a0:     	mov	x1, x21
1018c70a4:     	ldur	x23, [x29, #-0x70]
1018c70a8:     	mov	x2, x23
1018c70ac:     	blr	x20
1018c70b0:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c70b4:     	add	x8, x8, #0x50
1018c70b8:     	sub	x21, x8, #0x20
1018c70bc:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c70c0:     	add	x8, x8, #0x70
1018c70c4:     	sub	x8, x8, #0x20
1018c70c8:     	orr	x22, x8, #0x8000000000000000
1018c70cc:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c70d0:     	ldr	x0, [x8, #0xc28]
1018c70d4:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c70d8:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c70dc:     	mov	x29, x29
1018c70e0:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c70e4:     	mov	x19, x0
1018c70e8:     	mov	x8, #0x10               ; =16
1018c70ec:     	movk	x8, #0xd000, lsl #48
1018c70f0:     	str	x22, [sp, #-0x10]!
1018c70f4:     	orr	x0, x8, #0x1
1018c70f8:     	orr	x1, x21, #0x8000000000000000
1018c70fc:     	add	x7, x8, #0x34
1018c7100:     	b	0x1018c7848 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf82ea8>
1018c7104:     	ldr	x8, [x28, #0x20]
1018c7108:     	stur	x8, [x29, #-0xb8]
1018c710c:     	mov	x22, x24
1018c7110:     	mov	x0, x24
1018c7114:     	stur	x24, [x29, #-0xa8]
1018c7118:     	mov	x1, x21
1018c711c:     	ldur	x2, [x29, #-0x70]
1018c7120:     	blr	x8
1018c7124:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c7128:     	add	x8, x8, #0xcd0
1018c712c:     	sub	x24, x8, #0x20
1018c7130:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c7134:     	add	x8, x8, #0xcf0
1018c7138:     	sub	x8, x8, #0x20
1018c713c:     	orr	x27, x8, #0x8000000000000000
1018c7140:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c7144:     	ldr	x0, [x8, #0xc28]
1018c7148:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c714c:     	mov	x20, x0
1018c7150:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7154:     	mov	x29, x29
1018c7158:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c715c:     	mov	x21, x0
1018c7160:     	mov	x26, #0x10              ; =16
1018c7164:     	movk	x26, #0xd000, lsl #48
1018c7168:     	str	x27, [sp, #-0x10]!
1018c716c:     	orr	x0, x26, #0xe
1018c7170:     	orr	x1, x24, #0x8000000000000000
1018c7174:     	orr	x7, x26, #0x20
1018c7178:     	mov	x2, #0x0                ; =0
1018c717c:     	mov	x3, #0x0                ; =0
1018c7180:     	mov	x4, x21
1018c7184:     	mov	x5, #0x0                ; =0
1018c7188:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c718c:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c7190:     	add	sp, sp, #0x10
1018c7194:     	stur	x0, [x29, #-0xc0]
1018c7198:     	stur	x1, [x29, #-0xb0]
1018c719c:     	mov	x0, x21
1018c71a0:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c71a4:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c71a8:     	add	x0, x0, #0x590
1018c71ac:     	adrp	x1, 0x10373c000 <_xmlXPathRegisterNs+0x10373c000>
1018c71b0:     	add	x1, x1, #0xaf8
1018c71b4:     	bl	0x100005134 <__text+0x1ffc>
1018c71b8:     	mov	w1, #0x90               ; =144
1018c71bc:     	mov	w2, #0x7                ; =7
1018c71c0:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c71c4:     	mov	x23, x0
1018c71c8:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018c71cc:     	ldr	q0, [x8, #0xf30]
1018c71d0:     	str	q0, [x0, #0x10]
1018c71d4:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c71d8:     	add	x8, x8, #0xd30
1018c71dc:     	sub	x8, x8, #0x20
1018c71e0:     	orr	x21, x8, #0x8000000000000000
1018c71e4:     	mov	x0, x20
1018c71e8:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c71ec:     	mov	x29, x29
1018c71f0:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c71f4:     	mov	x20, x0
1018c71f8:     	mov	w8, #0x25               ; =37
1018c71fc:     	str	x21, [sp, #-0x10]!
1018c7200:     	orr	x7, x26, x8
1018c7204:     	mov	w0, #0x6153             ; =24915
1018c7208:     	movk	w0, #0x6576, lsl #16
1018c720c:     	mov	x1, #-0x1c00000000000000 ; =-2017612633061982208
1018c7210:     	mov	x2, #0x0                ; =0
1018c7214:     	mov	x3, #0x0                ; =0
1018c7218:     	mov	x4, x20
1018c721c:     	mov	x5, #0x0                ; =0
1018c7220:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c7224:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c7228:     	add	sp, sp, #0x10
1018c722c:     	stp	x1, x0, [x29, #-0xd8]
1018c7230:     	mov	x0, x20
1018c7234:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c7238:     	stur	x28, [x29, #-0xc8]
1018c723c:     	ldr	x8, [x28, #0x10]
1018c7240:     	mov	x0, x19
1018c7244:     	mov	x1, x22
1018c7248:     	ldur	x21, [x29, #-0x70]
1018c724c:     	mov	x2, x21
1018c7250:     	blr	x8
1018c7254:     	ldrb	w24, [x28, #0x50]
1018c7258:     	add	x8, x24, #0x18
1018c725c:     	bic	x27, x8, x24
1018c7260:     	add	x8, x25, x27
1018c7264:     	add	x8, x8, #0x7
1018c7268:     	and	x25, x8, #0xfffffffffffffff8
1018c726c:     	add	x8, x25, #0x17
1018c7270:     	and	x26, x8, #0xfffffffffffffff8
1018c7274:     	adrp	x0, 0x10427f000 <_xmlXPathRegisterNs+0x10427f000>
1018c7278:     	add	x0, x0, #0xe98
1018c727c:     	add	x1, x26, #0x10
1018c7280:     	orr	x2, x24, #0x7
1018c7284:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c7288:     	mov	x20, x0
1018c728c:     	ldur	x8, [x29, #-0x80]
1018c7290:     	str	x8, [x0, #0x10]
1018c7294:     	add	x0, x0, x27
1018c7298:     	ldp	x28, x27, [x29, #-0xb8]
1018c729c:     	mov	x1, x19
1018c72a0:     	mov	x2, x21
1018c72a4:     	blr	x28
1018c72a8:     	add	x8, x20, x25
1018c72ac:     	ldur	x25, [x29, #-0xc0]
1018c72b0:     	ldp	x22, x21, [x29, #-0x98]
1018c72b4:     	stp	x22, x21, [x8]
1018c72b8:     	add	x8, x20, x26
1018c72bc:     	ldur	x9, [x29, #-0xa0]
1018c72c0:     	ldur	x26, [x29, #-0x88]
1018c72c4:     	stp	x9, x26, [x8]
1018c72c8:     	ldp	x8, x9, [x29, #-0xd8]
1018c72cc:     	stp	x9, x8, [x23, #0x20]
1018c72d0:     	adrp	x8, 0x1018c9000 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84660>
1018c72d4:     	add	x8, x8, #0x43c
1018c72d8:     	stp	xzr, x8, [x23, #0x30]
1018c72dc:     	stp	x20, xzr, [x23, #0x40]
1018c72e0:     	mov	w8, #0x2                ; =2
1018c72e4:     	strb	w8, [x23, #0x50]
1018c72e8:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c72ec:     	add	x0, x0, #0x598
1018c72f0:     	adrp	x1, 0x10373c000 <_xmlXPathRegisterNs+0x10373c000>
1018c72f4:     	add	x1, x1, #0xb00
1018c72f8:     	bl	0x100005134 <__text+0x1ffc>
1018c72fc:     	ldur	x8, [x29, #-0xc8]
1018c7300:     	ldr	x8, [x8, #0x48]
1018c7304:     	add	x9, x24, #0x20
1018c7308:     	bic	x20, x9, x24
1018c730c:     	add	x1, x8, x20
1018c7310:     	orr	x2, x24, #0x7
1018c7314:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c7318:     	mov	x19, x0
1018c731c:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018c7320:     	ldr	q0, [x8, #0xf20]
1018c7324:     	str	q0, [x0, #0x10]
1018c7328:     	add	x0, x0, x20
1018c732c:     	ldur	x1, [x29, #-0xa8]
1018c7330:     	ldur	x2, [x29, #-0x70]
1018c7334:     	blr	x28
1018c7338:     	str	x19, [x23, #0x58]
1018c733c:     	movi.2d	v0, #0000000000000000
1018c7340:     	stp	q0, q0, [x23, #0x60]
1018c7344:     	stur	q0, [x23, #0x79]
1018c7348:     	ldur	x0, [x29, #-0x80]
1018c734c:     	mov	x28, x23
1018c7350:     	bl	0x1035aea58 <_xmlXPathRegisterNs+0x1035aea58>
1018c7354:     	mov	x0, x22
1018c7358:     	mov	x1, x21
1018c735c:     	bl	0x100332e2c <__text+0x32fcf4>
1018c7360:     	and	x19, x25, #0xffffffffffffff00
1018c7364:     	mov	x0, x26
1018c7368:     	b	0x1018c756c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf82bcc>
1018c736c:     	mov	x19, #0x0               ; =0
1018c7370:     	ldp	x26, x20, [x21]
1018c7374:     	and	x22, x26, #0xffffffffffffff00
1018c7378:     	mov	w8, #0x1                ; =1
1018c737c:     	mov	w25, #0x1               ; =1
1018c7380:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c7384:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c7388:     	add	x8, x8, #0x310
1018c738c:     	sub	x25, x8, #0x20
1018c7390:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c7394:     	add	x8, x8, #0x340
1018c7398:     	sub	x8, x8, #0x20
1018c739c:     	orr	x23, x8, #0x8000000000000000
1018c73a0:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c73a4:     	ldr	x0, [x8, #0xc28]
1018c73a8:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c73ac:     	mov	x19, x0
1018c73b0:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c73b4:     	mov	x29, x29
1018c73b8:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c73bc:     	mov	x21, x0
1018c73c0:     	mov	x24, #0x10              ; =16
1018c73c4:     	movk	x24, #0xd000, lsl #48
1018c73c8:     	mov	w8, #0x2b               ; =43
1018c73cc:     	str	x23, [sp, #-0x10]!
1018c73d0:     	add	x0, x24, #0x1b
1018c73d4:     	orr	x1, x25, #0x8000000000000000
1018c73d8:     	orr	x7, x24, x8
1018c73dc:     	mov	x2, #0x0                ; =0
1018c73e0:     	mov	x3, #0x0                ; =0
1018c73e4:     	mov	x4, x21
1018c73e8:     	mov	x5, #0x0                ; =0
1018c73ec:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c73f0:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c73f4:     	add	sp, sp, #0x10
1018c73f8:     	mov	x28, x0
1018c73fc:     	stur	x1, [x29, #-0xb0]
1018c7400:     	mov	x0, x21
1018c7404:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c7408:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c740c:     	add	x0, x0, #0x590
1018c7410:     	adrp	x1, 0x10373c000 <_xmlXPathRegisterNs+0x10373c000>
1018c7414:     	add	x1, x1, #0xaf8
1018c7418:     	bl	0x100005134 <__text+0x1ffc>
1018c741c:     	mov	w1, #0x58               ; =88
1018c7420:     	mov	w2, #0x7                ; =7
1018c7424:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c7428:     	mov	x23, x0
1018c742c:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018c7430:     	ldr	q0, [x8, #0xf20]
1018c7434:     	str	q0, [x0, #0x10]
1018c7438:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c743c:     	add	x8, x8, #0x380
1018c7440:     	sub	x8, x8, #0x20
1018c7444:     	orr	x21, x8, #0x8000000000000000
1018c7448:     	mov	x0, x19
1018c744c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7450:     	mov	x29, x29
1018c7454:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c7458:     	mov	x19, x0
1018c745c:     	str	x21, [sp, #-0x10]!
1018c7460:     	mov	x0, #0x6f43             ; =28483
1018c7464:     	movk	x0, #0x7970, lsl #16
1018c7468:     	movk	x0, #0x5120, lsl #32
1018c746c:     	movk	x0, #0x6f75, lsl #48
1018c7470:     	mov	x1, #0x6574             ; =25972
1018c7474:     	movk	x1, #0x4c20, lsl #16
1018c7478:     	movk	x1, #0x6e69, lsl #32
1018c747c:     	movk	x1, #0xef6b, lsl #48
1018c7480:     	orr	x7, x24, #0x20
1018c7484:     	mov	x2, #0x0                ; =0
1018c7488:     	mov	x3, #0x0                ; =0
1018c748c:     	mov	x4, x19
1018c7490:     	mov	x5, #0x0                ; =0
1018c7494:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c7498:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c749c:     	add	sp, sp, #0x10
1018c74a0:     	mov	x21, x0
1018c74a4:     	stur	x1, [x29, #-0x70]
1018c74a8:     	mov	x0, x19
1018c74ac:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c74b0:     	mov	x0, x20
1018c74b4:     	mov	x1, x27
1018c74b8:     	bl	0x1018c1878 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf7ced8>
1018c74bc:     	ldrb	w8, [x22, #0x50]
1018c74c0:     	add	x9, x8, #0x10
1018c74c4:     	bic	x20, x9, x8
1018c74c8:     	add	x9, x26, x20
1018c74cc:     	add	x9, x9, #0x7
1018c74d0:     	and	x24, x9, #0xfffffffffffffff8
1018c74d4:     	add	x9, x24, #0xf
1018c74d8:     	and	x25, x9, #0xfffffffffffffff8
1018c74dc:     	add	x9, x25, #0x17
1018c74e0:     	and	x26, x9, #0xfffffffffffffff8
1018c74e4:     	adrp	x0, 0x10427f000 <_xmlXPathRegisterNs+0x10427f000>
1018c74e8:     	add	x0, x0, #0xec0
1018c74ec:     	add	x1, x26, #0x10
1018c74f0:     	orr	x2, x8, #0x7
1018c74f4:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c74f8:     	mov	x19, x0
1018c74fc:     	add	x1, x0, x20
1018c7500:     	mov	x0, x27
1018c7504:     	ldur	x27, [x29, #-0xb0]
1018c7508:     	bl	0x1018c1804 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf7ce64>
1018c750c:     	ldp	x20, x0, [x29, #-0x88]
1018c7510:     	str	x0, [x19, x24]
1018c7514:     	add	x8, x19, x25
1018c7518:     	mov	x25, x28
1018c751c:     	ldp	x24, x22, [x29, #-0x98]
1018c7520:     	stp	x24, x22, [x8]
1018c7524:     	add	x8, x19, x26
1018c7528:     	ldur	x9, [x29, #-0xa0]
1018c752c:     	stp	x9, x20, [x8]
1018c7530:     	ldur	x8, [x29, #-0x70]
1018c7534:     	stp	x21, x8, [x23, #0x20]
1018c7538:     	adrp	x8, 0x1018c9000 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84660>
1018c753c:     	add	x8, x8, #0x60c
1018c7540:     	stp	xzr, x8, [x23, #0x30]
1018c7544:     	stp	x19, xzr, [x23, #0x40]
1018c7548:     	mov	w8, #0x2                ; =2
1018c754c:     	strb	w8, [x23, #0x50]
1018c7550:     	mov	x28, x23
1018c7554:     	bl	0x1035aea58 <_xmlXPathRegisterNs+0x1035aea58>
1018c7558:     	mov	x0, x24
1018c755c:     	mov	x1, x22
1018c7560:     	bl	0x100332e2c <__text+0x32fcf4>
1018c7564:     	and	x19, x25, #0xffffffffffffff00
1018c7568:     	mov	x0, x20
1018c756c:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
1018c7570:     	mov	x20, #0x0               ; =0
1018c7574:     	mov	x23, #0x0               ; =0
1018c7578:     	mov	x24, #0x0               ; =0
1018c757c:     	mov	w8, #0x0                ; =0
1018c7580:     	mov	x26, #0x0               ; =0
1018c7584:     	mov	x22, #0x0               ; =0
1018c7588:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c758c:     	ldp	x0, x25, [x21, #0x8]
1018c7590:     	ldp	x27, x23, [x21, #0x18]
1018c7594:     	ldp	x19, x21, [x21, #0x28]
1018c7598:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c759c:     	mov	x8, #0x6761             ; =26465
1018c75a0:     	movk	x8, #0x6961, lsl #16
1018c75a4:     	movk	x8, #0x206e, lsl #32
1018c75a8:     	movk	x8, #0x6f74, lsl #48
1018c75ac:     	mov	x9, #0x20               ; =32
1018c75b0:     	movk	x9, #0xe900, lsl #48
1018c75b4:     	stp	x8, x9, [x29, #-0x60]
1018c75b8:     	sub	x20, x29, #0x60
1018c75bc:     	mov	x0, x19
1018c75c0:     	mov	x1, x21
1018c75c4:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018c75c8:     	mov	x0, x21
1018c75cc:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c75d0:     	ldp	x19, x20, [x29, #-0x60]
1018c75d4:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c75d8:     	add	x8, x8, #0xe60
1018c75dc:     	sub	x8, x8, #0x20
1018c75e0:     	orr	x22, x8, #0x8000000000000000
1018c75e4:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c75e8:     	ldr	x0, [x8, #0xc28]
1018c75ec:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c75f0:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c75f4:     	mov	x29, x29
1018c75f8:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c75fc:     	mov	x21, x0
1018c7600:     	mov	w8, #0x2b               ; =43
1018c7604:     	mov	x9, #0x10               ; =16
1018c7608:     	movk	x9, #0xd000, lsl #48
1018c760c:     	str	x22, [sp, #-0x10]!
1018c7610:     	orr	x7, x9, x8
1018c7614:     	mov	x0, x19
1018c7618:     	mov	x1, x20
1018c761c:     	mov	x2, #0x0                ; =0
1018c7620:     	mov	x3, #0x0                ; =0
1018c7624:     	mov	x4, x21
1018c7628:     	mov	x5, #0x0                ; =0
1018c762c:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c7630:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c7634:     	add	sp, sp, #0x10
1018c7638:     	mov	x24, x0
1018c763c:     	mov	x28, x1
1018c7640:     	mov	x0, x20
1018c7644:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c7648:     	mov	x0, x21
1018c764c:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c7650:     	mov	x20, #0x0               ; =0
1018c7654:     	mov	x26, #0x0               ; =0
1018c7658:     	mov	x22, #0x0               ; =0
1018c765c:     	b	0x1018c776c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf82dcc>
1018c7660:     	mov	x26, x28
1018c7664:     	ldr	x20, [x28, #0x20]
1018c7668:     	mov	x0, x24
1018c766c:     	mov	x1, x21
1018c7670:     	ldur	x23, [x29, #-0x70]
1018c7674:     	mov	x2, x23
1018c7678:     	blr	x20
1018c767c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c7680:     	add	x8, x8, #0xf20
1018c7684:     	sub	x21, x8, #0x20
1018c7688:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c768c:     	add	x8, x8, #0xf40
1018c7690:     	sub	x8, x8, #0x20
1018c7694:     	orr	x22, x8, #0x8000000000000000
1018c7698:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c769c:     	ldr	x0, [x8, #0xc28]
1018c76a0:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c76a4:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c76a8:     	mov	x29, x29
1018c76ac:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c76b0:     	mov	x19, x0
1018c76b4:     	mov	x8, #0x10               ; =16
1018c76b8:     	movk	x8, #0xd000, lsl #48
1018c76bc:     	str	x22, [sp, #-0x10]!
1018c76c0:     	orr	x1, x21, #0x8000000000000000
1018c76c4:     	add	x7, x8, #0x34
1018c76c8:     	mov	x0, #0x10               ; =16
1018c76cc:     	movk	x0, #0xd000, lsl #48
1018c76d0:     	b	0x1018c7848 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf82ea8>
1018c76d4:     	ldp	x25, x27, [x21]
1018c76d8:     	ldr	x23, [x21, #0x10]
1018c76dc:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c76e0:     	add	x8, x8, #0xc70
1018c76e4:     	sub	x20, x8, #0x20
1018c76e8:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c76ec:     	add	x8, x8, #0xc90
1018c76f0:     	sub	x8, x8, #0x20
1018c76f4:     	orr	x21, x8, #0x8000000000000000
1018c76f8:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c76fc:     	ldr	x0, [x8, #0xc28]
1018c7700:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c7704:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7708:     	mov	x29, x29
1018c770c:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c7710:     	mov	x19, x0
1018c7714:     	mov	w8, #0xd                ; =13
1018c7718:     	mov	x9, #0x10               ; =16
1018c771c:     	movk	x9, #0xd000, lsl #48
1018c7720:     	mov	w10, #0x26              ; =38
1018c7724:     	str	x21, [sp, #-0x10]!
1018c7728:     	orr	x0, x9, x8
1018c772c:     	orr	x1, x20, #0x8000000000000000
1018c7730:     	orr	x7, x9, x10
1018c7734:     	mov	x2, #0x0                ; =0
1018c7738:     	mov	x3, #0x0                ; =0
1018c773c:     	mov	x4, x19
1018c7740:     	mov	x5, #0x0                ; =0
1018c7744:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c7748:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c774c:     	add	sp, sp, #0x10
1018c7750:     	mov	x26, x0
1018c7754:     	mov	x20, x1
1018c7758:     	mov	x0, x19
1018c775c:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c7760:     	mov	x24, #0x0               ; =0
1018c7764:     	mov	x28, #0x0               ; =0
1018c7768:     	and	x22, x26, #0xffffffffffffff00
1018c776c:     	and	x19, x25, #0xffffffffffffff00
1018c7770:     	mov	w8, #0x4                ; =4
1018c7774:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c7778:     	ldp	x22, x23, [x21]
1018c777c:     	ldrb	w25, [x21, #0x10]
1018c7780:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c7784:     	add	x8, x8, #0x660
1018c7788:     	sub	x20, x8, #0x20
1018c778c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c7790:     	add	x8, x8, #0x680
1018c7794:     	sub	x8, x8, #0x20
1018c7798:     	orr	x21, x8, #0x8000000000000000
1018c779c:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c77a0:     	ldr	x0, [x8, #0xc28]
1018c77a4:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c77a8:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c77ac:     	mov	x29, x29
1018c77b0:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c77b4:     	mov	x19, x0
1018c77b8:     	mov	x8, #0x10               ; =16
1018c77bc:     	movk	x8, #0xd000, lsl #48
1018c77c0:     	str	x21, [sp, #-0x10]!
1018c77c4:     	orr	x1, x20, #0x8000000000000000
1018c77c8:     	add	x7, x8, #0x1f
1018c77cc:     	mov	x0, #0x10               ; =16
1018c77d0:     	movk	x0, #0xd000, lsl #48
1018c77d4:     	b	0x1018c7a9c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf830fc>
1018c77d8:     	mov	x26, x28
1018c77dc:     	ldr	x20, [x28, #0x20]
1018c77e0:     	mov	x0, x24
1018c77e4:     	mov	x1, x21
1018c77e8:     	ldur	x23, [x29, #-0x70]
1018c77ec:     	mov	x2, x23
1018c77f0:     	blr	x20
1018c77f4:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c77f8:     	add	x8, x8, #0x8b0
1018c77fc:     	sub	x21, x8, #0x20
1018c7800:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c7804:     	add	x8, x8, #0x8d0
1018c7808:     	sub	x8, x8, #0x20
1018c780c:     	orr	x22, x8, #0x8000000000000000
1018c7810:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c7814:     	ldr	x0, [x8, #0xc28]
1018c7818:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c781c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7820:     	mov	x29, x29
1018c7824:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c7828:     	mov	x19, x0
1018c782c:     	mov	x8, #0x10               ; =16
1018c7830:     	movk	x8, #0xd000, lsl #48
1018c7834:     	mov	w9, #0x27               ; =39
1018c7838:     	str	x22, [sp, #-0x10]!
1018c783c:     	orr	x0, x8, #0x1
1018c7840:     	orr	x1, x21, #0x8000000000000000
1018c7844:     	orr	x7, x8, x9
1018c7848:     	mov	x2, #0x0                ; =0
1018c784c:     	mov	x3, #0x0                ; =0
1018c7850:     	mov	x4, x19
1018c7854:     	mov	x5, #0x0                ; =0
1018c7858:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c785c:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c7860:     	add	sp, sp, #0x10
1018c7864:     	mov	x25, x0
1018c7868:     	mov	x27, x1
1018c786c:     	mov	x0, x19
1018c7870:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c7874:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c7878:     	add	x0, x0, #0x590
1018c787c:     	adrp	x1, 0x10373c000 <_xmlXPathRegisterNs+0x10373c000>
1018c7880:     	add	x1, x1, #0xaf8
1018c7884:     	bl	0x100005134 <__text+0x1ffc>
1018c7888:     	mov	w1, #0x58               ; =88
1018c788c:     	mov	w2, #0x7                ; =7
1018c7890:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c7894:     	mov	x28, x0
1018c7898:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018c789c:     	ldr	q0, [x8, #0xf20]
1018c78a0:     	stur	q0, [x29, #-0x80]
1018c78a4:     	str	q0, [x0, #0x10]
1018c78a8:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c78ac:     	add	x0, x0, #0x598
1018c78b0:     	adrp	x1, 0x10373c000 <_xmlXPathRegisterNs+0x10373c000>
1018c78b4:     	add	x1, x1, #0xb00
1018c78b8:     	bl	0x100005134 <__text+0x1ffc>
1018c78bc:     	ldr	x8, [x26, #0x48]
1018c78c0:     	ldrb	w9, [x26, #0x50]
1018c78c4:     	add	x10, x9, #0x20
1018c78c8:     	bic	x21, x10, x9
1018c78cc:     	add	x1, x21, x8
1018c78d0:     	orr	x2, x9, #0x7
1018c78d4:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c78d8:     	mov	x19, x0
1018c78dc:     	ldur	q0, [x29, #-0x80]
1018c78e0:     	str	q0, [x0, #0x10]
1018c78e4:     	add	x0, x0, x21
1018c78e8:     	mov	x1, x24
1018c78ec:     	mov	x2, x23
1018c78f0:     	blr	x20
1018c78f4:     	mov	x20, #0x0               ; =0
1018c78f8:     	mov	x23, #0x0               ; =0
1018c78fc:     	mov	x24, #0x0               ; =0
1018c7900:     	mov	w8, #0x0                ; =0
1018c7904:     	mov	x26, #0x0               ; =0
1018c7908:     	mov	x22, #0x0               ; =0
1018c790c:     	str	x19, [x28, #0x20]
1018c7910:     	movi.2d	v0, #0000000000000000
1018c7914:     	stur	q0, [x28, #0x28]
1018c7918:     	and	x19, x25, #0xffffffffffffff00
1018c791c:     	stur	q0, [x28, #0x38]
1018c7920:     	stur	q0, [x28, #0x41]
1018c7924:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c7928:     	ldp	x20, x19, [x21]
1018c792c:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c7930:     	add	x8, x8, #0x3e0
1018c7934:     	sub	x21, x8, #0x20
1018c7938:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c793c:     	add	x8, x8, #0x410
1018c7940:     	sub	x8, x8, #0x20
1018c7944:     	orr	x23, x8, #0x8000000000000000
1018c7948:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c794c:     	ldr	x0, [x8, #0xc28]
1018c7950:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c7954:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7958:     	mov	x29, x29
1018c795c:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c7960:     	mov	x22, x0
1018c7964:     	mov	x8, #0x10               ; =16
1018c7968:     	movk	x8, #0xd000, lsl #48
1018c796c:     	str	x23, [sp, #-0x10]!
1018c7970:     	add	x0, x8, #0x14
1018c7974:     	orr	x1, x21, #0x8000000000000000
1018c7978:     	add	x7, x8, #0x35
1018c797c:     	mov	x2, #0x0                ; =0
1018c7980:     	mov	x3, #0x0                ; =0
1018c7984:     	mov	x4, x22
1018c7988:     	mov	x5, #0x0                ; =0
1018c798c:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c7990:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c7994:     	add	sp, sp, #0x10
1018c7998:     	mov	x23, x0
1018c799c:     	mov	x21, x1
1018c79a0:     	mov	x0, x22
1018c79a4:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c79a8:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c79ac:     	add	x0, x0, #0x580
1018c79b0:     	adrp	x1, 0x10373d000 <_xmlXPathRegisterNs+0x10373d000>
1018c79b4:     	add	x1, x1, #0x1f0
1018c79b8:     	bl	0x100005134 <__text+0x1ffc>
1018c79bc:     	mov	w1, #0x48               ; =72
1018c79c0:     	mov	w2, #0x7                ; =7
1018c79c4:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c79c8:     	mov	x22, x0
1018c79cc:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018c79d0:     	ldr	q0, [x8, #0xf20]
1018c79d4:     	str	q0, [x0, #0x10]
1018c79d8:     	mov	w0, #0x14               ; =20
1018c79dc:     	mov	w1, #0x80e2             ; =32994
1018c79e0:     	movk	w1, #0xa6, lsl #16
1018c79e4:     	mov	x2, #-0x5d00000000000000 ; =-6701356245527298048
1018c79e8:     	mov	x3, x20
1018c79ec:     	mov	x4, x19
1018c79f0:     	bl	0x100770514 <__text+0x76d3dc>
1018c79f4:     	mov	x20, x0
1018c79f8:     	mov	x24, x1
1018c79fc:     	mov	x0, x19
1018c7a00:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c7a04:     	adrp	x8, 0x104164000 <_xmlXPathRegisterNs+0x104164000>
1018c7a08:     	ldr	x8, [x8, #0xe78]
1018c7a0c:     	str	x8, [x22, #0x38]
1018c7a10:     	bl	0x1018c8f28 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84588>
1018c7a14:     	str	x0, [x22, #0x40]
1018c7a18:     	stp	x20, x24, [x22, #0x20]
1018c7a1c:     	mov	x0, x23
1018c7a20:     	mov	x1, x21
1018c7a24:     	mov	x2, x22
1018c7a28:     	bl	0x1035a7b10 <_xmlXPathRegisterNs+0x1035a7b10>
1018c7a2c:     	mov	x25, x0
1018c7a30:     	mov	x27, x1
1018c7a34:     	mov	x0, x21
1018c7a38:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c7a3c:     	b	0x1018c8664 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83cc4>
1018c7a40:     	ldp	x22, x23, [x21]
1018c7a44:     	ldrb	w25, [x21, #0x10]
1018c7a48:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c7a4c:     	add	x8, x8, #0x600
1018c7a50:     	sub	x20, x8, #0x20
1018c7a54:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c7a58:     	add	x8, x8, #0x620
1018c7a5c:     	sub	x8, x8, #0x20
1018c7a60:     	orr	x21, x8, #0x8000000000000000
1018c7a64:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c7a68:     	ldr	x0, [x8, #0xc28]
1018c7a6c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c7a70:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7a74:     	mov	x29, x29
1018c7a78:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c7a7c:     	mov	x19, x0
1018c7a80:     	mov	w8, #0x5                ; =5
1018c7a84:     	mov	x9, #0x10               ; =16
1018c7a88:     	movk	x9, #0xd000, lsl #48
1018c7a8c:     	str	x21, [sp, #-0x10]!
1018c7a90:     	orr	x0, x9, x8
1018c7a94:     	orr	x1, x20, #0x8000000000000000
1018c7a98:     	orr	x7, x9, #0x20
1018c7a9c:     	mov	x2, #0x0                ; =0
1018c7aa0:     	mov	x3, #0x0                ; =0
1018c7aa4:     	mov	x4, x19
1018c7aa8:     	mov	x5, #0x0                ; =0
1018c7aac:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c7ab0:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c7ab4:     	add	sp, sp, #0x10
1018c7ab8:     	mov	x20, x0
1018c7abc:     	mov	x21, x1
1018c7ac0:     	mov	x0, x19
1018c7ac4:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c7ac8:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c7acc:     	add	x0, x0, #0x580
1018c7ad0:     	adrp	x1, 0x10373d000 <_xmlXPathRegisterNs+0x10373d000>
1018c7ad4:     	add	x1, x1, #0x1f0
1018c7ad8:     	bl	0x100005134 <__text+0x1ffc>
1018c7adc:     	mov	w1, #0x48               ; =72
1018c7ae0:     	mov	w2, #0x7                ; =7
1018c7ae4:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c7ae8:     	mov	x19, x0
1018c7aec:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018c7af0:     	ldr	q0, [x8, #0xf20]
1018c7af4:     	str	q0, [x0, #0x10]
1018c7af8:     	adrp	x8, 0x104164000 <_xmlXPathRegisterNs+0x104164000>
1018c7afc:     	ldr	x8, [x8, #0xe78]
1018c7b00:     	str	x8, [x0, #0x38]
1018c7b04:     	bl	0x1018c8f28 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84588>
1018c7b08:     	str	x0, [x19, #0x40]
1018c7b0c:     	stp	x22, x23, [x19, #0x20]
1018c7b10:     	mov	x0, x20
1018c7b14:     	mov	x1, x21
1018c7b18:     	mov	x2, x19
1018c7b1c:     	bl	0x1035a7abc <_xmlXPathRegisterNs+0x1035a7abc>
1018c7b20:     	mov	x26, x0
1018c7b24:     	mov	x20, x1
1018c7b28:     	mov	x0, x21
1018c7b2c:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c7b30:     	mov	x0, x19
1018c7b34:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
1018c7b38:     	mov	x19, #0x0               ; =0
1018c7b3c:     	and	x22, x26, #0xffffffffffffff00
1018c7b40:     	mov	w8, #0x1                ; =1
1018c7b44:     	b	0x1018c85e8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c48>
1018c7b48:     	mov	x22, #0x10              ; =16
1018c7b4c:     	movk	x22, #0xd000, lsl #48
1018c7b50:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c7b54:     	add	x8, x8, #0x780
1018c7b58:     	sub	x8, x8, #0x20
1018c7b5c:     	orr	x20, x8, #0x8000000000000000
1018c7b60:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c7b64:     	ldr	x0, [x8, #0xc28]
1018c7b68:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c7b6c:     	mov	x19, x0
1018c7b70:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7b74:     	mov	x29, x29
1018c7b78:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c7b7c:     	mov	x21, x0
1018c7b80:     	str	x20, [sp, #-0x10]!
1018c7b84:     	mov	x0, #0x6f59             ; =28505
1018c7b88:     	movk	x0, #0x2075, lsl #16
1018c7b8c:     	movk	x0, #0x6163, lsl #32
1018c7b90:     	movk	x0, #0x206e, lsl #48
1018c7b94:     	mov	x1, #0x7375             ; =29557
1018c7b98:     	movk	x1, #0x65, lsl #16
1018c7b9c:     	movk	x1, #0xeb00, lsl #48
1018c7ba0:     	add	x7, x22, #0x1a
1018c7ba4:     	mov	x2, #0x0                ; =0
1018c7ba8:     	mov	x3, #0x0                ; =0
1018c7bac:     	mov	x4, x21
1018c7bb0:     	mov	x5, #0x0                ; =0
1018c7bb4:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c7bb8:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c7bbc:     	add	sp, sp, #0x10
1018c7bc0:     	mov	x26, x0
1018c7bc4:     	mov	x20, x1
1018c7bc8:     	mov	x0, x21
1018c7bcc:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c7bd0:     	adrp	x8, 0x104571000 <_xmlXPathRegisterNs+0x104571000>
1018c7bd4:     	ldr	x8, [x8, #0x538]
1018c7bd8:     	cmn	x8, #0x1
1018c7bdc:     	b.ne	0x1018c8de8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84448>
1018c7be0:     	adrp	x8, 0x104626000 <_xmlXPathRegisterNs+0x104626000>
1018c7be4:     	add	x8, x8, #0xf8
1018c7be8:     	ldp	x25, x27, [x8]
1018c7bec:     	adrp	x9, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c7bf0:     	add	x9, x9, #0x7b0
1018c7bf4:     	ldr	x23, [x8, #0x10]
1018c7bf8:     	sub	x21, x9, #0x20
1018c7bfc:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c7c00:     	add	x8, x8, #0x7e0
1018c7c04:     	sub	x8, x8, #0x20
1018c7c08:     	orr	x24, x8, #0x8000000000000000
1018c7c0c:     	mov	x0, x19
1018c7c10:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7c14:     	mov	x29, x29
1018c7c18:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c7c1c:     	mov	x19, x0
1018c7c20:     	str	x24, [sp, #-0x10]!
1018c7c24:     	add	x0, x22, #0x15
1018c7c28:     	orr	x1, x21, #0x8000000000000000
1018c7c2c:     	add	x7, x22, #0x14
1018c7c30:     	mov	x2, #0x0                ; =0
1018c7c34:     	mov	x3, #0x0                ; =0
1018c7c38:     	mov	x4, x19
1018c7c3c:     	mov	x5, #0x0                ; =0
1018c7c40:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c7c44:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c7c48:     	add	sp, sp, #0x10
1018c7c4c:     	mov	x24, x0
1018c7c50:     	mov	x28, x1
1018c7c54:     	mov	x0, x19
1018c7c58:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c7c5c:     	and	x22, x26, #0xffffffffffffff00
1018c7c60:     	and	x19, x25, #0xffffffffffffff00
1018c7c64:     	mov	x0, x23
1018c7c68:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
1018c7c6c:     	mov	w8, #0x4                ; =4
1018c7c70:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c7c74:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c7c78:     	add	x8, x8, #0xd0
1018c7c7c:     	sub	x8, x8, #0x20
1018c7c80:     	orr	x20, x8, #0x8000000000000000
1018c7c84:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c7c88:     	add	x8, x8, #0xf0
1018c7c8c:     	sub	x21, x8, #0x20
1018c7c90:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c7c94:     	add	x8, x8, #0x60
1018c7c98:     	sub	x8, x8, #0x20
1018c7c9c:     	orr	x22, x8, #0x8000000000000000
1018c7ca0:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c7ca4:     	ldr	x0, [x8, #0xc28]
1018c7ca8:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c7cac:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7cb0:     	mov	x29, x29
1018c7cb4:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c7cb8:     	mov	x19, x0
1018c7cbc:     	mov	x8, #0x10               ; =16
1018c7cc0:     	movk	x8, #0xd000, lsl #48
1018c7cc4:     	str	x22, [sp, #-0x10]!
1018c7cc8:     	orr	x0, x8, #0x1
1018c7ccc:     	orr	x1, x21, #0x8000000000000000
1018c7cd0:     	add	x7, x8, #0x52
1018c7cd4:     	mov	x2, #0x0                ; =0
1018c7cd8:     	mov	x3, #0x0                ; =0
1018c7cdc:     	mov	x4, x19
1018c7ce0:     	mov	x5, #0x0                ; =0
1018c7ce4:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c7ce8:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c7cec:     	add	sp, sp, #0x10
1018c7cf0:     	mov	x25, x0
1018c7cf4:     	mov	x27, x1
1018c7cf8:     	mov	x0, x19
1018c7cfc:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c7d00:     	mov	x23, #0x0               ; =0
1018c7d04:     	mov	x24, #0x0               ; =0
1018c7d08:     	mov	w8, #0x0                ; =0
1018c7d0c:     	and	x19, x25, #0xffffffffffffff00
1018c7d10:     	mov	x22, #-0x3000000000000000 ; =-3458764513820540928
1018c7d14:     	adrp	x28, 0x104167000 <_xmlXPathRegisterNs+0x104167000>
1018c7d18:     	ldr	x28, [x28, #0x650]
1018c7d1c:     	mov	w26, #0x13              ; =19
1018c7d20:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c7d24:     	ldr	x19, [x21, #0x8]
1018c7d28:     	cmp	x19, #0x1
1018c7d2c:     	b.gt	0x1018c8718 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83d78>
1018c7d30:     	cbz	x19, 0x1018c8b48 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf841a8>
1018c7d34:     	cmp	x19, #0x1
1018c7d38:     	b.ne	0x1018c8ad4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84134>
1018c7d3c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c7d40:     	add	x8, x8, #0x7e0
1018c7d44:     	sub	x20, x8, #0x20
1018c7d48:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c7d4c:     	add	x8, x8, #0x830
1018c7d50:     	sub	x8, x8, #0x20
1018c7d54:     	orr	x21, x8, #0x8000000000000000
1018c7d58:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c7d5c:     	ldr	x0, [x8, #0xc28]
1018c7d60:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c7d64:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7d68:     	mov	x29, x29
1018c7d6c:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c7d70:     	mov	x19, x0
1018c7d74:     	mov	x8, #0x12               ; =18
1018c7d78:     	movk	x8, #0x1000, lsl #48
1018c7d7c:     	mov	x9, #0x10               ; =16
1018c7d80:     	movk	x9, #0xd000, lsl #48
1018c7d84:     	str	x21, [sp, #-0x10]!
1018c7d88:     	add	x0, x8, #0x36
1018c7d8c:     	orr	x1, x20, #0x8000000000000000
1018c7d90:     	add	x7, x9, #0x14
1018c7d94:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c7d98:     	ldp	x27, x23, [x21]
1018c7d9c:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c7da0:     	add	x8, x8, #0xf30
1018c7da4:     	sub	x20, x8, #0x20
1018c7da8:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c7dac:     	add	x8, x8, #0xf50
1018c7db0:     	sub	x8, x8, #0x20
1018c7db4:     	orr	x21, x8, #0x8000000000000000
1018c7db8:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c7dbc:     	ldr	x0, [x8, #0xc28]
1018c7dc0:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c7dc4:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7dc8:     	mov	x29, x29
1018c7dcc:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c7dd0:     	mov	x19, x0
1018c7dd4:     	mov	x8, #0x10               ; =16
1018c7dd8:     	movk	x8, #0xd000, lsl #48
1018c7ddc:     	mov	w9, #0x41               ; =65
1018c7de0:     	str	x21, [sp, #-0x10]!
1018c7de4:     	orr	x0, x8, #0x7
1018c7de8:     	orr	x1, x20, #0x8000000000000000
1018c7dec:     	orr	x7, x8, x9
1018c7df0:     	mov	x2, #0x0                ; =0
1018c7df4:     	mov	x3, #0x0                ; =0
1018c7df8:     	mov	x4, x19
1018c7dfc:     	mov	x5, #0x0                ; =0
1018c7e00:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c7e04:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c7e08:     	add	sp, sp, #0x10
1018c7e0c:     	mov	x20, x0
1018c7e10:     	mov	x25, x1
1018c7e14:     	mov	x0, x19
1018c7e18:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c7e1c:     	mov	x24, #0x0               ; =0
1018c7e20:     	mov	x28, #0x0               ; =0
1018c7e24:     	mov	x22, #0x0               ; =0
1018c7e28:     	and	x19, x25, #0xffffffffffffff00
1018c7e2c:     	mov	w8, #0x2                ; =2
1018c7e30:     	mov	w26, #0x1               ; =1
1018c7e34:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c7e38:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c7e3c:     	add	x8, x8, #0x4a0
1018c7e40:     	sub	x20, x8, #0x20
1018c7e44:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c7e48:     	add	x8, x8, #0x4c0
1018c7e4c:     	sub	x8, x8, #0x20
1018c7e50:     	orr	x21, x8, #0x8000000000000000
1018c7e54:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c7e58:     	ldr	x0, [x8, #0xc28]
1018c7e5c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c7e60:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7e64:     	mov	x29, x29
1018c7e68:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c7e6c:     	mov	x19, x0
1018c7e70:     	mov	x8, #0x12               ; =18
1018c7e74:     	movk	x8, #0x1000, lsl #48
1018c7e78:     	mov	w9, #0x24               ; =36
1018c7e7c:     	mov	x10, #0x10              ; =16
1018c7e80:     	movk	x10, #0xd000, lsl #48
1018c7e84:     	str	x21, [sp, #-0x10]!
1018c7e88:     	orr	x0, x8, #0x4
1018c7e8c:     	orr	x1, x20, #0x8000000000000000
1018c7e90:     	orr	x7, x10, x9
1018c7e94:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c7e98:     	ldr	w19, [x21]
1018c7e9c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c7ea0:     	add	x8, x8, #0x6b0
1018c7ea4:     	sub	x21, x8, #0x20
1018c7ea8:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c7eac:     	add	x8, x8, #0x6d0
1018c7eb0:     	sub	x8, x8, #0x20
1018c7eb4:     	orr	x22, x8, #0x8000000000000000
1018c7eb8:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c7ebc:     	ldr	x0, [x8, #0xc28]
1018c7ec0:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c7ec4:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7ec8:     	mov	x29, x29
1018c7ecc:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c7ed0:     	mov	x20, x0
1018c7ed4:     	mov	x8, #0x10               ; =16
1018c7ed8:     	movk	x8, #0xd000, lsl #48
1018c7edc:     	mov	w9, #0x23               ; =35
1018c7ee0:     	str	x22, [sp, #-0x10]!
1018c7ee4:     	orr	x0, x8, #0x6
1018c7ee8:     	orr	x1, x21, #0x8000000000000000
1018c7eec:     	orr	x7, x8, x9
1018c7ef0:     	mov	x2, #0x0                ; =0
1018c7ef4:     	mov	x3, #0x0                ; =0
1018c7ef8:     	mov	x4, x20
1018c7efc:     	mov	x5, #0x0                ; =0
1018c7f00:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c7f04:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c7f08:     	add	sp, sp, #0x10
1018c7f0c:     	mov	x21, x0
1018c7f10:     	mov	x22, x1
1018c7f14:     	mov	x0, x20
1018c7f18:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c7f1c:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018c7f20:     	add	x0, x0, #0x580
1018c7f24:     	adrp	x1, 0x10373d000 <_xmlXPathRegisterNs+0x10373d000>
1018c7f28:     	add	x1, x1, #0x1f0
1018c7f2c:     	bl	0x100005134 <__text+0x1ffc>
1018c7f30:     	mov	w1, #0x48               ; =72
1018c7f34:     	mov	w2, #0x7                ; =7
1018c7f38:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018c7f3c:     	mov	x20, x0
1018c7f40:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018c7f44:     	ldr	q0, [x8, #0xf20]
1018c7f48:     	str	q0, [x0, #0x10]
1018c7f4c:     	mov	x0, x19
1018c7f50:     	bl	0x10057b714 <__text+0x5785dc>
1018c7f54:     	mov	x19, x0
1018c7f58:     	mov	x23, x1
1018c7f5c:     	adrp	x8, 0x104164000 <_xmlXPathRegisterNs+0x104164000>
1018c7f60:     	ldr	x8, [x8, #0xe78]
1018c7f64:     	str	x8, [x20, #0x38]
1018c7f68:     	bl	0x1018c8f28 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84588>
1018c7f6c:     	str	x0, [x20, #0x40]
1018c7f70:     	stp	x19, x23, [x20, #0x20]
1018c7f74:     	mov	x0, x21
1018c7f78:     	mov	x1, x22
1018c7f7c:     	mov	x2, x20
1018c7f80:     	bl	0x1035a7abc <_xmlXPathRegisterNs+0x1035a7abc>
1018c7f84:     	mov	x25, x0
1018c7f88:     	mov	x27, x1
1018c7f8c:     	mov	x0, x22
1018c7f90:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c7f94:     	mov	x0, x20
1018c7f98:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
1018c7f9c:     	b	0x1018c8664 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83cc4>
1018c7fa0:     	mov	x22, #0x6f00            ; =28416
1018c7fa4:     	movk	x22, #0x6b6f, lsl #16
1018c7fa8:     	movk	x22, #0x616d, lsl #32
1018c7fac:     	movk	x22, #0x6b72, lsl #48
1018c7fb0:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c7fb4:     	add	x8, x8, #0x260
1018c7fb8:     	sub	x20, x8, #0x20
1018c7fbc:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c7fc0:     	add	x8, x8, #0x280
1018c7fc4:     	sub	x8, x8, #0x20
1018c7fc8:     	orr	x21, x8, #0x8000000000000000
1018c7fcc:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c7fd0:     	ldr	x0, [x8, #0xc28]
1018c7fd4:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c7fd8:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c7fdc:     	mov	x29, x29
1018c7fe0:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c7fe4:     	mov	x19, x0
1018c7fe8:     	mov	x8, #0x10               ; =16
1018c7fec:     	movk	x8, #0xd000, lsl #48
1018c7ff0:     	str	x21, [sp, #-0x10]!
1018c7ff4:     	orr	x1, x20, #0x8000000000000000
1018c7ff8:     	add	x7, x8, #0x1d
1018c7ffc:     	mov	x0, #0x10               ; =16
1018c8000:     	movk	x0, #0xd000, lsl #48
1018c8004:     	mov	x2, #0x0                ; =0
1018c8008:     	mov	x3, #0x0                ; =0
1018c800c:     	mov	x4, x19
1018c8010:     	mov	x5, #0x0                ; =0
1018c8014:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c8018:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c801c:     	add	sp, sp, #0x10
1018c8020:     	mov	x25, x0
1018c8024:     	mov	x27, x1
1018c8028:     	mov	x0, x19
1018c802c:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c8030:     	mov	x23, #0x0               ; =0
1018c8034:     	mov	x24, #0x0               ; =0
1018c8038:     	mov	w8, #0x0                ; =0
1018c803c:     	and	x19, x25, #0xffffffffffffff00
1018c8040:     	adrp	x28, 0x104167000 <_xmlXPathRegisterNs+0x104167000>
1018c8044:     	ldr	x28, [x28, #0x650]
1018c8048:     	mov	x20, #-0x1800000000000000 ; =-1729382256910270464
1018c804c:     	mov	w26, #0x62              ; =98
1018c8050:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c8054:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8058:     	add	x8, x8, #0x330
1018c805c:     	sub	x8, x8, #0x20
1018c8060:     	orr	x20, x8, #0x8000000000000000
1018c8064:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c8068:     	ldr	x0, [x8, #0xc28]
1018c806c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c8070:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c8074:     	mov	x29, x29
1018c8078:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c807c:     	mov	x19, x0
1018c8080:     	mov	x8, #0x10               ; =16
1018c8084:     	movk	x8, #0xd000, lsl #48
1018c8088:     	str	x20, [sp, #-0x10]!
1018c808c:     	mov	x0, #0x7241             ; =29249
1018c8090:     	movk	x0, #0x6863, lsl #16
1018c8094:     	movk	x0, #0x7669, lsl #32
1018c8098:     	movk	x0, #0x2065, lsl #48
1018c809c:     	mov	x1, #0x6c43             ; =27715
1018c80a0:     	movk	x1, #0x6165, lsl #16
1018c80a4:     	movk	x1, #0x6572, lsl #32
1018c80a8:     	movk	x1, #0xef64, lsl #48
1018c80ac:     	add	x7, x8, #0x1a
1018c80b0:     	mov	x2, #0x0                ; =0
1018c80b4:     	mov	x3, #0x0                ; =0
1018c80b8:     	mov	x4, x19
1018c80bc:     	mov	x5, #0x0                ; =0
1018c80c0:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c80c4:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c80c8:     	add	sp, sp, #0x10
1018c80cc:     	mov	x25, x0
1018c80d0:     	mov	x27, x1
1018c80d4:     	mov	x0, x19
1018c80d8:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c80dc:     	mov	x23, #0x0               ; =0
1018c80e0:     	mov	x24, #0x0               ; =0
1018c80e4:     	mov	w8, #0x0                ; =0
1018c80e8:     	and	x19, x25, #0xffffffffffffff00
1018c80ec:     	mov	x22, #0x7200            ; =29184
1018c80f0:     	movk	x22, #0x6863, lsl #16
1018c80f4:     	movk	x22, #0x7669, lsl #32
1018c80f8:     	movk	x22, #0x6265, lsl #48
1018c80fc:     	adrp	x28, 0x104167000 <_xmlXPathRegisterNs+0x104167000>
1018c8100:     	ldr	x28, [x28, #0x650]
1018c8104:     	mov	x20, #0x786f            ; =30831
1018c8108:     	movk	x20, #0xea00, lsl #48
1018c810c:     	mov	w26, #0x61              ; =97
1018c8110:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c8114:     	ldp	x0, x19, [x21, #0x8]
1018c8118:     	ldr	x21, [x21, #0x18]
1018c811c:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c8120:     	mov	x8, #-0x2000000000000000 ; =-2305843009213693952
1018c8124:     	stp	xzr, x8, [x29, #-0x60]
1018c8128:     	sub	x20, x29, #0x60
1018c812c:     	mov	w0, #0x25               ; =37
1018c8130:     	bl	0x1035a9fac <_xmlXPathRegisterNs+0x1035a9fac>
1018c8134:     	ldur	x0, [x29, #-0x58]
1018c8138:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c813c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8140:     	add	x8, x8, #0x1c0
1018c8144:     	sub	x8, x8, #0x20
1018c8148:     	orr	x8, x8, #0x8000000000000000
1018c814c:     	mov	x22, #0x10              ; =16
1018c8150:     	movk	x22, #0xd000, lsl #48
1018c8154:     	orr	x9, x22, #0x3
1018c8158:     	stp	x9, x8, [x29, #-0x60]
1018c815c:     	mov	x0, x19
1018c8160:     	mov	x1, x21
1018c8164:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018c8168:     	mov	x0, x21
1018c816c:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c8170:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8174:     	add	x8, x8, #0x1e0
1018c8178:     	sub	x8, x8, #0x20
1018c817c:     	orr	x1, x8, #0x8000000000000000
1018c8180:     	mov	x0, #0x10               ; =16
1018c8184:     	movk	x0, #0xd000, lsl #48
1018c8188:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018c818c:     	ldp	x19, x20, [x29, #-0x60]
1018c8190:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8194:     	add	x8, x8, #0x200
1018c8198:     	sub	x8, x8, #0x20
1018c819c:     	orr	x23, x8, #0x8000000000000000
1018c81a0:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c81a4:     	ldr	x0, [x8, #0xc28]
1018c81a8:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c81ac:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c81b0:     	mov	x29, x29
1018c81b4:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c81b8:     	mov	x21, x0
1018c81bc:     	mov	w8, #0x4f               ; =79
1018c81c0:     	str	x23, [sp, #-0x10]!
1018c81c4:     	orr	x7, x22, x8
1018c81c8:     	b	0x1018c859c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83bfc>
1018c81cc:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c81d0:     	add	x8, x8, #0x180
1018c81d4:     	sub	x20, x8, #0x20
1018c81d8:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018c81dc:     	add	x8, x8, #0x1a0
1018c81e0:     	sub	x8, x8, #0x20
1018c81e4:     	orr	x21, x8, #0x8000000000000000
1018c81e8:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c81ec:     	ldr	x0, [x8, #0xc28]
1018c81f0:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c81f4:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c81f8:     	mov	x29, x29
1018c81fc:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c8200:     	mov	x19, x0
1018c8204:     	mov	x8, #0x10               ; =16
1018c8208:     	movk	x8, #0xd000, lsl #48
1018c820c:     	mov	w9, #0x27               ; =39
1018c8210:     	str	x21, [sp, #-0x10]!
1018c8214:     	orr	x0, x8, #0x3
1018c8218:     	orr	x1, x20, #0x8000000000000000
1018c821c:     	orr	x7, x8, x9
1018c8220:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c8224:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8228:     	add	x8, x8, #0x550
1018c822c:     	sub	x8, x8, #0x20
1018c8230:     	orr	x20, x8, #0x8000000000000000
1018c8234:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c8238:     	ldr	x0, [x8, #0xc28]
1018c823c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c8240:     	mov	x19, x0
1018c8244:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c8248:     	mov	x29, x29
1018c824c:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c8250:     	mov	x21, x0
1018c8254:     	mov	w8, #0x23               ; =35
1018c8258:     	mov	x22, #0x10              ; =16
1018c825c:     	movk	x22, #0xd000, lsl #48
1018c8260:     	str	x20, [sp, #-0x10]!
1018c8264:     	mov	x0, #0x654e             ; =25934
1018c8268:     	movk	x0, #0x7478, lsl #16
1018c826c:     	movk	x0, #0x7420, lsl #32
1018c8270:     	movk	x0, #0x6d69, lsl #48
1018c8274:     	mov	x1, #0x2c65             ; =11365
1018c8278:     	movk	x1, #0x6820, lsl #16
1018c827c:     	movk	x1, #0x6c6f, lsl #32
1018c8280:     	movk	x1, #0xef64, lsl #48
1018c8284:     	mov	x23, #-0x2000000000000000 ; =-2305843009213693952
1018c8288:     	orr	x7, x22, x8
1018c828c:     	mov	x2, #0x0                ; =0
1018c8290:     	mov	x3, #0x0                ; =0
1018c8294:     	mov	x4, x21
1018c8298:     	mov	x5, #0x0                ; =0
1018c829c:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c82a0:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c82a4:     	add	sp, sp, #0x10
1018c82a8:     	mov	x26, x0
1018c82ac:     	mov	x20, x1
1018c82b0:     	mov	x0, x21
1018c82b4:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c82b8:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c82bc:     	add	x8, x8, #0x590
1018c82c0:     	sub	x21, x8, #0x20
1018c82c4:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c82c8:     	add	x8, x8, #0x5c0
1018c82cc:     	sub	x8, x8, #0x20
1018c82d0:     	orr	x24, x8, #0x8000000000000000
1018c82d4:     	mov	x0, x19
1018c82d8:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c82dc:     	mov	x29, x29
1018c82e0:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c82e4:     	mov	x19, x0
1018c82e8:     	mov	w8, #0x2d               ; =45
1018c82ec:     	str	x24, [sp, #-0x10]!
1018c82f0:     	add	x0, x22, #0x18
1018c82f4:     	orr	x1, x21, #0x8000000000000000
1018c82f8:     	orr	x7, x22, x8
1018c82fc:     	mov	x2, #0x0                ; =0
1018c8300:     	mov	x3, #0x0                ; =0
1018c8304:     	mov	x4, x19
1018c8308:     	mov	x5, #0x0                ; =0
1018c830c:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c8310:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c8314:     	add	sp, sp, #0x10
1018c8318:     	mov	x24, x0
1018c831c:     	mov	x28, x1
1018c8320:     	mov	x0, x19
1018c8324:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c8328:     	mov	x27, #0x0               ; =0
1018c832c:     	mov	x25, #0x0               ; =0
1018c8330:     	and	x22, x26, #0xffffffffffffff00
1018c8334:     	mov	w8, #0x4                ; =4
1018c8338:     	mov	w19, #0x120000          ; =1179648
1018c833c:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c8340:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c8344:     	add	x8, x8, #0x140
1018c8348:     	sub	x20, x8, #0x20
1018c834c:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c8350:     	add	x8, x8, #0x180
1018c8354:     	sub	x8, x8, #0x20
1018c8358:     	orr	x21, x8, #0x8000000000000000
1018c835c:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c8360:     	ldr	x0, [x8, #0xc28]
1018c8364:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c8368:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c836c:     	mov	x29, x29
1018c8370:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c8374:     	mov	x19, x0
1018c8378:     	mov	w8, #0x22               ; =34
1018c837c:     	mov	x9, #0x10               ; =16
1018c8380:     	movk	x9, #0xd000, lsl #48
1018c8384:     	mov	w10, #0x29              ; =41
1018c8388:     	str	x21, [sp, #-0x10]!
1018c838c:     	orr	x0, x9, x8
1018c8390:     	orr	x1, x20, #0x8000000000000000
1018c8394:     	orr	x7, x9, x10
1018c8398:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c839c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c83a0:     	add	x8, x8, #0x920
1018c83a4:     	sub	x20, x8, #0x20
1018c83a8:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c83ac:     	add	x8, x8, #0x960
1018c83b0:     	sub	x8, x8, #0x20
1018c83b4:     	orr	x21, x8, #0x8000000000000000
1018c83b8:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c83bc:     	ldr	x0, [x8, #0xc28]
1018c83c0:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c83c4:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c83c8:     	mov	x29, x29
1018c83cc:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c83d0:     	mov	x19, x0
1018c83d4:     	mov	w8, #0x24               ; =36
1018c83d8:     	mov	x9, #0x12               ; =18
1018c83dc:     	movk	x9, #0x1000, lsl #48
1018c83e0:     	mov	x10, #0x10              ; =16
1018c83e4:     	movk	x10, #0xd000, lsl #48
1018c83e8:     	str	x21, [sp, #-0x10]!
1018c83ec:     	orr	x0, x9, x8
1018c83f0:     	orr	x1, x20, #0x8000000000000000
1018c83f4:     	add	x7, x10, #0x30
1018c83f8:     	mov	x2, #0x0                ; =0
1018c83fc:     	mov	x3, #0x0                ; =0
1018c8400:     	mov	x4, x19
1018c8404:     	mov	x5, #0x0                ; =0
1018c8408:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c840c:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c8410:     	add	sp, sp, #0x10
1018c8414:     	mov	x25, x0
1018c8418:     	mov	x27, x1
1018c841c:     	mov	x0, x19
1018c8420:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c8424:     	mov	x23, #0x0               ; =0
1018c8428:     	mov	x24, #0x0               ; =0
1018c842c:     	mov	w8, #0x0                ; =0
1018c8430:     	and	x19, x25, #0xffffffffffffff00
1018c8434:     	mov	x9, #0x636f             ; =25455
1018c8438:     	movk	x9, #0xea00, lsl #48
1018c843c:     	add	x20, x9, #0x8fd
1018c8440:     	mov	x22, #0x6500            ; =25856
1018c8444:     	movk	x22, #0x7261, lsl #16
1018c8448:     	movk	x22, #0x2e74, lsl #32
1018c844c:     	movk	x22, #0x6966, lsl #48
1018c8450:     	adrp	x28, 0x104167000 <_xmlXPathRegisterNs+0x104167000>
1018c8454:     	ldr	x28, [x28, #0x650]
1018c8458:     	mov	w26, #0x68              ; =104
1018c845c:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c8460:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8464:     	add	x8, x8, #0xbf0
1018c8468:     	sub	x20, x8, #0x20
1018c846c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8470:     	add	x8, x8, #0xc20
1018c8474:     	sub	x8, x8, #0x20
1018c8478:     	orr	x21, x8, #0x8000000000000000
1018c847c:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c8480:     	ldr	x0, [x8, #0xc28]
1018c8484:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c8488:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c848c:     	mov	x29, x29
1018c8490:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c8494:     	mov	x19, x0
1018c8498:     	mov	x8, #0x10               ; =16
1018c849c:     	movk	x8, #0xd000, lsl #48
1018c84a0:     	str	x21, [sp, #-0x10]!
1018c84a4:     	add	x0, x8, #0x12
1018c84a8:     	orr	x1, x20, #0x8000000000000000
1018c84ac:     	add	x7, x8, #0x1f
1018c84b0:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c84b4:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c84b8:     	add	x8, x8, #0x480
1018c84bc:     	sub	x20, x8, #0x20
1018c84c0:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c84c4:     	add	x8, x8, #0x4c0
1018c84c8:     	sub	x8, x8, #0x20
1018c84cc:     	orr	x21, x8, #0x8000000000000000
1018c84d0:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c84d4:     	ldr	x0, [x8, #0xc28]
1018c84d8:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c84dc:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c84e0:     	mov	x29, x29
1018c84e4:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c84e8:     	mov	x19, x0
1018c84ec:     	mov	w8, #0x26               ; =38
1018c84f0:     	mov	x9, #0x10               ; =16
1018c84f4:     	movk	x9, #0xd000, lsl #48
1018c84f8:     	str	x21, [sp, #-0x10]!
1018c84fc:     	orr	x0, x9, x8
1018c8500:     	orr	x1, x20, #0x8000000000000000
1018c8504:     	add	x7, x9, #0x39
1018c8508:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c850c:     	stp	xzr, x8, [x29, #-0x60]
1018c8510:     	sub	x20, x29, #0x60
1018c8514:     	mov	w0, #0x22               ; =34
1018c8518:     	bl	0x1035a9fac <_xmlXPathRegisterNs+0x1035a9fac>
1018c851c:     	ldur	x0, [x29, #-0x58]
1018c8520:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c8524:     	mov	x23, #0x10              ; =16
1018c8528:     	movk	x23, #0xd000, lsl #48
1018c852c:     	stp	x23, x21, [x29, #-0x60]
1018c8530:     	mov	x0, x22
1018c8534:     	mov	x1, x19
1018c8538:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018c853c:     	mov	x0, x19
1018c8540:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c8544:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8548:     	add	x8, x8, #0x1e0
1018c854c:     	sub	x8, x8, #0x20
1018c8550:     	orr	x1, x8, #0x8000000000000000
1018c8554:     	mov	x0, #0x10               ; =16
1018c8558:     	movk	x0, #0xd000, lsl #48
1018c855c:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018c8560:     	ldp	x19, x20, [x29, #-0x60]
1018c8564:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8568:     	add	x8, x8, #0x280
1018c856c:     	sub	x8, x8, #0x20
1018c8570:     	orr	x22, x8, #0x8000000000000000
1018c8574:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c8578:     	ldr	x0, [x8, #0xc28]
1018c857c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c8580:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c8584:     	mov	x29, x29
1018c8588:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c858c:     	mov	x21, x0
1018c8590:     	mov	w8, #0x4c               ; =76
1018c8594:     	str	x22, [sp, #-0x10]!
1018c8598:     	orr	x7, x23, x8
1018c859c:     	mov	x0, x19
1018c85a0:     	mov	x1, x20
1018c85a4:     	mov	x2, #0x0                ; =0
1018c85a8:     	mov	x3, #0x0                ; =0
1018c85ac:     	mov	x4, x21
1018c85b0:     	mov	x5, #0x0                ; =0
1018c85b4:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c85b8:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c85bc:     	add	sp, sp, #0x10
1018c85c0:     	mov	x25, x0
1018c85c4:     	mov	x27, x1
1018c85c8:     	mov	x0, x20
1018c85cc:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018c85d0:     	mov	x0, x21
1018c85d4:     	b	0x1018c8660 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83cc0>
1018c85d8:     	mov	x25, #0x0               ; =0
1018c85dc:     	mov	x19, #0x0               ; =0
1018c85e0:     	and	x22, x26, #0xffffffffffffff00
1018c85e4:     	mov	w8, #0x3                ; =3
1018c85e8:     	b	0x1018c8688 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ce8>
1018c85ec:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c85f0:     	add	x8, x8, #0x170
1018c85f4:     	sub	x21, x8, #0x20
1018c85f8:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c85fc:     	add	x8, x8, #0x190
1018c8600:     	sub	x8, x8, #0x20
1018c8604:     	orr	x22, x8, #0x8000000000000000
1018c8608:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c860c:     	ldr	x0, [x8, #0xc28]
1018c8610:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c8614:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c8618:     	mov	x29, x29
1018c861c:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c8620:     	mov	x19, x0
1018c8624:     	str	x22, [sp, #-0x10]!
1018c8628:     	orr	x1, x21, #0x8000000000000000
1018c862c:     	add	x7, x20, #0x1e
1018c8630:     	mov	x0, #0x10               ; =16
1018c8634:     	movk	x0, #0xd000, lsl #48
1018c8638:     	mov	x2, #0x0                ; =0
1018c863c:     	mov	x3, #0x0                ; =0
1018c8640:     	mov	x4, x19
1018c8644:     	mov	x5, #0x0                ; =0
1018c8648:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c864c:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c8650:     	add	sp, sp, #0x10
1018c8654:     	mov	x25, x0
1018c8658:     	mov	x27, x1
1018c865c:     	mov	x0, x19
1018c8660:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c8664:     	mov	x20, #0x0               ; =0
1018c8668:     	mov	x23, #0x0               ; =0
1018c866c:     	mov	x24, #0x0               ; =0
1018c8670:     	mov	w8, #0x0                ; =0
1018c8674:     	mov	x26, #0x0               ; =0
1018c8678:     	mov	x22, #0x0               ; =0
1018c867c:     	and	x19, x25, #0xffffffffffffff00
1018c8680:     	adrp	x28, 0x104167000 <_xmlXPathRegisterNs+0x104167000>
1018c8684:     	ldr	x28, [x28, #0x650]
1018c8688:     	ldur	x10, [x29, #-0x68]
1018c868c:     	and	x9, x26, #0xff
1018c8690:     	orr	x9, x22, x9
1018c8694:     	stp	x9, x20, [x10]
1018c8698:     	and	x9, x25, #0xff
1018c869c:     	orr	x9, x19, x9
1018c86a0:     	stp	x9, x27, [x10, #0x10]
1018c86a4:     	stp	x23, x24, [x10, #0x20]
1018c86a8:     	str	x28, [x10, #0x30]
1018c86ac:     	strb	w8, [x10, #0x38]
1018c86b0:     	sub	sp, x29, #0x50
1018c86b4:     	ldp	x29, x30, [sp, #0x50]
1018c86b8:     	ldp	x20, x19, [sp, #0x40]
1018c86bc:     	ldp	x22, x21, [sp, #0x30]
1018c86c0:     	ldp	x24, x23, [sp, #0x20]
1018c86c4:     	ldp	x26, x25, [sp, #0x10]
1018c86c8:     	ldp	x28, x27, [sp], #0x60
1018c86cc:     	ret
1018c86d0:     	cmp	w20, #0x2
1018c86d4:     	b.ne	0x1018c885c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83ebc>
1018c86d8:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c86dc:     	add	x8, x8, #0x3e0
1018c86e0:     	adrp	x9, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c86e4:     	add	x9, x9, #0x420
1018c86e8:     	sub	x8, x8, #0x20
1018c86ec:     	sub	x9, x9, #0x20
1018c86f0:     	orr	x9, x9, #0x8000000000000000
1018c86f4:     	mov	w10, #0x22              ; =34
1018c86f8:     	mov	x11, #0x10              ; =16
1018c86fc:     	movk	x11, #0xd000, lsl #48
1018c8700:     	mov	w12, #0x26              ; =38
1018c8704:     	str	x9, [sp, #-0x10]!
1018c8708:     	orr	x0, x11, x10
1018c870c:     	orr	x1, x8, #0x8000000000000000
1018c8710:     	orr	x7, x11, x12
1018c8714:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c8718:     	cmp	x19, #0x2
1018c871c:     	b.eq	0x1018c8b94 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf841f4>
1018c8720:     	cmp	x19, #0x3
1018c8724:     	b.ne	0x1018c8ad4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84134>
1018c8728:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c872c:     	add	x8, x8, #0x710
1018c8730:     	sub	x20, x8, #0x20
1018c8734:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8738:     	add	x8, x8, #0x740
1018c873c:     	sub	x8, x8, #0x20
1018c8740:     	orr	x21, x8, #0x8000000000000000
1018c8744:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c8748:     	ldr	x0, [x8, #0xc28]
1018c874c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c8750:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c8754:     	mov	x29, x29
1018c8758:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c875c:     	mov	x19, x0
1018c8760:     	mov	x8, #0x10               ; =16
1018c8764:     	movk	x8, #0xd000, lsl #48
1018c8768:     	str	x21, [sp, #-0x10]!
1018c876c:     	add	x0, x8, #0x1e
1018c8770:     	orr	x1, x20, #0x8000000000000000
1018c8774:     	add	x7, x8, #0x15
1018c8778:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c877c:     	cbnz	w8, 0x1018c8a38 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84098>
1018c8780:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c8784:     	add	x8, x8, #0xc30
1018c8788:     	sub	x21, x8, #0x20
1018c878c:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c8790:     	add	x8, x8, #0xc90
1018c8794:     	sub	x8, x8, #0x20
1018c8798:     	orr	x25, x8, #0x8000000000000000
1018c879c:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c87a0:     	ldr	x0, [x8, #0xc28]
1018c87a4:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c87a8:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c87ac:     	mov	x29, x29
1018c87b0:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c87b4:     	mov	x19, x0
1018c87b8:     	mov	x8, #0x10               ; =16
1018c87bc:     	movk	x8, #0xd000, lsl #48
1018c87c0:     	mov	w9, #0x46               ; =70
1018c87c4:     	str	x25, [sp, #-0x10]!
1018c87c8:     	orr	x0, x8, x9
1018c87cc:     	orr	x1, x21, #0x8000000000000000
1018c87d0:     	add	x7, x8, #0x35
1018c87d4:     	mov	x2, #0x0                ; =0
1018c87d8:     	mov	x3, #0x0                ; =0
1018c87dc:     	mov	x4, x19
1018c87e0:     	mov	x5, #0x0                ; =0
1018c87e4:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c87e8:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c87ec:     	add	sp, sp, #0x10
1018c87f0:     	mov	x25, x0
1018c87f4:     	mov	x27, x1
1018c87f8:     	mov	x0, x19
1018c87fc:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c8800:     	mov	x0, x20
1018c8804:     	mov	x1, x24
1018c8808:     	mov	x2, x23
1018c880c:     	mov	x3, x22
1018c8810:     	mov	w4, #0x0                ; =0
1018c8814:     	bl	0x10008970c <__text+0x865d4>
1018c8818:     	b	0x1018c8664 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83cc4>
1018c881c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8820:     	add	x8, x8, #0x460
1018c8824:     	sub	x8, x8, #0x20
1018c8828:     	adrp	x9, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c882c:     	add	x9, x9, #0x4a0
1018c8830:     	sub	x9, x9, #0x20
1018c8834:     	orr	x9, x9, #0x8000000000000000
1018c8838:     	mov	x10, #0x12              ; =18
1018c883c:     	movk	x10, #0x1000, lsl #48
1018c8840:     	mov	x11, #0x10              ; =16
1018c8844:     	movk	x11, #0xd000, lsl #48
1018c8848:     	str	x9, [sp, #-0x10]!
1018c884c:     	add	x0, x10, #0x1e
1018c8850:     	orr	x1, x8, #0x8000000000000000
1018c8854:     	add	x7, x11, #0x30
1018c8858:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c885c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8860:     	add	x8, x8, #0x360
1018c8864:     	sub	x8, x8, #0x20
1018c8868:     	adrp	x9, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c886c:     	add	x9, x9, #0x390
1018c8870:     	sub	x9, x9, #0x20
1018c8874:     	orr	x9, x9, #0x8000000000000000
1018c8878:     	mov	x10, #0x10              ; =16
1018c887c:     	movk	x10, #0xd000, lsl #48
1018c8880:     	str	x9, [sp, #-0x10]!
1018c8884:     	add	x0, x10, #0x16
1018c8888:     	orr	x1, x8, #0x8000000000000000
1018c888c:     	add	x7, x10, #0x33
1018c8890:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c8894:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c8898:     	add	x8, x8, #0xb60
1018c889c:     	sub	x21, x8, #0x20
1018c88a0:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c88a4:     	add	x8, x8, #0xb20
1018c88a8:     	sub	x8, x8, #0x20
1018c88ac:     	orr	x25, x8, #0x8000000000000000
1018c88b0:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c88b4:     	ldr	x0, [x8, #0xc28]
1018c88b8:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c88bc:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c88c0:     	mov	x29, x29
1018c88c4:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c88c8:     	mov	x19, x0
1018c88cc:     	mov	w8, #0x25               ; =37
1018c88d0:     	mov	x9, #0x10               ; =16
1018c88d4:     	movk	x9, #0xd000, lsl #48
1018c88d8:     	mov	w10, #0x2b              ; =43
1018c88dc:     	str	x25, [sp, #-0x10]!
1018c88e0:     	orr	x0, x9, x10
1018c88e4:     	orr	x1, x21, #0x8000000000000000
1018c88e8:     	orr	x7, x9, x8
1018c88ec:     	mov	x2, #0x0                ; =0
1018c88f0:     	mov	x3, #0x0                ; =0
1018c88f4:     	mov	x4, x19
1018c88f8:     	mov	x5, #0x0                ; =0
1018c88fc:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c8900:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c8904:     	add	sp, sp, #0x10
1018c8908:     	mov	x25, x0
1018c890c:     	mov	x27, x1
1018c8910:     	mov	x0, x19
1018c8914:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c8918:     	mov	x0, x20
1018c891c:     	mov	x1, x24
1018c8920:     	mov	x2, x23
1018c8924:     	mov	x3, x22
1018c8928:     	mov	w4, #0x2                ; =2
1018c892c:     	bl	0x10008970c <__text+0x865d4>
1018c8930:     	b	0x1018c8664 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83cc4>
1018c8934:     	cbnz	x26, 0x1018c8c64 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf842c4>
1018c8938:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c893c:     	add	x8, x8, #0xba0
1018c8940:     	sub	x8, x8, #0x20
1018c8944:     	adrp	x9, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8948:     	add	x9, x9, #0xb70
1018c894c:     	sub	x9, x9, #0x20
1018c8950:     	orr	x9, x9, #0x8000000000000000
1018c8954:     	mov	x10, #0x10              ; =16
1018c8958:     	movk	x10, #0xd000, lsl #48
1018c895c:     	str	x9, [sp, #-0x10]!
1018c8960:     	add	x0, x10, #0x35
1018c8964:     	orr	x1, x8, #0x8000000000000000
1018c8968:     	add	x7, x10, #0x1e
1018c896c:     	mov	x2, #0x0                ; =0
1018c8970:     	mov	x3, #0x0                ; =0
1018c8974:     	mov	x4, x19
1018c8978:     	mov	x5, #0x0                ; =0
1018c897c:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c8980:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c8984:     	add	sp, sp, #0x10
1018c8988:     	mov	x25, x0
1018c898c:     	mov	x27, x1
1018c8990:     	mov	x0, x19
1018c8994:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c8998:     	mov	x20, #0x0               ; =0
1018c899c:     	mov	x23, #0x0               ; =0
1018c89a0:     	mov	x24, #0x0               ; =0
1018c89a4:     	mov	w8, #0x0                ; =0
1018c89a8:     	b	0x1018c8678 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83cd8>
1018c89ac:     	orr	x8, x23, x24
1018c89b0:     	orr	x9, x20, x22
1018c89b4:     	orr	x9, x8, x9
1018c89b8:     	cbz	x9, 0x1018c8ca0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84300>
1018c89bc:     	orr	x8, x8, x22
1018c89c0:     	cmp	x20, #0x1
1018c89c4:     	ccmp	x8, #0x0, #0x0, eq
1018c89c8:     	b.eq	0x1018c8cf4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84354>
1018c89cc:     	cmp	x20, #0x2
1018c89d0:     	ccmp	x8, #0x0, #0x0, eq
1018c89d4:     	b.eq	0x1018c8d44 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf843a4>
1018c89d8:     	mov	x21, #0x10              ; =16
1018c89dc:     	movk	x21, #0xd000, lsl #48
1018c89e0:     	cmp	x20, #0x3
1018c89e4:     	ccmp	x8, #0x0, #0x0, eq
1018c89e8:     	b.eq	0x1018c8d9c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf843fc>
1018c89ec:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c89f0:     	add	x8, x8, #0xce0
1018c89f4:     	sub	x20, x8, #0x20
1018c89f8:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c89fc:     	add	x8, x8, #0xd50
1018c8a00:     	sub	x8, x8, #0x20
1018c8a04:     	orr	x22, x8, #0x8000000000000000
1018c8a08:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c8a0c:     	ldr	x0, [x8, #0xc28]
1018c8a10:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c8a14:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c8a18:     	mov	x29, x29
1018c8a1c:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c8a20:     	mov	x19, x0
1018c8a24:     	str	x22, [sp, #-0x10]!
1018c8a28:     	add	x0, x21, #0x52
1018c8a2c:     	orr	x1, x20, #0x8000000000000000
1018c8a30:     	add	x7, x21, #0x39
1018c8a34:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c8a38:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c8a3c:     	add	x8, x8, #0xa20
1018c8a40:     	sub	x21, x8, #0x20
1018c8a44:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c8a48:     	add	x8, x8, #0xa80
1018c8a4c:     	sub	x8, x8, #0x20
1018c8a50:     	orr	x25, x8, #0x8000000000000000
1018c8a54:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c8a58:     	ldr	x0, [x8, #0xc28]
1018c8a5c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c8a60:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c8a64:     	mov	x29, x29
1018c8a68:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c8a6c:     	mov	x19, x0
1018c8a70:     	mov	x8, #0x10               ; =16
1018c8a74:     	movk	x8, #0xd000, lsl #48
1018c8a78:     	mov	w9, #0x4a               ; =74
1018c8a7c:     	str	x25, [sp, #-0x10]!
1018c8a80:     	orr	x0, x8, x9
1018c8a84:     	orr	x1, x21, #0x8000000000000000
1018c8a88:     	add	x7, x8, #0x1a
1018c8a8c:     	mov	x2, #0x0                ; =0
1018c8a90:     	mov	x3, #0x0                ; =0
1018c8a94:     	mov	x4, x19
1018c8a98:     	mov	x5, #0x0                ; =0
1018c8a9c:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018c8aa0:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018c8aa4:     	add	sp, sp, #0x10
1018c8aa8:     	mov	x25, x0
1018c8aac:     	mov	x27, x1
1018c8ab0:     	mov	x0, x19
1018c8ab4:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018c8ab8:     	mov	x0, x20
1018c8abc:     	mov	x1, x24
1018c8ac0:     	mov	x2, x23
1018c8ac4:     	mov	x3, x22
1018c8ac8:     	mov	w4, #0x1                ; =1
1018c8acc:     	bl	0x10008970c <__text+0x865d4>
1018c8ad0:     	b	0x1018c8664 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83cc4>
1018c8ad4:     	ldr	x21, [x21]
1018c8ad8:     	mov	x8, #-0x2000000000000000 ; =-2305843009213693952
1018c8adc:     	stp	xzr, x8, [x29, #-0x60]
1018c8ae0:     	sub	x20, x29, #0x60
1018c8ae4:     	mov	w0, #0x4d               ; =77
1018c8ae8:     	bl	0x1035a9fac <_xmlXPathRegisterNs+0x1035a9fac>
1018c8aec:     	ldp	x8, x9, [x29, #-0x60]
1018c8af0:     	stp	x8, x9, [x29, #-0x60]
1018c8af4:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8af8:     	add	x8, x8, #0x860
1018c8afc:     	sub	x8, x8, #0x20
1018c8b00:     	mov	x9, #0x10               ; =16
1018c8b04:     	movk	x9, #0xd000, lsl #48
1018c8b08:     	add	x0, x9, #0x1f
1018c8b0c:     	orr	x1, x8, #0x8000000000000000
1018c8b10:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018c8b14:     	mov	x0, x21
1018c8b18:     	mov	x1, x19
1018c8b1c:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018c8b20:     	mov	x0, x21
1018c8b24:     	mov	x1, x19
1018c8b28:     	bl	0x1018c9388 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf849e8>
1018c8b2c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8b30:     	add	x8, x8, #0x890
1018c8b34:     	sub	x8, x8, #0x20
1018c8b38:     	mov	x9, #0x12               ; =18
1018c8b3c:     	movk	x9, #0x1000, lsl #48
1018c8b40:     	add	x0, x9, #0xa
1018c8b44:     	b	0x1018c61d4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf81834>
1018c8b48:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8b4c:     	add	x8, x8, #0x8b0
1018c8b50:     	sub	x20, x8, #0x20
1018c8b54:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8b58:     	add	x8, x8, #0x8d0
1018c8b5c:     	sub	x8, x8, #0x20
1018c8b60:     	orr	x21, x8, #0x8000000000000000
1018c8b64:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c8b68:     	ldr	x0, [x8, #0xc28]
1018c8b6c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c8b70:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c8b74:     	mov	x29, x29
1018c8b78:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c8b7c:     	mov	x19, x0
1018c8b80:     	mov	x8, #0x10               ; =16
1018c8b84:     	movk	x8, #0xd000, lsl #48
1018c8b88:     	str	x21, [sp, #-0x10]!
1018c8b8c:     	orr	x0, x8, #0xf
1018c8b90:     	b	0x1018c6fec <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8264c>
1018c8b94:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8b98:     	add	x8, x8, #0x770
1018c8b9c:     	sub	x20, x8, #0x20
1018c8ba0:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8ba4:     	add	x8, x8, #0x7b0
1018c8ba8:     	sub	x8, x8, #0x20
1018c8bac:     	orr	x21, x8, #0x8000000000000000
1018c8bb0:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c8bb4:     	ldr	x0, [x8, #0xc28]
1018c8bb8:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c8bbc:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c8bc0:     	mov	x29, x29
1018c8bc4:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c8bc8:     	mov	x19, x0
1018c8bcc:     	mov	x8, #0x10               ; =16
1018c8bd0:     	movk	x8, #0xd000, lsl #48
1018c8bd4:     	mov	w9, #0x2c               ; =44
1018c8bd8:     	str	x21, [sp, #-0x10]!
1018c8bdc:     	orr	x0, x8, x9
1018c8be0:     	orr	x1, x20, #0x8000000000000000
1018c8be4:     	add	x7, x8, #0x1c
1018c8be8:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c8bec:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8bf0:     	add	x8, x8, #0xaa0
1018c8bf4:     	sub	x8, x8, #0x20
1018c8bf8:     	adrp	x9, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8bfc:     	add	x9, x9, #0xad0
1018c8c00:     	sub	x9, x9, #0x20
1018c8c04:     	orr	x9, x9, #0x8000000000000000
1018c8c08:     	mov	x10, #0x10              ; =16
1018c8c0c:     	movk	x10, #0xd000, lsl #48
1018c8c10:     	mov	w11, #0x2a              ; =42
1018c8c14:     	str	x9, [sp, #-0x10]!
1018c8c18:     	add	x0, x10, #0x19
1018c8c1c:     	orr	x1, x8, #0x8000000000000000
1018c8c20:     	orr	x7, x10, x11
1018c8c24:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c8c28:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8c2c:     	add	x8, x8, #0x9b0
1018c8c30:     	sub	x8, x8, #0x20
1018c8c34:     	adrp	x9, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8c38:     	add	x9, x9, #0x9d0
1018c8c3c:     	sub	x9, x9, #0x20
1018c8c40:     	orr	x9, x9, #0x8000000000000000
1018c8c44:     	mov	w10, #0xb               ; =11
1018c8c48:     	mov	x11, #0x10              ; =16
1018c8c4c:     	movk	x11, #0xd000, lsl #48
1018c8c50:     	str	x9, [sp, #-0x10]!
1018c8c54:     	orr	x0, x11, x10
1018c8c58:     	orr	x1, x8, #0x8000000000000000
1018c8c5c:     	add	x7, x11, #0x1d
1018c8c60:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c8c64:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8c68:     	add	x8, x8, #0xb10
1018c8c6c:     	sub	x8, x8, #0x20
1018c8c70:     	adrp	x9, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018c8c74:     	add	x9, x9, #0xb70
1018c8c78:     	sub	x9, x9, #0x20
1018c8c7c:     	orr	x9, x9, #0x8000000000000000
1018c8c80:     	mov	x10, #0x10              ; =16
1018c8c84:     	movk	x10, #0xd000, lsl #48
1018c8c88:     	mov	w11, #0x48              ; =72
1018c8c8c:     	str	x9, [sp, #-0x10]!
1018c8c90:     	orr	x0, x10, x11
1018c8c94:     	orr	x1, x8, #0x8000000000000000
1018c8c98:     	add	x7, x10, #0x1e
1018c8c9c:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c8ca0:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c8ca4:     	add	x8, x8, #0xe70
1018c8ca8:     	sub	x20, x8, #0x20
1018c8cac:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c8cb0:     	add	x8, x8, #0xee0
1018c8cb4:     	sub	x8, x8, #0x20
1018c8cb8:     	orr	x21, x8, #0x8000000000000000
1018c8cbc:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c8cc0:     	ldr	x0, [x8, #0xc28]
1018c8cc4:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c8cc8:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c8ccc:     	mov	x29, x29
1018c8cd0:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c8cd4:     	mov	x19, x0
1018c8cd8:     	mov	x8, #0x10               ; =16
1018c8cdc:     	movk	x8, #0xd000, lsl #48
1018c8ce0:     	str	x21, [sp, #-0x10]!
1018c8ce4:     	add	x0, x8, #0x5d
1018c8ce8:     	orr	x1, x20, #0x8000000000000000
1018c8cec:     	add	x7, x8, #0x36
1018c8cf0:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c8cf4:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c8cf8:     	add	x8, x8, #0xda0
1018c8cfc:     	sub	x20, x8, #0x20
1018c8d00:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c8d04:     	add	x8, x8, #0xe20
1018c8d08:     	sub	x8, x8, #0x20
1018c8d0c:     	orr	x21, x8, #0x8000000000000000
1018c8d10:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c8d14:     	ldr	x0, [x8, #0xc28]
1018c8d18:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c8d1c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c8d20:     	mov	x29, x29
1018c8d24:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c8d28:     	mov	x19, x0
1018c8d2c:     	mov	x8, #0x10               ; =16
1018c8d30:     	movk	x8, #0xd000, lsl #48
1018c8d34:     	mov	w9, #0x65               ; =101
1018c8d38:     	str	x21, [sp, #-0x10]!
1018c8d3c:     	orr	x0, x8, x9
1018c8d40:     	b	0x1018c6fec <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8264c>
1018c8d44:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c8d48:     	add	x8, x8, #0xba0
1018c8d4c:     	sub	x20, x8, #0x20
1018c8d50:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c8d54:     	add	x8, x8, #0xbf0
1018c8d58:     	sub	x8, x8, #0x20
1018c8d5c:     	orr	x21, x8, #0x8000000000000000
1018c8d60:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c8d64:     	ldr	x0, [x8, #0xc28]
1018c8d68:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c8d6c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c8d70:     	mov	x29, x29
1018c8d74:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c8d78:     	mov	x19, x0
1018c8d7c:     	mov	w8, #0x28               ; =40
1018c8d80:     	mov	x9, #0x10               ; =16
1018c8d84:     	movk	x9, #0xd000, lsl #48
1018c8d88:     	str	x21, [sp, #-0x10]!
1018c8d8c:     	add	x0, x9, #0x39
1018c8d90:     	orr	x1, x20, #0x8000000000000000
1018c8d94:     	orr	x7, x9, x8
1018c8d98:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c8d9c:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c8da0:     	add	x8, x8, #0x990
1018c8da4:     	sub	x20, x8, #0x20
1018c8da8:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018c8dac:     	add	x8, x8, #0x9e0
1018c8db0:     	sub	x8, x8, #0x20
1018c8db4:     	orr	x22, x8, #0x8000000000000000
1018c8db8:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018c8dbc:     	ldr	x0, [x8, #0xc28]
1018c8dc0:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018c8dc4:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018c8dc8:     	mov	x29, x29
1018c8dcc:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018c8dd0:     	mov	x19, x0
1018c8dd4:     	str	x22, [sp, #-0x10]!
1018c8dd8:     	add	x0, x21, #0x3c
1018c8ddc:     	orr	x1, x20, #0x8000000000000000
1018c8de0:     	add	x7, x21, #0x22
1018c8de4:     	b	0x1018c8638 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83c98>
1018c8de8:     	adrp	x0, 0x104571000 <_xmlXPathRegisterNs+0x104571000>
1018c8dec:     	add	x0, x0, #0x538
1018c8df0:     	adrp	x1, 0x1018db000 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf96660>
1018c8df4:     	add	x1, x1, #0x62c
1018c8df8:     	bl	0x1035ae9e0 <_xmlXPathRegisterNs+0x1035ae9e0>
1018c8dfc:     	b	0x1018c7be0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf83240>
