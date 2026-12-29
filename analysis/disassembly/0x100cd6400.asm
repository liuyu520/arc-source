// Exact string-reference candidates: [{"string": "timeLastActiveAt", "string_address": "0x103953cd0", "adrp": "0x100cd647c", "add": "0x100cd6480", "function_start": "0x100cd6400", "function_end": "0x100cd657c", "bytes": 380}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
100cd6400:     	stp	x22, x21, [sp, #-0x30]!
100cd6404:     	stp	x20, x19, [sp, #0x10]
100cd6408:     	stp	x29, x30, [sp, #0x20]
100cd640c:     	add	x29, sp, #0x20
100cd6410:     	mov	x19, x1
100cd6414:     	mov	x20, x0
100cd6418:     	mov	x1, #0x6e65             ; =28261
100cd641c:     	movk	x1, #0x4974, lsl #16
100cd6420:     	movk	x1, #0x44, lsl #32
100cd6424:     	movk	x1, #0xed00, lsl #48
100cd6428:     	mov	x0, #0x7261             ; =29281
100cd642c:     	movk	x0, #0x4463, lsl #16
100cd6430:     	movk	x0, #0x636f, lsl #32
100cd6434:     	movk	x0, #0x6d75, lsl #48
100cd6438:     	cmp	x20, x0
100cd643c:     	ccmp	x19, x1, #0x0, eq
100cd6440:     	b.eq	0x100cd6458 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x391ab8>
100cd6444:     	mov	x2, x20
100cd6448:     	mov	x3, x19
100cd644c:     	mov	w4, #0x0                ; =0
100cd6450:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cd6454:     	tbz	w0, #0x0, 0x100cd6474 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x391ad4>
100cd6458:     	mov	x0, x19
100cd645c:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cd6460:     	mov	w0, #0x0                ; =0
100cd6464:     	ldp	x29, x30, [sp, #0x20]
100cd6468:     	ldp	x20, x19, [sp, #0x10]
100cd646c:     	ldp	x22, x21, [sp], #0x30
100cd6470:     	ret
100cd6474:     	mov	x8, #0x10               ; =16
100cd6478:     	movk	x8, #0xd000, lsl #48
100cd647c:     	adrp	x9, 0x103953000 <_xmlXPathRegisterNs+0x103953000>
100cd6480:     	add	x9, x9, #0xcd0
100cd6484:     	sub	x9, x9, #0x20
100cd6488:     	orr	x1, x9, #0x8000000000000000
100cd648c:     	cmp	x20, x8
100cd6490:     	b.ne	0x100cd649c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x391afc>
100cd6494:     	cmp	x1, x19
100cd6498:     	b.eq	0x100cd64b8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x391b18>
100cd649c:     	mov	x0, #0x10               ; =16
100cd64a0:     	movk	x0, #0xd000, lsl #48
100cd64a4:     	mov	x2, x20
100cd64a8:     	mov	x3, x19
100cd64ac:     	mov	w4, #0x0                ; =0
100cd64b0:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cd64b4:     	tbz	w0, #0x0, 0x100cd64c8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x391b28>
100cd64b8:     	mov	x0, x19
100cd64bc:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cd64c0:     	mov	w0, #0x1                ; =1
100cd64c4:     	b	0x100cd6464 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x391ac4>
100cd64c8:     	mov	x21, #0x656c            ; =25964
100cd64cc:     	movk	x21, #0xea00, lsl #48
100cd64d0:     	mov	x0, #0x7369             ; =29545
100cd64d4:     	movk	x0, #0x6445, lsl #16
100cd64d8:     	movk	x0, #0x7469, lsl #32
100cd64dc:     	movk	x0, #0x6261, lsl #48
100cd64e0:     	cmp	x20, x0
100cd64e4:     	b.ne	0x100cd64f0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x391b50>
100cd64e8:     	cmp	x19, x21
100cd64ec:     	b.eq	0x100cd650c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x391b6c>
100cd64f0:     	mov	x1, #0x656c             ; =25964
100cd64f4:     	movk	x1, #0xea00, lsl #48
100cd64f8:     	mov	x2, x20
100cd64fc:     	mov	x3, x19
100cd6500:     	mov	w4, #0x0                ; =0
100cd6504:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cd6508:     	tbz	w0, #0x0, 0x100cd651c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x391b7c>
100cd650c:     	mov	x0, x19
100cd6510:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cd6514:     	mov	w0, #0x2                ; =2
100cd6518:     	b	0x100cd6464 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x391ac4>
100cd651c:     	mov	x0, #0x7563             ; =30051
100cd6520:     	movk	x0, #0x7473, lsl #16
100cd6524:     	movk	x0, #0x6d6f, lsl #32
100cd6528:     	movk	x0, #0x6e49, lsl #48
100cd652c:     	add	x1, x21, #0x9fa
100cd6530:     	cmp	x20, x0
100cd6534:     	b.ne	0x100cd6550 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x391bb0>
100cd6538:     	cmp	x19, x1
100cd653c:     	b.ne	0x100cd6550 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x391bb0>
100cd6540:     	mov	x0, x19
100cd6544:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cd6548:     	mov	w0, #0x3                ; =3
100cd654c:     	b	0x100cd6464 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x391ac4>
100cd6550:     	mov	x2, x20
100cd6554:     	mov	x3, x19
100cd6558:     	mov	w4, #0x0                ; =0
100cd655c:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cd6560:     	mov	x20, x0
100cd6564:     	mov	x0, x19
100cd6568:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cd656c:     	tst	w20, #0x1
100cd6570:     	mov	w8, #0x3                ; =3
100cd6574:     	cinc	w0, w8, eq
100cd6578:     	b	0x100cd6464 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x391ac4>
