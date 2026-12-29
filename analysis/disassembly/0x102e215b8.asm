// Exact string-reference candidates: [{"string": "StorableSidebar.json", "string_address": "0x103956910", "adrp": "0x102e2242c", "add": "0x102e22430", "function_start": "0x102e215b8", "function_end": "0x102e22660", "bytes": 4264}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
102e215b8:     	stp	x28, x27, [sp, #-0x60]!
102e215bc:     	stp	x26, x25, [sp, #0x10]
102e215c0:     	stp	x24, x23, [sp, #0x20]
102e215c4:     	stp	x22, x21, [sp, #0x30]
102e215c8:     	stp	x20, x19, [sp, #0x40]
102e215cc:     	stp	x29, x30, [sp, #0x50]
102e215d0:     	add	x29, sp, #0x50
102e215d4:     	sub	sp, sp, #0x2c0
102e215d8:     	mov	x19, sp
102e215dc:     	stp	x2, x0, [x19, #0x68]
102e215e0:     	mov	x20, x1
102e215e4:     	str	x8, [x19, #0x78]
102e215e8:     	adrp	x8, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
102e215ec:     	ldr	x8, [x8, #0x368]
102e215f0:     	ldr	x8, [x8]
102e215f4:     	stur	x8, [x29, #-0x60]
102e215f8:     	adrp	x0, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e215fc:     	add	x0, x0, #0x648
102e21600:     	adrp	x1, 0x103814000 <_xmlXPathRegisterNs+0x103814000>
102e21604:     	add	x1, x1, #0xc58
102e21608:     	bl	0x100005134 <__text+0x1ffc>
102e2160c:     	mov	x26, x0
102e21610:     	ldur	x8, [x0, #-0x8]
102e21614:     	str	x8, [x19, #0x20]
102e21618:     	ldr	x9, [x8, #0x40]
102e2161c:     	add	x8, x9, #0xf
102e21620:     	and	x8, x8, #0xfffffffffffffff0
102e21624:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
102e21628:     	ldr	x16, [x16, #0x308]
102e2162c:     	blr	x16
102e21630:     	mov	x9, sp
102e21634:     	sub	x25, x9, x8
102e21638:     	mov	sp, x25
102e2163c:     	adrp	x0, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e21640:     	add	x0, x0, #0x650
102e21644:     	adrp	x1, 0x103814000 <_xmlXPathRegisterNs+0x103814000>
102e21648:     	add	x1, x1, #0xc60
102e2164c:     	bl	0x100005134 <__text+0x1ffc>
102e21650:     	ldur	x8, [x0, #-0x8]
102e21654:     	stp	x8, x0, [x19, #0x30]
102e21658:     	ldr	x9, [x8, #0x40]
102e2165c:     	add	x8, x9, #0xf
102e21660:     	and	x8, x8, #0xfffffffffffffff0
102e21664:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
102e21668:     	ldr	x16, [x16, #0x308]
102e2166c:     	blr	x16
102e21670:     	mov	x9, sp
102e21674:     	sub	x8, x9, x8
102e21678:     	str	x8, [x19, #0x28]
102e2167c:     	mov	sp, x8
102e21680:     	adrp	x0, 0x1045fd000 <_xmlXPathRegisterNs+0x1045fd000>
102e21684:     	add	x0, x0, #0x4f8
102e21688:     	adrp	x1, 0x103812000 <_xmlXPathRegisterNs+0x103812000>
102e2168c:     	add	x1, x1, #0xba0
102e21690:     	bl	0x100005134 <__text+0x1ffc>
102e21694:     	ldur	x8, [x0, #-0x8]
102e21698:     	ldr	x9, [x8, #0x40]
102e2169c:     	add	x8, x9, #0xf
102e216a0:     	and	x8, x8, #0xfffffffffffffff0
102e216a4:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
102e216a8:     	ldr	x16, [x16, #0x308]
102e216ac:     	blr	x16
102e216b0:     	mov	x9, sp
102e216b4:     	sub	x8, x9, x8
102e216b8:     	str	x8, [x19, #0x60]
102e216bc:     	mov	sp, x8
102e216c0:     	adrp	x0, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e216c4:     	add	x0, x0, #0x658
102e216c8:     	adrp	x1, 0x103814000 <_xmlXPathRegisterNs+0x103814000>
102e216cc:     	add	x1, x1, #0xc70
102e216d0:     	bl	0x100005134 <__text+0x1ffc>
102e216d4:     	ldur	x8, [x0, #-0x8]
102e216d8:     	ldr	x9, [x8, #0x40]
102e216dc:     	add	x8, x9, #0xf
102e216e0:     	and	x8, x8, #0xfffffffffffffff0
102e216e4:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
102e216e8:     	ldr	x16, [x16, #0x308]
102e216ec:     	blr	x16
102e216f0:     	mov	x9, sp
102e216f4:     	sub	x8, x9, x8
102e216f8:     	str	x8, [x19, #0x50]
102e216fc:     	mov	sp, x8
102e21700:     	adrp	x0, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e21704:     	add	x0, x0, #0x660
102e21708:     	adrp	x1, 0x103816000 <_xmlXPathRegisterNs+0x103816000>
102e2170c:     	add	x1, x1, #0x2f0
102e21710:     	bl	0x100005134 <__text+0x1ffc>
102e21714:     	ldur	x8, [x0, #-0x8]
102e21718:     	ldr	x9, [x8, #0x40]
102e2171c:     	add	x8, x9, #0xf
102e21720:     	and	x8, x8, #0xfffffffffffffff0
102e21724:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
102e21728:     	ldr	x16, [x16, #0x308]
102e2172c:     	blr	x16
102e21730:     	mov	x9, sp
102e21734:     	sub	x8, x9, x8
102e21738:     	str	x8, [x19, #0x40]
102e2173c:     	mov	sp, x8
102e21740:     	mov	x0, #0x0                ; =0
102e21744:     	bl	0x1025a4ca0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x1c60300>
102e21748:     	str	x0, [x19, #0x48]
102e2174c:     	ldur	x8, [x0, #-0x8]
102e21750:     	ldr	x8, [x8, #0x40]
102e21754:     	mov	x9, x8
102e21758:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
102e2175c:     	ldr	x16, [x16, #0x308]
102e21760:     	blr	x16
102e21764:     	mov	x9, sp
102e21768:     	add	x8, x8, #0xf
102e2176c:     	and	x8, x8, #0xfffffffffffffff0
102e21770:     	sub	x8, x9, x8
102e21774:     	str	x8, [x19, #0x58]
102e21778:     	mov	sp, x8
102e2177c:     	mov	x0, #0x0                ; =0
102e21780:     	bl	0x1035a34e4 <_xmlXPathRegisterNs+0x1035a34e4>
102e21784:     	mov	x24, x0
102e21788:     	ldur	x28, [x0, #-0x8]
102e2178c:     	ldr	x8, [x28, #0x40]
102e21790:     	mov	x9, x8
102e21794:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
102e21798:     	ldr	x16, [x16, #0x308]
102e2179c:     	blr	x16
102e217a0:     	mov	x9, sp
102e217a4:     	add	x8, x8, #0xf
102e217a8:     	and	x8, x8, #0xfffffffffffffff0
102e217ac:     	sub	x21, x9, x8
102e217b0:     	mov	sp, x21
102e217b4:     	mov	x0, #0x0                ; =0
102e217b8:     	bl	0x1035a316c <_xmlXPathRegisterNs+0x1035a316c>
102e217bc:     	ldur	x13, [x0, #-0x8]
102e217c0:     	ldr	x22, [x13, #0x40]
102e217c4:     	mov	x9, x22
102e217c8:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
102e217cc:     	ldr	x16, [x16, #0x308]
102e217d0:     	blr	x16
102e217d4:     	mov	x8, sp
102e217d8:     	add	x9, x22, #0xf
102e217dc:     	and	x12, x9, #0xfffffffffffffff0
102e217e0:     	sub	x15, x8, x12
102e217e4:     	mov	sp, x15
102e217e8:     	mov	x9, x22
102e217ec:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
102e217f0:     	ldr	x16, [x16, #0x308]
102e217f4:     	blr	x16
102e217f8:     	mov	x8, sp
102e217fc:     	sub	x1, x8, x12
102e21800:     	mov	sp, x1
102e21804:     	mov	x9, x22
102e21808:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
102e2180c:     	ldr	x16, [x16, #0x308]
102e21810:     	blr	x16
102e21814:     	mov	x8, sp
102e21818:     	sub	x14, x8, x12
102e2181c:     	mov	sp, x14
102e21820:     	mov	x9, x22
102e21824:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
102e21828:     	ldr	x16, [x16, #0x308]
102e2182c:     	blr	x16
102e21830:     	mov	x8, sp
102e21834:     	sub	x10, x8, x12
102e21838:     	mov	sp, x10
102e2183c:     	ldp	x23, x27, [x20]
102e21840:     	ldrb	w8, [x20, #0x10]
102e21844:     	lsr	w9, w8, #5
102e21848:     	cmp	w9, #0x2
102e2184c:     	b.gt	0x102e21880 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcee0>
102e21850:     	cbz	w9, 0x102e218b4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcf14>
102e21854:     	cmp	w9, #0x1
102e21858:     	ldr	x22, [x19, #0x70]
102e2185c:     	b.ne	0x102e218fc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcf5c>
102e21860:     	ldp	x20, x21, [x22, #0x8]
102e21864:     	mov	x0, x27
102e21868:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
102e2186c:     	mov	x0, x20
102e21870:     	mov	x1, x21
102e21874:     	bl	0x1000897a4 <__text+0x8666c>
102e21878:     	stp	x23, x27, [x22, #0x8]
102e2187c:     	b	0x102e21914 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcf74>
102e21880:     	cmp	w9, #0x3
102e21884:     	b.eq	0x102e218ec <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcf4c>
102e21888:     	cmp	w9, #0x4
102e2188c:     	b.ne	0x102e2196c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcfcc>
102e21890:     	ldr	x21, [x19, #0x70]
102e21894:     	strb	wzr, [x21, #0x1]
102e21898:     	ldr	x20, [x21, #0x20]
102e2189c:     	mov	x0, x27
102e218a0:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
102e218a4:     	mov	x0, x20
102e218a8:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
102e218ac:     	stp	x23, x27, [x21, #0x18]
102e218b0:     	b	0x102e21914 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcf74>
102e218b4:     	mov	w9, #0x2                ; =2
102e218b8:     	ldr	x21, [x19, #0x70]
102e218bc:     	strb	w9, [x21, #0x1]
102e218c0:     	cmp	w8, #0x1
102e218c4:     	b.ne	0x102e21914 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcf74>
102e218c8:     	ldr	x20, [x21, #0x38]
102e218cc:     	mov	x0, x23
102e218d0:     	mov	x1, x27
102e218d4:     	mov	w2, #0x1                ; =1
102e218d8:     	bl	0x100130e5c <__text+0x12dd24>
102e218dc:     	mov	x0, x20
102e218e0:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
102e218e4:     	stp	x23, x27, [x21, #0x30]
102e218e8:     	b	0x102e21914 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcf74>
102e218ec:     	and	w8, w23, #0x1
102e218f0:     	ldr	x9, [x19, #0x70]
102e218f4:     	strb	w8, [x9, #0x28]
102e218f8:     	b	0x102e21914 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcf74>
102e218fc:     	ldr	x20, [x22, #0x38]
102e21900:     	mov	x0, x27
102e21904:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
102e21908:     	mov	x0, x20
102e2190c:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
102e21910:     	stp	x23, x27, [x22, #0x30]
102e21914:     	adrp	x0, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e21918:     	add	x0, x0, #0x668
102e2191c:     	adrp	x1, 0x103814000 <_xmlXPathRegisterNs+0x103814000>
102e21920:     	add	x1, x1, #0xc80
102e21924:     	bl	0x100005134 <__text+0x1ffc>
102e21928:     	ldur	x8, [x29, #-0x60]
102e2192c:     	adrp	x9, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
102e21930:     	ldr	x9, [x9, #0x368]
102e21934:     	ldr	x9, [x9]
102e21938:     	cmp	x9, x8
102e2193c:     	b.ne	0x102e2265c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24ddcbc>
102e21940:     	mov	x1, x0
102e21944:     	ldr	x0, [x19, #0x78]
102e21948:     	mov	w2, #0x2                ; =2
102e2194c:     	sub	sp, x29, #0x50
102e21950:     	ldp	x29, x30, [sp, #0x50]
102e21954:     	ldp	x20, x19, [sp, #0x40]
102e21958:     	ldp	x22, x21, [sp, #0x30]
102e2195c:     	ldp	x24, x23, [sp, #0x20]
102e21960:     	ldp	x26, x25, [sp, #0x10]
102e21964:     	ldp	x28, x27, [sp], #0x60
102e21968:     	b	0x1035aeac4 <_xmlXPathRegisterNs+0x1035aeac4>
102e2196c:     	orr	x9, x27, x23
102e21970:     	cbnz	x9, 0x102e21aa0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd100>
102e21974:     	cmp	w8, #0xa0
102e21978:     	b.ne	0x102e21aa0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd100>
102e2197c:     	stp	x15, x1, [x19, #0x18]
102e21980:     	str	x0, [x19, #0x38]
102e21984:     	mov	x27, x10
102e21988:     	str	x13, [x19, #0x28]
102e2198c:     	mov	x23, x14
102e21990:     	bl	0x1035ac52c <_xmlXPathRegisterNs+0x1035ac52c>
102e21994:     	mov	x29, x29
102e21998:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
102e2199c:     	mov	x20, x0
102e219a0:     	bl	0x1035a7ae0 <_xmlXPathRegisterNs+0x1035a7ae0>
102e219a4:     	mov	x25, x0
102e219a8:     	mov	x26, x1
102e219ac:     	mov	x0, x20
102e219b0:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
102e219b4:     	mov	x8, x23
102e219b8:     	mov	x0, x25
102e219bc:     	mov	x1, x26
102e219c0:     	mov	w2, #0x1                ; =1
102e219c4:     	bl	0x1035a2fbc <_xmlXPathRegisterNs+0x1035a2fbc>
102e219c8:     	mov	x0, x26
102e219cc:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
102e219d0:     	mov	x8, x21
102e219d4:     	bl	0x1035a34d8 <_xmlXPathRegisterNs+0x1035a34d8>
102e219d8:     	mov	x20, x21
102e219dc:     	bl	0x1035a3484 <_xmlXPathRegisterNs+0x1035a3484>
102e219e0:     	mov	x20, x0
102e219e4:     	mov	x25, x1
102e219e8:     	ldr	x8, [x28, #0x8]
102e219ec:     	mov	x0, x21
102e219f0:     	mov	x1, x24
102e219f4:     	blr	x8
102e219f8:     	mov	x8, x27
102e219fc:     	mov	x0, x20
102e21a00:     	mov	x1, x25
102e21a04:     	mov	w2, #0x1                ; =1
102e21a08:     	mov	x20, x23
102e21a0c:     	bl	0x1035a3034 <_xmlXPathRegisterNs+0x1035a3034>
102e21a10:     	mov	x0, x25
102e21a14:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
102e21a18:     	ldr	x8, [x19, #0x28]
102e21a1c:     	ldr	x25, [x8, #0x8]
102e21a20:     	str	x23, [x19, #0x10]
102e21a24:     	mov	x0, x23
102e21a28:     	ldr	x1, [x19, #0x38]
102e21a2c:     	blr	x25
102e21a30:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
102e21a34:     	ldr	x0, [x8, #0xcf0]
102e21a38:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
102e21a3c:     	mov	x23, x0
102e21a40:     	bl	0x1035b7f60 <_xmlXPathRegisterNs+0x1035b7f60>
102e21a44:     	mov	x29, x29
102e21a48:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
102e21a4c:     	mov	x21, x0
102e21a50:     	mov	x26, x27
102e21a54:     	mov	x20, x27
102e21a58:     	bl	0x1035a3004 <_xmlXPathRegisterNs+0x1035a3004>
102e21a5c:     	mov	x20, x0
102e21a60:     	str	xzr, [x19, #0xb0]
102e21a64:     	add	x3, x19, #0xb0
102e21a68:     	mov	x0, x21
102e21a6c:     	mov	x2, x20
102e21a70:     	bl	0x1035cae00 <_xmlXPathRegisterNs+0x1035cae00>
102e21a74:     	mov	x24, x0
102e21a78:     	mov	x0, x21
102e21a7c:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
102e21a80:     	mov	x0, x20
102e21a84:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
102e21a88:     	ldr	x20, [x19, #0xb0]
102e21a8c:     	str	x25, [x19, #0x30]
102e21a90:     	cbz	w24, 0x102e21e4c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd4ac>
102e21a94:     	mov	x0, x20
102e21a98:     	bl	0x1035ade70 <_xmlXPathRegisterNs+0x1035ade70>
102e21a9c:     	b	0x102e21e7c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd4dc>
102e21aa0:     	cmp	x23, #0x1
102e21aa4:     	b.ne	0x102e21b84 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd1e4>
102e21aa8:     	cbnz	x27, 0x102e21b84 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd1e4>
102e21aac:     	cmp	w8, #0xa0
102e21ab0:     	b.ne	0x102e21b84 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd1e4>
102e21ab4:     	mov	x0, #0x0                ; =0
102e21ab8:     	bl	0x1035a84f4 <_xmlXPathRegisterNs+0x1035a84f4>
102e21abc:     	mov	x3, x0
102e21ac0:     	ldur	x8, [x0, #-0x8]
102e21ac4:     	ldr	x8, [x8, #0x38]
102e21ac8:     	ldr	x21, [x19, #0x60]
102e21acc:     	mov	x0, x21
102e21ad0:     	mov	w1, #0x1                ; =1
102e21ad4:     	mov	w2, #0x1                ; =1
102e21ad8:     	blr	x8
102e21adc:     	adrp	x0, 0x10432b000 <_xmlXPathRegisterNs+0x10432b000>
102e21ae0:     	add	x0, x0, #0xdc8
102e21ae4:     	mov	w1, #0x100              ; =256
102e21ae8:     	mov	w2, #0x7                ; =7
102e21aec:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
102e21af0:     	mov	x20, x0
102e21af4:     	ldr	x0, [x19, #0x68]
102e21af8:     	ldp	q0, q1, [x0, #0xc0]
102e21afc:     	stp	q0, q1, [x20, #0xd0]
102e21b00:     	ldr	q0, [x0, #0xe0]
102e21b04:     	str	q0, [x20, #0xf0]
102e21b08:     	ldp	q0, q1, [x0, #0x80]
102e21b0c:     	stp	q0, q1, [x20, #0x90]
102e21b10:     	ldp	q1, q0, [x0, #0xa0]
102e21b14:     	stp	q1, q0, [x20, #0xb0]
102e21b18:     	ldp	q0, q1, [x0, #0x40]
102e21b1c:     	stp	q0, q1, [x20, #0x50]
102e21b20:     	ldp	q1, q0, [x0, #0x60]
102e21b24:     	stp	q1, q0, [x20, #0x70]
102e21b28:     	ldp	q0, q1, [x0]
102e21b2c:     	stp	q0, q1, [x20, #0x10]
102e21b30:     	ldp	q1, q0, [x0, #0x20]
102e21b34:     	stp	q1, q0, [x20, #0x30]
102e21b38:     	add	x1, x19, #0xb0
102e21b3c:     	bl	0x102e2348c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24deaec>
102e21b40:     	adrp	x1, 0x103814000 <_xmlXPathRegisterNs+0x103814000>
102e21b44:     	add	x1, x1, #0xcb0
102e21b48:     	adrp	x3, 0x10432b000 <_xmlXPathRegisterNs+0x10432b000>
102e21b4c:     	add	x3, x3, #0xb18
102e21b50:     	ldr	x8, [x19, #0x78]
102e21b54:     	mov	x0, x21
102e21b58:     	mov	x2, x20
102e21b5c:     	bl	0x10058f314 <__text+0x58c1dc>
102e21b60:     	mov	x0, x20
102e21b64:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
102e21b68:     	adrp	x1, 0x1045fd000 <_xmlXPathRegisterNs+0x1045fd000>
102e21b6c:     	add	x1, x1, #0x4f8
102e21b70:     	adrp	x2, 0x103812000 <_xmlXPathRegisterNs+0x103812000>
102e21b74:     	add	x2, x2, #0xba0
102e21b78:     	mov	x0, x21
102e21b7c:     	bl	0x10000733c <__text+0x4204>
102e21b80:     	b	0x102e220c4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd724>
102e21b84:     	cmp	x23, #0x2
102e21b88:     	b.ne	0x102e21b98 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd1f8>
102e21b8c:     	cbnz	x27, 0x102e21b98 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd1f8>
102e21b90:     	cmp	w8, #0xa0
102e21b94:     	b.eq	0x102e21914 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcf74>
102e21b98:     	cmp	x23, #0x3
102e21b9c:     	b.ne	0x102e22190 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd7f0>
102e21ba0:     	cbnz	x27, 0x102e22190 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd7f0>
102e21ba4:     	cmp	w8, #0xa0
102e21ba8:     	b.ne	0x102e22190 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd7f0>
102e21bac:     	ldr	x20, [x19, #0x70]
102e21bb0:     	ldrb	w8, [x20]
102e21bb4:     	sub	w8, w8, #0x1
102e21bb8:     	cmp	w8, #0x1
102e21bbc:     	b.hi	0x102e21914 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcf74>
102e21bc0:     	ldr	x21, [x20, #0x20]
102e21bc4:     	cbz	x21, 0x102e21914 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcf74>
102e21bc8:     	ldr	x22, [x20, #0x18]
102e21bcc:     	adrp	x8, 0x10391f000 <_xmlXPathRegisterNs+0x10391f000>
102e21bd0:     	add	x8, x8, #0x600
102e21bd4:     	sub	x8, x8, #0x20
102e21bd8:     	orr	x1, x8, #0x8000000000000000
102e21bdc:     	mov	x0, #0x13               ; =19
102e21be0:     	movk	x0, #0xd000, lsl #48
102e21be4:     	mov	x2, x22
102e21be8:     	mov	x3, x21
102e21bec:     	bl	0x1035a7f30 <_xmlXPathRegisterNs+0x1035a7f30>
102e21bf0:     	tbnz	w0, #0x0, 0x102e21c5c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd2bc>
102e21bf4:     	mov	x0, #0x6240             ; =25152
102e21bf8:     	movk	x0, #0x6e63, lsl #16
102e21bfc:     	movk	x0, #0x2e79, lsl #32
102e21c00:     	movk	x0, #0x6f63, lsl #48
102e21c04:     	mov	x1, #0x6d               ; =109
102e21c08:     	movk	x1, #0xe900, lsl #48
102e21c0c:     	mov	x2, x22
102e21c10:     	mov	x3, x21
102e21c14:     	bl	0x1035a7f30 <_xmlXPathRegisterNs+0x1035a7f30>
102e21c18:     	tbnz	w0, #0x0, 0x102e21c5c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd2bc>
102e21c1c:     	mov	x0, #0x6c40             ; =27712
102e21c20:     	movk	x0, #0x7461, lsl #16
102e21c24:     	movk	x0, #0x6361, lsl #32
102e21c28:     	movk	x0, #0x726f, lsl #48
102e21c2c:     	mov	x1, #0x2e61             ; =11873
102e21c30:     	movk	x1, #0x6f63, lsl #16
102e21c34:     	movk	x1, #0x6d, lsl #32
102e21c38:     	movk	x1, #0xed00, lsl #48
102e21c3c:     	mov	x2, x22
102e21c40:     	mov	x3, x21
102e21c44:     	bl	0x1035a7f30 <_xmlXPathRegisterNs+0x1035a7f30>
102e21c48:     	tbnz	w0, #0x0, 0x102e21c5c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd2bc>
102e21c4c:     	mov	x0, x22
102e21c50:     	mov	x1, x21
102e21c54:     	bl	0x10076e474 <__text+0x76b33c>
102e21c58:     	tbz	w0, #0x0, 0x102e21914 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcf74>
102e21c5c:     	mov	w8, #0x1                ; =1
102e21c60:     	strb	w8, [x20, #0x1]
102e21c64:     	ldr	x8, [x19, #0x68]
102e21c68:     	ldp	q0, q1, [x8, #0x20]
102e21c6c:     	stp	q0, q1, [x29, #-0x90]
102e21c70:     	ldr	q0, [x8, #0x40]
102e21c74:     	stur	q0, [x29, #-0x70]
102e21c78:     	ldp	q1, q0, [x8]
102e21c7c:     	stp	q1, q0, [x29, #-0xb0]
102e21c80:     	adrp	x0, 0x1045fd000 <_xmlXPathRegisterNs+0x1045fd000>
102e21c84:     	add	x0, x0, #0x4f0
102e21c88:     	adrp	x1, 0x103814000 <_xmlXPathRegisterNs+0x103814000>
102e21c8c:     	add	x1, x1, #0x6a0
102e21c90:     	bl	0x100005134 <__text+0x1ffc>
102e21c94:     	add	x8, x19, #0xb0
102e21c98:     	sub	x20, x29, #0xb0
102e21c9c:     	bl	0x1006f1440 <__text+0x6ee308>
102e21ca0:     	ldp	x8, x20, [x19, #0x1b0]
102e21ca4:     	mov	x0, x22
102e21ca8:     	mov	x1, x21
102e21cac:     	blr	x8
102e21cb0:     	mov	x22, x0
102e21cb4:     	add	x0, x19, #0xb0
102e21cb8:     	bl	0x101171338 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x82c998>
102e21cbc:     	str	x22, [x19, #0xa8]
102e21cc0:     	adrp	x20, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e21cc4:     	add	x20, x20, #0x680
102e21cc8:     	adrp	x23, 0x103814000 <_xmlXPathRegisterNs+0x103814000>
102e21ccc:     	add	x23, x23, #0xc98
102e21cd0:     	mov	x0, x20
102e21cd4:     	mov	x1, x23
102e21cd8:     	bl	0x100005134 <__text+0x1ffc>
102e21cdc:     	mov	x24, x0
102e21ce0:     	adrp	x0, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e21ce4:     	add	x0, x0, #0x688
102e21ce8:     	adrp	x21, 0x104160000 <_xmlXPathRegisterNs+0x104160000>
102e21cec:     	ldr	x21, [x21, #0x6c0]
102e21cf0:     	mov	x1, x20
102e21cf4:     	mov	x2, x23
102e21cf8:     	mov	x3, x21
102e21cfc:     	bl	0x10000a9c8 <__text+0x7890>
102e21d00:     	mov	x23, x0
102e21d04:     	bl	0x102e23aa8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24df108>
102e21d08:     	mov	x5, x0
102e21d0c:     	adrp	x0, 0x102e22000 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd660>
102e21d10:     	add	x0, x0, #0x928
102e21d14:     	adrp	x3, 0x10432b000 <_xmlXPathRegisterNs+0x10432b000>
102e21d18:     	add	x3, x3, #0xba8
102e21d1c:     	add	x20, x19, #0xa8
102e21d20:     	mov	x8, x25
102e21d24:     	mov	x1, #0x0                ; =0
102e21d28:     	mov	x2, x24
102e21d2c:     	mov	x4, x23
102e21d30:     	bl	0x1035a487c <_xmlXPathRegisterNs+0x1035a487c>
102e21d34:     	mov	x0, x22
102e21d38:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
102e21d3c:     	adrp	x0, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e21d40:     	add	x0, x0, #0x698
102e21d44:     	adrp	x1, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e21d48:     	add	x1, x1, #0x648
102e21d4c:     	adrp	x2, 0x103814000 <_xmlXPathRegisterNs+0x103814000>
102e21d50:     	add	x2, x2, #0xc58
102e21d54:     	adrp	x3, 0x104160000 <_xmlXPathRegisterNs+0x104160000>
102e21d58:     	ldr	x3, [x3, #0x570]
102e21d5c:     	bl	0x10000a9c8 <__text+0x7890>
102e21d60:     	mov	x1, x0
102e21d64:     	mov	x0, x26
102e21d68:     	mov	x20, x25
102e21d6c:     	bl	0x10058e59c <__text+0x58b464>
102e21d70:     	mov	x22, x0
102e21d74:     	ldr	x8, [x19, #0x20]
102e21d78:     	ldr	x8, [x8, #0x8]
102e21d7c:     	mov	x0, x25
102e21d80:     	mov	x1, x26
102e21d84:     	blr	x8
102e21d88:     	str	x22, [x19, #0xa8]
102e21d8c:     	adrp	x20, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e21d90:     	add	x20, x20, #0x6a0
102e21d94:     	adrp	x23, 0x103814000 <_xmlXPathRegisterNs+0x103814000>
102e21d98:     	add	x23, x23, #0xca0
102e21d9c:     	mov	x0, x20
102e21da0:     	mov	x1, x23
102e21da4:     	bl	0x100005134 <__text+0x1ffc>
102e21da8:     	mov	x24, x0
102e21dac:     	adrp	x0, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e21db0:     	add	x0, x0, #0x6a8
102e21db4:     	mov	x1, x20
102e21db8:     	mov	x2, x23
102e21dbc:     	mov	x3, x21
102e21dc0:     	bl	0x10000a9c8 <__text+0x7890>
102e21dc4:     	mov	x4, x0
102e21dc8:     	adrp	x0, 0x102d77000 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x2432660>
102e21dcc:     	add	x0, x0, #0xa50
102e21dd0:     	adrp	x3, 0x10432b000 <_xmlXPathRegisterNs+0x10432b000>
102e21dd4:     	add	x3, x3, #0xb18
102e21dd8:     	add	x20, x19, #0xa8
102e21ddc:     	ldr	x23, [x19, #0x28]
102e21de0:     	mov	x8, x23
102e21de4:     	mov	x1, #0x0                ; =0
102e21de8:     	mov	x2, x24
102e21dec:     	bl	0x1035a4714 <_xmlXPathRegisterNs+0x1035a4714>
102e21df0:     	mov	x0, x22
102e21df4:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
102e21df8:     	adrp	x0, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e21dfc:     	add	x0, x0, #0x6b0
102e21e00:     	adrp	x1, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e21e04:     	add	x1, x1, #0x650
102e21e08:     	adrp	x2, 0x103814000 <_xmlXPathRegisterNs+0x103814000>
102e21e0c:     	add	x2, x2, #0xc60
102e21e10:     	adrp	x3, 0x104160000 <_xmlXPathRegisterNs+0x104160000>
102e21e14:     	ldr	x3, [x3, #0x390]
102e21e18:     	bl	0x10000a9c8 <__text+0x7890>
102e21e1c:     	mov	x1, x0
102e21e20:     	ldr	x8, [x19, #0x78]
102e21e24:     	ldr	x21, [x19, #0x38]
102e21e28:     	mov	x0, x21
102e21e2c:     	mov	x20, x23
102e21e30:     	bl	0x10058c6d4 <__text+0x58959c>
102e21e34:     	ldr	x8, [x19, #0x30]
102e21e38:     	ldr	x8, [x8, #0x8]
102e21e3c:     	mov	x0, x23
102e21e40:     	mov	x1, x21
102e21e44:     	blr	x8
102e21e48:     	b	0x102e220c4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd724>
102e21e4c:     	mov	x0, x20
102e21e50:     	bl	0x1035ade70 <_xmlXPathRegisterNs+0x1035ade70>
102e21e54:     	mov	x21, x0
102e21e58:     	mov	x0, x20
102e21e5c:     	bl	0x1035a2e84 <_xmlXPathRegisterNs+0x1035a2e84>
102e21e60:     	mov	x20, x0
102e21e64:     	mov	x0, x21
102e21e68:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
102e21e6c:     	mov	x21, x20
102e21e70:     	bl	0x1035aecec <_xmlXPathRegisterNs+0x1035aecec>
102e21e74:     	mov	x0, x20
102e21e78:     	bl	0x1035ae74c <_xmlXPathRegisterNs+0x1035ae74c>
102e21e7c:     	mov	x21, #0x0               ; =0
102e21e80:     	mov	x0, x23
102e21e84:     	bl	0x1035b7f60 <_xmlXPathRegisterNs+0x1035b7f60>
102e21e88:     	mov	x29, x29
102e21e8c:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
102e21e90:     	mov	x23, x0
102e21e94:     	mov	x20, x26
102e21e98:     	bl	0x1035a3004 <_xmlXPathRegisterNs+0x1035a3004>
102e21e9c:     	mov	x25, x0
102e21ea0:     	str	xzr, [x19, #0xb0]
102e21ea4:     	add	x5, x19, #0xb0
102e21ea8:     	mov	x0, x23
102e21eac:     	mov	x2, x25
102e21eb0:     	mov	w3, #0x1                ; =1
102e21eb4:     	mov	x4, #0x0                ; =0
102e21eb8:     	bl	0x1035b6ae0 <_xmlXPathRegisterNs+0x1035b6ae0>
102e21ebc:     	mov	x24, x0
102e21ec0:     	mov	x0, x23
102e21ec4:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
102e21ec8:     	mov	x0, x25
102e21ecc:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
102e21ed0:     	ldr	x23, [x19, #0xb0]
102e21ed4:     	cbz	w24, 0x102e22030 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd690>
102e21ed8:     	mov	x25, #0x6166            ; =24934
102e21edc:     	movk	x25, #0x736c, lsl #16
102e21ee0:     	movk	x25, #0x65, lsl #32
102e21ee4:     	mov	w24, #0x7274            ; =29300
102e21ee8:     	movk	w24, #0x6575, lsl #16
102e21eec:     	adrp	x0, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e21ef0:     	add	x0, x0, #0x6b8
102e21ef4:     	adrp	x1, 0x103814000 <_xmlXPathRegisterNs+0x103814000>
102e21ef8:     	add	x1, x1, #0xcb8
102e21efc:     	bl	0x100005134 <__text+0x1ffc>
102e21f00:     	mov	w1, #0xe0               ; =224
102e21f04:     	mov	w2, #0x7                ; =7
102e21f08:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
102e21f0c:     	mov	x20, x0
102e21f10:     	adrp	x8, 0x10362b000 <_xmlXPathRegisterNs+0x10362b000>
102e21f14:     	ldr	q0, [x8, #0xd90]
102e21f18:     	str	q0, [x0, #0x10]
102e21f1c:     	mov	x0, x23
102e21f20:     	bl	0x1035ade70 <_xmlXPathRegisterNs+0x1035ade70>
102e21f24:     	bl	0x1013d052c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xa8bb8c>
102e21f28:     	ldp	x8, x0, [x0]
102e21f2c:     	stp	x8, x0, [x20, #0x20]
102e21f30:     	mov	x8, #-0x1b00000000000000 ; =-1945555039024054272
102e21f34:     	stp	x25, x8, [x20, #0x30]
102e21f38:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
102e21f3c:     	bl	0x1013d05cc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xa8bc2c>
102e21f40:     	ldp	x8, x0, [x0]
102e21f44:     	stp	x8, x0, [x20, #0x40]
102e21f48:     	mov	x23, #-0x1c00000000000000 ; =-2017612633061982208
102e21f4c:     	stp	x24, x23, [x20, #0x50]
102e21f50:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
102e21f54:     	bl	0x1013d0c5c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xa8c2bc>
102e21f58:     	ldp	x8, x0, [x0]
102e21f5c:     	stp	x8, x0, [x20, #0x60]
102e21f60:     	stp	x24, x23, [x20, #0x70]
102e21f64:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
102e21f68:     	bl	0x1013d0784 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xa8bde4>
102e21f6c:     	ldp	x8, x0, [x0]
102e21f70:     	stp	x8, x0, [x20, #0x80]
102e21f74:     	stp	x24, x23, [x20, #0x90]
102e21f78:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
102e21f7c:     	bl	0x1013d0be4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xa8c244>
102e21f80:     	ldp	x8, x0, [x0]
102e21f84:     	stp	x8, x0, [x20, #0xa0]
102e21f88:     	stp	x24, x23, [x20, #0xb0]
102e21f8c:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
102e21f90:     	bl	0x1013d0bbc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xa8c21c>
102e21f94:     	ldp	x8, x0, [x0]
102e21f98:     	stp	x8, x0, [x20, #0xc0]
102e21f9c:     	stp	x24, x23, [x20, #0xd0]
102e21fa0:     	bl	0x1035ae5f0 <_xmlXPathRegisterNs+0x1035ae5f0>
102e21fa4:     	adrp	x1, 0x104164000 <_xmlXPathRegisterNs+0x104164000>
102e21fa8:     	ldr	x1, [x1, #0xe78]
102e21fac:     	adrp	x2, 0x104164000 <_xmlXPathRegisterNs+0x104164000>
102e21fb0:     	ldr	x2, [x2, #0xea0]
102e21fb4:     	mov	x0, x20
102e21fb8:     	bl	0x101476e24 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xb32484>
102e21fbc:     	bl	0x1014a0d88 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xb5c3e8>
102e21fc0:     	mov	x25, x0
102e21fc4:     	mov	x24, x1
102e21fc8:     	mov	x0, #0x0                ; =0
102e21fcc:     	bl	0x1035a26c8 <_xmlXPathRegisterNs+0x1035a26c8>
102e21fd0:     	mov	x23, x0
102e21fd4:     	ldr	w1, [x0, #0x30]
102e21fd8:     	ldrh	w2, [x0, #0x34]
102e21fdc:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
102e21fe0:     	mov	x20, x0
102e21fe4:     	bl	0x1035a26bc <_xmlXPathRegisterNs+0x1035a26bc>
102e21fe8:     	mov	x20, x0
102e21fec:     	stp	x25, x24, [x19, #0xb0]
102e21ff0:     	bl	0x102e23b34 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24df194>
102e21ff4:     	mov	x2, x0
102e21ff8:     	adrp	x1, 0x104255000 <_xmlXPathRegisterNs+0x104255000>
102e21ffc:     	add	x1, x1, #0xf38
102e22000:     	add	x0, x19, #0xb0
102e22004:     	bl	0x1035a2698 <_xmlXPathRegisterNs+0x1035a2698>
102e22008:     	mov	x28, x21
102e2200c:     	cbz	x21, 0x102e220fc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd75c>
102e22010:     	mov	x0, x26
102e22014:     	ldp	x8, x1, [x19, #0x30]
102e22018:     	blr	x8
102e2201c:     	mov	x0, x24
102e22020:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
102e22024:     	mov	x0, x20
102e22028:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
102e2202c:     	b	0x102e22064 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd6c4>
102e22030:     	mov	x0, x23
102e22034:     	bl	0x1035ade70 <_xmlXPathRegisterNs+0x1035ade70>
102e22038:     	mov	x21, x0
102e2203c:     	mov	x0, x23
102e22040:     	bl	0x1035a2e84 <_xmlXPathRegisterNs+0x1035a2e84>
102e22044:     	mov	x28, x0
102e22048:     	mov	x0, x21
102e2204c:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
102e22050:     	mov	x21, x28
102e22054:     	bl	0x1035aecec <_xmlXPathRegisterNs+0x1035aecec>
102e22058:     	mov	x0, x20
102e2205c:     	ldp	x8, x1, [x19, #0x30]
102e22060:     	blr	x8
102e22064:     	add	x1, x19, #0x98
102e22068:     	add	x2, x19, #0x80
102e2206c:     	mov	x0, x28
102e22070:     	bl	0x1035ae7ac <_xmlXPathRegisterNs+0x1035ae7ac>
102e22074:     	ldp	x20, x0, [x19, #0x80]
102e22078:     	ldr	x1, [x19, #0x90]
102e2207c:     	bl	0x1035ab3b0 <_xmlXPathRegisterNs+0x1035ab3b0>
102e22080:     	mov	x20, x0
102e22084:     	mov	x21, x1
102e22088:     	mov	x0, x28
102e2208c:     	bl	0x1035ae74c <_xmlXPathRegisterNs+0x1035ae74c>
102e22090:     	ldr	x22, [x19, #0x70]
102e22094:     	ldr	x0, [x22, #0x38]
102e22098:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
102e2209c:     	stp	x20, x21, [x22, #0x30]
102e220a0:     	adrp	x0, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e220a4:     	add	x0, x0, #0x668
102e220a8:     	adrp	x1, 0x103814000 <_xmlXPathRegisterNs+0x103814000>
102e220ac:     	add	x1, x1, #0xc80
102e220b0:     	bl	0x100005134 <__text+0x1ffc>
102e220b4:     	mov	x1, x0
102e220b8:     	ldr	x0, [x19, #0x78]
102e220bc:     	mov	w2, #0x2                ; =2
102e220c0:     	bl	0x1035aeac4 <_xmlXPathRegisterNs+0x1035aeac4>
102e220c4:     	ldur	x8, [x29, #-0x60]
102e220c8:     	adrp	x9, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
102e220cc:     	ldr	x9, [x9, #0x368]
102e220d0:     	ldr	x9, [x9]
102e220d4:     	cmp	x9, x8
102e220d8:     	b.ne	0x102e2265c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24ddcbc>
102e220dc:     	sub	sp, x29, #0x50
102e220e0:     	ldp	x29, x30, [sp, #0x50]
102e220e4:     	ldp	x20, x19, [sp, #0x40]
102e220e8:     	ldp	x22, x21, [sp, #0x30]
102e220ec:     	ldp	x24, x23, [sp, #0x20]
102e220f0:     	ldp	x26, x25, [sp, #0x10]
102e220f4:     	ldp	x28, x27, [sp], #0x60
102e220f8:     	ret
102e220fc:     	mov	x21, #0x13              ; =19
102e22100:     	movk	x21, #0xd000, lsl #48
102e22104:     	mov	x27, x0
102e22108:     	mov	x0, x24
102e2210c:     	mov	x25, x1
102e22110:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
102e22114:     	mov	x0, x20
102e22118:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
102e2211c:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
102e22120:     	add	x8, x8, #0x930
102e22124:     	sub	x8, x8, #0x20
102e22128:     	add	x0, x21, #0x6
102e2212c:     	orr	x1, x8, #0x8000000000000000
102e22130:     	ldr	x24, [x19, #0x20]
102e22134:     	mov	x8, x24
102e22138:     	mov	w2, #0x0                ; =0
102e2213c:     	mov	x20, x26
102e22140:     	bl	0x1035a3034 <_xmlXPathRegisterNs+0x1035a3034>
102e22144:     	mov	x0, x24
102e22148:     	mov	x1, #0x0                ; =0
102e2214c:     	mov	x2, x27
102e22150:     	mov	x3, x25
102e22154:     	mov	x21, x28
102e22158:     	bl	0x1035a328c <_xmlXPathRegisterNs+0x1035a328c>
102e2215c:     	mov	x28, x21
102e22160:     	cbz	x21, 0x102e22344 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd9a4>
102e22164:     	mov	x0, x27
102e22168:     	mov	x1, x25
102e2216c:     	bl	0x10000e8a4 <__text+0xb76c>
102e22170:     	mov	x0, x24
102e22174:     	ldp	x27, x21, [x19, #0x30]
102e22178:     	mov	x1, x21
102e2217c:     	blr	x27
102e22180:     	mov	x0, x20
102e22184:     	mov	x1, x21
102e22188:     	blr	x27
102e2218c:     	b	0x102e22064 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd6c4>
102e22190:     	ldr	x22, [x19, #0x70]
102e22194:     	ldrb	w8, [x22]
102e22198:     	sub	w8, w8, #0x1
102e2219c:     	cmp	w8, #0x2
102e221a0:     	b.hs	0x102e21914 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcf74>
102e221a4:     	ldr	x20, [x22, #0x20]
102e221a8:     	cbz	x20, 0x102e21914 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcf74>
102e221ac:     	ldr	x21, [x22, #0x18]
102e221b0:     	adrp	x8, 0x10391f000 <_xmlXPathRegisterNs+0x10391f000>
102e221b4:     	add	x8, x8, #0x600
102e221b8:     	sub	x8, x8, #0x20
102e221bc:     	orr	x1, x8, #0x8000000000000000
102e221c0:     	mov	x0, #0x13               ; =19
102e221c4:     	movk	x0, #0xd000, lsl #48
102e221c8:     	mov	x2, x21
102e221cc:     	mov	x3, x20
102e221d0:     	bl	0x1035a7f30 <_xmlXPathRegisterNs+0x1035a7f30>
102e221d4:     	tbnz	w0, #0x0, 0x102e22240 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd8a0>
102e221d8:     	mov	x0, #0x6240             ; =25152
102e221dc:     	movk	x0, #0x6e63, lsl #16
102e221e0:     	movk	x0, #0x2e79, lsl #32
102e221e4:     	movk	x0, #0x6f63, lsl #48
102e221e8:     	mov	x1, #0x6d               ; =109
102e221ec:     	movk	x1, #0xe900, lsl #48
102e221f0:     	mov	x2, x21
102e221f4:     	mov	x3, x20
102e221f8:     	bl	0x1035a7f30 <_xmlXPathRegisterNs+0x1035a7f30>
102e221fc:     	tbnz	w0, #0x0, 0x102e22240 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd8a0>
102e22200:     	mov	x0, #0x6c40             ; =27712
102e22204:     	movk	x0, #0x7461, lsl #16
102e22208:     	movk	x0, #0x6361, lsl #32
102e2220c:     	movk	x0, #0x726f, lsl #48
102e22210:     	mov	x1, #0x2e61             ; =11873
102e22214:     	movk	x1, #0x6f63, lsl #16
102e22218:     	movk	x1, #0x6d, lsl #32
102e2221c:     	movk	x1, #0xed00, lsl #48
102e22220:     	mov	x2, x21
102e22224:     	mov	x3, x20
102e22228:     	bl	0x1035a7f30 <_xmlXPathRegisterNs+0x1035a7f30>
102e2222c:     	tbnz	w0, #0x0, 0x102e22240 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd8a0>
102e22230:     	mov	x0, x21
102e22234:     	mov	x1, x20
102e22238:     	bl	0x10076e474 <__text+0x76b33c>
102e2223c:     	tbz	w0, #0x0, 0x102e21914 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dcf74>
102e22240:     	ldp	x0, x1, [x22, #0x8]
102e22244:     	bl	0x1000897a4 <__text+0x8666c>
102e22248:     	adrp	x8, 0x103616000 <_xmlXPathRegisterNs+0x103616000>
102e2224c:     	ldr	q0, [x8, #0x8b0]
102e22250:     	stur	q0, [x22, #0x8]
102e22254:     	adrp	x20, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e22258:     	add	x20, x20, #0x670
102e2225c:     	adrp	x22, 0x103814000 <_xmlXPathRegisterNs+0x103814000>
102e22260:     	add	x22, x22, #0xc88
102e22264:     	mov	x0, x20
102e22268:     	mov	x1, x22
102e2226c:     	bl	0x100005134 <__text+0x1ffc>
102e22270:     	mov	x21, x0
102e22274:     	adrp	x0, 0x10432b000 <_xmlXPathRegisterNs+0x10432b000>
102e22278:     	add	x0, x0, #0xda0
102e2227c:     	mov	w1, #0x100              ; =256
102e22280:     	mov	w2, #0x7                ; =7
102e22284:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
102e22288:     	mov	x23, x0
102e2228c:     	ldr	x0, [x19, #0x68]
102e22290:     	ldp	q0, q1, [x0, #0xc0]
102e22294:     	stp	q0, q1, [x23, #0xd0]
102e22298:     	ldr	q0, [x0, #0xe0]
102e2229c:     	str	q0, [x23, #0xf0]
102e222a0:     	ldp	q0, q1, [x0, #0x80]
102e222a4:     	stp	q0, q1, [x23, #0x90]
102e222a8:     	ldp	q1, q0, [x0, #0xa0]
102e222ac:     	stp	q1, q0, [x23, #0xb0]
102e222b0:     	ldp	q0, q1, [x0, #0x40]
102e222b4:     	stp	q0, q1, [x23, #0x50]
102e222b8:     	ldp	q1, q0, [x0, #0x60]
102e222bc:     	stp	q1, q0, [x23, #0x70]
102e222c0:     	ldp	q0, q1, [x0]
102e222c4:     	stp	q0, q1, [x23, #0x10]
102e222c8:     	ldp	q1, q0, [x0, #0x20]
102e222cc:     	stp	q1, q0, [x23, #0x30]
102e222d0:     	add	x1, x19, #0xb0
102e222d4:     	bl	0x102e2348c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24deaec>
102e222d8:     	adrp	x0, 0x1045fe000 <_xmlXPathRegisterNs+0x1045fe000>
102e222dc:     	add	x0, x0, #0x678
102e222e0:     	adrp	x3, 0x104160000 <_xmlXPathRegisterNs+0x104160000>
102e222e4:     	ldr	x3, [x3, #0x6c0]
102e222e8:     	mov	x1, x20
102e222ec:     	mov	x2, x22
102e222f0:     	bl	0x10000a9c8 <__text+0x7890>
102e222f4:     	mov	x22, x0
102e222f8:     	adrp	x0, 0x102e23000 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24de660>
102e222fc:     	add	x0, x0, #0xaa0
102e22300:     	mov	x1, x23
102e22304:     	mov	x2, x21
102e22308:     	mov	x3, x22
102e2230c:     	mov	x20, x21
102e22310:     	bl	0x10058ce28 <__text+0x589cf0>
102e22314:     	mov	x24, x0
102e22318:     	mov	x0, x23
102e2231c:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
102e22320:     	str	x24, [x19, #0xb0]
102e22324:     	add	x20, x19, #0xb0
102e22328:     	ldr	x8, [x19, #0x78]
102e2232c:     	mov	x0, x21
102e22330:     	mov	x1, x22
102e22334:     	bl	0x10058c6d4 <__text+0x58959c>
102e22338:     	mov	x0, x24
102e2233c:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
102e22340:     	b	0x102e220c4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd724>
102e22344:     	stp	x27, x25, [x19]
102e22348:     	mov	x0, x24
102e2234c:     	ldp	x8, x1, [x19, #0x30]
102e22350:     	blr	x8
102e22354:     	bl	0x10258e340 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x1c499a0>
102e22358:     	mov	x27, x0
102e2235c:     	mov	x0, #0x0                ; =0
102e22360:     	bl	0x10177e4f0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xe39b50>
102e22364:     	mov	x3, x0
102e22368:     	ldur	x8, [x0, #-0x8]
102e2236c:     	ldr	x8, [x8, #0x38]
102e22370:     	ldr	x20, [x19, #0x40]
102e22374:     	mov	x0, x20
102e22378:     	mov	w1, #0x1                ; =1
102e2237c:     	mov	w2, #0x1                ; =1
102e22380:     	blr	x8
102e22384:     	mov	x0, #0x0                ; =0
102e22388:     	bl	0x1016341f4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xcef854>
102e2238c:     	mov	x3, x0
102e22390:     	ldur	x8, [x0, #-0x8]
102e22394:     	ldr	x8, [x8, #0x38]
102e22398:     	ldr	x21, [x19, #0x50]
102e2239c:     	mov	x0, x21
102e223a0:     	mov	w1, #0x1                ; =1
102e223a4:     	mov	w2, #0x1                ; =1
102e223a8:     	blr	x8
102e223ac:     	ldr	x24, [x19, #0x58]
102e223b0:     	mov	x8, x24
102e223b4:     	mov	x0, x27
102e223b8:     	mov	x1, x20
102e223bc:     	mov	x2, x21
102e223c0:     	bl	0x1025a6dc0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x1c62420>
102e223c4:     	ldr	w1, [x23, #0x30]
102e223c8:     	ldrh	w2, [x23, #0x34]
102e223cc:     	mov	x0, x23
102e223d0:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
102e223d4:     	mov	x20, x0
102e223d8:     	bl	0x1035a26bc <_xmlXPathRegisterNs+0x1035a26bc>
102e223dc:     	mov	x20, x0
102e223e0:     	bl	0x102e23b74 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24df1d4>
102e223e4:     	mov	x2, x0
102e223e8:     	mov	x0, x24
102e223ec:     	ldr	x1, [x19, #0x48]
102e223f0:     	mov	x21, x28
102e223f4:     	bl	0x1035a2698 <_xmlXPathRegisterNs+0x1035a2698>
102e223f8:     	mov	x23, x0
102e223fc:     	mov	x25, x1
102e22400:     	mov	x28, x21
102e22404:     	mov	x0, x20
102e22408:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
102e2240c:     	cbz	x21, 0x102e22428 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dda88>
102e22410:     	ldp	x0, x1, [x19]
102e22414:     	bl	0x10000e8a4 <__text+0xb76c>
102e22418:     	mov	x0, x24
102e2241c:     	bl	0x102e23bb8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24df218>
102e22420:     	mov	x0, x26
102e22424:     	b	0x102e2205c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd6bc>
102e22428:     	ldr	x27, [x19, #0x30]
102e2242c:     	adrp	x8, 0x103956000 <_xmlXPathRegisterNs+0x103956000>
102e22430:     	add	x8, x8, #0x910
102e22434:     	sub	x8, x8, #0x20
102e22438:     	mov	x9, #0x13               ; =19
102e2243c:     	movk	x9, #0xd000, lsl #48
102e22440:     	add	x0, x9, #0x1
102e22444:     	orr	x1, x8, #0x8000000000000000
102e22448:     	ldr	x24, [x19, #0x18]
102e2244c:     	mov	x8, x24
102e22450:     	mov	w2, #0x0                ; =0
102e22454:     	mov	x21, x25
102e22458:     	mov	x25, x26
102e2245c:     	mov	x20, x26
102e22460:     	bl	0x1035a3034 <_xmlXPathRegisterNs+0x1035a3034>
102e22464:     	mov	x0, x24
102e22468:     	mov	x1, #0x0                ; =0
102e2246c:     	mov	x2, x23
102e22470:     	mov	x20, x21
102e22474:     	mov	x3, x21
102e22478:     	mov	x21, x28
102e2247c:     	bl	0x1035a328c <_xmlXPathRegisterNs+0x1035a328c>
102e22480:     	cbz	x21, 0x102e224c4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24ddb24>
102e22484:     	mov	x28, x21
102e22488:     	mov	x0, x23
102e2248c:     	mov	x1, x20
102e22490:     	bl	0x10000e8a4 <__text+0xb76c>
102e22494:     	ldp	x0, x1, [x19]
102e22498:     	bl	0x10000e8a4 <__text+0xb76c>
102e2249c:     	mov	x0, x24
102e224a0:     	ldr	x20, [x19, #0x38]
102e224a4:     	mov	x1, x20
102e224a8:     	blr	x27
102e224ac:     	ldr	x0, [x19, #0x58]
102e224b0:     	bl	0x102e23bb8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24df218>
102e224b4:     	mov	x0, x25
102e224b8:     	mov	x1, x20
102e224bc:     	blr	x27
102e224c0:     	b	0x102e22064 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd6c4>
102e224c4:     	mov	x0, x24
102e224c8:     	ldr	x24, [x19, #0x38]
102e224cc:     	mov	x1, x24
102e224d0:     	blr	x27
102e224d4:     	ldr	x8, [x19, #0x70]
102e224d8:     	ldrb	w8, [x8, #0x28]
102e224dc:     	cmp	w8, #0x0
102e224e0:     	mov	x8, #0x6166             ; =24934
102e224e4:     	movk	x8, #0x736c, lsl #16
102e224e8:     	movk	x8, #0x65, lsl #32
102e224ec:     	mov	w9, #0x7274             ; =29300
102e224f0:     	movk	w9, #0x6575, lsl #16
102e224f4:     	csel	x8, x9, x8, ne
102e224f8:     	str	x8, [x19, #0x70]
102e224fc:     	mov	x8, #-0x1b00000000000000 ; =-1945555039024054272
102e22500:     	mov	x9, #-0x1c00000000000000 ; =-2017612633061982208
102e22504:     	csel	x8, x9, x8, ne
102e22508:     	str	x8, [x19, #0x50]
102e2250c:     	mov	x0, #0x0                ; =0
102e22510:     	bl	0x1035a84f4 <_xmlXPathRegisterNs+0x1035a84f4>
102e22514:     	mov	x3, x0
102e22518:     	ldur	x8, [x0, #-0x8]
102e2251c:     	ldr	x8, [x8, #0x38]
102e22520:     	ldr	x0, [x19, #0x60]
102e22524:     	mov	w1, #0x1                ; =1
102e22528:     	mov	w2, #0x1                ; =1
102e2252c:     	blr	x8
102e22530:     	ldr	x27, [x19, #0x28]
102e22534:     	ldr	x8, [x27, #0x10]
102e22538:     	ldr	x28, [x19, #0x10]
102e2253c:     	mov	x0, x28
102e22540:     	mov	x1, x25
102e22544:     	mov	x2, x24
102e22548:     	blr	x8
102e2254c:     	ldr	w8, [x27, #0x50]
102e22550:     	and	x8, x8, #0xf8
102e22554:     	add	x9, x22, #0x107
102e22558:     	and	x22, x9, #0xfffffffffffffff8
102e2255c:     	adrp	x0, 0x10432b000 <_xmlXPathRegisterNs+0x10432b000>
102e22560:     	add	x0, x0, #0xdf0
102e22564:     	add	x1, x22, #0x10
102e22568:     	orr	x2, x8, #0x7
102e2256c:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
102e22570:     	mov	x21, x0
102e22574:     	ldr	x26, [x19, #0x68]
102e22578:     	ldp	q0, q1, [x26, #0xc0]
102e2257c:     	stp	q0, q1, [x0, #0xd0]
102e22580:     	ldr	q0, [x26, #0xe0]
102e22584:     	str	q0, [x0, #0xf0]
102e22588:     	ldp	q0, q1, [x26, #0x80]
102e2258c:     	stp	q0, q1, [x0, #0x90]
102e22590:     	ldp	q1, q0, [x26, #0xa0]
102e22594:     	stp	q1, q0, [x0, #0xb0]
102e22598:     	ldp	q0, q1, [x26, #0x40]
102e2259c:     	stp	q0, q1, [x0, #0x50]
102e225a0:     	ldp	q1, q0, [x26, #0x60]
102e225a4:     	stp	q1, q0, [x0, #0x70]
102e225a8:     	ldp	q0, q1, [x26]
102e225ac:     	stp	q0, q1, [x0, #0x10]
102e225b0:     	ldp	q1, q0, [x26, #0x20]
102e225b4:     	stp	q1, q0, [x0, #0x30]
102e225b8:     	ldr	x8, [x27, #0x20]
102e225bc:     	add	x0, x0, #0x100
102e225c0:     	mov	x1, x28
102e225c4:     	mov	x2, x24
102e225c8:     	blr	x8
102e225cc:     	add	x8, x21, x22
102e225d0:     	ldr	x10, [x19, #0x70]
102e225d4:     	ldr	x9, [x19, #0x50]
102e225d8:     	stp	x10, x9, [x8]
102e225dc:     	add	x1, x19, #0xb0
102e225e0:     	mov	x0, x26
102e225e4:     	bl	0x102e2348c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24deaec>
102e225e8:     	adrp	x1, 0x103814000 <_xmlXPathRegisterNs+0x103814000>
102e225ec:     	add	x1, x1, #0xcc8
102e225f0:     	adrp	x3, 0x10432b000 <_xmlXPathRegisterNs+0x10432b000>
102e225f4:     	add	x3, x3, #0xb18
102e225f8:     	ldr	x8, [x19, #0x78]
102e225fc:     	ldr	x22, [x19, #0x60]
102e22600:     	mov	x0, x22
102e22604:     	mov	x2, x21
102e22608:     	bl	0x10058f314 <__text+0x58c1dc>
102e2260c:     	mov	x0, x23
102e22610:     	mov	x1, x20
102e22614:     	bl	0x10000e8a4 <__text+0xb76c>
102e22618:     	ldp	x0, x1, [x19]
102e2261c:     	bl	0x10000e8a4 <__text+0xb76c>
102e22620:     	mov	x0, x21
102e22624:     	bl	0x1035aea40 <_xmlXPathRegisterNs+0x1035aea40>
102e22628:     	adrp	x1, 0x1045fd000 <_xmlXPathRegisterNs+0x1045fd000>
102e2262c:     	add	x1, x1, #0x4f8
102e22630:     	adrp	x2, 0x103812000 <_xmlXPathRegisterNs+0x103812000>
102e22634:     	add	x2, x2, #0xba0
102e22638:     	mov	x0, x22
102e2263c:     	bl	0x10000733c <__text+0x4204>
102e22640:     	ldr	x0, [x19, #0x58]
102e22644:     	bl	0x102e23bb8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24df218>
102e22648:     	mov	x0, x25
102e2264c:     	mov	x1, x24
102e22650:     	ldr	x8, [x19, #0x30]
102e22654:     	blr	x8
102e22658:     	b	0x102e220c4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x24dd724>
102e2265c:     	bl	0x1035ad06c <_xmlXPathRegisterNs+0x1035ad06c>
