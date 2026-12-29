// Exact string-reference candidates: [{"string": "setAutoArchiveTabsTimeThresholdForProfile(state:profile:archiveType:threshold:)", "string_address": "0x1039c52c0", "adrp": "0x101f61cd8", "add": "0x101f61cdc", "function_start": "0x101f619e4", "function_end": "0x101f62b60", "bytes": 4476}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
101f619e4:     	stp	x28, x27, [sp, #-0x60]!
101f619e8:     	stp	x26, x25, [sp, #0x10]
101f619ec:     	stp	x24, x23, [sp, #0x20]
101f619f0:     	stp	x22, x21, [sp, #0x30]
101f619f4:     	stp	x20, x19, [sp, #0x40]
101f619f8:     	stp	x29, x30, [sp, #0x50]
101f619fc:     	add	x29, sp, #0x50
101f61a00:     	sub	sp, sp, #0x730
101f61a04:     	mov	x19, sp
101f61a08:     	stp	x20, x2, [x19, #0x60]
101f61a0c:     	str	w6, [x19, #0x7c]
101f61a10:     	mov	x20, x5
101f61a14:     	stp	x8, x4, [x19, #0x80]
101f61a18:     	str	x3, [x19, #0x70]
101f61a1c:     	mov	x22, x1
101f61a20:     	mov	x27, x0
101f61a24:     	and	w21, w5, #0xff
101f61a28:     	adrp	x0, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f61a2c:     	add	x0, x0, #0x918
101f61a30:     	adrp	x1, 0x10377d000 <_xmlXPathRegisterNs+0x10377d000>
101f61a34:     	add	x1, x1, #0x828
101f61a38:     	bl	0x100005134 <__text+0x1ffc>
101f61a3c:     	mov	x23, x0
101f61a40:     	ldur	x26, [x0, #-0x8]
101f61a44:     	ldr	x9, [x26, #0x40]
101f61a48:     	add	x8, x9, #0xf
101f61a4c:     	and	x8, x8, #0xfffffffffffffff0
101f61a50:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
101f61a54:     	ldr	x16, [x16, #0x308]
101f61a58:     	blr	x16
101f61a5c:     	mov	x9, sp
101f61a60:     	sub	x28, x9, x8
101f61a64:     	mov	sp, x28
101f61a68:     	adrp	x0, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f61a6c:     	add	x0, x0, #0x390
101f61a70:     	adrp	x1, 0x10377c000 <_xmlXPathRegisterNs+0x10377c000>
101f61a74:     	add	x1, x1, #0x7b0
101f61a78:     	bl	0x100005134 <__text+0x1ffc>
101f61a7c:     	ldur	x24, [x0, #-0x8]
101f61a80:     	ldr	x8, [x24, #0x40]
101f61a84:     	mov	x9, x8
101f61a88:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
101f61a8c:     	ldr	x16, [x16, #0x308]
101f61a90:     	blr	x16
101f61a94:     	mov	x9, sp
101f61a98:     	add	x10, x8, #0xf
101f61a9c:     	and	x12, x10, #0xfffffffffffffff0
101f61aa0:     	sub	x13, x9, x12
101f61aa4:     	mov	sp, x13
101f61aa8:     	mov	x9, x8
101f61aac:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
101f61ab0:     	ldr	x16, [x16, #0x308]
101f61ab4:     	blr	x16
101f61ab8:     	mov	x9, sp
101f61abc:     	sub	x25, x9, x12
101f61ac0:     	mov	sp, x25
101f61ac4:     	mov	x9, x8
101f61ac8:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
101f61acc:     	ldr	x16, [x16, #0x308]
101f61ad0:     	blr	x16
101f61ad4:     	mov	x9, sp
101f61ad8:     	sub	x14, x9, x12
101f61adc:     	mov	sp, x14
101f61ae0:     	mov	x9, x8
101f61ae4:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
101f61ae8:     	ldr	x16, [x16, #0x308]
101f61aec:     	blr	x16
101f61af0:     	mov	x8, sp
101f61af4:     	sub	x8, x8, x12
101f61af8:     	mov	sp, x8
101f61afc:     	cbz	w21, 0x101f61d70 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161d3d0>
101f61b00:     	adrp	x0, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f61b04:     	add	x0, x0, #0xc70
101f61b08:     	adrp	x1, 0x10377d000 <_xmlXPathRegisterNs+0x10377d000>
101f61b0c:     	add	x1, x1, #0xaf8
101f61b10:     	bl	0x100005134 <__text+0x1ffc>
101f61b14:     	mov	x21, x0
101f61b18:     	mov	w1, #0x60               ; =96
101f61b1c:     	mov	w2, #0x7                ; =7
101f61b20:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
101f61b24:     	mov	x22, x0
101f61b28:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
101f61b2c:     	ldr	q0, [x8, #0xf20]
101f61b30:     	str	q0, [x19, #0xa0]
101f61b34:     	str	q0, [x0, #0x10]
101f61b38:     	bl	0x1007efe48 <__text+0x7ecd10>
101f61b3c:     	ldp	x8, x24, [x0]
101f61b40:     	mov	x23, x22
101f61b44:     	str	x8, [x23, #0x20]!
101f61b48:     	str	x24, [x22, #0x28]
101f61b4c:     	mov	x0, x21
101f61b50:     	mov	w1, #0x60               ; =96
101f61b54:     	mov	w2, #0x7                ; =7
101f61b58:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
101f61b5c:     	mov	x21, x0
101f61b60:     	ldr	q0, [x19, #0xa0]
101f61b64:     	str	q0, [x0, #0x10]
101f61b68:     	mov	x8, #0x7261             ; =29281
101f61b6c:     	movk	x8, #0x6863, lsl #16
101f61b70:     	movk	x8, #0x7669, lsl #32
101f61b74:     	movk	x8, #0x5465, lsl #48
101f61b78:     	mov	x25, x0
101f61b7c:     	str	x8, [x25, #0x20]!
101f61b80:     	mov	x8, #0x7079             ; =28793
101f61b84:     	movk	x8, #0x65, lsl #16
101f61b88:     	movk	x8, #0xeb00, lsl #48
101f61b8c:     	str	x8, [x0, #0x28]
101f61b90:     	mov	x8, #-0x2000000000000000 ; =-2305843009213693952
101f61b94:     	str	xzr, [x19, #0x5b0]
101f61b98:     	str	x8, [x19, #0x5b8]
101f61b9c:     	strb	w20, [x19, #0x440]
101f61ba0:     	mov	x0, x24
101f61ba4:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
101f61ba8:     	adrp	x2, 0x104261000 <_xmlXPathRegisterNs+0x104261000>
101f61bac:     	add	x2, x2, #0x3c8
101f61bb0:     	adrp	x3, 0x104166000 <_xmlXPathRegisterNs+0x104166000>
101f61bb4:     	ldr	x3, [x3, #0xb60]
101f61bb8:     	adrp	x4, 0x104166000 <_xmlXPathRegisterNs+0x104166000>
101f61bbc:     	ldr	x4, [x4, #0xb70]
101f61bc0:     	add	x0, x19, #0x440
101f61bc4:     	add	x1, x19, #0x5b0
101f61bc8:     	bl	0x1035aa3e4 <_xmlXPathRegisterNs+0x1035aa3e4>
101f61bcc:     	ldr	x8, [x19, #0x5b0]
101f61bd0:     	ldr	x9, [x19, #0x5b8]
101f61bd4:     	stp	x8, x9, [x21, #0x30]
101f61bd8:     	strb	wzr, [x21, #0x58]
101f61bdc:     	mov	x0, x21
101f61be0:     	bl	0x101f838a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x163ef00>
101f61be4:     	mov	x20, x0
101f61be8:     	mov	x0, x21
101f61bec:     	bl	0x1035aea88 <_xmlXPathRegisterNs+0x1035aea88>
101f61bf0:     	adrp	x24, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f61bf4:     	add	x24, x24, #0xc78
101f61bf8:     	adrp	x26, 0x10377d000 <_xmlXPathRegisterNs+0x10377d000>
101f61bfc:     	add	x26, x26, #0xb00
101f61c00:     	mov	x0, x25
101f61c04:     	mov	x1, x24
101f61c08:     	mov	x2, x26
101f61c0c:     	bl	0x10000733c <__text+0x4204>
101f61c10:     	mov	x0, x21
101f61c14:     	mov	w1, #0x20               ; =32
101f61c18:     	mov	w2, #0x7                ; =7
101f61c1c:     	bl	0x1035ae674 <_xmlXPathRegisterNs+0x1035ae674>
101f61c20:     	str	x20, [x22, #0x30]
101f61c24:     	mov	w8, #0x2                ; =2
101f61c28:     	strb	w8, [x22, #0x58]
101f61c2c:     	mov	x0, x22
101f61c30:     	bl	0x101f838a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x163ef00>
101f61c34:     	str	x0, [x19, #0xa0]
101f61c38:     	mov	x0, x22
101f61c3c:     	bl	0x1035aea88 <_xmlXPathRegisterNs+0x1035aea88>
101f61c40:     	mov	x0, x23
101f61c44:     	mov	x1, x24
101f61c48:     	mov	x2, x26
101f61c4c:     	bl	0x10000733c <__text+0x4204>
101f61c50:     	mov	x0, x22
101f61c54:     	mov	w1, #0x20               ; =32
101f61c58:     	mov	w2, #0x7                ; =7
101f61c5c:     	bl	0x1035ae674 <_xmlXPathRegisterNs+0x1035ae674>
101f61c60:     	adrp	x8, 0x103918000 <_xmlXPathRegisterNs+0x103918000>
101f61c64:     	add	x8, x8, #0x530
101f61c68:     	sub	x8, x8, #0x20
101f61c6c:     	orr	x20, x8, #0x8000000000000000
101f61c70:     	adrp	x0, 0x1039c5000 <_xmlXPathRegisterNs+0x1039c5000>
101f61c74:     	add	x0, x0, #0x270
101f61c78:     	mov	w1, #0x46               ; =70
101f61c7c:     	mov	w2, #0x2                ; =2
101f61c80:     	bl	0x1035aa000 <_xmlXPathRegisterNs+0x1035aa000>
101f61c84:     	mov	x22, x1
101f61c88:     	mov	x8, #0x13               ; =19
101f61c8c:     	movk	x8, #0xd000, lsl #48
101f61c90:     	str	x8, [x19, #0x5b0]
101f61c94:     	str	x20, [x19, #0x5b8]
101f61c98:     	add	x20, x19, #0x5b0
101f61c9c:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
101f61ca0:     	mov	x0, x22
101f61ca4:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f61ca8:     	ldr	x8, [x19, #0x5b0]
101f61cac:     	str	x8, [x19, #0x90]
101f61cb0:     	ldr	x22, [x19, #0x5b8]
101f61cb4:     	bl	0x100734924 <__text+0x7317ec>
101f61cb8:     	ldr	x21, [x0]
101f61cbc:     	adrp	x0, 0x1039c4000 <_xmlXPathRegisterNs+0x1039c4000>
101f61cc0:     	add	x0, x0, #0xeb0
101f61cc4:     	mov	w1, #0x2b               ; =43
101f61cc8:     	mov	w2, #0x2                ; =2
101f61ccc:     	bl	0x1035aa000 <_xmlXPathRegisterNs+0x1035aa000>
101f61cd0:     	mov	x25, x0
101f61cd4:     	mov	x23, x1
101f61cd8:     	adrp	x0, 0x1039c5000 <_xmlXPathRegisterNs+0x1039c5000>
101f61cdc:     	add	x0, x0, #0x2c0
101f61ce0:     	mov	w1, #0x4f               ; =79
101f61ce4:     	mov	w2, #0x2                ; =2
101f61ce8:     	bl	0x1035aa000 <_xmlXPathRegisterNs+0x1035aa000>
101f61cec:     	mov	x26, x0
101f61cf0:     	mov	x24, x1
101f61cf4:     	add	x0, x21, #0x20
101f61cf8:     	add	x1, x19, #0x3f0
101f61cfc:     	mov	x2, #0x0                ; =0
101f61d00:     	mov	x3, #0x0                ; =0
101f61d04:     	bl	0x1035ae5cc <_xmlXPathRegisterNs+0x1035ae5cc>
101f61d08:     	add	x0, x21, #0x20
101f61d0c:     	add	x1, x19, #0x5b0
101f61d10:     	bl	0x100012c10 <__text+0xfad8>
101f61d14:     	ldr	x27, [x19, #0x5c8]
101f61d18:     	ldr	x28, [x19, #0x5d0]
101f61d1c:     	add	x0, x19, #0x5b0
101f61d20:     	mov	x1, x27
101f61d24:     	bl	0x100012c54 <__text+0xfb1c>
101f61d28:     	ldr	x8, [x28, #0x70]
101f61d2c:     	mov	x20, x0
101f61d30:     	mov	x0, x27
101f61d34:     	mov	x1, x28
101f61d38:     	blr	x8
101f61d3c:     	and	w20, w0, #0xff
101f61d40:     	add	x0, x19, #0x5b0
101f61d44:     	bl	0x100012e70 <__text+0xfd38>
101f61d48:     	cmp	w20, #0x6
101f61d4c:     	b.lo	0x101f61e84 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161d4e4>
101f61d50:     	ldr	x0, [x19, #0xa0]
101f61d54:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f61d58:     	mov	x0, x22
101f61d5c:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f61d60:     	mov	x0, x24
101f61d64:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f61d68:     	mov	x0, x23
101f61d6c:     	b	0x101f61fb8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161d618>
101f61d70:     	ldr	w20, [x19, #0x7c]
101f61d74:     	stp	x14, x22, [x19, #0x30]
101f61d78:     	stp	x26, x23, [x19, #0x8]
101f61d7c:     	str	x8, [x19, #0x18]
101f61d80:     	str	x13, [x19, #0x50]
101f61d84:     	mov	x0, #0x0                ; =0
101f61d88:     	bl	0x101f6ef64 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x162a5c4>
101f61d8c:     	str	x0, [x19, #0x40]
101f61d90:     	ldrsw	x8, [x0, #0xbc]
101f61d94:     	add	x8, x27, x8
101f61d98:     	ldr	x9, [x8, #0x20]
101f61d9c:     	str	x9, [x19, #0x28]
101f61da0:     	ldr	x21, [x9, #0x10]
101f61da4:     	adrp	x23, 0x104167000 <_xmlXPathRegisterNs+0x104167000>
101f61da8:     	ldr	x23, [x23, #0x650]
101f61dac:     	str	x25, [x19, #0x58]
101f61db0:     	str	x28, [x19]
101f61db4:     	mov	x22, x27
101f61db8:     	str	x24, [x19, #0x48]
101f61dbc:     	cbz	x21, 0x101f61ff4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161d654>
101f61dc0:     	str	x22, [x19, #0x20]
101f61dc4:     	ldr	x22, [x8, #0x28]
101f61dc8:     	str	x23, [x19, #0x5b0]
101f61dcc:     	add	x20, x19, #0x5b0
101f61dd0:     	mov	w0, #0x0                ; =0
101f61dd4:     	mov	x1, x21
101f61dd8:     	mov	w2, #0x0                ; =0
101f61ddc:     	bl	0x102009dd8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x16c5438>
101f61de0:     	ldr	x23, [x19, #0x5b0]
101f61de4:     	mov	x0, #0x0                ; =0
101f61de8:     	bl	0x101f8003c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x163b69c>
101f61dec:     	mov	x26, #0x0               ; =0
101f61df0:     	ldur	x25, [x0, #-0x8]
101f61df4:     	ldrb	w8, [x25, #0x50]
101f61df8:     	add	x9, x8, #0x20
101f61dfc:     	bic	x8, x9, x8
101f61e00:     	add	x27, x22, x8
101f61e04:     	ldr	x22, [x22, #0x10]
101f61e08:     	cmp	x22, x26
101f61e0c:     	b.eq	0x101f62a9c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161e0fc>
101f61e10:     	ldr	x8, [x25, #0x48]
101f61e14:     	madd	x8, x8, x26, x27
101f61e18:     	ldp	q0, q1, [x8]
101f61e1c:     	stp	q1, q0, [x19, #0x90]
101f61e20:     	ldp	x2, x3, [x8, #0x10]
101f61e24:     	ldp	x0, x1, [x8]
101f61e28:     	bl	0x10000822c <__text+0x50f4>
101f61e2c:     	str	x23, [x19, #0x5b0]
101f61e30:     	ldp	x24, x8, [x23, #0x10]
101f61e34:     	add	x28, x24, #0x1
101f61e38:     	cmp	x24, x8, lsr #1
101f61e3c:     	b.hs	0x101f61e64 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161d4c4>
101f61e40:     	add	x26, x26, #0x1
101f61e44:     	str	x28, [x23, #0x10]
101f61e48:     	add	x8, x23, x24, lsl #5
101f61e4c:     	ldp	q1, q0, [x19, #0x90]
101f61e50:     	stp	q0, q1, [x8, #0x20]
101f61e54:     	cmp	x21, x26
101f61e58:     	ldr	x28, [x19, #0x88]
101f61e5c:     	b.ne	0x101f61e08 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161d468>
101f61e60:     	b	0x101f61fe8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161d648>
101f61e64:     	cmp	x8, #0x1
101f61e68:     	cset	w0, hi
101f61e6c:     	add	x20, x19, #0x5b0
101f61e70:     	mov	x1, x28
101f61e74:     	mov	w2, #0x1                ; =1
101f61e78:     	bl	0x102009dd8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x16c5438>
101f61e7c:     	ldr	x23, [x19, #0x5b0]
101f61e80:     	b	0x101f61e40 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161d4a0>
101f61e84:     	add	x0, x21, #0x20
101f61e88:     	add	x1, x19, #0xc0
101f61e8c:     	bl	0x100012c10 <__text+0xfad8>
101f61e90:     	ldp	x28, x27, [x19, #0xd8]
101f61e94:     	add	x0, x19, #0xc0
101f61e98:     	mov	x1, x28
101f61e9c:     	bl	0x100012c54 <__text+0xfb1c>
101f61ea0:     	str	x0, [x19, #0x88]
101f61ea4:     	bl	0x101f7c73c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x1637d9c>
101f61ea8:     	mov	x20, x0
101f61eac:     	mov	x0, x22
101f61eb0:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
101f61eb4:     	adrp	x2, 0x1041a4000 <_xmlXPathRegisterNs+0x1041a4000>
101f61eb8:     	add	x2, x2, #0x270
101f61ebc:     	add	x8, x19, #0x5b0
101f61ec0:     	ldr	x0, [x19, #0x90]
101f61ec4:     	mov	x1, x22
101f61ec8:     	mov	x3, x20
101f61ecc:     	mov	x20, x2
101f61ed0:     	bl	0x1035ab284 <_xmlXPathRegisterNs+0x1035ab284>
101f61ed4:     	ldr	x8, [x19, #0x5b0]
101f61ed8:     	ldr	x9, [x19, #0x5b8]
101f61edc:     	mov	w10, #0x5               ; =5
101f61ee0:     	strb	w10, [x19, #0x5b0]
101f61ee4:     	str	x8, [x19, #0x5b8]
101f61ee8:     	str	x9, [x19, #0x5c0]
101f61eec:     	str	xzr, [x19, #0x5c8]
101f61ef0:     	ldr	x21, [x19, #0xa0]
101f61ef4:     	str	x21, [x19, #0x5d0]
101f61ef8:     	str	xzr, [x19, #0x5e0]
101f61efc:     	str	xzr, [x19, #0x5d8]
101f61f00:     	str	x25, [x19, #0x5e8]
101f61f04:     	str	x23, [x19, #0x5f0]
101f61f08:     	str	x26, [x19, #0x5f8]
101f61f0c:     	str	x24, [x19, #0x600]
101f61f10:     	mov	w11, #0x595             ; =1429
101f61f14:     	str	x11, [x19, #0x608]
101f61f18:     	strb	w10, [x19, #0x440]
101f61f1c:     	str	x8, [x19, #0x448]
101f61f20:     	str	x9, [x19, #0x450]
101f61f24:     	str	xzr, [x19, #0x458]
101f61f28:     	str	x21, [x19, #0x460]
101f61f2c:     	str	xzr, [x19, #0x470]
101f61f30:     	str	xzr, [x19, #0x468]
101f61f34:     	str	x25, [x19, #0x478]
101f61f38:     	str	x23, [x19, #0x480]
101f61f3c:     	str	x26, [x19, #0x488]
101f61f40:     	str	x24, [x19, #0x490]
101f61f44:     	str	x11, [x19, #0x498]
101f61f48:     	mov	x0, x21
101f61f4c:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
101f61f50:     	mov	x0, x23
101f61f54:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
101f61f58:     	mov	x0, x24
101f61f5c:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
101f61f60:     	add	x0, x19, #0x5b0
101f61f64:     	add	x1, x19, #0x230
101f61f68:     	bl	0x1005815fc <__text+0x57e4c4>
101f61f6c:     	add	x0, x19, #0x440
101f61f70:     	bl	0x100012cf4 <__text+0xfbbc>
101f61f74:     	ldr	x8, [x27, #0x28]
101f61f78:     	add	x0, x19, #0x5b0
101f61f7c:     	ldr	x20, [x19, #0x88]
101f61f80:     	mov	x1, x28
101f61f84:     	mov	x2, x27
101f61f88:     	blr	x8
101f61f8c:     	mov	x0, x24
101f61f90:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f61f94:     	mov	x0, x23
101f61f98:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f61f9c:     	add	x0, x19, #0x5b0
101f61fa0:     	bl	0x100012cf4 <__text+0xfbbc>
101f61fa4:     	add	x0, x19, #0xc0
101f61fa8:     	bl	0x100012e70 <__text+0xfd38>
101f61fac:     	mov	x0, x21
101f61fb0:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f61fb4:     	mov	x0, x22
101f61fb8:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f61fbc:     	ldr	x20, [x19, #0x80]
101f61fc0:     	adrp	x0, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f61fc4:     	add	x0, x0, #0x8e8
101f61fc8:     	adrp	x1, 0x10377d000 <_xmlXPathRegisterNs+0x10377d000>
101f61fcc:     	add	x1, x1, #0x7a0
101f61fd0:     	bl	0x100005134 <__text+0x1ffc>
101f61fd4:     	mov	x1, x0
101f61fd8:     	mov	x0, x20
101f61fdc:     	mov	w2, #0x2                ; =2
101f61fe0:     	bl	0x1035aeac4 <_xmlXPathRegisterNs+0x1035aeac4>
101f61fe4:     	b	0x101f62a7c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161e0dc>
101f61fe8:     	ldr	x22, [x19, #0x20]
101f61fec:     	ldr	w25, [x19, #0x7c]
101f61ff0:     	b	0x101f61ffc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161d65c>
101f61ff4:     	ldr	x28, [x19, #0x88]
101f61ff8:     	mov	x25, x20
101f61ffc:     	ldr	x27, [x19, #0x60]
101f62000:     	add	x21, x19, #0x3a0
101f62004:     	ldp	q0, q1, [x27, #0x70]
101f62008:     	stp	q0, q1, [x21, #0x70]
101f6200c:     	ldr	q0, [x27, #0x90]
101f62010:     	str	q0, [x21, #0x90]
101f62014:     	ldp	q1, q0, [x27, #0x50]
101f62018:     	stp	q1, q0, [x21, #0x50]
101f6201c:     	adrp	x0, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f62020:     	add	x0, x0, #0xa38
101f62024:     	adrp	x1, 0x10377d000 <_xmlXPathRegisterNs+0x10377d000>
101f62028:     	add	x1, x1, #0x950
101f6202c:     	bl	0x100005134 <__text+0x1ffc>
101f62030:     	mov	x24, x0
101f62034:     	add	x8, x19, #0x440
101f62038:     	add	x20, x19, #0x3f0
101f6203c:     	bl	0x1006f1440 <__text+0x6ee308>
101f62040:     	add	x0, x19, #0x5b0
101f62044:     	add	x1, x19, #0x440
101f62048:     	mov	w2, #0x170              ; =368
101f6204c:     	bl	0x1035adc00 <_xmlXPathRegisterNs+0x1035adc00>
101f62050:     	add	x20, x19, #0x5b0
101f62054:     	bl	0x101592648 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc4dca8>
101f62058:     	mov	x20, x0
101f6205c:     	add	x0, x19, #0x5b0
101f62060:     	bl	0x1000078a4 <__text+0x476c>
101f62064:     	ldr	x0, [x19, #0x38]
101f62068:     	ldp	x1, x2, [x19, #0x68]
101f6206c:     	mov	x3, x28
101f62070:     	mov	x4, x25
101f62074:     	mov	x5, x20
101f62078:     	bl	0x10158eca0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc4a300>
101f6207c:     	mov	x28, x0
101f62080:     	mov	x0, x23
101f62084:     	mov	x1, x28
101f62088:     	bl	0x10158ed28 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc4a388>
101f6208c:     	mov	x26, x0
101f62090:     	mov	x0, x23
101f62094:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f62098:     	mov	x0, x28
101f6209c:     	mov	x28, x26
101f620a0:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f620a4:     	mov	x0, x20
101f620a8:     	mov	x1, x26
101f620ac:     	bl	0x10158eeb0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc4a510>
101f620b0:     	mov	x23, x0
101f620b4:     	mov	x0, x20
101f620b8:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f620bc:     	str	x24, [x19, #0xa0]
101f620c0:     	tbz	w23, #0x0, 0x101f620d4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161d734>
101f620c4:     	adrp	x27, 0x104167000 <_xmlXPathRegisterNs+0x104167000>
101f620c8:     	ldr	x27, [x27, #0x650]
101f620cc:     	ldr	x25, [x19, #0x58]
101f620d0:     	b	0x101f62834 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161de94>
101f620d4:     	mov	x23, #0x7774            ; =30580
101f620d8:     	movk	x23, #0x6e65, lsl #16
101f620dc:     	movk	x23, #0x7974, lsl #32
101f620e0:     	movk	x23, #0x6553, lsl #48
101f620e4:     	ldp	q0, q1, [x27, #0x340]
101f620e8:     	stp	q0, q1, [x21, #0x20]
101f620ec:     	ldr	q0, [x27, #0x360]
101f620f0:     	str	q0, [x21, #0x40]
101f620f4:     	ldp	q1, q0, [x27, #0x320]
101f620f8:     	stp	q1, q0, [x21]
101f620fc:     	adrp	x0, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f62100:     	add	x0, x0, #0xa50
101f62104:     	adrp	x1, 0x10377d000 <_xmlXPathRegisterNs+0x10377d000>
101f62108:     	add	x1, x1, #0x960
101f6210c:     	bl	0x100005134 <__text+0x1ffc>
101f62110:     	add	x8, x19, #0x440
101f62114:     	add	x20, x19, #0x3a0
101f62118:     	str	x0, [x19, #0x90]
101f6211c:     	bl	0x1006f1440 <__text+0x6ee308>
101f62120:     	ldr	x21, [x19, #0x440]
101f62124:     	ldr	x20, [x19, #0x448]
101f62128:     	ldr	x0, [x19, #0x458]
101f6212c:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
101f62130:     	ldr	x0, [x19, #0x468]
101f62134:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
101f62138:     	and	w8, w25, #0xff
101f6213c:     	cmp	w8, #0x6
101f62140:     	mov	x9, #0x6874             ; =26740
101f62144:     	movk	x9, #0x7269, lsl #16
101f62148:     	movk	x9, #0x7974, lsl #32
101f6214c:     	movk	x9, #0x6144, lsl #48
101f62150:     	mov	x10, #0x7379            ; =29561
101f62154:     	movk	x10, #0xea00, lsl #48
101f62158:     	mov	x11, #-0x1b00000000000000 ; =-1945555039024054272
101f6215c:     	mov	x12, #0x656e            ; =25966
101f62160:     	movk	x12, #0x6576, lsl #16
101f62164:     	movk	x12, #0x72, lsl #32
101f62168:     	csel	x9, x9, x12, eq
101f6216c:     	csel	x10, x10, x11, eq
101f62170:     	cmp	w8, #0x4
101f62174:     	mov	x11, #0x7774            ; =30580
101f62178:     	movk	x11, #0x6e65, lsl #16
101f6217c:     	movk	x11, #0x7974, lsl #32
101f62180:     	movk	x11, #0x6f46, lsl #48
101f62184:     	mov	x12, #0x7275            ; =29301
101f62188:     	movk	x12, #0x6f48, lsl #16
101f6218c:     	movk	x12, #0x7275, lsl #32
101f62190:     	movk	x12, #0xef73, lsl #48
101f62194:     	mov	x13, #0x6573            ; =25971
101f62198:     	movk	x13, #0x6576, lsl #16
101f6219c:     	movk	x13, #0x446e, lsl #32
101f621a0:     	movk	x13, #0x7961, lsl #48
101f621a4:     	mov	x14, #0x73              ; =115
101f621a8:     	movk	x14, #0xe900, lsl #48
101f621ac:     	csel	x11, x11, x13, eq
101f621b0:     	csel	x12, x12, x14, eq
101f621b4:     	cmp	w8, #0x5
101f621b8:     	csel	x9, x9, x11, gt
101f621bc:     	csel	x10, x10, x12, gt
101f621c0:     	cmp	w8, #0x2
101f621c4:     	mov	x11, #-0x1800000000000000 ; =-1729382256910270464
101f621c8:     	mov	x12, #0x6973            ; =26995
101f621cc:     	movk	x12, #0x4878, lsl #16
101f621d0:     	movk	x12, #0x756f, lsl #32
101f621d4:     	movk	x12, #0x7372, lsl #48
101f621d8:     	mov	x13, #0x7774            ; =30580
101f621dc:     	movk	x13, #0x6c65, lsl #16
101f621e0:     	movk	x13, #0x6576, lsl #32
101f621e4:     	movk	x13, #0x6f48, lsl #48
101f621e8:     	mov	x14, #0x7275            ; =29301
101f621ec:     	movk	x14, #0x73, lsl #16
101f621f0:     	movk	x14, #0xeb00, lsl #48
101f621f4:     	csel	x12, x12, x13, eq
101f621f8:     	csel	x11, x11, x14, eq
101f621fc:     	mov	x13, #-0x1900000000000000 ; =-1801439850948198400
101f62200:     	mov	x14, #0x6e6f            ; =28271
101f62204:     	movk	x14, #0x4865, lsl #16
101f62208:     	movk	x14, #0x756f, lsl #32
101f6220c:     	movk	x14, #0x72, lsl #48
101f62210:     	cmp	w8, #0x0
101f62214:     	csel	x14, x23, x14, eq
101f62218:     	mov	x15, #0x6f63            ; =28515
101f6221c:     	movk	x15, #0x646e, lsl #16
101f62220:     	movk	x15, #0x73, lsl #32
101f62224:     	movk	x15, #0xed00, lsl #48
101f62228:     	csel	x13, x15, x13, eq
101f6222c:     	cmp	w8, #0x1
101f62230:     	csel	x12, x12, x14, gt
101f62234:     	csel	x11, x11, x13, gt
101f62238:     	cmp	w8, #0x3
101f6223c:     	csel	x1, x9, x12, gt
101f62240:     	csel	x23, x10, x11, gt
101f62244:     	mov	x26, x25
101f62248:     	mov	x25, x15
101f6224c:     	mov	w0, #0x46               ; =70
101f62250:     	mov	x2, x23
101f62254:     	blr	x21
101f62258:     	mov	x0, x20
101f6225c:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
101f62260:     	mov	x0, x23
101f62264:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f62268:     	ldr	x8, [x19, #0x28]
101f6226c:     	ldr	x8, [x8, #0x10]
101f62270:     	cmp	x8, #0x2
101f62274:     	b.lo	0x101f62538 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161db98>
101f62278:     	mov	x0, x28
101f6227c:     	bl	0x10158ed88 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc4a3e8>
101f62280:     	tbz	w0, #0x0, 0x101f62548 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161dba8>
101f62284:     	str	x28, [x19, #0x60]
101f62288:     	mov	x0, x26
101f6228c:     	bl	0x101f66708 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x1621d68>
101f62290:     	str	x0, [x19, #0x28]
101f62294:     	mov	x27, x1
101f62298:     	adrp	x8, 0x1039c5000 <_xmlXPathRegisterNs+0x1039c5000>
101f6229c:     	add	x8, x8, #0x310
101f622a0:     	sub	x20, x8, #0x20
101f622a4:     	adrp	x8, 0x1039c5000 <_xmlXPathRegisterNs+0x1039c5000>
101f622a8:     	add	x8, x8, #0x370
101f622ac:     	sub	x8, x8, #0x20
101f622b0:     	orr	x21, x8, #0x8000000000000000
101f622b4:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
101f622b8:     	ldr	x0, [x8, #0xc28]
101f622bc:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
101f622c0:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
101f622c4:     	mov	x29, x29
101f622c8:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
101f622cc:     	mov	x24, x0
101f622d0:     	mov	x8, #0x13               ; =19
101f622d4:     	movk	x8, #0xd000, lsl #48
101f622d8:     	str	x21, [sp, #-0x10]!
101f622dc:     	add	x0, x8, #0x42
101f622e0:     	orr	x1, x20, #0x8000000000000000
101f622e4:     	add	x7, x8, #0x59
101f622e8:     	mov	x2, #0x0                ; =0
101f622ec:     	mov	x3, #0x0                ; =0
101f622f0:     	mov	x4, x24
101f622f4:     	mov	x5, #0x0                ; =0
101f622f8:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
101f622fc:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
101f62300:     	add	sp, sp, #0x10
101f62304:     	mov	x20, x0
101f62308:     	mov	x21, x1
101f6230c:     	mov	x0, x24
101f62310:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
101f62314:     	adrp	x0, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f62318:     	add	x0, x0, #0xc80
101f6231c:     	adrp	x1, 0x10377f000 <_xmlXPathRegisterNs+0x10377f000>
101f62320:     	add	x1, x1, #0xc20
101f62324:     	bl	0x100005134 <__text+0x1ffc>
101f62328:     	mov	w1, #0x48               ; =72
101f6232c:     	mov	w2, #0x7                ; =7
101f62330:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
101f62334:     	mov	x24, x0
101f62338:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
101f6233c:     	ldr	q0, [x8, #0xf20]
101f62340:     	str	q0, [x0, #0x10]
101f62344:     	ldr	x0, [x19, #0x38]
101f62348:     	ldp	x1, x2, [x19, #0x68]
101f6234c:     	ldr	x3, [x19, #0x88]
101f62350:     	bl	0x1004dc36c <__text+0x4d9234>
101f62354:     	mov	x28, x0
101f62358:     	mov	x23, x1
101f6235c:     	adrp	x8, 0x104164000 <_xmlXPathRegisterNs+0x104164000>
101f62360:     	ldr	x8, [x8, #0xe78]
101f62364:     	str	x8, [x24, #0x38]
101f62368:     	bl	0x101f7d94c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x1638fac>
101f6236c:     	str	x0, [x24, #0x40]
101f62370:     	stp	x28, x23, [x24, #0x20]
101f62374:     	mov	x0, x20
101f62378:     	mov	x1, x21
101f6237c:     	mov	x2, x24
101f62380:     	bl	0x1035a7b10 <_xmlXPathRegisterNs+0x1035a7b10>
101f62384:     	mov	x23, x0
101f62388:     	mov	x20, x1
101f6238c:     	mov	x0, x21
101f62390:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f62394:     	adrp	x24, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f62398:     	add	x24, x24, #0x9c8
101f6239c:     	adrp	x25, 0x10377d000 <_xmlXPathRegisterNs+0x10377d000>
101f623a0:     	add	x25, x25, #0x8f0
101f623a4:     	mov	x0, x24
101f623a8:     	mov	x1, x25
101f623ac:     	bl	0x100005134 <__text+0x1ffc>
101f623b0:     	mov	x21, x0
101f623b4:     	adrp	x0, 0x1042b1000 <_xmlXPathRegisterNs+0x1042b1000>
101f623b8:     	add	x0, x0, #0x1d0
101f623bc:     	mov	w1, #0x32               ; =50
101f623c0:     	mov	w2, #0x7                ; =7
101f623c4:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
101f623c8:     	mov	x28, x0
101f623cc:     	ldr	x8, [x19, #0x28]
101f623d0:     	stp	x8, x27, [x0, #0x10]
101f623d4:     	stp	x23, x20, [x0, #0x20]
101f623d8:     	strb	wzr, [x0, #0x30]
101f623dc:     	strb	w26, [x0, #0x31]
101f623e0:     	adrp	x0, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f623e4:     	add	x0, x0, #0x9d0
101f623e8:     	adrp	x3, 0x104160000 <_xmlXPathRegisterNs+0x104160000>
101f623ec:     	ldr	x3, [x3, #0x6c0]
101f623f0:     	mov	x1, x24
101f623f4:     	mov	x2, x25
101f623f8:     	bl	0x10000a9c8 <__text+0x7890>
101f623fc:     	mov	x23, x0
101f62400:     	adrp	x0, 0x101f7d000 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x1638660>
101f62404:     	add	x0, x0, #0x9b8
101f62408:     	mov	x1, x28
101f6240c:     	mov	x2, x21
101f62410:     	mov	x3, x23
101f62414:     	mov	x20, x21
101f62418:     	bl	0x10058ce28 <__text+0x589cf0>
101f6241c:     	mov	x24, x0
101f62420:     	mov	x0, x28
101f62424:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
101f62428:     	str	x24, [x19, #0x440]
101f6242c:     	mov	x0, #0x0                ; =0
101f62430:     	bl	0x101f6f02c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x162a68c>
101f62434:     	mov	x3, x0
101f62438:     	adrp	x0, 0x101f7e000 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x1639660>
101f6243c:     	add	x0, x0, #0x368
101f62440:     	add	x20, x19, #0x440
101f62444:     	ldr	x27, [x19]
101f62448:     	mov	x8, x27
101f6244c:     	mov	x1, #0x0                ; =0
101f62450:     	mov	x2, x21
101f62454:     	mov	x4, x23
101f62458:     	bl	0x1035a4684 <_xmlXPathRegisterNs+0x1035a4684>
101f6245c:     	mov	x0, x24
101f62460:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
101f62464:     	adrp	x0, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f62468:     	add	x0, x0, #0x9d8
101f6246c:     	adrp	x1, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f62470:     	add	x1, x1, #0x918
101f62474:     	adrp	x2, 0x10377d000 <_xmlXPathRegisterNs+0x10377d000>
101f62478:     	add	x2, x2, #0x828
101f6247c:     	adrp	x3, 0x104160000 <_xmlXPathRegisterNs+0x104160000>
101f62480:     	ldr	x3, [x3, #0x200]
101f62484:     	bl	0x10000a9c8 <__text+0x7890>
101f62488:     	mov	x1, x0
101f6248c:     	ldp	x21, x23, [x19, #0x10]
101f62490:     	mov	x8, x23
101f62494:     	mov	x0, x21
101f62498:     	mov	x20, x27
101f6249c:     	bl	0x10058c6d4 <__text+0x58959c>
101f624a0:     	ldr	x8, [x19, #0x8]
101f624a4:     	ldr	x8, [x8, #0x8]
101f624a8:     	mov	x0, x27
101f624ac:     	mov	x1, x21
101f624b0:     	blr	x8
101f624b4:     	adrp	x3, 0x104167000 <_xmlXPathRegisterNs+0x104167000>
101f624b8:     	ldr	x3, [x3, #0x650]
101f624bc:     	mov	w0, #0x0                ; =0
101f624c0:     	mov	w1, #0x1                ; =1
101f624c4:     	mov	w2, #0x1                ; =1
101f624c8:     	bl	0x101f524b4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x160db14>
101f624cc:     	mov	x27, x0
101f624d0:     	ldp	x21, x8, [x0, #0x10]
101f624d4:     	add	x20, x21, #0x1
101f624d8:     	cmp	x21, x8, lsr #1
101f624dc:     	b.hs	0x101f62b40 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161e1a0>
101f624e0:     	ldr	x24, [x19, #0xa0]
101f624e4:     	ldr	x10, [x19, #0x48]
101f624e8:     	ldr	x25, [x19, #0x58]
101f624ec:     	str	x20, [x27, #0x10]
101f624f0:     	ldrb	w8, [x10, #0x50]
101f624f4:     	add	x9, x8, #0x20
101f624f8:     	bic	x8, x9, x8
101f624fc:     	add	x8, x27, x8
101f62500:     	ldr	x9, [x10, #0x48]
101f62504:     	madd	x1, x9, x21, x8
101f62508:     	adrp	x2, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f6250c:     	add	x2, x2, #0x390
101f62510:     	adrp	x3, 0x10377c000 <_xmlXPathRegisterNs+0x10377c000>
101f62514:     	add	x3, x3, #0x7b0
101f62518:     	mov	x0, x23
101f6251c:     	bl	0x1000abb78 <__text+0xa8a40>
101f62520:     	ldr	x28, [x19, #0x60]
101f62524:     	mov	x26, #0x6f63            ; =28515
101f62528:     	movk	x26, #0x646e, lsl #16
101f6252c:     	movk	x26, #0x73, lsl #32
101f62530:     	movk	x26, #0xed00, lsl #48
101f62534:     	b	0x101f62558 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161dbb8>
101f62538:     	adrp	x27, 0x104167000 <_xmlXPathRegisterNs+0x104167000>
101f6253c:     	ldr	x27, [x27, #0x650]
101f62540:     	mov	x26, x25
101f62544:     	b	0x101f62564 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161dbc4>
101f62548:     	adrp	x27, 0x104167000 <_xmlXPathRegisterNs+0x104167000>
101f6254c:     	ldr	x27, [x27, #0x650]
101f62550:     	mov	x26, x25
101f62554:     	ldr	x25, [x19, #0x58]
101f62558:     	mov	x0, x28
101f6255c:     	bl	0x10158ed88 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc4a3e8>
101f62560:     	tbnz	w0, #0x0, 0x101f62834 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161de94>
101f62564:     	add	x8, x19, #0x230
101f62568:     	add	x20, x19, #0x3f0
101f6256c:     	mov	x0, x24
101f62570:     	bl	0x1006f1440 <__text+0x6ee308>
101f62574:     	ldr	x8, [x19, #0x260]
101f62578:     	ldr	x20, [x19, #0x268]
101f6257c:     	mov	w0, #0x44               ; =68
101f62580:     	blr	x8
101f62584:     	cbz	x1, 0x101f625b8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161dc18>
101f62588:     	bl	0x101f7c898 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x1637ef8>
101f6258c:     	mov	x20, x0
101f62590:     	and	w21, w0, #0xff
101f62594:     	add	x0, x19, #0x230
101f62598:     	bl	0x1000078a4 <__text+0x476c>
101f6259c:     	cmp	w21, #0x8
101f625a0:     	b.eq	0x101f625c0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161dc20>
101f625a4:     	ldr	w8, [x19, #0x7c]
101f625a8:     	and	w8, w8, #0xff
101f625ac:     	cmp	w8, w20, uxtb
101f625b0:     	b.eq	0x101f6271c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161dd7c>
101f625b4:     	b	0x101f625c0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161dc20>
101f625b8:     	add	x0, x19, #0x230
101f625bc:     	bl	0x1000078a4 <__text+0x476c>
101f625c0:     	mov	x23, x22
101f625c4:     	add	x8, x19, #0x440
101f625c8:     	add	x20, x19, #0x3a0
101f625cc:     	ldr	x0, [x19, #0x90]
101f625d0:     	bl	0x1006f1440 <__text+0x6ee308>
101f625d4:     	ldr	x21, [x19, #0x440]
101f625d8:     	ldr	x20, [x19, #0x448]
101f625dc:     	ldr	x0, [x19, #0x458]
101f625e0:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
101f625e4:     	ldr	x0, [x19, #0x468]
101f625e8:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
101f625ec:     	ldr	w8, [x19, #0x7c]
101f625f0:     	and	w8, w8, #0xff
101f625f4:     	cmp	w8, #0x6
101f625f8:     	mov	x9, #0x6874             ; =26740
101f625fc:     	movk	x9, #0x7269, lsl #16
101f62600:     	movk	x9, #0x7974, lsl #32
101f62604:     	movk	x9, #0x6144, lsl #48
101f62608:     	mov	x10, #0x7379            ; =29561
101f6260c:     	movk	x10, #0xea00, lsl #48
101f62610:     	mov	x11, #-0x1b00000000000000 ; =-1945555039024054272
101f62614:     	mov	x12, #0x656e            ; =25966
101f62618:     	movk	x12, #0x6576, lsl #16
101f6261c:     	movk	x12, #0x72, lsl #32
101f62620:     	csel	x9, x9, x12, eq
101f62624:     	csel	x10, x10, x11, eq
101f62628:     	cmp	w8, #0x4
101f6262c:     	mov	x11, #0x7774            ; =30580
101f62630:     	movk	x11, #0x6e65, lsl #16
101f62634:     	movk	x11, #0x7974, lsl #32
101f62638:     	movk	x11, #0x6f46, lsl #48
101f6263c:     	mov	x12, #0x7275            ; =29301
101f62640:     	movk	x12, #0x6f48, lsl #16
101f62644:     	movk	x12, #0x7275, lsl #32
101f62648:     	movk	x12, #0xef73, lsl #48
101f6264c:     	mov	x13, #0x6573            ; =25971
101f62650:     	movk	x13, #0x6576, lsl #16
101f62654:     	movk	x13, #0x446e, lsl #32
101f62658:     	movk	x13, #0x7961, lsl #48
101f6265c:     	mov	x14, #0x73              ; =115
101f62660:     	movk	x14, #0xe900, lsl #48
101f62664:     	csel	x11, x11, x13, eq
101f62668:     	csel	x12, x12, x14, eq
101f6266c:     	cmp	w8, #0x5
101f62670:     	csel	x9, x9, x11, gt
101f62674:     	csel	x10, x10, x12, gt
101f62678:     	cmp	w8, #0x2
101f6267c:     	mov	x11, #-0x1800000000000000 ; =-1729382256910270464
101f62680:     	mov	x12, #0x6973            ; =26995
101f62684:     	movk	x12, #0x4878, lsl #16
101f62688:     	movk	x12, #0x756f, lsl #32
101f6268c:     	movk	x12, #0x7372, lsl #48
101f62690:     	mov	x13, #0x7774            ; =30580
101f62694:     	movk	x13, #0x6c65, lsl #16
101f62698:     	movk	x13, #0x6576, lsl #32
101f6269c:     	movk	x13, #0x6f48, lsl #48
101f626a0:     	mov	x14, #0x7275            ; =29301
101f626a4:     	movk	x14, #0x73, lsl #16
101f626a8:     	movk	x14, #0xeb00, lsl #48
101f626ac:     	csel	x12, x12, x13, eq
101f626b0:     	csel	x11, x11, x14, eq
101f626b4:     	mov	x13, #-0x1900000000000000 ; =-1801439850948198400
101f626b8:     	mov	x14, #0x6e6f            ; =28271
101f626bc:     	movk	x14, #0x4865, lsl #16
101f626c0:     	movk	x14, #0x756f, lsl #32
101f626c4:     	movk	x14, #0x72, lsl #48
101f626c8:     	cmp	w8, #0x0
101f626cc:     	mov	x15, #0x7774            ; =30580
101f626d0:     	movk	x15, #0x6e65, lsl #16
101f626d4:     	movk	x15, #0x7974, lsl #32
101f626d8:     	movk	x15, #0x6553, lsl #48
101f626dc:     	csel	x14, x15, x14, eq
101f626e0:     	csel	x13, x26, x13, eq
101f626e4:     	cmp	w8, #0x1
101f626e8:     	csel	x12, x12, x14, gt
101f626ec:     	csel	x11, x11, x13, gt
101f626f0:     	cmp	w8, #0x3
101f626f4:     	csel	x1, x9, x12, gt
101f626f8:     	csel	x22, x10, x11, gt
101f626fc:     	mov	w0, #0x44               ; =68
101f62700:     	mov	x2, x22
101f62704:     	blr	x21
101f62708:     	mov	x0, x20
101f6270c:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
101f62710:     	mov	x0, x22
101f62714:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f62718:     	mov	x22, x23
101f6271c:     	mov	x26, x28
101f62720:     	ldr	x8, [x19, #0x40]
101f62724:     	ldrsw	x8, [x8, #0x74]
101f62728:     	mov	x28, x22
101f6272c:     	ldr	w21, [x19, #0x7c]
101f62730:     	strb	w21, [x22, x8]
101f62734:     	add	x8, x19, #0x440
101f62738:     	add	x20, x19, #0x3f0
101f6273c:     	mov	x0, x24
101f62740:     	bl	0x1006f1440 <__text+0x6ee308>
101f62744:     	add	x20, x19, #0x440
101f62748:     	mov	x0, x21
101f6274c:     	mov	w1, #0x0                ; =0
101f62750:     	bl	0x101592ef4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc4e554>
101f62754:     	mov	x22, x0
101f62758:     	add	x0, x19, #0x440
101f6275c:     	bl	0x1000078a4 <__text+0x476c>
101f62760:     	str	x22, [x19, #0xc0]
101f62764:     	mov	x0, #0x0                ; =0
101f62768:     	bl	0x101f6f02c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x162a68c>
101f6276c:     	mov	x23, x0
101f62770:     	adrp	x20, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f62774:     	add	x20, x20, #0xa40
101f62778:     	adrp	x24, 0x10377e000 <_xmlXPathRegisterNs+0x10377e000>
101f6277c:     	add	x24, x24, #0x170
101f62780:     	mov	x0, x20
101f62784:     	mov	x1, x24
101f62788:     	bl	0x100005134 <__text+0x1ffc>
101f6278c:     	mov	x25, x0
101f62790:     	adrp	x0, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f62794:     	add	x0, x0, #0xa48
101f62798:     	adrp	x3, 0x104160000 <_xmlXPathRegisterNs+0x104160000>
101f6279c:     	ldr	x3, [x3, #0x6c0]
101f627a0:     	mov	x1, x20
101f627a4:     	mov	x2, x24
101f627a8:     	bl	0x10000a9c8 <__text+0x7890>
101f627ac:     	mov	x3, x0
101f627b0:     	add	x20, x19, #0xc0
101f627b4:     	ldr	x8, [x19, #0x30]
101f627b8:     	mov	x0, x23
101f627bc:     	mov	x1, x25
101f627c0:     	mov	x2, x23
101f627c4:     	bl	0x10058de50 <__text+0x58ad18>
101f627c8:     	mov	x0, x22
101f627cc:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
101f627d0:     	mov	x0, x27
101f627d4:     	bl	0x1035ae9a4 <_xmlXPathRegisterNs+0x1035ae9a4>
101f627d8:     	tbz	w0, #0x0, 0x101f62b00 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161e160>
101f627dc:     	ldp	x21, x8, [x27, #0x10]
101f627e0:     	add	x20, x21, #0x1
101f627e4:     	cmp	x21, x8, lsr #1
101f627e8:     	ldr	x25, [x19, #0x58]
101f627ec:     	mov	x22, x28
101f627f0:     	ldr	x24, [x19, #0xa0]
101f627f4:     	b.hs	0x101f62b20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161e180>
101f627f8:     	mov	x28, x26
101f627fc:     	str	x20, [x27, #0x10]
101f62800:     	ldr	x10, [x19, #0x48]
101f62804:     	ldrb	w8, [x10, #0x50]
101f62808:     	add	x9, x8, #0x20
101f6280c:     	bic	x8, x9, x8
101f62810:     	add	x8, x27, x8
101f62814:     	ldr	x9, [x10, #0x48]
101f62818:     	madd	x1, x9, x21, x8
101f6281c:     	adrp	x2, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f62820:     	add	x2, x2, #0x390
101f62824:     	adrp	x3, 0x10377c000 <_xmlXPathRegisterNs+0x10377c000>
101f62828:     	add	x3, x3, #0x7b0
101f6282c:     	ldr	x0, [x19, #0x30]
101f62830:     	bl	0x1000abb78 <__text+0xa8a40>
101f62834:     	ldr	x8, [x19, #0x40]
101f62838:     	ldrsw	x21, [x8, #0x7c]
101f6283c:     	ldr	x20, [x22, x21]
101f62840:     	mov	x0, x28
101f62844:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
101f62848:     	mov	x0, x20
101f6284c:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f62850:     	str	x28, [x22, x21]
101f62854:     	add	x8, x19, #0x230
101f62858:     	add	x20, x19, #0x3f0
101f6285c:     	mov	x0, x24
101f62860:     	bl	0x1006f1440 <__text+0x6ee308>
101f62864:     	mov	x0, x28
101f62868:     	bl	0x10158e8cc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc49f2c>
101f6286c:     	mov	x23, x0
101f62870:     	mov	x22, x1
101f62874:     	mov	x0, x28
101f62878:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f6287c:     	cbz	x22, 0x101f628b0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161df10>
101f62880:     	ldr	x8, [x19, #0x300]
101f62884:     	ldr	x20, [x19, #0x308]
101f62888:     	mov	x0, x23
101f6288c:     	mov	x1, x22
101f62890:     	mov	w2, #0x46               ; =70
101f62894:     	blr	x8
101f62898:     	mov	x24, x0
101f6289c:     	add	x0, x19, #0x230
101f628a0:     	bl	0x1000078a4 <__text+0x476c>
101f628a4:     	mov	x0, x22
101f628a8:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f628ac:     	b	0x101f62908 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161df68>
101f628b0:     	adrp	x20, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f628b4:     	add	x20, x20, #0xa40
101f628b8:     	adrp	x21, 0x10377e000 <_xmlXPathRegisterNs+0x10377e000>
101f628bc:     	add	x21, x21, #0x170
101f628c0:     	mov	x0, x20
101f628c4:     	mov	x1, x21
101f628c8:     	bl	0x100005134 <__text+0x1ffc>
101f628cc:     	mov	x22, x0
101f628d0:     	adrp	x0, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f628d4:     	add	x0, x0, #0xa48
101f628d8:     	adrp	x3, 0x104160000 <_xmlXPathRegisterNs+0x104160000>
101f628dc:     	ldr	x3, [x3, #0x6c0]
101f628e0:     	mov	x1, x20
101f628e4:     	mov	x2, x21
101f628e8:     	bl	0x10000a9c8 <__text+0x7890>
101f628ec:     	mov	x1, x0
101f628f0:     	mov	x0, x22
101f628f4:     	mov	x20, x22
101f628f8:     	bl	0x10058c850 <__text+0x589718>
101f628fc:     	mov	x24, x0
101f62900:     	add	x0, x19, #0x230
101f62904:     	bl	0x1000078a4 <__text+0x476c>
101f62908:     	ldr	x26, [x19, #0x48]
101f6290c:     	str	x24, [x19, #0xc0]
101f62910:     	mov	x0, #0x0                ; =0
101f62914:     	bl	0x101f6f02c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x162a68c>
101f62918:     	mov	x21, x0
101f6291c:     	adrp	x20, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f62920:     	add	x20, x20, #0xa40
101f62924:     	adrp	x23, 0x10377e000 <_xmlXPathRegisterNs+0x10377e000>
101f62928:     	add	x23, x23, #0x170
101f6292c:     	mov	x0, x20
101f62930:     	mov	x1, x23
101f62934:     	bl	0x100005134 <__text+0x1ffc>
101f62938:     	mov	x22, x0
101f6293c:     	adrp	x0, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f62940:     	add	x0, x0, #0xa48
101f62944:     	adrp	x3, 0x104160000 <_xmlXPathRegisterNs+0x104160000>
101f62948:     	ldr	x3, [x3, #0x6c0]
101f6294c:     	mov	x1, x20
101f62950:     	mov	x2, x23
101f62954:     	bl	0x10000a9c8 <__text+0x7890>
101f62958:     	mov	x23, x0
101f6295c:     	add	x20, x19, #0xc0
101f62960:     	mov	x8, x25
101f62964:     	mov	x0, x21
101f62968:     	mov	x1, x22
101f6296c:     	mov	x2, x21
101f62970:     	mov	x3, x23
101f62974:     	bl	0x10058de50 <__text+0x58ad18>
101f62978:     	mov	x0, x24
101f6297c:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
101f62980:     	mov	x0, x27
101f62984:     	bl	0x1035ae9a4 <_xmlXPathRegisterNs+0x1035ae9a4>
101f62988:     	tbz	w0, #0x0, 0x101f62aa0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161e100>
101f6298c:     	ldp	x24, x8, [x27, #0x10]
101f62990:     	add	x20, x24, #0x1
101f62994:     	cmp	x24, x8, lsr #1
101f62998:     	b.hs	0x101f62ac0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161e120>
101f6299c:     	str	x20, [x27, #0x10]
101f629a0:     	ldrb	w8, [x26, #0x50]
101f629a4:     	add	x9, x8, #0x20
101f629a8:     	bic	x25, x9, x8
101f629ac:     	add	x8, x27, x25
101f629b0:     	ldr	x26, [x26, #0x48]
101f629b4:     	madd	x1, x26, x24, x8
101f629b8:     	adrp	x2, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f629bc:     	add	x2, x2, #0x390
101f629c0:     	adrp	x3, 0x10377c000 <_xmlXPathRegisterNs+0x10377c000>
101f629c4:     	add	x3, x3, #0x7b0
101f629c8:     	ldr	x0, [x19, #0x58]
101f629cc:     	bl	0x1000abb78 <__text+0xa8a40>
101f629d0:     	add	x8, x19, #0xc0
101f629d4:     	add	x20, x19, #0x3f0
101f629d8:     	ldr	x0, [x19, #0xa0]
101f629dc:     	bl	0x1006f1440 <__text+0x6ee308>
101f629e0:     	ldp	x24, x20, [x19, #0x160]
101f629e4:     	mov	x0, x20
101f629e8:     	bl	0x1035aea58 <_xmlXPathRegisterNs+0x1035aea58>
101f629ec:     	add	x0, x19, #0xc0
101f629f0:     	bl	0x1000078a4 <__text+0x476c>
101f629f4:     	mov	w0, #0x0                ; =0
101f629f8:     	mov	w1, #0x47               ; =71
101f629fc:     	blr	x24
101f62a00:     	mov	x24, x0
101f62a04:     	mov	x0, x20
101f62a08:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
101f62a0c:     	str	x24, [x19, #0xb8]
101f62a10:     	add	x20, x19, #0xb8
101f62a14:     	ldr	x8, [x19, #0x50]
101f62a18:     	mov	x0, x21
101f62a1c:     	mov	x1, x22
101f62a20:     	mov	x2, x21
101f62a24:     	mov	x3, x23
101f62a28:     	bl	0x10058de50 <__text+0x58ad18>
101f62a2c:     	mov	x0, x24
101f62a30:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
101f62a34:     	ldp	x21, x8, [x27, #0x10]
101f62a38:     	add	x20, x21, #0x1
101f62a3c:     	cmp	x21, x8, lsr #1
101f62a40:     	b.hs	0x101f62ae0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161e140>
101f62a44:     	str	x20, [x27, #0x10]
101f62a48:     	add	x8, x27, x25
101f62a4c:     	madd	x1, x21, x26, x8
101f62a50:     	adrp	x2, 0x1045a6000 <_xmlXPathRegisterNs+0x1045a6000>
101f62a54:     	add	x2, x2, #0x390
101f62a58:     	adrp	x3, 0x10377c000 <_xmlXPathRegisterNs+0x10377c000>
101f62a5c:     	add	x3, x3, #0x7b0
101f62a60:     	ldr	x0, [x19, #0x50]
101f62a64:     	bl	0x1000abb78 <__text+0xa8a40>
101f62a68:     	ldr	x8, [x19, #0x80]
101f62a6c:     	mov	x0, x27
101f62a70:     	bl	0x101f5ef6c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161a5cc>
101f62a74:     	mov	x0, x27
101f62a78:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
101f62a7c:     	sub	sp, x29, #0x50
101f62a80:     	ldp	x29, x30, [sp, #0x50]
101f62a84:     	ldp	x20, x19, [sp, #0x40]
101f62a88:     	ldp	x22, x21, [sp, #0x30]
101f62a8c:     	ldp	x24, x23, [sp, #0x20]
101f62a90:     	ldp	x26, x25, [sp, #0x10]
101f62a94:     	ldp	x28, x27, [sp], #0x60
101f62a98:     	ret
101f62a9c:     	brk	#0x1
101f62aa0:     	ldr	x8, [x27, #0x10]
101f62aa4:     	add	x1, x8, #0x1
101f62aa8:     	mov	w0, #0x0                ; =0
101f62aac:     	mov	w2, #0x1                ; =1
101f62ab0:     	mov	x3, x27
101f62ab4:     	bl	0x101f524b4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x160db14>
101f62ab8:     	mov	x27, x0
101f62abc:     	b	0x101f6298c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161dfec>
101f62ac0:     	cmp	x8, #0x1
101f62ac4:     	cset	w0, hi
101f62ac8:     	mov	x1, x20
101f62acc:     	mov	w2, #0x1                ; =1
101f62ad0:     	mov	x3, x27
101f62ad4:     	bl	0x101f524b4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x160db14>
101f62ad8:     	mov	x27, x0
101f62adc:     	b	0x101f6299c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161dffc>
101f62ae0:     	cmp	x8, #0x1
101f62ae4:     	cset	w0, hi
101f62ae8:     	mov	x1, x20
101f62aec:     	mov	w2, #0x1                ; =1
101f62af0:     	mov	x3, x27
101f62af4:     	bl	0x101f524b4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x160db14>
101f62af8:     	mov	x27, x0
101f62afc:     	b	0x101f62a44 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161e0a4>
101f62b00:     	ldr	x8, [x27, #0x10]
101f62b04:     	add	x1, x8, #0x1
101f62b08:     	mov	w0, #0x0                ; =0
101f62b0c:     	mov	w2, #0x1                ; =1
101f62b10:     	mov	x3, x27
101f62b14:     	bl	0x101f524b4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x160db14>
101f62b18:     	mov	x27, x0
101f62b1c:     	b	0x101f627dc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161de3c>
101f62b20:     	cmp	x8, #0x1
101f62b24:     	cset	w0, hi
101f62b28:     	mov	x1, x20
101f62b2c:     	mov	w2, #0x1                ; =1
101f62b30:     	mov	x3, x27
101f62b34:     	bl	0x101f524b4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x160db14>
101f62b38:     	mov	x27, x0
101f62b3c:     	b	0x101f627f8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161de58>
101f62b40:     	cmp	x8, #0x1
101f62b44:     	cset	w0, hi
101f62b48:     	mov	x1, x20
101f62b4c:     	mov	w2, #0x1                ; =1
101f62b50:     	mov	x3, x27
101f62b54:     	bl	0x101f524b4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x160db14>
101f62b58:     	mov	x27, x0
101f62b5c:     	b	0x101f624e0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x161db40>
