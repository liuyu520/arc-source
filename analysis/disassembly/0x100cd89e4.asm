// Exact string-reference candidates: [{"string": "timeLastActiveAt", "string_address": "0x103953cd0", "adrp": "0x100cd8ae8", "add": "0x100cd8aec", "function_start": "0x100cd89e4", "function_end": "0x100cd8bf4", "bytes": 528}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
100cd89e4:     	stp	x20, x19, [sp, #-0x20]!
100cd89e8:     	stp	x29, x30, [sp, #0x10]
100cd89ec:     	add	x29, sp, #0x10
100cd89f0:     	mov	x19, x1
100cd89f4:     	mov	x20, x0
100cd89f8:     	mov	x0, #0x6165             ; =24933
100cd89fc:     	movk	x0, #0x6573, lsl #16
100cd8a00:     	movk	x0, #0x496c, lsl #32
100cd8a04:     	movk	x0, #0x44, lsl #48
100cd8a08:     	cmp	x20, x0
100cd8a0c:     	mov	x8, #-0x1900000000000000 ; =-1801439850948198400
100cd8a10:     	ccmp	x1, x8, #0x0, eq
100cd8a14:     	b.eq	0x100cd8a30 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x394090>
100cd8a18:     	mov	x1, #-0x1900000000000000 ; =-1801439850948198400
100cd8a1c:     	mov	x2, x20
100cd8a20:     	mov	x3, x19
100cd8a24:     	mov	w4, #0x0                ; =0
100cd8a28:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cd8a2c:     	tbz	w0, #0x0, 0x100cd8a48 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3940a8>
100cd8a30:     	mov	x0, x19
100cd8a34:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cd8a38:     	mov	w0, #0x0                ; =0
100cd8a3c:     	ldp	x29, x30, [sp, #0x10]
100cd8a40:     	ldp	x20, x19, [sp], #0x20
100cd8a44:     	ret
100cd8a48:     	mov	x1, #0x7574             ; =30068
100cd8a4c:     	movk	x1, #0x73, lsl #16
100cd8a50:     	movk	x1, #0xeb00, lsl #48
100cd8a54:     	mov	x0, #0x6873             ; =26739
100cd8a58:     	movk	x0, #0x7261, lsl #16
100cd8a5c:     	movk	x0, #0x5365, lsl #32
100cd8a60:     	movk	x0, #0x6174, lsl #48
100cd8a64:     	cmp	x20, x0
100cd8a68:     	b.ne	0x100cd8a74 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3940d4>
100cd8a6c:     	cmp	x19, x1
100cd8a70:     	b.eq	0x100cd8a88 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3940e8>
100cd8a74:     	mov	x2, x20
100cd8a78:     	mov	x3, x19
100cd8a7c:     	mov	w4, #0x0                ; =0
100cd8a80:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cd8a84:     	tbz	w0, #0x0, 0x100cd8a98 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3940f8>
100cd8a88:     	mov	x0, x19
100cd8a8c:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cd8a90:     	mov	w0, #0x1                ; =1
100cd8a94:     	b	0x100cd8a3c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x39409c>
100cd8a98:     	mov	x0, #0x6974             ; =26996
100cd8a9c:     	movk	x0, #0x6c74, lsl #16
100cd8aa0:     	movk	x0, #0x65, lsl #32
100cd8aa4:     	cmp	x20, x0
100cd8aa8:     	b.ne	0x100cd8ab8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x394118>
100cd8aac:     	mov	x8, #-0x1b00000000000000 ; =-1945555039024054272
100cd8ab0:     	cmp	x19, x8
100cd8ab4:     	b.eq	0x100cd8ad0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x394130>
100cd8ab8:     	mov	x1, #-0x1b00000000000000 ; =-1945555039024054272
100cd8abc:     	mov	x2, x20
100cd8ac0:     	mov	x3, x19
100cd8ac4:     	mov	w4, #0x0                ; =0
100cd8ac8:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cd8acc:     	tbz	w0, #0x0, 0x100cd8ae0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x394140>
100cd8ad0:     	mov	x0, x19
100cd8ad4:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cd8ad8:     	mov	w0, #0x2                ; =2
100cd8adc:     	b	0x100cd8a3c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x39409c>
100cd8ae0:     	mov	x8, #0x10               ; =16
100cd8ae4:     	movk	x8, #0xd000, lsl #48
100cd8ae8:     	adrp	x9, 0x103953000 <_xmlXPathRegisterNs+0x103953000>
100cd8aec:     	add	x9, x9, #0xcd0
100cd8af0:     	sub	x9, x9, #0x20
100cd8af4:     	orr	x1, x9, #0x8000000000000000
100cd8af8:     	cmp	x20, x8
100cd8afc:     	b.ne	0x100cd8b08 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x394168>
100cd8b00:     	cmp	x1, x19
100cd8b04:     	b.eq	0x100cd8b24 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x394184>
100cd8b08:     	mov	x0, #0x10               ; =16
100cd8b0c:     	movk	x0, #0xd000, lsl #48
100cd8b10:     	mov	x2, x20
100cd8b14:     	mov	x3, x19
100cd8b18:     	mov	w4, #0x0                ; =0
100cd8b1c:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cd8b20:     	tbz	w0, #0x0, 0x100cd8b34 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x394194>
100cd8b24:     	mov	x0, x19
100cd8b28:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cd8b2c:     	mov	w0, #0x3                ; =3
100cd8b30:     	b	0x100cd8a3c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x39409c>
100cd8b34:     	mov	x8, #0x6f66             ; =28518
100cd8b38:     	movk	x8, #0xea00, lsl #48
100cd8b3c:     	mov	x0, #0x7563             ; =30051
100cd8b40:     	movk	x0, #0x7473, lsl #16
100cd8b44:     	movk	x0, #0x6d6f, lsl #32
100cd8b48:     	movk	x0, #0x6e49, lsl #48
100cd8b4c:     	cmp	x20, x0
100cd8b50:     	b.ne	0x100cd8b5c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3941bc>
100cd8b54:     	cmp	x19, x8
100cd8b58:     	b.eq	0x100cd8b78 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3941d8>
100cd8b5c:     	mov	x1, #0x6f66             ; =28518
100cd8b60:     	movk	x1, #0xea00, lsl #48
100cd8b64:     	mov	x2, x20
100cd8b68:     	mov	x3, x19
100cd8b6c:     	mov	w4, #0x0                ; =0
100cd8b70:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cd8b74:     	tbz	w0, #0x0, 0x100cd8b88 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3941e8>
100cd8b78:     	mov	x0, x19
100cd8b7c:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cd8b80:     	mov	w0, #0x4                ; =4
100cd8b84:     	b	0x100cd8a3c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x39409c>
100cd8b88:     	mov	x8, #0x44               ; =68
100cd8b8c:     	movk	x8, #0xe900, lsl #48
100cd8b90:     	mov	x0, #0x7263             ; =29283
100cd8b94:     	movk	x0, #0x6165, lsl #16
100cd8b98:     	movk	x0, #0x6f74, lsl #32
100cd8b9c:     	movk	x0, #0x4972, lsl #48
100cd8ba0:     	cmp	x20, x0
100cd8ba4:     	b.ne	0x100cd8bc0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x394220>
100cd8ba8:     	cmp	x19, x8
100cd8bac:     	b.ne	0x100cd8bc0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x394220>
100cd8bb0:     	mov	x0, x19
100cd8bb4:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cd8bb8:     	mov	w0, #0x5                ; =5
100cd8bbc:     	b	0x100cd8a3c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x39409c>
100cd8bc0:     	mov	x1, #0x44               ; =68
100cd8bc4:     	movk	x1, #0xe900, lsl #48
100cd8bc8:     	mov	x2, x20
100cd8bcc:     	mov	x3, x19
100cd8bd0:     	mov	w4, #0x0                ; =0
100cd8bd4:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cd8bd8:     	mov	x20, x0
100cd8bdc:     	mov	x0, x19
100cd8be0:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cd8be4:     	tst	w20, #0x1
100cd8be8:     	mov	w8, #0x5                ; =5
100cd8bec:     	cinc	w0, w8, eq
100cd8bf0:     	b	0x100cd8a3c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x39409c>
