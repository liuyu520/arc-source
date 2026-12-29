// Exact string-reference candidates: [{"string": "StorableSidebar.json", "string_address": "0x103956910", "adrp": "0x100d88894", "add": "0x100d88898", "function_start": "0x100d8868c", "function_end": "0x100d88c78", "bytes": 1516}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
100d8868c:     	stp	x26, x25, [sp, #-0x50]!
100d88690:     	stp	x24, x23, [sp, #0x10]
100d88694:     	stp	x22, x21, [sp, #0x20]
100d88698:     	stp	x20, x19, [sp, #0x30]
100d8869c:     	stp	x29, x30, [sp, #0x40]
100d886a0:     	add	x29, sp, #0x40
100d886a4:     	mov	x23, x0
100d886a8:     	mov	x19, x8
100d886ac:     	adrp	x0, 0x10450c000 <_xmlXPathRegisterNs+0x10450c000>
100d886b0:     	add	x0, x0, #0xe18
100d886b4:     	adrp	x1, 0x1036aa000 <_xmlXPathRegisterNs+0x1036aa000>
100d886b8:     	add	x1, x1, #0x148
100d886bc:     	bl	0x100005134 <__text+0x1ffc>
100d886c0:     	ldur	x8, [x0, #-0x8]
100d886c4:     	ldr	x9, [x8, #0x40]
100d886c8:     	add	x8, x9, #0xf
100d886cc:     	and	x8, x8, #0xfffffffffffffff0
100d886d0:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
100d886d4:     	ldr	x16, [x16, #0x308]
100d886d8:     	blr	x16
100d886dc:     	mov	x9, sp
100d886e0:     	sub	x21, x9, x8
100d886e4:     	mov	sp, x21
100d886e8:     	mov	x0, #0x0                ; =0
100d886ec:     	bl	0x1035a316c <_xmlXPathRegisterNs+0x1035a316c>
100d886f0:     	ldur	x24, [x0, #-0x8]
100d886f4:     	ldr	x8, [x24, #0x40]
100d886f8:     	mov	x9, x8
100d886fc:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
100d88700:     	ldr	x16, [x16, #0x308]
100d88704:     	blr	x16
100d88708:     	mov	x9, sp
100d8870c:     	add	x8, x8, #0xf
100d88710:     	and	x8, x8, #0xfffffffffffffff0
100d88714:     	sub	x22, x9, x8
100d88718:     	mov	sp, x22
100d8871c:     	and	x8, x23, #0xff
100d88720:     	adrp	x9, 0x1036aa000 <_xmlXPathRegisterNs+0x1036aa000>
100d88724:     	add	x9, x9, #0xce
100d88728:     	adr	x10, 0x100d88738 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x443d98>
100d8872c:     	ldrh	w11, [x9, x8, lsl #1]
100d88730:     	add	x10, x10, x11, lsl #2
100d88734:     	br	x10
100d88738:     	mov	x8, x19
100d8873c:     	mov	x0, #0x0                ; =0
100d88740:     	mov	x1, #0x0                ; =0
100d88744:     	b	0x100d88c18 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444278>
100d88748:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d8874c:     	add	x8, x8, #0x400
100d88750:     	b	0x100d88a98 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x4440f8>
100d88754:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88758:     	add	x8, x8, #0x4a0
100d8875c:     	sub	x8, x8, #0x20
100d88760:     	mov	x9, #0x14               ; =20
100d88764:     	movk	x9, #0xd000, lsl #48
100d88768:     	add	x0, x9, #0x12
100d8876c:     	b	0x100d88b20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444180>
100d88770:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88774:     	add	x8, x8, #0x560
100d88778:     	b	0x100d88858 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x443eb8>
100d8877c:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88780:     	add	x8, x8, #0x3c0
100d88784:     	b	0x100d8883c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x443e9c>
100d88788:     	mov	x0, #0x6e6f             ; =28271
100d8878c:     	movk	x0, #0x642d, lsl #16
100d88790:     	movk	x0, #0x7665, lsl #32
100d88794:     	movk	x0, #0x6369, lsl #48
100d88798:     	mov	x1, #0x2d65             ; =11621
100d8879c:     	movk	x1, #0x6c6d, lsl #16
100d887a0:     	movk	x1, #0xec00, lsl #48
100d887a4:     	b	0x100d88c14 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444274>
100d887a8:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d887ac:     	add	x8, x8, #0x5a0
100d887b0:     	b	0x100d88af0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444150>
100d887b4:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d887b8:     	add	x8, x8, #0x580
100d887bc:     	b	0x100d88a7c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x4440dc>
100d887c0:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d887c4:     	add	x8, x8, #0x6d0
100d887c8:     	b	0x100d88a24 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444084>
100d887cc:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d887d0:     	add	x8, x8, #0x5c0
100d887d4:     	sub	x8, x8, #0x20
100d887d8:     	mov	x9, #0x14               ; =20
100d887dc:     	movk	x9, #0xd000, lsl #48
100d887e0:     	add	x0, x9, #0x16
100d887e4:     	b	0x100d88b20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444180>
100d887e8:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d887ec:     	add	x8, x8, #0x820
100d887f0:     	sub	x8, x8, #0x20
100d887f4:     	mov	x9, #0x14               ; =20
100d887f8:     	movk	x9, #0xd000, lsl #48
100d887fc:     	add	x0, x9, #0x14
100d88800:     	b	0x100d88b20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444180>
100d88804:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88808:     	add	x8, x8, #0x480
100d8880c:     	b	0x100d88b10 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444170>
100d88810:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88814:     	add	x8, x8, #0x870
100d88818:     	b	0x100d889fc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x44405c>
100d8881c:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88820:     	add	x8, x8, #0x5f0
100d88824:     	b	0x100d88a60 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x4440c0>
100d88828:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d8882c:     	add	x8, x8, #0x440
100d88830:     	b	0x100d88af0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444150>
100d88834:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88838:     	add	x8, x8, #0x8d0
100d8883c:     	sub	x8, x8, #0x20
100d88840:     	mov	x9, #0x14               ; =20
100d88844:     	movk	x9, #0xd000, lsl #48
100d88848:     	orr	x0, x9, #0x2
100d8884c:     	b	0x100d88b20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444180>
100d88850:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88854:     	add	x8, x8, #0x420
100d88858:     	sub	x8, x8, #0x20
100d8885c:     	mov	x9, #0x14               ; =20
100d88860:     	movk	x9, #0xd000, lsl #48
100d88864:     	orr	x0, x9, #0x3
100d88868:     	b	0x100d88b20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444180>
100d8886c:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88870:     	add	x8, x8, #0x4f0
100d88874:     	sub	x8, x8, #0x20
100d88878:     	mov	x9, #0x14               ; =20
100d8887c:     	movk	x9, #0xd000, lsl #48
100d88880:     	sub	x0, x9, #0x2
100d88884:     	b	0x100d88b20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444180>
100d88888:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d8888c:     	add	x8, x8, #0x8b0
100d88890:     	b	0x100d88af0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444150>
100d88894:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88898:     	add	x8, x8, #0x910
100d8889c:     	b	0x100d889d8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444038>
100d888a0:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d888a4:     	add	x8, x8, #0x720
100d888a8:     	sub	x8, x8, #0x20
100d888ac:     	mov	x9, #0x14               ; =20
100d888b0:     	movk	x9, #0xd000, lsl #48
100d888b4:     	sub	x0, x9, #0x4
100d888b8:     	orr	x1, x8, #0x8000000000000000
100d888bc:     	mov	x8, x19
100d888c0:     	b	0x100d889b4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444014>
100d888c4:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d888c8:     	add	x8, x8, #0x740
100d888cc:     	b	0x100d889d8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444038>
100d888d0:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d888d4:     	add	x8, x8, #0x850
100d888d8:     	b	0x100d889d8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444038>
100d888dc:     	mov	x0, #0x6264             ; =25188
100d888e0:     	movk	x0, #0x732e, lsl #16
100d888e4:     	movk	x0, #0x6c71, lsl #32
100d888e8:     	movk	x0, #0x7469, lsl #48
100d888ec:     	mov	x8, x19
100d888f0:     	mov	x1, #0x65               ; =101
100d888f4:     	movk	x1, #0xe900, lsl #48
100d888f8:     	mov	w2, #0x0                ; =0
100d888fc:     	b	0x100d88c1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x44427c>
100d88900:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88904:     	add	x8, x8, #0x650
100d88908:     	b	0x100d88a4c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x4440ac>
100d8890c:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88910:     	add	x8, x8, #0x800
100d88914:     	b	0x100d8896c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x443fcc>
100d88918:     	mov	x0, #0x7553             ; =30035
100d8891c:     	movk	x0, #0x4573, lsl #16
100d88920:     	movk	x0, #0x2d76, lsl #32
100d88924:     	mov	x8, x19
100d88928:     	mov	x1, #-0x1a00000000000000 ; =-1873497444986126336
100d8892c:     	mov	w2, #0x0                ; =0
100d88930:     	b	0x100d88c1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x44427c>
100d88934:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88938:     	add	x8, x8, #0x7c0
100d8893c:     	b	0x100d88a98 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x4440f8>
100d88940:     	mov	x0, #0x6f62             ; =28514
100d88944:     	movk	x0, #0x736f, lsl #16
100d88948:     	movk	x0, #0x7374, lsl #32
100d8894c:     	mov	x8, x19
100d88950:     	mov	x1, #-0x1a00000000000000 ; =-1873497444986126336
100d88954:     	b	0x100d88c18 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444278>
100d88958:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d8895c:     	add	x8, x8, #0x7a0
100d88960:     	b	0x100d88a7c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x4440dc>
100d88964:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88968:     	add	x8, x8, #0x890
100d8896c:     	sub	x8, x8, #0x20
100d88970:     	orr	x1, x8, #0x8000000000000000
100d88974:     	mov	x8, x19
100d88978:     	mov	x0, #0x14               ; =20
100d8897c:     	movk	x0, #0xd000, lsl #48
100d88980:     	b	0x100d88c18 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444278>
100d88984:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88988:     	add	x8, x8, #0x950
100d8898c:     	sub	x8, x8, #0x20
100d88990:     	mov	x9, #0x14               ; =20
100d88994:     	movk	x9, #0xd000, lsl #48
100d88998:     	sub	x0, x9, #0x4
100d8899c:     	b	0x100d88c10 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444270>
100d889a0:     	mov	x0, #0x7274             ; =29300
100d889a4:     	movk	x0, #0x6361, lsl #16
100d889a8:     	movk	x0, #0x7365, lsl #32
100d889ac:     	mov	x8, x19
100d889b0:     	mov	x1, #-0x1a00000000000000 ; =-1873497444986126336
100d889b4:     	sub	sp, x29, #0x40
100d889b8:     	ldp	x29, x30, [sp, #0x40]
100d889bc:     	ldp	x20, x19, [sp, #0x30]
100d889c0:     	ldp	x22, x21, [sp, #0x20]
100d889c4:     	ldp	x24, x23, [sp, #0x10]
100d889c8:     	ldp	x26, x25, [sp], #0x50
100d889cc:     	b	0x100d88fb0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444610>
100d889d0:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d889d4:     	add	x8, x8, #0x8f0
100d889d8:     	sub	x8, x8, #0x20
100d889dc:     	orr	x1, x8, #0x8000000000000000
100d889e0:     	mov	x8, x19
100d889e4:     	mov	x0, #0x14               ; =20
100d889e8:     	movk	x0, #0xd000, lsl #48
100d889ec:     	mov	w2, #0x0                ; =0
100d889f0:     	b	0x100d88c1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x44427c>
100d889f4:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d889f8:     	add	x8, x8, #0x930
100d889fc:     	sub	x8, x8, #0x20
100d88a00:     	mov	x9, #0x14               ; =20
100d88a04:     	movk	x9, #0xd000, lsl #48
100d88a08:     	add	x0, x9, #0x5
100d88a0c:     	b	0x100d88b20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444180>
100d88a10:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88a14:     	add	x8, x8, #0x670
100d88a18:     	b	0x100d88aac <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x44410c>
100d88a1c:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88a20:     	add	x8, x8, #0x620
100d88a24:     	sub	x8, x8, #0x20
100d88a28:     	mov	x9, #0x14               ; =20
100d88a2c:     	movk	x9, #0xd000, lsl #48
100d88a30:     	add	x0, x9, #0xe
100d88a34:     	b	0x100d88b20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444180>
100d88a38:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88a3c:     	add	x8, x8, #0x460
100d88a40:     	b	0x100d88a98 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x4440f8>
100d88a44:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88a48:     	add	x8, x8, #0x780
100d88a4c:     	sub	x8, x8, #0x20
100d88a50:     	mov	w9, #0xb                ; =11
100d88a54:     	b	0x100d88af8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444158>
100d88a58:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88a5c:     	add	x8, x8, #0x510
100d88a60:     	sub	x8, x8, #0x20
100d88a64:     	mov	x9, #0x14               ; =20
100d88a68:     	movk	x9, #0xd000, lsl #48
100d88a6c:     	add	x0, x9, #0xf
100d88a70:     	b	0x100d88b20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444180>
100d88a74:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88a78:     	add	x8, x8, #0x7e0
100d88a7c:     	sub	x8, x8, #0x20
100d88a80:     	mov	x9, #0x14               ; =20
100d88a84:     	movk	x9, #0xd000, lsl #48
100d88a88:     	orr	x0, x9, #0x1
100d88a8c:     	b	0x100d88b20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444180>
100d88a90:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88a94:     	add	x8, x8, #0x4d0
100d88a98:     	sub	x8, x8, #0x20
100d88a9c:     	mov	w9, #0xa                ; =10
100d88aa0:     	b	0x100d88af8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444158>
100d88aa4:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88aa8:     	add	x8, x8, #0x760
100d88aac:     	sub	x8, x8, #0x20
100d88ab0:     	mov	x9, #0x14               ; =20
100d88ab4:     	movk	x9, #0xd000, lsl #48
100d88ab8:     	sub	x0, x9, #0x3
100d88abc:     	b	0x100d88b20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444180>
100d88ac0:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88ac4:     	add	x8, x8, #0x6b0
100d88ac8:     	sub	x8, x8, #0x20
100d88acc:     	mov	x9, #0x14               ; =20
100d88ad0:     	movk	x9, #0xd000, lsl #48
100d88ad4:     	add	x0, x9, #0x7
100d88ad8:     	b	0x100d88b20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444180>
100d88adc:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88ae0:     	add	x8, x8, #0x690
100d88ae4:     	b	0x100d88b10 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444170>
100d88ae8:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88aec:     	add	x8, x8, #0x540
100d88af0:     	sub	x8, x8, #0x20
100d88af4:     	mov	w9, #0x9                ; =9
100d88af8:     	mov	x10, #0x14              ; =20
100d88afc:     	movk	x10, #0xd000, lsl #48
100d88b00:     	orr	x0, x10, x9
100d88b04:     	b	0x100d88b20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444180>
100d88b08:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88b0c:     	add	x8, x8, #0x700
100d88b10:     	sub	x8, x8, #0x20
100d88b14:     	mov	x9, #0x14               ; =20
100d88b18:     	movk	x9, #0xd000, lsl #48
100d88b1c:     	add	x0, x9, #0x4
100d88b20:     	orr	x1, x8, #0x8000000000000000
100d88b24:     	mov	x8, x19
100d88b28:     	mov	w2, #0x0                ; =0
100d88b2c:     	b	0x100d88c1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x44427c>
100d88b30:     	mov	x0, #0x7453             ; =29779
100d88b34:     	movk	x0, #0x726f, lsl #16
100d88b38:     	movk	x0, #0x6261, lsl #32
100d88b3c:     	movk	x0, #0x656c, lsl #48
100d88b40:     	mov	x1, #0x6944             ; =26948
100d88b44:     	movk	x1, #0x5461, lsl #16
100d88b48:     	movk	x1, #0x6261, lsl #32
100d88b4c:     	movk	x1, #0xef73, lsl #48
100d88b50:     	b	0x100d88c14 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444274>
100d88b54:     	mov	x23, x0
100d88b58:     	mov	x0, #0x0                ; =0
100d88b5c:     	bl	0x100d8a564 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x445bc4>
100d88b60:     	ldrsw	x8, [x0, #0x18]
100d88b64:     	add	x0, x20, x8
100d88b68:     	mov	x1, x21
100d88b6c:     	bl	0x100d8a59c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x445bfc>
100d88b70:     	ldr	x8, [x24, #0x30]
100d88b74:     	mov	x0, x21
100d88b78:     	mov	w1, #0x1                ; =1
100d88b7c:     	mov	x25, x23
100d88b80:     	mov	x2, x23
100d88b84:     	blr	x8
100d88b88:     	cmp	w0, #0x1
100d88b8c:     	b.ne	0x100d88c38 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444298>
100d88b90:     	adrp	x1, 0x10450c000 <_xmlXPathRegisterNs+0x10450c000>
100d88b94:     	add	x1, x1, #0xe18
100d88b98:     	adrp	x2, 0x1036aa000 <_xmlXPathRegisterNs+0x1036aa000>
100d88b9c:     	add	x2, x2, #0x148
100d88ba0:     	mov	x0, x21
100d88ba4:     	bl	0x10000733c <__text+0x4204>
100d88ba8:     	mov	x0, #0x7262             ; =29282
100d88bac:     	movk	x0, #0x776f, lsl #16
100d88bb0:     	movk	x0, #0x6573, lsl #32
100d88bb4:     	movk	x0, #0x2e72, lsl #48
100d88bb8:     	mov	x1, #0x6f6c             ; =28524
100d88bbc:     	movk	x1, #0x67, lsl #16
100d88bc0:     	movk	x1, #0xeb00, lsl #48
100d88bc4:     	mov	x8, x19
100d88bc8:     	mov	w2, #0x0                ; =0
100d88bcc:     	bl	0x100d88c78 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x4442d8>
100d88bd0:     	b	0x100d88c5c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x4442bc>
100d88bd4:     	mov	x0, #0x6c42             ; =27714
100d88bd8:     	movk	x0, #0x636f, lsl #16
100d88bdc:     	movk	x0, #0x4c6b, lsl #32
100d88be0:     	movk	x0, #0x7369, lsl #48
100d88be4:     	mov	x1, #0x2e74             ; =11892
100d88be8:     	movk	x1, #0x736a, lsl #16
100d88bec:     	movk	x1, #0x6e6f, lsl #32
100d88bf0:     	movk	x1, #0xee00, lsl #48
100d88bf4:     	b	0x100d88b24 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x444184>
100d88bf8:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
100d88bfc:     	add	x8, x8, #0x3e0
100d88c00:     	sub	x8, x8, #0x20
100d88c04:     	mov	x9, #0x14               ; =20
100d88c08:     	movk	x9, #0xd000, lsl #48
100d88c0c:     	add	x0, x9, #0x5
100d88c10:     	orr	x1, x8, #0x8000000000000000
100d88c14:     	mov	x8, x19
100d88c18:     	mov	w2, #0x1                ; =1
100d88c1c:     	sub	sp, x29, #0x40
100d88c20:     	ldp	x29, x30, [sp, #0x40]
100d88c24:     	ldp	x20, x19, [sp, #0x30]
100d88c28:     	ldp	x22, x21, [sp, #0x20]
100d88c2c:     	ldp	x24, x23, [sp, #0x10]
100d88c30:     	ldp	x26, x25, [sp], #0x50
100d88c34:     	b	0x100d88c78 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x4442d8>
100d88c38:     	ldr	x23, [x24, #0x20]
100d88c3c:     	mov	x0, x22
100d88c40:     	mov	x1, x21
100d88c44:     	mov	x2, x25
100d88c48:     	blr	x23
100d88c4c:     	mov	x0, x19
100d88c50:     	mov	x1, x22
100d88c54:     	mov	x2, x25
100d88c58:     	blr	x23
100d88c5c:     	sub	sp, x29, #0x40
100d88c60:     	ldp	x29, x30, [sp, #0x40]
100d88c64:     	ldp	x20, x19, [sp, #0x30]
100d88c68:     	ldp	x22, x21, [sp, #0x20]
100d88c6c:     	ldp	x24, x23, [sp, #0x10]
100d88c70:     	ldp	x26, x25, [sp], #0x50
100d88c74:     	ret
