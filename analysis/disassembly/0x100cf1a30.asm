// Exact string-reference candidates: [{"string": "timeLastActiveAt", "string_address": "0x103953cd0", "adrp": "0x100cf1b3c", "add": "0x100cf1b40", "function_start": "0x100cf1a30", "function_end": "0x100cf1bc0", "bytes": 400}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
100cf1a30:     	mov	x8, x0
100cf1a34:     	mov	x1, #-0x1800000000000000 ; =-1729382256910270464
100cf1a38:     	mov	x0, #0x6173             ; =24947
100cf1a3c:     	movk	x0, #0x6576, lsl #16
100cf1a40:     	movk	x0, #0x5564, lsl #32
100cf1a44:     	movk	x0, #0x4c52, lsl #48
100cf1a48:     	and	x8, x8, #0xff
100cf1a4c:     	adrp	x9, 0x10369f000 <_xmlXPathRegisterNs+0x10369f000>
100cf1a50:     	add	x9, x9, #0x218
100cf1a54:     	adr	x10, 0x100cf1a64 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3ad0c4>
100cf1a58:     	ldrb	w11, [x9, x8]
100cf1a5c:     	add	x10, x10, x11, lsl #2
100cf1a60:     	br	x10
100cf1a64:     	adrp	x8, 0x103954000 <_xmlXPathRegisterNs+0x103954000>
100cf1a68:     	add	x8, x8, #0x1b0
100cf1a6c:     	sub	x8, x8, #0x20
100cf1a70:     	orr	x1, x8, #0x8000000000000000
100cf1a74:     	mov	x8, #0x10               ; =16
100cf1a78:     	movk	x8, #0xd000, lsl #48
100cf1a7c:     	orr	x0, x8, #0x3
100cf1a80:     	ret
100cf1a84:     	mov	x1, #-0x1d00000000000000 ; =-2089670227099910144
100cf1a88:     	mov	w0, #0x7275             ; =29301
100cf1a8c:     	movk	w0, #0x6c, lsl #16
100cf1a90:     	ret
100cf1a94:     	adrp	x8, 0x103954000 <_xmlXPathRegisterNs+0x103954000>
100cf1a98:     	add	x8, x8, #0x1e0
100cf1a9c:     	sub	x8, x8, #0x20
100cf1aa0:     	orr	x1, x8, #0x8000000000000000
100cf1aa4:     	mov	w8, #0x9                ; =9
100cf1aa8:     	mov	x9, #0x10               ; =16
100cf1aac:     	movk	x9, #0xd000, lsl #48
100cf1ab0:     	orr	x0, x9, x8
100cf1ab4:     	ret
100cf1ab8:     	mov	x1, #-0x1b00000000000000 ; =-1945555039024054272
100cf1abc:     	mov	x0, #0x6974             ; =26996
100cf1ac0:     	movk	x0, #0x6c74, lsl #16
100cf1ac4:     	movk	x0, #0x65, lsl #32
100cf1ac8:     	ret
100cf1acc:     	mov	x1, #-0x1b00000000000000 ; =-1945555039024054272
100cf1ad0:     	mov	x0, #0x6174             ; =24948
100cf1ad4:     	movk	x0, #0x4962, lsl #16
100cf1ad8:     	movk	x0, #0x64, lsl #32
100cf1adc:     	ret
100cf1ae0:     	mov	x0, #0x6173             ; =24947
100cf1ae4:     	movk	x0, #0x6576, lsl #16
100cf1ae8:     	movk	x0, #0x5464, lsl #32
100cf1aec:     	movk	x0, #0x7469, lsl #48
100cf1af0:     	mov	x1, #0x656c             ; =25964
100cf1af4:     	movk	x1, #0xea00, lsl #48
100cf1af8:     	ret
100cf1afc:     	mov	x0, #0x6572             ; =25970
100cf1b00:     	movk	x0, #0x6566, lsl #16
100cf1b04:     	movk	x0, #0x7272, lsl #32
100cf1b08:     	movk	x0, #0x7265, lsl #48
100cf1b0c:     	b	0x100cf1bb4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3ad214>
100cf1b10:     	mov	x1, #0x5365             ; =21349
100cf1b14:     	movk	x1, #0x6174, lsl #16
100cf1b18:     	movk	x1, #0x7574, lsl #32
100cf1b1c:     	movk	x1, #0xef73, lsl #48
100cf1b20:     	mov	x0, #0x6173             ; =24947
100cf1b24:     	movk	x0, #0x6576, lsl #16
100cf1b28:     	movk	x0, #0x4d64, lsl #32
100cf1b2c:     	movk	x0, #0x7475, lsl #48
100cf1b30:     	ret
100cf1b34:     	mov	x0, #0x10               ; =16
100cf1b38:     	movk	x0, #0xd000, lsl #48
100cf1b3c:     	adrp	x8, 0x103953000 <_xmlXPathRegisterNs+0x103953000>
100cf1b40:     	add	x8, x8, #0xcd0
100cf1b44:     	sub	x8, x8, #0x20
100cf1b48:     	orr	x1, x8, #0x8000000000000000
100cf1b4c:     	ret
100cf1b50:     	adrp	x8, 0x103954000 <_xmlXPathRegisterNs+0x103954000>
100cf1b54:     	add	x8, x8, #0x230
100cf1b58:     	sub	x8, x8, #0x20
100cf1b5c:     	orr	x1, x8, #0x8000000000000000
100cf1b60:     	mov	x8, #0x10               ; =16
100cf1b64:     	movk	x8, #0xd000, lsl #48
100cf1b68:     	orr	x0, x8, #0x1
100cf1b6c:     	ret
100cf1b70:     	mov	x8, #0x656c             ; =25964
100cf1b74:     	movk	x8, #0xea00, lsl #48
100cf1b78:     	add	x1, x8, #0x9fa
100cf1b7c:     	mov	x0, #0x7563             ; =30051
100cf1b80:     	movk	x0, #0x7473, lsl #16
100cf1b84:     	movk	x0, #0x6d6f, lsl #32
100cf1b88:     	movk	x0, #0x6e49, lsl #48
100cf1b8c:     	ret
100cf1b90:     	mov	x0, #0x696c             ; =26988
100cf1b94:     	movk	x0, #0x6576, lsl #16
100cf1b98:     	movk	x0, #0x7449, lsl #32
100cf1b9c:     	movk	x0, #0x6d65, lsl #48
100cf1ba0:     	ret
100cf1ba4:     	mov	x0, #0x696c             ; =26988
100cf1ba8:     	movk	x0, #0x6576, lsl #16
100cf1bac:     	movk	x0, #0x7449, lsl #32
100cf1bb0:     	movk	x0, #0x6d65, lsl #48
100cf1bb4:     	mov	x1, #0x4449             ; =17481
100cf1bb8:     	movk	x1, #0xea00, lsl #48
100cf1bbc:     	ret
