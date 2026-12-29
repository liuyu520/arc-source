// Exact string-reference candidates: [{"string": "Auto archive threshold; 24 hours", "string_address": "0x103997370", "adrp": "0x10158ded4", "add": "0x10158ded8", "function_start": "0x10158de44", "function_end": "0x10158e15c", "bytes": 792}, {"string": "Auto archive threshold; 6 hours", "string_address": "0x1039973d0", "adrp": "0x10158df34", "add": "0x10158df38", "function_start": "0x10158de44", "function_end": "0x10158e15c", "bytes": 792}, {"string": "Auto archive threshold; 30 days", "string_address": "0x103997330", "adrp": "0x10158df84", "add": "0x10158df88", "function_start": "0x10158de44", "function_end": "0x10158e15c", "bytes": 792}, {"string": "Auto archive threshold; 1 hour", "string_address": "0x1039973f0", "adrp": "0x10158dfd8", "add": "0x10158dfdc", "function_start": "0x10158de44", "function_end": "0x10158e15c", "bytes": 792}, {"string": "Auto archive threshold; 7 days", "string_address": "0x103997350", "adrp": "0x10158e018", "add": "0x10158e01c", "function_start": "0x10158de44", "function_end": "0x10158e15c", "bytes": 792}, {"string": "Auto archive threshold; 12 hours", "string_address": "0x1039973a0", "adrp": "0x10158e078", "add": "0x10158e07c", "function_start": "0x10158de44", "function_end": "0x10158e15c", "bytes": 792}, {"string": "Auto archive threshold; never", "string_address": "0x103997310", "adrp": "0x10158e0cc", "add": "0x10158e0d0", "function_start": "0x10158de44", "function_end": "0x10158e15c", "bytes": 792}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
10158de44:     	sub	sp, sp, #0x40
10158de48:     	stp	x22, x21, [sp, #0x10]
10158de4c:     	stp	x20, x19, [sp, #0x20]
10158de50:     	stp	x29, x30, [sp, #0x30]
10158de54:     	add	x29, sp, #0x30
10158de58:     	and	w8, w0, #0xff
10158de5c:     	cmp	w8, #0x3
10158de60:     	b.gt	0x10158dec4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc49524>
10158de64:     	cmp	w8, #0x1
10158de68:     	b.gt	0x10158df2c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc4958c>
10158de6c:     	cbnz	w8, 0x10158dfd8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc49638>
10158de70:     	adrp	x8, 0x103997000 <_xmlXPathRegisterNs+0x103997000>
10158de74:     	add	x8, x8, #0x410
10158de78:     	sub	x20, x8, #0x20
10158de7c:     	adrp	x8, 0x103997000 <_xmlXPathRegisterNs+0x103997000>
10158de80:     	add	x8, x8, #0x430
10158de84:     	sub	x8, x8, #0x20
10158de88:     	orr	x21, x8, #0x8000000000000000
10158de8c:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
10158de90:     	ldr	x0, [x8, #0xc28]
10158de94:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
10158de98:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
10158de9c:     	mov	x29, x29
10158dea0:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
10158dea4:     	mov	x19, x0
10158dea8:     	mov	x8, #0x1e               ; =30
10158deac:     	movk	x8, #0xd000, lsl #48
10158deb0:     	sub	x0, x8, #0x4
10158deb4:     	str	x21, [sp]
10158deb8:     	orr	x1, x20, #0x8000000000000000
10158debc:     	add	x7, x8, #0x17
10158dec0:     	b	0x10158e118 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc49778>
10158dec4:     	cmp	w8, #0x5
10158dec8:     	b.gt	0x10158df7c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc495dc>
10158decc:     	cmp	w8, #0x4
10158ded0:     	b.ne	0x10158e018 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc49678>
10158ded4:     	adrp	x8, 0x103997000 <_xmlXPathRegisterNs+0x103997000>
10158ded8:     	add	x8, x8, #0x370
10158dedc:     	sub	x8, x8, #0x20
10158dee0:     	orr	x20, x8, #0x8000000000000000
10158dee4:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
10158dee8:     	ldr	x0, [x8, #0xc28]
10158deec:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
10158def0:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
10158def4:     	mov	x29, x29
10158def8:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
10158defc:     	mov	x19, x0
10158df00:     	mov	x8, #0x3231             ; =12849
10158df04:     	movk	x8, #0x6820, lsl #16
10158df08:     	movk	x8, #0x756f, lsl #32
10158df0c:     	movk	x8, #0x7372, lsl #48
10158df10:     	mov	x9, #0x1e               ; =30
10158df14:     	movk	x9, #0xd000, lsl #48
10158df18:     	str	x20, [sp]
10158df1c:     	add	x0, x8, #0x201
10158df20:     	add	x7, x9, #0x2
10158df24:     	mov	x1, #-0x1800000000000000 ; =-1729382256910270464
10158df28:     	b	0x10158e118 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc49778>
10158df2c:     	cmp	w8, #0x2
10158df30:     	b.ne	0x10158e078 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc496d8>
10158df34:     	adrp	x8, 0x103997000 <_xmlXPathRegisterNs+0x103997000>
10158df38:     	add	x8, x8, #0x3d0
10158df3c:     	sub	x8, x8, #0x20
10158df40:     	orr	x20, x8, #0x8000000000000000
10158df44:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
10158df48:     	ldr	x0, [x8, #0xc28]
10158df4c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
10158df50:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
10158df54:     	mov	x29, x29
10158df58:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
10158df5c:     	mov	x19, x0
10158df60:     	mov	x8, #0x1e               ; =30
10158df64:     	movk	x8, #0xd000, lsl #48
10158df68:     	str	x20, [sp]
10158df6c:     	mov	x0, #0x2036             ; =8246
10158df70:     	movk	x0, #0x6f68, lsl #16
10158df74:     	movk	x0, #0x7275, lsl #32
10158df78:     	b	0x10158dfc8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc49628>
10158df7c:     	cmp	w8, #0x6
10158df80:     	b.ne	0x10158e0cc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc4972c>
10158df84:     	adrp	x8, 0x103997000 <_xmlXPathRegisterNs+0x103997000>
10158df88:     	add	x8, x8, #0x330
10158df8c:     	sub	x8, x8, #0x20
10158df90:     	orr	x20, x8, #0x8000000000000000
10158df94:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
10158df98:     	ldr	x0, [x8, #0xc28]
10158df9c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
10158dfa0:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
10158dfa4:     	mov	x29, x29
10158dfa8:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
10158dfac:     	mov	x19, x0
10158dfb0:     	mov	x8, #0x1e               ; =30
10158dfb4:     	movk	x8, #0xd000, lsl #48
10158dfb8:     	str	x20, [sp]
10158dfbc:     	mov	x0, #0x3033             ; =12339
10158dfc0:     	movk	x0, #0x6420, lsl #16
10158dfc4:     	movk	x0, #0x7961, lsl #32
10158dfc8:     	movk	x0, #0x73, lsl #48
10158dfcc:     	orr	x7, x8, #0x1
10158dfd0:     	mov	x1, #-0x1900000000000000 ; =-1801439850948198400
10158dfd4:     	b	0x10158e118 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc49778>
10158dfd8:     	adrp	x8, 0x103997000 <_xmlXPathRegisterNs+0x103997000>
10158dfdc:     	add	x8, x8, #0x3f0
10158dfe0:     	sub	x8, x8, #0x20
10158dfe4:     	orr	x20, x8, #0x8000000000000000
10158dfe8:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
10158dfec:     	ldr	x0, [x8, #0xc28]
10158dff0:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
10158dff4:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
10158dff8:     	mov	x29, x29
10158dffc:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
10158e000:     	mov	x19, x0
10158e004:     	str	x20, [sp]
10158e008:     	mov	x0, #0x2031             ; =8241
10158e00c:     	movk	x0, #0x6f68, lsl #16
10158e010:     	movk	x0, #0x7275, lsl #32
10158e014:     	b	0x10158e054 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc496b4>
10158e018:     	adrp	x8, 0x103997000 <_xmlXPathRegisterNs+0x103997000>
10158e01c:     	add	x8, x8, #0x350
10158e020:     	sub	x8, x8, #0x20
10158e024:     	orr	x20, x8, #0x8000000000000000
10158e028:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
10158e02c:     	ldr	x0, [x8, #0xc28]
10158e030:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
10158e034:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
10158e038:     	mov	x29, x29
10158e03c:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
10158e040:     	mov	x19, x0
10158e044:     	str	x20, [sp]
10158e048:     	mov	x0, #0x2037             ; =8247
10158e04c:     	movk	x0, #0x6164, lsl #16
10158e050:     	movk	x0, #0x7379, lsl #32
10158e054:     	mov	x1, #-0x1a00000000000000 ; =-1873497444986126336
10158e058:     	mov	x2, #0x0                ; =0
10158e05c:     	mov	x3, #0x0                ; =0
10158e060:     	mov	x4, x19
10158e064:     	mov	x5, #0x0                ; =0
10158e068:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
10158e06c:     	mov	x7, #0x1e               ; =30
10158e070:     	movk	x7, #0xd000, lsl #48
10158e074:     	b	0x10158e12c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc4978c>
10158e078:     	adrp	x8, 0x103997000 <_xmlXPathRegisterNs+0x103997000>
10158e07c:     	add	x8, x8, #0x3a0
10158e080:     	sub	x8, x8, #0x20
10158e084:     	orr	x20, x8, #0x8000000000000000
10158e088:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
10158e08c:     	ldr	x0, [x8, #0xc28]
10158e090:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
10158e094:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
10158e098:     	mov	x29, x29
10158e09c:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
10158e0a0:     	mov	x19, x0
10158e0a4:     	mov	x8, #0x1e               ; =30
10158e0a8:     	movk	x8, #0xd000, lsl #48
10158e0ac:     	str	x20, [sp]
10158e0b0:     	mov	x0, #0x3231             ; =12849
10158e0b4:     	movk	x0, #0x6820, lsl #16
10158e0b8:     	movk	x0, #0x756f, lsl #32
10158e0bc:     	movk	x0, #0x7372, lsl #48
10158e0c0:     	add	x7, x8, #0x2
10158e0c4:     	mov	x1, #-0x1800000000000000 ; =-1729382256910270464
10158e0c8:     	b	0x10158e118 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xc49778>
10158e0cc:     	adrp	x8, 0x103997000 <_xmlXPathRegisterNs+0x103997000>
10158e0d0:     	add	x8, x8, #0x310
10158e0d4:     	sub	x8, x8, #0x20
10158e0d8:     	orr	x20, x8, #0x8000000000000000
10158e0dc:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
10158e0e0:     	ldr	x0, [x8, #0xc28]
10158e0e4:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
10158e0e8:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
10158e0ec:     	mov	x29, x29
10158e0f0:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
10158e0f4:     	mov	x19, x0
10158e0f8:     	mov	x8, #0x1e               ; =30
10158e0fc:     	movk	x8, #0xd000, lsl #48
10158e100:     	sub	x7, x8, #0x1
10158e104:     	str	x20, [sp]
10158e108:     	mov	x0, #0x654e             ; =25934
10158e10c:     	movk	x0, #0x6576, lsl #16
10158e110:     	movk	x0, #0x72, lsl #32
10158e114:     	mov	x1, #-0x1b00000000000000 ; =-1945555039024054272
10158e118:     	mov	x2, #0x0                ; =0
10158e11c:     	mov	x3, #0x0                ; =0
10158e120:     	mov	x4, x19
10158e124:     	mov	x5, #0x0                ; =0
10158e128:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
10158e12c:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
10158e130:     	mov	x20, x0
10158e134:     	mov	x21, x1
10158e138:     	mov	x0, x19
10158e13c:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
10158e140:     	mov	x0, x20
10158e144:     	mov	x1, x21
10158e148:     	ldp	x29, x30, [sp, #0x30]
10158e14c:     	ldp	x20, x19, [sp, #0x20]
10158e150:     	ldp	x22, x21, [sp, #0x10]
10158e154:     	add	sp, sp, #0x40
10158e158:     	ret
