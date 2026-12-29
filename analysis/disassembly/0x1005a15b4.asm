// Exact string-reference candidates: [{"string": "autoArchiveTimeThresholdsPerProfile", "string_address": "0x10393a280", "adrp": "0x1005a1f54", "add": "0x1005a1f58", "function_start": "0x1005a15b4", "function_end": "0x1005a27d4", "bytes": 4640}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

0000000100003138 <__text>:
1005a15b4:     	mov	x8, x0
1005a15b8:     	mov	x1, #0x6563             ; =25955
1005a15bc:     	movk	x1, #0xea00, lsl #48
1005a15c0:     	mov	x0, #0x7061             ; =28769
1005a15c4:     	movk	x0, #0x6570, lsl #16
1005a15c8:     	movk	x0, #0x7261, lsl #32
1005a15cc:     	movk	x0, #0x6e61, lsl #48
1005a15d0:     	and	x8, x8, #0xffff
1005a15d4:     	adrp	x9, 0x103648000 <_xmlXPathRegisterNs+0x103648000>
1005a15d8:     	add	x9, x9, #0x890
1005a15dc:     	adr	x10, 0x1005a15ec <__text+0x59e4b4>
1005a15e0:     	ldrh	w11, [x9, x8, lsl #1]
1005a15e4:     	add	x10, x10, x11, lsl #2
1005a15e8:     	br	x10
1005a15ec:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a15f0:     	add	x8, x8, #0xbe0
1005a15f4:     	b	0x1005a257c <__text+0x59f444>
1005a15f8:     	mov	x0, #0x1c               ; =28
1005a15fc:     	movk	x0, #0xd000, lsl #48
1005a1600:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1604:     	add	x8, x8, #0x6f0
1005a1608:     	b	0x1005a2788 <__text+0x59f650>
1005a160c:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1610:     	add	x8, x8, #0x6b0
1005a1614:     	b	0x1005a24c8 <__text+0x59f390>
1005a1618:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a161c:     	add	x8, x8, #0x990
1005a1620:     	b	0x1005a257c <__text+0x59f444>
1005a1624:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1628:     	add	x8, x8, #0xa10
1005a162c:     	b	0x1005a24c8 <__text+0x59f390>
1005a1630:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1634:     	add	x8, x8, #0x630
1005a1638:     	b	0x1005a22cc <__text+0x59f194>
1005a163c:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1640:     	add	x8, x8, #0x930
1005a1644:     	b	0x1005a257c <__text+0x59f444>
1005a1648:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a164c:     	add	x8, x8, #0x4b0
1005a1650:     	b	0x1005a279c <__text+0x59f664>
1005a1654:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1658:     	add	x8, x8, #0x890
1005a165c:     	b	0x1005a257c <__text+0x59f444>
1005a1660:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1664:     	add	x8, x8, #0x490
1005a1668:     	b	0x1005a2684 <__text+0x59f54c>
1005a166c:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1670:     	add	x8, x8, #0x440
1005a1674:     	b	0x1005a2620 <__text+0x59f4e8>
1005a1678:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a167c:     	add	x8, x8, #0x210
1005a1680:     	b	0x1005a2118 <__text+0x59efe0>
1005a1684:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1688:     	add	x8, x8, #0x3a0
1005a168c:     	b	0x1005a279c <__text+0x59f664>
1005a1690:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1694:     	add	x8, x8, #0x5f0
1005a1698:     	b	0x1005a246c <__text+0x59f334>
1005a169c:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a16a0:     	add	x8, x8, #0x230
1005a16a4:     	b	0x1005a255c <__text+0x59f424>
1005a16a8:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a16ac:     	add	x8, x8, #0x1c0
1005a16b0:     	b	0x1005a2658 <__text+0x59f520>
1005a16b4:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a16b8:     	add	x8, x8, #0xd10
1005a16bc:     	b	0x1005a25c0 <__text+0x59f488>
1005a16c0:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a16c4:     	add	x8, x8, #0x730
1005a16c8:     	b	0x1005a2684 <__text+0x59f54c>
1005a16cc:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a16d0:     	add	x8, x8, #0x660
1005a16d4:     	b	0x1005a1d80 <__text+0x59ec48>
1005a16d8:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a16dc:     	add	x8, x8, #0x870
1005a16e0:     	b	0x1005a230c <__text+0x59f1d4>
1005a16e4:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a16e8:     	add	x8, x8, #0xc20
1005a16ec:     	b	0x1005a27bc <__text+0x59f684>
1005a16f0:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a16f4:     	add	x8, x8, #0x10
1005a16f8:     	b	0x1005a202c <__text+0x59eef4>
1005a16fc:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1700:     	add	x8, x8, #0x770
1005a1704:     	b	0x1005a26f8 <__text+0x59f5c0>
1005a1708:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a170c:     	add	x8, x8, #0x30
1005a1710:     	b	0x1005a27bc <__text+0x59f684>
1005a1714:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1718:     	add	x8, x8, #0xfc0
1005a171c:     	b	0x1005a2514 <__text+0x59f3dc>
1005a1720:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1724:     	add	x8, x8, #0xba0
1005a1728:     	b	0x1005a2118 <__text+0x59efe0>
1005a172c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1730:     	add	x8, x8, #0xa10
1005a1734:     	b	0x1005a2620 <__text+0x59f4e8>
1005a1738:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a173c:     	add	x8, x8, #0xf00
1005a1740:     	b	0x1005a18cc <__text+0x59e794>
1005a1744:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1748:     	add	x8, x8, #0xdd0
1005a174c:     	b	0x1005a246c <__text+0x59f334>
1005a1750:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1754:     	add	x8, x8, #0x7d0
1005a1758:     	b	0x1005a255c <__text+0x59f424>
1005a175c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1760:     	add	x8, x8, #0xd60
1005a1764:     	b	0x1005a246c <__text+0x59f334>
1005a1768:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a176c:     	add	x8, x8, #0x610
1005a1770:     	b	0x1005a23a0 <__text+0x59f268>
1005a1774:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1778:     	add	x8, x8, #0xb60
1005a177c:     	b	0x1005a27bc <__text+0x59f684>
1005a1780:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1784:     	add	x8, x8, #0x550
1005a1788:     	b	0x1005a26f8 <__text+0x59f5c0>
1005a178c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1790:     	add	x8, x8, #0x450
1005a1794:     	b	0x1005a255c <__text+0x59f424>
1005a1798:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a179c:     	add	x8, x8, #0x820
1005a17a0:     	b	0x1005a23d8 <__text+0x59f2a0>
1005a17a4:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a17a8:     	add	x8, x8, #0xc40
1005a17ac:     	b	0x1005a2514 <__text+0x59f3dc>
1005a17b0:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a17b4:     	add	x8, x8, #0x8f0
1005a17b8:     	b	0x1005a26a4 <__text+0x59f56c>
1005a17bc:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a17c0:     	add	x8, x8, #0x570
1005a17c4:     	b	0x1005a24c8 <__text+0x59f390>
1005a17c8:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a17cc:     	add	x8, x8, #0x580
1005a17d0:     	b	0x1005a2684 <__text+0x59f54c>
1005a17d4:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a17d8:     	add	x8, x8, #0x250
1005a17dc:     	b	0x1005a1f74 <__text+0x59ee3c>
1005a17e0:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a17e4:     	add	x8, x8, #0xcb0
1005a17e8:     	b	0x1005a27bc <__text+0x59f684>
1005a17ec:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a17f0:     	add	x8, x8, #0x1f0
1005a17f4:     	b	0x1005a2740 <__text+0x59f608>
1005a17f8:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a17fc:     	add	x8, x8, #0xbf0
1005a1800:     	b	0x1005a2274 <__text+0x59f13c>
1005a1804:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1808:     	add	x8, x8, #0x7f0
1005a180c:     	b	0x1005a2684 <__text+0x59f54c>
1005a1810:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1814:     	add	x8, x8, #0x7a0
1005a1818:     	b	0x1005a2658 <__text+0x59f520>
1005a181c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1820:     	add	x8, x8, #0x280
1005a1824:     	b	0x1005a24c8 <__text+0x59f390>
1005a1828:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a182c:     	add	x8, x8, #0x640
1005a1830:     	b	0x1005a23a0 <__text+0x59f268>
1005a1834:     	adrp	x8, 0x10392e000 <_xmlXPathRegisterNs+0x10392e000>
1005a1838:     	add	x8, x8, #0x980
1005a183c:     	b	0x1005a202c <__text+0x59eef4>
1005a1840:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1844:     	add	x8, x8, #0x430
1005a1848:     	b	0x1005a2118 <__text+0x59efe0>
1005a184c:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1850:     	add	x8, x8, #0x970
1005a1854:     	b	0x1005a257c <__text+0x59f444>
1005a1858:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a185c:     	add	x8, x8, #0xaa0
1005a1860:     	b	0x1005a27bc <__text+0x59f684>
1005a1864:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1868:     	add	x8, x8, #0xe60
1005a186c:     	b	0x1005a2254 <__text+0x59f11c>
1005a1870:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1874:     	add	x8, x8, #0xc90
1005a1878:     	b	0x1005a230c <__text+0x59f1d4>
1005a187c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1880:     	add	x8, x8, #0x930
1005a1884:     	b	0x1005a26f8 <__text+0x59f5c0>
1005a1888:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a188c:     	add	x8, x8, #0x260
1005a1890:     	b	0x1005a246c <__text+0x59f334>
1005a1894:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1898:     	add	x8, x8, #0x620
1005a189c:     	b	0x1005a27bc <__text+0x59f684>
1005a18a0:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a18a4:     	add	x8, x8, #0xa40
1005a18a8:     	b	0x1005a2658 <__text+0x59f520>
1005a18ac:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a18b0:     	add	x8, x8, #0xe30
1005a18b4:     	b	0x1005a1f74 <__text+0x59ee3c>
1005a18b8:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a18bc:     	add	x8, x8, #0xf60
1005a18c0:     	b	0x1005a27bc <__text+0x59f684>
1005a18c4:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a18c8:     	add	x8, x8, #0x1c0
1005a18cc:     	sub	x8, x8, #0x20
1005a18d0:     	orr	x1, x8, #0x8000000000000000
1005a18d4:     	mov	x8, #0x1c               ; =28
1005a18d8:     	movk	x8, #0xd000, lsl #48
1005a18dc:     	orr	x0, x8, #0x20
1005a18e0:     	ret
1005a18e4:     	mov	x1, #0x6c62             ; =27746
1005a18e8:     	movk	x1, #0x6465, lsl #16
1005a18ec:     	movk	x1, #0xec00, lsl #48
1005a18f0:     	mov	x0, #0x6f6d             ; =28525
1005a18f4:     	movk	x0, #0x6164, lsl #16
1005a18f8:     	movk	x0, #0x456c, lsl #32
1005a18fc:     	movk	x0, #0x616e, lsl #48
1005a1900:     	ret
1005a1904:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1908:     	add	x8, x8, #0x7f0
1005a190c:     	b	0x1005a2514 <__text+0x59f3dc>
1005a1910:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1914:     	add	x8, x8, #0x50
1005a1918:     	b	0x1005a24e8 <__text+0x59f3b0>
1005a191c:     	mov	x1, #0x6e45             ; =28229
1005a1920:     	movk	x1, #0x6261, lsl #16
1005a1924:     	movk	x1, #0x656c, lsl #32
1005a1928:     	movk	x1, #0xef64, lsl #48
1005a192c:     	mov	x0, #0x6974             ; =26996
1005a1930:     	movk	x0, #0x7964, lsl #16
1005a1934:     	movk	x0, #0x6154, lsl #32
1005a1938:     	movk	x0, #0x7362, lsl #48
1005a193c:     	ret
1005a1940:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1944:     	add	x8, x8, #0x80
1005a1948:     	b	0x1005a24e8 <__text+0x59f3b0>
1005a194c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1950:     	add	x8, x8, #0x8d0
1005a1954:     	b	0x1005a23a0 <__text+0x59f268>
1005a1958:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a195c:     	add	x8, x8, #0xb60
1005a1960:     	b	0x1005a2118 <__text+0x59efe0>
1005a1964:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1968:     	add	x8, x8, #0xd90
1005a196c:     	b	0x1005a246c <__text+0x59f334>
1005a1970:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1974:     	add	x8, x8, #0x3e0
1005a1978:     	b	0x1005a230c <__text+0x59f1d4>
1005a197c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1980:     	add	x8, x8, #0x20
1005a1984:     	b	0x1005a24e8 <__text+0x59f3b0>
1005a1988:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a198c:     	add	x8, x8, #0x190
1005a1990:     	b	0x1005a20b4 <__text+0x59ef7c>
1005a1994:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1998:     	add	x8, x8, #0x8d0
1005a199c:     	b	0x1005a24c8 <__text+0x59f390>
1005a19a0:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a19a4:     	add	x8, x8, #0xbf0
1005a19a8:     	b	0x1005a2254 <__text+0x59f11c>
1005a19ac:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a19b0:     	add	x8, x8, #0x8b0
1005a19b4:     	b	0x1005a255c <__text+0x59f424>
1005a19b8:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a19bc:     	add	x8, x8, #0xa70
1005a19c0:     	b	0x1005a1f74 <__text+0x59ee3c>
1005a19c4:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a19c8:     	add	x8, x8, #0xd40
1005a19cc:     	b	0x1005a2118 <__text+0x59efe0>
1005a19d0:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a19d4:     	add	x8, x8, #0x850
1005a19d8:     	b	0x1005a25c0 <__text+0x59f488>
1005a19dc:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a19e0:     	add	x8, x8, #0xfa0
1005a19e4:     	b	0x1005a2620 <__text+0x59f4e8>
1005a19e8:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a19ec:     	add	x8, x8, #0x850
1005a19f0:     	b	0x1005a202c <__text+0x59eef4>
1005a19f4:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a19f8:     	add	x8, x8, #0x8e0
1005a19fc:     	b	0x1005a255c <__text+0x59f424>
1005a1a00:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1a04:     	add	x8, x8, #0xd30
1005a1a08:     	b	0x1005a2658 <__text+0x59f520>
1005a1a0c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1a10:     	add	x8, x8, #0xba0
1005a1a14:     	b	0x1005a1f74 <__text+0x59ee3c>
1005a1a18:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1a1c:     	add	x8, x8, #0xf00
1005a1a20:     	b	0x1005a230c <__text+0x59f1d4>
1005a1a24:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1a28:     	add	x8, x8, #0xf70
1005a1a2c:     	b	0x1005a255c <__text+0x59f424>
1005a1a30:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1a34:     	add	x8, x8, #0x7f0
1005a1a38:     	b	0x1005a25c0 <__text+0x59f488>
1005a1a3c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1a40:     	add	x8, x8, #0xf0
1005a1a44:     	b	0x1005a1f30 <__text+0x59edf8>
1005a1a48:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1a4c:     	add	x8, x8, #0x2e0
1005a1a50:     	b	0x1005a2118 <__text+0x59efe0>
1005a1a54:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1a58:     	add	x8, x8, #0x110
1005a1a5c:     	b	0x1005a230c <__text+0x59f1d4>
1005a1a60:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1a64:     	add	x8, x8, #0x950
1005a1a68:     	b	0x1005a2620 <__text+0x59f4e8>
1005a1a6c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1a70:     	add	x8, x8, #0xac0
1005a1a74:     	b	0x1005a2740 <__text+0x59f608>
1005a1a78:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1a7c:     	add	x8, x8, #0x830
1005a1a80:     	b	0x1005a255c <__text+0x59f424>
1005a1a84:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1a88:     	add	x8, x8, #0x310
1005a1a8c:     	b	0x1005a2740 <__text+0x59f608>
1005a1a90:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1a94:     	add	x8, x8, #0x6e0
1005a1a98:     	b	0x1005a2254 <__text+0x59f11c>
1005a1a9c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1aa0:     	add	x8, x8, #0x240
1005a1aa4:     	b	0x1005a2684 <__text+0x59f54c>
1005a1aa8:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1aac:     	add	x8, x8, #0x2f0
1005a1ab0:     	b	0x1005a24c8 <__text+0x59f390>
1005a1ab4:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1ab8:     	add	x8, x8, #0xb40
1005a1abc:     	b	0x1005a22cc <__text+0x59f194>
1005a1ac0:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1ac4:     	add	x8, x8, #0xdb0
1005a1ac8:     	b	0x1005a279c <__text+0x59f664>
1005a1acc:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1ad0:     	add	x8, x8, #0xc20
1005a1ad4:     	b	0x1005a2274 <__text+0x59f13c>
1005a1ad8:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1adc:     	add	x8, x8, #0x710
1005a1ae0:     	b	0x1005a2740 <__text+0x59f608>
1005a1ae4:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1ae8:     	add	x8, x8, #0x940
1005a1aec:     	b	0x1005a2274 <__text+0x59f13c>
1005a1af0:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1af4:     	add	x8, x8, #0x200
1005a1af8:     	b	0x1005a2150 <__text+0x59f018>
1005a1afc:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1b00:     	add	x8, x8, #0x870
1005a1b04:     	b	0x1005a2658 <__text+0x59f520>
1005a1b08:     	mov	x1, #0x756e             ; =30062
1005a1b0c:     	movk	x1, #0x4470, lsl #16
1005a1b10:     	movk	x1, #0x7461, lsl #32
1005a1b14:     	movk	x1, #0xef65, lsl #48
1005a1b18:     	mov	x0, #0x6f6c             ; =28524
1005a1b1c:     	movk	x0, #0x6163, lsl #16
1005a1b20:     	movk	x0, #0x536c, lsl #32
1005a1b24:     	movk	x0, #0x6769, lsl #48
1005a1b28:     	ret
1005a1b2c:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1b30:     	add	x8, x8, #0xce0
1005a1b34:     	b	0x1005a2254 <__text+0x59f11c>
1005a1b38:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1b3c:     	add	x8, x8, #0x6d0
1005a1b40:     	b	0x1005a255c <__text+0x59f424>
1005a1b44:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1b48:     	add	x8, x8, #0x6f0
1005a1b4c:     	b	0x1005a24c8 <__text+0x59f390>
1005a1b50:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1b54:     	add	x8, x8, #0x660
1005a1b58:     	b	0x1005a2684 <__text+0x59f54c>
1005a1b5c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1b60:     	add	x8, x8, #0x7d0
1005a1b64:     	b	0x1005a2760 <__text+0x59f628>
1005a1b68:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1b6c:     	add	x8, x8, #0xbc0
1005a1b70:     	b	0x1005a1d80 <__text+0x59ec48>
1005a1b74:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1b78:     	add	x8, x8, #0x530
1005a1b7c:     	b	0x1005a2514 <__text+0x59f3dc>
1005a1b80:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1b84:     	add	x8, x8, #0x690
1005a1b88:     	sub	x8, x8, #0x20
1005a1b8c:     	orr	x1, x8, #0x8000000000000000
1005a1b90:     	mov	x8, #0x1c               ; =28
1005a1b94:     	movk	x8, #0xd000, lsl #48
1005a1b98:     	add	x0, x8, #0x14
1005a1b9c:     	ret
1005a1ba0:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1ba4:     	add	x8, x8, #0x5e0
1005a1ba8:     	b	0x1005a2740 <__text+0x59f608>
1005a1bac:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1bb0:     	add	x8, x8, #0x530
1005a1bb4:     	b	0x1005a257c <__text+0x59f444>
1005a1bb8:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1bbc:     	add	x8, x8, #0x380
1005a1bc0:     	b	0x1005a24c8 <__text+0x59f390>
1005a1bc4:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1bc8:     	add	x8, x8, #0xb70
1005a1bcc:     	b	0x1005a24e8 <__text+0x59f3b0>
1005a1bd0:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1bd4:     	add	x8, x8, #0x400
1005a1bd8:     	b	0x1005a2684 <__text+0x59f54c>
1005a1bdc:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1be0:     	add	x8, x8, #0x810
1005a1be4:     	b	0x1005a25c0 <__text+0x59f488>
1005a1be8:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1bec:     	add	x8, x8, #0x330
1005a1bf0:     	b	0x1005a2760 <__text+0x59f628>
1005a1bf4:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1bf8:     	add	x8, x8, #0x660
1005a1bfc:     	b	0x1005a1edc <__text+0x59eda4>
1005a1c00:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1c04:     	add	x8, x8, #0xb80
1005a1c08:     	b	0x1005a202c <__text+0x59eef4>
1005a1c0c:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1c10:     	add	x8, x8, #0x8a0
1005a1c14:     	b	0x1005a2760 <__text+0x59f628>
1005a1c18:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1c1c:     	add	x8, x8, #0x380
1005a1c20:     	b	0x1005a246c <__text+0x59f334>
1005a1c24:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1c28:     	add	x8, x8, #0xf40
1005a1c2c:     	b	0x1005a20b4 <__text+0x59ef7c>
1005a1c30:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1c34:     	add	x8, x8, #0x6d0
1005a1c38:     	b	0x1005a2118 <__text+0x59efe0>
1005a1c3c:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1c40:     	add	x8, x8, #0x9d0
1005a1c44:     	b	0x1005a246c <__text+0x59f334>
1005a1c48:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1c4c:     	add	x8, x8, #0x510
1005a1c50:     	b	0x1005a2740 <__text+0x59f608>
1005a1c54:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1c58:     	add	x8, x8, #0xe00
1005a1c5c:     	b	0x1005a1f74 <__text+0x59ee3c>
1005a1c60:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1c64:     	add	x8, x8, #0x2b0
1005a1c68:     	b	0x1005a2274 <__text+0x59f13c>
1005a1c6c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1c70:     	add	x8, x8, #0x400
1005a1c74:     	b	0x1005a2514 <__text+0x59f3dc>
1005a1c78:     	mov	x1, #-0x1800000000000000 ; =-1729382256910270464
1005a1c7c:     	mov	x0, #0x6f6c             ; =28524
1005a1c80:     	movk	x0, #0x7367, lsl #16
1005a1c84:     	movk	x0, #0x6150, lsl #32
1005a1c88:     	movk	x0, #0x6874, lsl #48
1005a1c8c:     	ret
1005a1c90:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1c94:     	add	x8, x8, #0xde0
1005a1c98:     	b	0x1005a24c8 <__text+0x59f390>
1005a1c9c:     	mov	x0, #0x1c               ; =28
1005a1ca0:     	movk	x0, #0xd000, lsl #48
1005a1ca4:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1ca8:     	add	x8, x8, #0x8c0
1005a1cac:     	b	0x1005a2788 <__text+0x59f650>
1005a1cb0:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1cb4:     	add	x8, x8, #0x1f0
1005a1cb8:     	b	0x1005a255c <__text+0x59f424>
1005a1cbc:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1cc0:     	add	x8, x8, #0x780
1005a1cc4:     	b	0x1005a26f8 <__text+0x59f5c0>
1005a1cc8:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1ccc:     	add	x8, x8, #0x4d0
1005a1cd0:     	b	0x1005a257c <__text+0x59f444>
1005a1cd4:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1cd8:     	add	x8, x8, #0xa20
1005a1cdc:     	b	0x1005a2254 <__text+0x59f11c>
1005a1ce0:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1ce4:     	add	x8, x8, #0xad0
1005a1ce8:     	b	0x1005a2274 <__text+0x59f13c>
1005a1cec:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1cf0:     	add	x8, x8, #0x2e0
1005a1cf4:     	b	0x1005a2118 <__text+0x59efe0>
1005a1cf8:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1cfc:     	add	x8, x8, #0xcd0
1005a1d00:     	b	0x1005a2118 <__text+0x59efe0>
1005a1d04:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1d08:     	add	x8, x8, #0x270
1005a1d0c:     	b	0x1005a2760 <__text+0x59f628>
1005a1d10:     	mov	x0, #0x1c               ; =28
1005a1d14:     	movk	x0, #0xd000, lsl #48
1005a1d18:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1d1c:     	add	x8, x8, #0x320
1005a1d20:     	b	0x1005a2788 <__text+0x59f650>
1005a1d24:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1d28:     	add	x8, x8, #0x130
1005a1d2c:     	b	0x1005a257c <__text+0x59f444>
1005a1d30:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1d34:     	add	x8, x8, #0x4f0
1005a1d38:     	b	0x1005a24c8 <__text+0x59f390>
1005a1d3c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1d40:     	add	x8, x8, #0xe10
1005a1d44:     	b	0x1005a246c <__text+0x59f334>
1005a1d48:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1d4c:     	add	x8, x8, #0x4d0
1005a1d50:     	b	0x1005a230c <__text+0x59f1d4>
1005a1d54:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1d58:     	add	x8, x8, #0x1a0
1005a1d5c:     	b	0x1005a2658 <__text+0x59f520>
1005a1d60:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1d64:     	add	x8, x8, #0x870
1005a1d68:     	b	0x1005a230c <__text+0x59f1d4>
1005a1d6c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1d70:     	add	x8, x8, #0x810
1005a1d74:     	b	0x1005a24c8 <__text+0x59f390>
1005a1d78:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1d7c:     	add	x8, x8, #0x350
1005a1d80:     	sub	x8, x8, #0x20
1005a1d84:     	orr	x1, x8, #0x8000000000000000
1005a1d88:     	mov	x8, #0x1c               ; =28
1005a1d8c:     	movk	x8, #0xd000, lsl #48
1005a1d90:     	add	x0, x8, #0xd
1005a1d94:     	ret
1005a1d98:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1d9c:     	add	x8, x8, #0x490
1005a1da0:     	b	0x1005a23a0 <__text+0x59f268>
1005a1da4:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1da8:     	add	x8, x8, #0xab0
1005a1dac:     	b	0x1005a2118 <__text+0x59efe0>
1005a1db0:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1db4:     	add	x8, x8, #0x1d0
1005a1db8:     	b	0x1005a246c <__text+0x59f334>
1005a1dbc:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1dc0:     	add	x8, x8, #0x230
1005a1dc4:     	b	0x1005a2684 <__text+0x59f54c>
1005a1dc8:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1dcc:     	add	x8, x8, #0x370
1005a1dd0:     	b	0x1005a1f30 <__text+0x59edf8>
1005a1dd4:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1dd8:     	add	x8, x8, #0x180
1005a1ddc:     	b	0x1005a246c <__text+0x59f334>
1005a1de0:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1de4:     	add	x8, x8, #0x160
1005a1de8:     	b	0x1005a2760 <__text+0x59f628>
1005a1dec:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1df0:     	add	x8, x8, #0xf80
1005a1df4:     	b	0x1005a255c <__text+0x59f424>
1005a1df8:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1dfc:     	add	x8, x8, #0x70
1005a1e00:     	b	0x1005a27bc <__text+0x59f684>
1005a1e04:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1e08:     	add	x8, x8, #0x600
1005a1e0c:     	b	0x1005a1edc <__text+0x59eda4>
1005a1e10:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1e14:     	add	x8, x8, #0x3a0
1005a1e18:     	b	0x1005a2514 <__text+0x59f3dc>
1005a1e1c:     	mov	x0, #0x1c               ; =28
1005a1e20:     	movk	x0, #0xd000, lsl #48
1005a1e24:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1e28:     	add	x8, x8, #0xfd0
1005a1e2c:     	b	0x1005a2788 <__text+0x59f650>
1005a1e30:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1e34:     	add	x8, x8, #0x7a0
1005a1e38:     	b	0x1005a2760 <__text+0x59f628>
1005a1e3c:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1e40:     	add	x8, x8, #0xd10
1005a1e44:     	b	0x1005a24e8 <__text+0x59f3b0>
1005a1e48:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1e4c:     	add	x8, x8, #0x420
1005a1e50:     	b	0x1005a20b4 <__text+0x59ef7c>
1005a1e54:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1e58:     	add	x8, x8, #0xa50
1005a1e5c:     	b	0x1005a2514 <__text+0x59f3dc>
1005a1e60:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1e64:     	add	x8, x8, #0x210
1005a1e68:     	b	0x1005a230c <__text+0x59f1d4>
1005a1e6c:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1e70:     	add	x8, x8, #0xb00
1005a1e74:     	sub	x8, x8, #0x20
1005a1e78:     	orr	x1, x8, #0x8000000000000000
1005a1e7c:     	mov	x8, #0x1c               ; =28
1005a1e80:     	movk	x8, #0xd000, lsl #48
1005a1e84:     	add	x0, x8, #0x17
1005a1e88:     	ret
1005a1e8c:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1e90:     	add	x8, x8, #0xa80
1005a1e94:     	b	0x1005a2274 <__text+0x59f13c>
1005a1e98:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1e9c:     	add	x8, x8, #0x450
1005a1ea0:     	b	0x1005a1f08 <__text+0x59edd0>
1005a1ea4:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1ea8:     	add	x8, x8, #0x300
1005a1eac:     	b	0x1005a24e8 <__text+0x59f3b0>
1005a1eb0:     	mov	x1, #0x6472             ; =25714
1005a1eb4:     	movk	x1, #0x7265, lsl #16
1005a1eb8:     	movk	x1, #0x6e69, lsl #32
1005a1ebc:     	movk	x1, #0xef67, lsl #48
1005a1ec0:     	mov	x0, #0x7270             ; =29296
1005a1ec4:     	movk	x0, #0x666f, lsl #16
1005a1ec8:     	movk	x0, #0x6c69, lsl #32
1005a1ecc:     	movk	x0, #0x4f65, lsl #48
1005a1ed0:     	ret
1005a1ed4:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1ed8:     	add	x8, x8, #0x3d0
1005a1edc:     	sub	x8, x8, #0x20
1005a1ee0:     	orr	x1, x8, #0x8000000000000000
1005a1ee4:     	mov	x8, #0x1c               ; =28
1005a1ee8:     	movk	x8, #0xd000, lsl #48
1005a1eec:     	add	x0, x8, #0x13
1005a1ef0:     	ret
1005a1ef4:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1ef8:     	add	x8, x8, #0x290
1005a1efc:     	b	0x1005a2684 <__text+0x59f54c>
1005a1f00:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1f04:     	add	x8, x8, #0x250
1005a1f08:     	sub	x8, x8, #0x20
1005a1f0c:     	orr	x1, x8, #0x8000000000000000
1005a1f10:     	mov	x0, #0x1c               ; =28
1005a1f14:     	movk	x0, #0xd000, lsl #48
1005a1f18:     	ret
1005a1f1c:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1f20:     	add	x8, x8, #0x5c0
1005a1f24:     	b	0x1005a2228 <__text+0x59f0f0>
1005a1f28:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1f2c:     	add	x8, x8, #0x630
1005a1f30:     	sub	x8, x8, #0x20
1005a1f34:     	orr	x1, x8, #0x8000000000000000
1005a1f38:     	mov	x8, #0x1c               ; =28
1005a1f3c:     	movk	x8, #0xd000, lsl #48
1005a1f40:     	add	x0, x8, #0x10
1005a1f44:     	ret
1005a1f48:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1f4c:     	add	x8, x8, #0x710
1005a1f50:     	b	0x1005a27bc <__text+0x59f684>
1005a1f54:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1f58:     	add	x8, x8, #0x280
1005a1f5c:     	b	0x1005a2620 <__text+0x59f4e8>
1005a1f60:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1f64:     	add	x8, x8, #0x690
1005a1f68:     	b	0x1005a230c <__text+0x59f1d4>
1005a1f6c:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1f70:     	add	x8, x8, #0x340
1005a1f74:     	sub	x8, x8, #0x20
1005a1f78:     	orr	x1, x8, #0x8000000000000000
1005a1f7c:     	mov	x8, #0x1c               ; =28
1005a1f80:     	movk	x8, #0xd000, lsl #48
1005a1f84:     	add	x0, x8, #0xb
1005a1f88:     	ret
1005a1f8c:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1f90:     	add	x8, x8, #0xe0
1005a1f94:     	b	0x1005a2514 <__text+0x59f3dc>
1005a1f98:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1f9c:     	add	x8, x8, #0xae0
1005a1fa0:     	b	0x1005a27bc <__text+0x59f684>
1005a1fa4:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a1fa8:     	add	x8, x8, #0xb40
1005a1fac:     	b	0x1005a2740 <__text+0x59f608>
1005a1fb0:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1fb4:     	add	x8, x8, #0x830
1005a1fb8:     	b	0x1005a257c <__text+0x59f444>
1005a1fbc:     	mov	x0, #0x1c               ; =28
1005a1fc0:     	movk	x0, #0xd000, lsl #48
1005a1fc4:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1fc8:     	add	x8, x8, #0xb20
1005a1fcc:     	b	0x1005a2788 <__text+0x59f650>
1005a1fd0:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1fd4:     	add	x8, x8, #0x710
1005a1fd8:     	b	0x1005a2274 <__text+0x59f13c>
1005a1fdc:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1fe0:     	add	x8, x8, #0x4b0
1005a1fe4:     	b	0x1005a255c <__text+0x59f424>
1005a1fe8:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a1fec:     	add	x8, x8, #0x4f0
1005a1ff0:     	b	0x1005a26f8 <__text+0x59f5c0>
1005a1ff4:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a1ff8:     	add	x8, x8, #0xe90
1005a1ffc:     	b	0x1005a20d4 <__text+0x59ef9c>
1005a2000:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a2004:     	add	x8, x8, #0x470
1005a2008:     	b	0x1005a2274 <__text+0x59f13c>
1005a200c:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a2010:     	add	x8, x8, #0xec0
1005a2014:     	b	0x1005a2760 <__text+0x59f628>
1005a2018:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a201c:     	add	x8, x8, #0x330
1005a2020:     	b	0x1005a2620 <__text+0x59f4e8>
1005a2024:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2028:     	add	x8, x8, #0x3c0
1005a202c:     	sub	x8, x8, #0x20
1005a2030:     	orr	x1, x8, #0x8000000000000000
1005a2034:     	mov	x8, #0x1c               ; =28
1005a2038:     	movk	x8, #0xd000, lsl #48
1005a203c:     	sub	x0, x8, #0xa
1005a2040:     	ret
1005a2044:     	mov	x0, #0x1c               ; =28
1005a2048:     	movk	x0, #0xd000, lsl #48
1005a204c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2050:     	add	x8, x8, #0x2d0
1005a2054:     	b	0x1005a2788 <__text+0x59f650>
1005a2058:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a205c:     	add	x8, x8, #0x3a0
1005a2060:     	b	0x1005a2684 <__text+0x59f54c>
1005a2064:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a2068:     	add	x8, x8, #0x760
1005a206c:     	b	0x1005a27bc <__text+0x59f684>
1005a2070:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a2074:     	add	x8, x8, #0x400
1005a2078:     	b	0x1005a246c <__text+0x59f334>
1005a207c:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a2080:     	add	x8, x8, #0x9b0
1005a2084:     	b	0x1005a2118 <__text+0x59efe0>
1005a2088:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a208c:     	add	x8, x8, #0x7c0
1005a2090:     	b	0x1005a2658 <__text+0x59f520>
1005a2094:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a2098:     	add	x8, x8, #0x9f0
1005a209c:     	b	0x1005a279c <__text+0x59f664>
1005a20a0:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a20a4:     	add	x8, x8, #0x4a0
1005a20a8:     	b	0x1005a279c <__text+0x59f664>
1005a20ac:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a20b0:     	add	x8, x8, #0x560
1005a20b4:     	sub	x8, x8, #0x20
1005a20b8:     	orr	x1, x8, #0x8000000000000000
1005a20bc:     	mov	x8, #0x1c               ; =28
1005a20c0:     	movk	x8, #0xd000, lsl #48
1005a20c4:     	add	x0, x8, #0xf
1005a20c8:     	ret
1005a20cc:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a20d0:     	add	x8, x8, #0x590
1005a20d4:     	sub	x8, x8, #0x20
1005a20d8:     	orr	x1, x8, #0x8000000000000000
1005a20dc:     	mov	x8, #0x1c               ; =28
1005a20e0:     	movk	x8, #0xd000, lsl #48
1005a20e4:     	add	x0, x8, #0xc
1005a20e8:     	ret
1005a20ec:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a20f0:     	add	x8, x8, #0x360
1005a20f4:     	b	0x1005a27bc <__text+0x59f684>
1005a20f8:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a20fc:     	add	x8, x8, #0x730
1005a2100:     	b	0x1005a2600 <__text+0x59f4c8>
1005a2104:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a2108:     	add	x8, x8, #0x510
1005a210c:     	b	0x1005a27bc <__text+0x59f684>
1005a2110:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2114:     	add	x8, x8, #0x7b0
1005a2118:     	sub	x8, x8, #0x20
1005a211c:     	orr	x1, x8, #0x8000000000000000
1005a2120:     	mov	x8, #0x1c               ; =28
1005a2124:     	movk	x8, #0xd000, lsl #48
1005a2128:     	sub	x0, x8, #0x4
1005a212c:     	ret
1005a2130:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a2134:     	add	x8, x8, #0x970
1005a2138:     	b	0x1005a2740 <__text+0x59f608>
1005a213c:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2140:     	add	x8, x8, #0xb80
1005a2144:     	b	0x1005a2740 <__text+0x59f608>
1005a2148:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a214c:     	add	x8, x8, #0x740
1005a2150:     	sub	x8, x8, #0x20
1005a2154:     	orr	x1, x8, #0x8000000000000000
1005a2158:     	mov	x8, #0x1c               ; =28
1005a215c:     	movk	x8, #0xd000, lsl #48
1005a2160:     	add	x0, x8, #0x19
1005a2164:     	ret
1005a2168:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a216c:     	add	x8, x8, #0x2a0
1005a2170:     	b	0x1005a2600 <__text+0x59f4c8>
1005a2174:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2178:     	add	x8, x8, #0x600
1005a217c:     	b	0x1005a24c8 <__text+0x59f390>
1005a2180:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a2184:     	add	x8, x8, #0xc50
1005a2188:     	b	0x1005a2254 <__text+0x59f11c>
1005a218c:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a2190:     	add	x8, x8, #0x990
1005a2194:     	b	0x1005a230c <__text+0x59f1d4>
1005a2198:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a219c:     	add	x8, x8, #0xe30
1005a21a0:     	b	0x1005a25c0 <__text+0x59f488>
1005a21a4:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a21a8:     	add	x8, x8, #0xac0
1005a21ac:     	b	0x1005a2684 <__text+0x59f54c>
1005a21b0:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a21b4:     	add	x8, x8, #0xb40
1005a21b8:     	b	0x1005a2760 <__text+0x59f628>
1005a21bc:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a21c0:     	add	x8, x8, #0x470
1005a21c4:     	b	0x1005a2760 <__text+0x59f628>
1005a21c8:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a21cc:     	add	x8, x8, #0x920
1005a21d0:     	b	0x1005a255c <__text+0x59f424>
1005a21d4:     	mov	x0, #0x1c               ; =28
1005a21d8:     	movk	x0, #0xd000, lsl #48
1005a21dc:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a21e0:     	add	x8, x8, #0x850
1005a21e4:     	b	0x1005a2788 <__text+0x59f650>
1005a21e8:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a21ec:     	add	x8, x8, #0xc80
1005a21f0:     	b	0x1005a22cc <__text+0x59f194>
1005a21f4:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a21f8:     	add	x8, x8, #0x6c0
1005a21fc:     	b	0x1005a25c0 <__text+0x59f488>
1005a2200:     	mov	x0, #0x1c               ; =28
1005a2204:     	movk	x0, #0xd000, lsl #48
1005a2208:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a220c:     	add	x8, x8, #0xee0
1005a2210:     	b	0x1005a2788 <__text+0x59f650>
1005a2214:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a2218:     	add	x8, x8, #0xcb0
1005a221c:     	b	0x1005a23d8 <__text+0x59f2a0>
1005a2220:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2224:     	add	x8, x8, #0x150
1005a2228:     	sub	x8, x8, #0x20
1005a222c:     	orr	x1, x8, #0x8000000000000000
1005a2230:     	mov	x8, #0x1c               ; =28
1005a2234:     	movk	x8, #0xd000, lsl #48
1005a2238:     	add	x0, x8, #0x16
1005a223c:     	ret
1005a2240:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a2244:     	add	x8, x8, #0x900
1005a2248:     	b	0x1005a24c8 <__text+0x59f390>
1005a224c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2250:     	add	x8, x8, #0x120
1005a2254:     	sub	x8, x8, #0x20
1005a2258:     	orr	x1, x8, #0x8000000000000000
1005a225c:     	mov	x8, #0x1c               ; =28
1005a2260:     	movk	x8, #0xd000, lsl #48
1005a2264:     	add	x0, x8, #0xe
1005a2268:     	ret
1005a226c:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a2270:     	add	x8, x8, #0xd60
1005a2274:     	sub	x8, x8, #0x20
1005a2278:     	orr	x1, x8, #0x8000000000000000
1005a227c:     	mov	x8, #0x1c               ; =28
1005a2280:     	movk	x8, #0xd000, lsl #48
1005a2284:     	add	x0, x8, #0x6
1005a2288:     	ret
1005a228c:     	mov	x0, #0x1c               ; =28
1005a2290:     	movk	x0, #0xd000, lsl #48
1005a2294:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2298:     	add	x8, x8, #0xd0
1005a229c:     	b	0x1005a2788 <__text+0x59f650>
1005a22a0:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a22a4:     	add	x8, x8, #0xf90
1005a22a8:     	b	0x1005a2514 <__text+0x59f3dc>
1005a22ac:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a22b0:     	add	x8, x8, #0xba0
1005a22b4:     	b	0x1005a24c8 <__text+0x59f390>
1005a22b8:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a22bc:     	add	x8, x8, #0x890
1005a22c0:     	b	0x1005a26f8 <__text+0x59f5c0>
1005a22c4:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a22c8:     	add	x8, x8, #0xff0
1005a22cc:     	sub	x8, x8, #0x20
1005a22d0:     	orr	x1, x8, #0x8000000000000000
1005a22d4:     	mov	x8, #0x1c               ; =28
1005a22d8:     	movk	x8, #0xd000, lsl #48
1005a22dc:     	add	x0, x8, #0x11
1005a22e0:     	ret
1005a22e4:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a22e8:     	add	x8, x8, #0xea0
1005a22ec:     	sub	x8, x8, #0x20
1005a22f0:     	orr	x1, x8, #0x8000000000000000
1005a22f4:     	mov	x8, #0x1c               ; =28
1005a22f8:     	movk	x8, #0xd000, lsl #48
1005a22fc:     	add	x0, x8, #0x1c
1005a2300:     	ret
1005a2304:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2308:     	add	x8, x8, #0x8b0
1005a230c:     	sub	x8, x8, #0x20
1005a2310:     	orr	x1, x8, #0x8000000000000000
1005a2314:     	mov	x8, #0x1c               ; =28
1005a2318:     	movk	x8, #0xd000, lsl #48
1005a231c:     	sub	x0, x8, #0x8
1005a2320:     	ret
1005a2324:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2328:     	add	x8, x8, #0xb0
1005a232c:     	b	0x1005a27bc <__text+0x59f684>
1005a2330:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2334:     	add	x8, x8, #0xee0
1005a2338:     	b	0x1005a255c <__text+0x59f424>
1005a233c:     	mov	x0, #0x1c               ; =28
1005a2340:     	movk	x0, #0xd000, lsl #48
1005a2344:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2348:     	add	x8, x8, #0x5c0
1005a234c:     	b	0x1005a2788 <__text+0x59f650>
1005a2350:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2354:     	add	x8, x8, #0xa70
1005a2358:     	b	0x1005a2620 <__text+0x59f4e8>
1005a235c:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a2360:     	add	x8, x8, #0xf40
1005a2364:     	b	0x1005a2760 <__text+0x59f628>
1005a2368:     	adrp	x8, 0x103938000 <_xmlXPathRegisterNs+0x103938000>
1005a236c:     	add	x8, x8, #0xf20
1005a2370:     	b	0x1005a26a4 <__text+0x59f56c>
1005a2374:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2378:     	add	x8, x8, #0x6a0
1005a237c:     	b	0x1005a246c <__text+0x59f334>
1005a2380:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2384:     	add	x8, x8, #0xdf0
1005a2388:     	b	0x1005a257c <__text+0x59f444>
1005a238c:     	adrp	x8, 0x10392f000 <_xmlXPathRegisterNs+0x10392f000>
1005a2390:     	add	x8, x8, #0x570
1005a2394:     	b	0x1005a24c8 <__text+0x59f390>
1005a2398:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a239c:     	add	x8, x8, #0xbc0
1005a23a0:     	sub	x8, x8, #0x20
1005a23a4:     	orr	x1, x8, #0x8000000000000000
1005a23a8:     	mov	x8, #0x1c               ; =28
1005a23ac:     	movk	x8, #0xd000, lsl #48
1005a23b0:     	sub	x0, x8, #0xb
1005a23b4:     	ret
1005a23b8:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a23bc:     	add	x8, x8, #0x780
1005a23c0:     	b	0x1005a24c8 <__text+0x59f390>
1005a23c4:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a23c8:     	add	x8, x8, #0x50
1005a23cc:     	b	0x1005a2760 <__text+0x59f628>
1005a23d0:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a23d4:     	add	x8, x8, #0xe50
1005a23d8:     	sub	x8, x8, #0x20
1005a23dc:     	orr	x1, x8, #0x8000000000000000
1005a23e0:     	mov	x8, #0x1c               ; =28
1005a23e4:     	movk	x8, #0xd000, lsl #48
1005a23e8:     	add	x0, x8, #0x12
1005a23ec:     	ret
1005a23f0:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a23f4:     	add	x8, x8, #0xb00
1005a23f8:     	b	0x1005a26f8 <__text+0x59f5c0>
1005a23fc:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2400:     	add	x8, x8, #0x980
1005a2404:     	b	0x1005a279c <__text+0x59f664>
1005a2408:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a240c:     	add	x8, x8, #0xe80
1005a2410:     	b	0x1005a257c <__text+0x59f444>
1005a2414:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2418:     	add	x8, x8, #0x590
1005a241c:     	b	0x1005a2600 <__text+0x59f4c8>
1005a2420:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2424:     	add	x8, x8, #0x90
1005a2428:     	b	0x1005a2760 <__text+0x59f628>
1005a242c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2430:     	add	x8, x8, #0xd80
1005a2434:     	b	0x1005a279c <__text+0x59f664>
1005a2438:     	mov	x0, #0x1c               ; =28
1005a243c:     	movk	x0, #0xd000, lsl #48
1005a2440:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2444:     	add	x8, x8, #0x470
1005a2448:     	b	0x1005a2788 <__text+0x59f650>
1005a244c:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2450:     	add	x8, x8, #0xc70
1005a2454:     	b	0x1005a246c <__text+0x59f334>
1005a2458:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a245c:     	add	x8, x8, #0xbd0
1005a2460:     	b	0x1005a24c8 <__text+0x59f390>
1005a2464:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2468:     	add	x8, x8, #0x500
1005a246c:     	sub	x8, x8, #0x20
1005a2470:     	orr	x1, x8, #0x8000000000000000
1005a2474:     	mov	x8, #0x1c               ; =28
1005a2478:     	movk	x8, #0xd000, lsl #48
1005a247c:     	orr	x0, x8, #0x3
1005a2480:     	ret
1005a2484:     	mov	x0, #0x1c               ; =28
1005a2488:     	movk	x0, #0xd000, lsl #48
1005a248c:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2490:     	add	x8, x8, #0x5a0
1005a2494:     	b	0x1005a2788 <__text+0x59f650>
1005a2498:     	mov	x1, #0x44               ; =68
1005a249c:     	movk	x1, #0xe900, lsl #48
1005a24a0:     	mov	x0, #0x616d             ; =24941
1005a24a4:     	movk	x0, #0x6863, lsl #16
1005a24a8:     	movk	x0, #0x6e69, lsl #32
1005a24ac:     	movk	x0, #0x4965, lsl #48
1005a24b0:     	ret
1005a24b4:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a24b8:     	add	x8, x8, #0xdb0
1005a24bc:     	b	0x1005a25c0 <__text+0x59f488>
1005a24c0:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a24c4:     	add	x8, x8, #0xa30
1005a24c8:     	sub	x8, x8, #0x20
1005a24cc:     	orr	x1, x8, #0x8000000000000000
1005a24d0:     	mov	x8, #0x1c               ; =28
1005a24d4:     	movk	x8, #0xd000, lsl #48
1005a24d8:     	sub	x0, x8, #0x3
1005a24dc:     	ret
1005a24e0:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a24e4:     	add	x8, x8, #0x3d0
1005a24e8:     	sub	x8, x8, #0x20
1005a24ec:     	orr	x1, x8, #0x8000000000000000
1005a24f0:     	mov	x8, #0x1c               ; =28
1005a24f4:     	movk	x8, #0xd000, lsl #48
1005a24f8:     	add	x0, x8, #0xa
1005a24fc:     	ret
1005a2500:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2504:     	add	x8, x8, #0xcf0
1005a2508:     	b	0x1005a2740 <__text+0x59f608>
1005a250c:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2510:     	add	x8, x8, #0xb0
1005a2514:     	sub	x8, x8, #0x20
1005a2518:     	orr	x1, x8, #0x8000000000000000
1005a251c:     	mov	x8, #0x1c               ; =28
1005a2520:     	movk	x8, #0xd000, lsl #48
1005a2524:     	add	x0, x8, #0x8
1005a2528:     	ret
1005a252c:     	mov	x0, #0x1c               ; =28
1005a2530:     	movk	x0, #0xd000, lsl #48
1005a2534:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2538:     	add	x8, x8, #0x680
1005a253c:     	b	0x1005a2788 <__text+0x59f650>
1005a2540:     	mov	x0, #0x1c               ; =28
1005a2544:     	movk	x0, #0xd000, lsl #48
1005a2548:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a254c:     	add	x8, x8, #0x1a0
1005a2550:     	b	0x1005a2788 <__text+0x59f650>
1005a2554:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2558:     	add	x8, x8, #0x9d0
1005a255c:     	sub	x8, x8, #0x20
1005a2560:     	orr	x1, x8, #0x8000000000000000
1005a2564:     	mov	x8, #0x1c               ; =28
1005a2568:     	movk	x8, #0xd000, lsl #48
1005a256c:     	sub	x0, x8, #0x5
1005a2570:     	ret
1005a2574:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a2578:     	add	x8, x8, #0x910
1005a257c:     	sub	x8, x8, #0x20
1005a2580:     	orr	x1, x8, #0x8000000000000000
1005a2584:     	mov	x8, #0x1c               ; =28
1005a2588:     	movk	x8, #0xd000, lsl #48
1005a258c:     	sub	x0, x8, #0x9
1005a2590:     	ret
1005a2594:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2598:     	add	x8, x8, #0xb20
1005a259c:     	b	0x1005a2684 <__text+0x59f54c>
1005a25a0:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a25a4:     	add	x8, x8, #0xff0
1005a25a8:     	b	0x1005a25c0 <__text+0x59f488>
1005a25ac:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a25b0:     	add	x8, x8, #0x560
1005a25b4:     	b	0x1005a27bc <__text+0x59f684>
1005a25b8:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a25bc:     	add	x8, x8, #0x9b0
1005a25c0:     	sub	x8, x8, #0x20
1005a25c4:     	orr	x1, x8, #0x8000000000000000
1005a25c8:     	mov	x8, #0x1c               ; =28
1005a25cc:     	movk	x8, #0xd000, lsl #48
1005a25d0:     	sub	x0, x8, #0x7
1005a25d4:     	ret
1005a25d8:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a25dc:     	add	x8, x8, #0x5c0
1005a25e0:     	b	0x1005a2600 <__text+0x59f4c8>
1005a25e4:     	mov	x0, #0x1c               ; =28
1005a25e8:     	movk	x0, #0xd000, lsl #48
1005a25ec:     	adrp	x8, 0x103939000 <_xmlXPathRegisterNs+0x103939000>
1005a25f0:     	add	x8, x8, #0x9f0
1005a25f4:     	b	0x1005a2788 <__text+0x59f650>
1005a25f8:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a25fc:     	add	x8, x8, #0x2b0
1005a2600:     	sub	x8, x8, #0x20
1005a2604:     	orr	x1, x8, #0x8000000000000000
1005a2608:     	mov	x8, #0x1c               ; =28
1005a260c:     	movk	x8, #0xd000, lsl #48
1005a2610:     	add	x0, x8, #0x5
1005a2614:     	ret
1005a2618:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a261c:     	add	x8, x8, #0x9b0
1005a2620:     	sub	x8, x8, #0x20
1005a2624:     	orr	x1, x8, #0x8000000000000000
1005a2628:     	mov	x8, #0x1c               ; =28
1005a262c:     	movk	x8, #0xd000, lsl #48
1005a2630:     	add	x0, x8, #0x7
1005a2634:     	ret
1005a2638:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a263c:     	add	x8, x8, #0x4e0
1005a2640:     	b	0x1005a27bc <__text+0x59f684>
1005a2644:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2648:     	add	x8, x8, #0x180
1005a264c:     	b	0x1005a27bc <__text+0x59f684>
1005a2650:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2654:     	add	x8, x8, #0x150
1005a2658:     	sub	x8, x8, #0x20
1005a265c:     	orr	x1, x8, #0x8000000000000000
1005a2660:     	mov	x8, #0x1c               ; =28
1005a2664:     	movk	x8, #0xd000, lsl #48
1005a2668:     	add	x0, x8, #0x9
1005a266c:     	ret
1005a2670:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2674:     	add	x8, x8, #0x540
1005a2678:     	b	0x1005a2684 <__text+0x59f54c>
1005a267c:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2680:     	add	x8, x8, #0xaa0
1005a2684:     	sub	x8, x8, #0x20
1005a2688:     	orr	x1, x8, #0x8000000000000000
1005a268c:     	mov	x8, #0x1c               ; =28
1005a2690:     	movk	x8, #0xd000, lsl #48
1005a2694:     	orr	x0, x8, #0x2
1005a2698:     	ret
1005a269c:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a26a0:     	add	x8, x8, #0x300
1005a26a4:     	sub	x8, x8, #0x20
1005a26a8:     	orr	x1, x8, #0x8000000000000000
1005a26ac:     	mov	x8, #0x1c               ; =28
1005a26b0:     	movk	x8, #0xd000, lsl #48
1005a26b4:     	sub	x0, x8, #0xc
1005a26b8:     	ret
1005a26bc:     	mov	x0, #0x1c               ; =28
1005a26c0:     	movk	x0, #0xd000, lsl #48
1005a26c4:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a26c8:     	add	x8, x8, #0x420
1005a26cc:     	b	0x1005a2788 <__text+0x59f650>
1005a26d0:     	mov	x0, #0x1c               ; =28
1005a26d4:     	movk	x0, #0xd000, lsl #48
1005a26d8:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a26dc:     	add	x8, x8, #0x520
1005a26e0:     	b	0x1005a2788 <__text+0x59f650>
1005a26e4:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a26e8:     	add	x8, x8, #0xae0
1005a26ec:     	b	0x1005a27bc <__text+0x59f684>
1005a26f0:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a26f4:     	add	x8, x8, #0x950
1005a26f8:     	sub	x8, x8, #0x20
1005a26fc:     	orr	x1, x8, #0x8000000000000000
1005a2700:     	mov	x8, #0x1c               ; =28
1005a2704:     	movk	x8, #0xd000, lsl #48
1005a2708:     	sub	x0, x8, #0x6
1005a270c:     	ret
1005a2710:     	mov	x0, #0x1c               ; =28
1005a2714:     	movk	x0, #0xd000, lsl #48
1005a2718:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a271c:     	add	x8, x8, #0x790
1005a2720:     	b	0x1005a2788 <__text+0x59f650>
1005a2724:     	mov	x0, #0x1c               ; =28
1005a2728:     	movk	x0, #0xd000, lsl #48
1005a272c:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2730:     	add	x8, x8, #0xa50
1005a2734:     	b	0x1005a2788 <__text+0x59f650>
1005a2738:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a273c:     	add	x8, x8, #0x8f0
1005a2740:     	sub	x8, x8, #0x20
1005a2744:     	orr	x1, x8, #0x8000000000000000
1005a2748:     	mov	x8, #0x1c               ; =28
1005a274c:     	movk	x8, #0xd000, lsl #48
1005a2750:     	sub	x0, x8, #0x2
1005a2754:     	ret
1005a2758:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a275c:     	add	x8, x8, #0x910
1005a2760:     	sub	x8, x8, #0x20
1005a2764:     	orr	x1, x8, #0x8000000000000000
1005a2768:     	mov	x8, #0x1c               ; =28
1005a276c:     	movk	x8, #0xd000, lsl #48
1005a2770:     	orr	x0, x8, #0x1
1005a2774:     	ret
1005a2778:     	mov	x0, #0x1c               ; =28
1005a277c:     	movk	x0, #0xd000, lsl #48
1005a2780:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2784:     	add	x8, x8, #0x750
1005a2788:     	sub	x8, x8, #0x20
1005a278c:     	orr	x1, x8, #0x8000000000000000
1005a2790:     	ret
1005a2794:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a2798:     	add	x8, x8, #0x9e0
1005a279c:     	sub	x8, x8, #0x20
1005a27a0:     	orr	x1, x8, #0x8000000000000000
1005a27a4:     	mov	x8, #0x1c               ; =28
1005a27a8:     	movk	x8, #0xd000, lsl #48
1005a27ac:     	add	x0, x8, #0x4
1005a27b0:     	ret
1005a27b4:     	adrp	x8, 0x10393a000 <_xmlXPathRegisterNs+0x10393a000>
1005a27b8:     	add	x8, x8, #0xb00
1005a27bc:     	sub	x8, x8, #0x20
1005a27c0:     	orr	x1, x8, #0x8000000000000000
1005a27c4:     	mov	x8, #0x1c               ; =28
1005a27c8:     	movk	x8, #0xd000, lsl #48
1005a27cc:     	sub	x0, x8, #0x1
1005a27d0:     	ret
