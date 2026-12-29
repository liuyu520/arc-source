// Exact string-reference candidates: [{"string": "Auto archived %d tabs", "string_address": "0x1039a8210", "adrp": "0x1018ca490", "add": "0x1018ca494", "function_start": "0x1018ca204", "function_end": "0x1018cb21c", "bytes": 4120}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
1018ca204:     	stp	x24, x23, [sp, #-0x40]!
1018ca208:     	stp	x22, x21, [sp, #0x10]
1018ca20c:     	stp	x20, x19, [sp, #0x20]
1018ca210:     	stp	x29, x30, [sp, #0x30]
1018ca214:     	add	x29, sp, #0x30
1018ca218:     	sub	sp, sp, #0x10
1018ca21c:     	mov	x0, #0x0                ; =0
1018ca220:     	bl	0x1018ca1ac <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8580c>
1018ca224:     	mov	x21, x0
1018ca228:     	ldur	x8, [x0, #-0x8]
1018ca22c:     	ldr	x8, [x8, #0x40]
1018ca230:     	mov	x9, x8
1018ca234:     	adrp	x16, 0x10415f000 <_xmlXPathRegisterNs+0x10415f000>
1018ca238:     	ldr	x16, [x16, #0x308]
1018ca23c:     	blr	x16
1018ca240:     	mov	x9, sp
1018ca244:     	add	x8, x8, #0xf
1018ca248:     	and	x8, x8, #0xfffffffffffffff0
1018ca24c:     	sub	x19, x9, x8
1018ca250:     	mov	sp, x19
1018ca254:     	mov	x0, x20
1018ca258:     	mov	x1, x19
1018ca25c:     	bl	0x1018c1878 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf7ced8>
1018ca260:     	mov	x0, x19
1018ca264:     	mov	x1, x21
1018ca268:     	bl	0x1035ae794 <_xmlXPathRegisterNs+0x1035ae794>
1018ca26c:     	mov	w8, w0
1018ca270:     	mov	x0, #0x0                ; =0
1018ca274:     	adrp	x9, 0x1018cb000 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf86660>
1018ca278:     	add	x9, x9, #0x21c
1018ca27c:     	adr	x10, 0x1018ca27c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf858dc>
1018ca280:     	ldrsw	x11, [x9, x8, lsl #2]
1018ca284:     	add	x10, x10, x11
1018ca288:     	mov	x1, #0x0                ; =0
1018ca28c:     	br	x10
1018ca290:     	mov	x0, x19
1018ca294:     	bl	0x1018c3f4c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf7f5ac>
1018ca298:     	b	0x1018ca2b8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf85918>
1018ca29c:     	mov	x0, #0x0                ; =0
1018ca2a0:     	bl	0x1035a316c <_xmlXPathRegisterNs+0x1035a316c>
1018ca2a4:     	mov	x1, x0
1018ca2a8:     	ldur	x8, [x0, #-0x8]
1018ca2ac:     	ldr	x8, [x8, #0x8]
1018ca2b0:     	mov	x0, x19
1018ca2b4:     	blr	x8
1018ca2b8:     	mov	x0, #0x0                ; =0
1018ca2bc:     	mov	x1, #0x0                ; =0
1018ca2c0:     	b	0x1018caf50 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf865b0>
1018ca2c4:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018ca2c8:     	add	x8, x8, #0xf0
1018ca2cc:     	sub	x20, x8, #0x20
1018ca2d0:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca2d4:     	add	x8, x8, #0x8c0
1018ca2d8:     	sub	x8, x8, #0x20
1018ca2dc:     	orr	x21, x8, #0x8000000000000000
1018ca2e0:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca2e4:     	ldr	x0, [x8, #0xc28]
1018ca2e8:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca2ec:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca2f0:     	mov	x29, x29
1018ca2f4:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca2f8:     	mov	x19, x0
1018ca2fc:     	mov	x8, #0x11               ; =17
1018ca300:     	movk	x8, #0xd000, lsl #48
1018ca304:     	str	x21, [sp, #-0x10]!
1018ca308:     	orr	x1, x20, #0x8000000000000000
1018ca30c:     	add	x7, x8, #0x3b
1018ca310:     	b	0x1018cad20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf86380>
1018ca314:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018ca318:     	add	x8, x8, #0x2b0
1018ca31c:     	sub	x8, x8, #0x20
1018ca320:     	orr	x20, x8, #0x8000000000000000
1018ca324:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca328:     	ldr	x0, [x8, #0xc28]
1018ca32c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca330:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca334:     	mov	x29, x29
1018ca338:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca33c:     	mov	x19, x0
1018ca340:     	mov	x8, #0x11               ; =17
1018ca344:     	movk	x8, #0xd000, lsl #48
1018ca348:     	str	x20, [sp, #-0x10]!
1018ca34c:     	mov	x0, #0x6f42             ; =28482
1018ca350:     	movk	x0, #0x6b6f, lsl #16
1018ca354:     	movk	x0, #0x616d, lsl #32
1018ca358:     	movk	x0, #0x6b72, lsl #48
1018ca35c:     	mov	x1, #0x6120             ; =24864
1018ca360:     	movk	x1, #0x6464, lsl #16
1018ca364:     	movk	x1, #0x6465, lsl #32
1018ca368:     	movk	x1, #0xee00, lsl #48
1018ca36c:     	add	x7, x8, #0x1a
1018ca370:     	b	0x1018caf1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8657c>
1018ca374:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018ca378:     	add	x8, x8, #0x480
1018ca37c:     	sub	x20, x8, #0x20
1018ca380:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018ca384:     	add	x8, x8, #0x4c0
1018ca388:     	sub	x8, x8, #0x20
1018ca38c:     	orr	x21, x8, #0x8000000000000000
1018ca390:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca394:     	ldr	x0, [x8, #0xc28]
1018ca398:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca39c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca3a0:     	mov	x29, x29
1018ca3a4:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca3a8:     	mov	x19, x0
1018ca3ac:     	mov	x8, #0x11               ; =17
1018ca3b0:     	movk	x8, #0xd000, lsl #48
1018ca3b4:     	str	x21, [sp, #-0x10]!
1018ca3b8:     	add	x0, x8, #0x25
1018ca3bc:     	orr	x1, x20, #0x8000000000000000
1018ca3c0:     	add	x7, x8, #0x38
1018ca3c4:     	b	0x1018caf1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8657c>
1018ca3c8:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018ca3cc:     	add	x8, x8, #0x590
1018ca3d0:     	sub	x20, x8, #0x20
1018ca3d4:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018ca3d8:     	add	x8, x8, #0x5b0
1018ca3dc:     	sub	x8, x8, #0x20
1018ca3e0:     	orr	x21, x8, #0x8000000000000000
1018ca3e4:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca3e8:     	ldr	x0, [x8, #0xc28]
1018ca3ec:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca3f0:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca3f4:     	mov	x29, x29
1018ca3f8:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca3fc:     	mov	x19, x0
1018ca400:     	mov	x8, #0x11               ; =17
1018ca404:     	movk	x8, #0xd000, lsl #48
1018ca408:     	str	x21, [sp, #-0x10]!
1018ca40c:     	orr	x0, x8, #0xe
1018ca410:     	orr	x1, x20, #0x8000000000000000
1018ca414:     	add	x7, x8, #0x31
1018ca418:     	b	0x1018caf1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8657c>
1018ca41c:     	ldp	x0, x1, [x19]
1018ca420:     	b	0x1018caf50 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf865b0>
1018ca424:     	mov	x0, x19
1018ca428:     	bl	0x1018c3f4c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf7f5ac>
1018ca42c:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca430:     	add	x8, x8, #0xa30
1018ca434:     	sub	x8, x8, #0x20
1018ca438:     	orr	x20, x8, #0x8000000000000000
1018ca43c:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca440:     	ldr	x0, [x8, #0xc28]
1018ca444:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca448:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca44c:     	mov	x29, x29
1018ca450:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca454:     	mov	x19, x0
1018ca458:     	mov	x8, #0x11               ; =17
1018ca45c:     	movk	x8, #0xd000, lsl #48
1018ca460:     	str	x20, [sp, #-0x10]!
1018ca464:     	mov	x0, #0x654e             ; =25934
1018ca468:     	movk	x0, #0x2077, lsl #16
1018ca46c:     	movk	x0, #0x6154, lsl #32
1018ca470:     	movk	x0, #0x2062, lsl #48
1018ca474:     	mov	x1, #0x7243             ; =29251
1018ca478:     	movk	x1, #0x6165, lsl #16
1018ca47c:     	movk	x1, #0x6574, lsl #32
1018ca480:     	movk	x1, #0xef64, lsl #48
1018ca484:     	add	x7, x8, #0x3b
1018ca488:     	b	0x1018caf1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8657c>
1018ca48c:     	ldr	x22, [x19]
1018ca490:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018ca494:     	add	x8, x8, #0x210
1018ca498:     	sub	x20, x8, #0x20
1018ca49c:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018ca4a0:     	add	x8, x8, #0x230
1018ca4a4:     	sub	x8, x8, #0x20
1018ca4a8:     	orr	x21, x8, #0x8000000000000000
1018ca4ac:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca4b0:     	ldr	x0, [x8, #0xc28]
1018ca4b4:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca4b8:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca4bc:     	mov	x29, x29
1018ca4c0:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca4c4:     	mov	x19, x0
1018ca4c8:     	mov	x8, #0x11               ; =17
1018ca4cc:     	movk	x8, #0xd000, lsl #48
1018ca4d0:     	str	x21, [sp, #-0x10]!
1018ca4d4:     	orr	x0, x8, #0x4
1018ca4d8:     	orr	x1, x20, #0x8000000000000000
1018ca4dc:     	add	x7, x8, #0x18
1018ca4e0:     	mov	x2, #0x0                ; =0
1018ca4e4:     	mov	x3, #0x0                ; =0
1018ca4e8:     	mov	x4, x19
1018ca4ec:     	mov	x5, #0x0                ; =0
1018ca4f0:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018ca4f4:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018ca4f8:     	add	sp, sp, #0x10
1018ca4fc:     	mov	x20, x0
1018ca500:     	mov	x21, x1
1018ca504:     	mov	x0, x19
1018ca508:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018ca50c:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018ca510:     	add	x0, x0, #0x580
1018ca514:     	adrp	x1, 0x10373d000 <_xmlXPathRegisterNs+0x10373d000>
1018ca518:     	add	x1, x1, #0x1f0
1018ca51c:     	bl	0x100005134 <__text+0x1ffc>
1018ca520:     	mov	w1, #0x48               ; =72
1018ca524:     	mov	w2, #0x7                ; =7
1018ca528:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018ca52c:     	mov	x2, x0
1018ca530:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018ca534:     	ldr	q0, [x8, #0xf20]
1018ca538:     	adrp	x8, 0x104165000 <_xmlXPathRegisterNs+0x104165000>
1018ca53c:     	ldr	x8, [x8, #0x4c0]
1018ca540:     	str	q0, [x0, #0x10]
1018ca544:     	adrp	x9, 0x104165000 <_xmlXPathRegisterNs+0x104165000>
1018ca548:     	ldr	x9, [x9, #0x528]
1018ca54c:     	stp	x8, x9, [x0, #0x38]
1018ca550:     	str	x22, [x0, #0x20]
1018ca554:     	mov	x0, x20
1018ca558:     	mov	x1, x21
1018ca55c:     	b	0x1018caa80 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf860e0>
1018ca560:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018ca564:     	add	x8, x8, #0x330
1018ca568:     	sub	x8, x8, #0x20
1018ca56c:     	orr	x20, x8, #0x8000000000000000
1018ca570:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca574:     	ldr	x0, [x8, #0xc28]
1018ca578:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca57c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca580:     	mov	x29, x29
1018ca584:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca588:     	mov	x19, x0
1018ca58c:     	mov	x8, #0x11               ; =17
1018ca590:     	movk	x8, #0xd000, lsl #48
1018ca594:     	str	x20, [sp, #-0x10]!
1018ca598:     	mov	x0, #0x7241             ; =29249
1018ca59c:     	movk	x0, #0x6863, lsl #16
1018ca5a0:     	movk	x0, #0x7669, lsl #32
1018ca5a4:     	movk	x0, #0x2065, lsl #48
1018ca5a8:     	mov	x1, #0x6c43             ; =27715
1018ca5ac:     	movk	x1, #0x6165, lsl #16
1018ca5b0:     	movk	x1, #0x6572, lsl #32
1018ca5b4:     	movk	x1, #0xef64, lsl #48
1018ca5b8:     	add	x7, x8, #0x19
1018ca5bc:     	b	0x1018caf1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8657c>
1018ca5c0:     	ldr	x20, [x19, #0x8]
1018ca5c4:     	ldp	x0, x21, [x19, #0x20]
1018ca5c8:     	ldr	x19, [x19, #0x30]
1018ca5cc:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018ca5d0:     	mov	x0, x20
1018ca5d4:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018ca5d8:     	mov	x8, #-0x2000000000000000 ; =-2305843009213693952
1018ca5dc:     	stp	xzr, x8, [x29, #-0x40]
1018ca5e0:     	sub	x20, x29, #0x40
1018ca5e4:     	mov	w0, #0x11               ; =17
1018ca5e8:     	bl	0x1035a9fac <_xmlXPathRegisterNs+0x1035a9fac>
1018ca5ec:     	ldur	x0, [x29, #-0x38]
1018ca5f0:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018ca5f4:     	mov	x8, #0x7250             ; =29264
1018ca5f8:     	movk	x8, #0x7365, lsl #16
1018ca5fc:     	movk	x8, #0x2073, lsl #32
1018ca600:     	movk	x8, #0x6741, lsl #48
1018ca604:     	mov	x9, #0x6961             ; =26977
1018ca608:     	movk	x9, #0x206e, lsl #16
1018ca60c:     	movk	x9, #0x6f74, lsl #32
1018ca610:     	movk	x9, #0xef20, lsl #48
1018ca614:     	stp	x8, x9, [x29, #-0x40]
1018ca618:     	mov	x0, x21
1018ca61c:     	mov	x1, x19
1018ca620:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018ca624:     	mov	x0, x19
1018ca628:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018ca62c:     	ldp	x19, x20, [x29, #-0x40]
1018ca630:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca634:     	add	x8, x8, #0x860
1018ca638:     	sub	x8, x8, #0x20
1018ca63c:     	orr	x22, x8, #0x8000000000000000
1018ca640:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca644:     	ldr	x0, [x8, #0xc28]
1018ca648:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca64c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca650:     	mov	x29, x29
1018ca654:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca658:     	mov	x21, x0
1018ca65c:     	mov	w8, #0x48               ; =72
1018ca660:     	mov	x9, #0x11               ; =17
1018ca664:     	movk	x9, #0xd000, lsl #48
1018ca668:     	str	x22, [sp, #-0x10]!
1018ca66c:     	orr	x7, x9, x8
1018ca670:     	b	0x1018cac84 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf862e4>
1018ca674:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca678:     	add	x8, x8, #0xa00
1018ca67c:     	sub	x8, x8, #0x20
1018ca680:     	orr	x21, x8, #0x8000000000000000
1018ca684:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca688:     	ldr	x0, [x8, #0xc28]
1018ca68c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca690:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca694:     	mov	x29, x29
1018ca698:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca69c:     	mov	x20, x0
1018ca6a0:     	mov	x8, #0x11               ; =17
1018ca6a4:     	movk	x8, #0xd000, lsl #48
1018ca6a8:     	str	x21, [sp, #-0x10]!
1018ca6ac:     	mov	x0, #0x6f43             ; =28483
1018ca6b0:     	movk	x0, #0x6970, lsl #16
1018ca6b4:     	movk	x0, #0x6465, lsl #32
1018ca6b8:     	movk	x0, #0x6620, lsl #48
1018ca6bc:     	mov	x1, #0x6c69             ; =27753
1018ca6c0:     	movk	x1, #0x65, lsl #16
1018ca6c4:     	movk	x1, #0xeb00, lsl #48
1018ca6c8:     	add	x7, x8, #0x10
1018ca6cc:     	mov	x2, #0x0                ; =0
1018ca6d0:     	mov	x3, #0x0                ; =0
1018ca6d4:     	mov	x4, x20
1018ca6d8:     	mov	x5, #0x0                ; =0
1018ca6dc:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018ca6e0:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018ca6e4:     	add	sp, sp, #0x10
1018ca6e8:     	mov	x21, x0
1018ca6ec:     	mov	x22, x1
1018ca6f0:     	mov	x0, x20
1018ca6f4:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018ca6f8:     	mov	x0, #0x0                ; =0
1018ca6fc:     	bl	0x1035a316c <_xmlXPathRegisterNs+0x1035a316c>
1018ca700:     	mov	x1, x0
1018ca704:     	ldur	x8, [x0, #-0x8]
1018ca708:     	ldr	x8, [x8, #0x8]
1018ca70c:     	mov	x0, x19
1018ca710:     	blr	x8
1018ca714:     	mov	x1, x22
1018ca718:     	mov	x0, x21
1018ca71c:     	b	0x1018caf50 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf865b0>
1018ca720:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018ca724:     	add	x8, x8, #0x920
1018ca728:     	sub	x20, x8, #0x20
1018ca72c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018ca730:     	add	x8, x8, #0x960
1018ca734:     	sub	x8, x8, #0x20
1018ca738:     	orr	x21, x8, #0x8000000000000000
1018ca73c:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca740:     	ldr	x0, [x8, #0xc28]
1018ca744:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca748:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca74c:     	mov	x29, x29
1018ca750:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca754:     	mov	x19, x0
1018ca758:     	mov	w8, #0x24               ; =36
1018ca75c:     	mov	x9, #0x12               ; =18
1018ca760:     	movk	x9, #0x1000, lsl #48
1018ca764:     	mov	x10, #0x11              ; =17
1018ca768:     	movk	x10, #0xd000, lsl #48
1018ca76c:     	str	x21, [sp, #-0x10]!
1018ca770:     	orr	x0, x9, x8
1018ca774:     	orr	x1, x20, #0x8000000000000000
1018ca778:     	add	x7, x10, #0x2f
1018ca77c:     	b	0x1018caf1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8657c>
1018ca780:     	ldp	x22, x23, [x19]
1018ca784:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca788:     	add	x8, x8, #0x2b0
1018ca78c:     	sub	x20, x8, #0x20
1018ca790:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca794:     	add	x8, x8, #0x2d0
1018ca798:     	sub	x8, x8, #0x20
1018ca79c:     	orr	x21, x8, #0x8000000000000000
1018ca7a0:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca7a4:     	ldr	x0, [x8, #0xc28]
1018ca7a8:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca7ac:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca7b0:     	mov	x29, x29
1018ca7b4:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca7b8:     	mov	x19, x0
1018ca7bc:     	mov	x8, #0x11               ; =17
1018ca7c0:     	movk	x8, #0xd000, lsl #48
1018ca7c4:     	str	x21, [sp, #-0x10]!
1018ca7c8:     	orr	x1, x20, #0x8000000000000000
1018ca7cc:     	add	x7, x8, #0x29
1018ca7d0:     	mov	x0, #0x12               ; =18
1018ca7d4:     	movk	x0, #0x1000, lsl #48
1018ca7d8:     	b	0x1018caa00 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf86060>
1018ca7dc:     	mov	x0, x19
1018ca7e0:     	bl	0x1018c3f4c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf7f5ac>
1018ca7e4:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca7e8:     	add	x8, x8, #0x7e0
1018ca7ec:     	sub	x20, x8, #0x20
1018ca7f0:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018ca7f4:     	add	x8, x8, #0x1e0
1018ca7f8:     	sub	x8, x8, #0x20
1018ca7fc:     	orr	x21, x8, #0x8000000000000000
1018ca800:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca804:     	ldr	x0, [x8, #0xc28]
1018ca808:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca80c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca810:     	mov	x29, x29
1018ca814:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca818:     	mov	x19, x0
1018ca81c:     	mov	x8, #0x11               ; =17
1018ca820:     	movk	x8, #0xd000, lsl #48
1018ca824:     	str	x21, [sp, #-0x10]!
1018ca828:     	add	x0, x8, #0x11
1018ca82c:     	orr	x1, x20, #0x8000000000000000
1018ca830:     	add	x7, x8, #0x18
1018ca834:     	b	0x1018caf1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8657c>
1018ca838:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018ca83c:     	add	x8, x8, #0x810
1018ca840:     	sub	x20, x8, #0x20
1018ca844:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca848:     	add	x8, x8, #0x910
1018ca84c:     	sub	x8, x8, #0x20
1018ca850:     	orr	x21, x8, #0x8000000000000000
1018ca854:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca858:     	ldr	x0, [x8, #0xc28]
1018ca85c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca860:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca864:     	mov	x29, x29
1018ca868:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca86c:     	mov	x19, x0
1018ca870:     	mov	x8, #0x11               ; =17
1018ca874:     	movk	x8, #0xd000, lsl #48
1018ca878:     	str	x21, [sp, #-0x10]!
1018ca87c:     	add	x0, x8, #0x25
1018ca880:     	orr	x1, x20, #0x8000000000000000
1018ca884:     	add	x7, x8, #0x35
1018ca888:     	b	0x1018caf1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8657c>
1018ca88c:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca890:     	add	x8, x8, #0x180
1018ca894:     	sub	x20, x8, #0x20
1018ca898:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca89c:     	add	x8, x8, #0x1a0
1018ca8a0:     	sub	x8, x8, #0x20
1018ca8a4:     	orr	x21, x8, #0x8000000000000000
1018ca8a8:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca8ac:     	ldr	x0, [x8, #0xc28]
1018ca8b0:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca8b4:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca8b8:     	mov	x29, x29
1018ca8bc:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca8c0:     	mov	x19, x0
1018ca8c4:     	mov	x8, #0x11               ; =17
1018ca8c8:     	movk	x8, #0xd000, lsl #48
1018ca8cc:     	mov	w9, #0x26               ; =38
1018ca8d0:     	str	x21, [sp, #-0x10]!
1018ca8d4:     	orr	x0, x8, #0x2
1018ca8d8:     	b	0x1018cadf8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf86458>
1018ca8dc:     	ldp	x22, x23, [x19]
1018ca8e0:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca8e4:     	add	x8, x8, #0x9b0
1018ca8e8:     	sub	x20, x8, #0x20
1018ca8ec:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca8f0:     	add	x8, x8, #0x2d0
1018ca8f4:     	sub	x8, x8, #0x20
1018ca8f8:     	orr	x21, x8, #0x8000000000000000
1018ca8fc:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca900:     	ldr	x0, [x8, #0xc28]
1018ca904:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca908:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca90c:     	mov	x29, x29
1018ca910:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca914:     	mov	x19, x0
1018ca918:     	mov	x8, #0x12               ; =18
1018ca91c:     	movk	x8, #0x1000, lsl #48
1018ca920:     	mov	x9, #0x11               ; =17
1018ca924:     	movk	x9, #0xd000, lsl #48
1018ca928:     	str	x21, [sp, #-0x10]!
1018ca92c:     	add	x0, x8, #0x3
1018ca930:     	orr	x1, x20, #0x8000000000000000
1018ca934:     	add	x7, x9, #0x29
1018ca938:     	b	0x1018caa00 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf86060>
1018ca93c:     	ldp	x22, x23, [x19]
1018ca940:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca944:     	add	x8, x8, #0x250
1018ca948:     	sub	x20, x8, #0x20
1018ca94c:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca950:     	add	x8, x8, #0x270
1018ca954:     	sub	x8, x8, #0x20
1018ca958:     	orr	x21, x8, #0x8000000000000000
1018ca95c:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca960:     	ldr	x0, [x8, #0xc28]
1018ca964:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca968:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca96c:     	mov	x29, x29
1018ca970:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca974:     	mov	x19, x0
1018ca978:     	mov	x8, #0x12               ; =18
1018ca97c:     	movk	x8, #0x1000, lsl #48
1018ca980:     	mov	w9, #0x2c               ; =44
1018ca984:     	mov	x10, #0x11              ; =17
1018ca988:     	movk	x10, #0xd000, lsl #48
1018ca98c:     	str	x21, [sp, #-0x10]!
1018ca990:     	orr	x0, x8, #0x4
1018ca994:     	orr	x1, x20, #0x8000000000000000
1018ca998:     	orr	x7, x10, x9
1018ca99c:     	b	0x1018caa00 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf86060>
1018ca9a0:     	ldp	x22, x23, [x19]
1018ca9a4:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca9a8:     	add	x8, x8, #0x1e0
1018ca9ac:     	sub	x20, x8, #0x20
1018ca9b0:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018ca9b4:     	add	x8, x8, #0x200
1018ca9b8:     	sub	x8, x8, #0x20
1018ca9bc:     	orr	x21, x8, #0x8000000000000000
1018ca9c0:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018ca9c4:     	ldr	x0, [x8, #0xc28]
1018ca9c8:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018ca9cc:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018ca9d0:     	mov	x29, x29
1018ca9d4:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018ca9d8:     	mov	x19, x0
1018ca9dc:     	mov	w8, #0x9                ; =9
1018ca9e0:     	mov	x9, #0x12               ; =18
1018ca9e4:     	movk	x9, #0x1000, lsl #48
1018ca9e8:     	mov	x10, #0x11              ; =17
1018ca9ec:     	movk	x10, #0xd000, lsl #48
1018ca9f0:     	str	x21, [sp, #-0x10]!
1018ca9f4:     	orr	x0, x9, x8
1018ca9f8:     	orr	x1, x20, #0x8000000000000000
1018ca9fc:     	add	x7, x10, #0x30
1018caa00:     	mov	x2, #0x0                ; =0
1018caa04:     	mov	x3, #0x0                ; =0
1018caa08:     	mov	x4, x19
1018caa0c:     	mov	x5, #0x0                ; =0
1018caa10:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018caa14:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018caa18:     	add	sp, sp, #0x10
1018caa1c:     	mov	x20, x0
1018caa20:     	mov	x21, x1
1018caa24:     	mov	x0, x19
1018caa28:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018caa2c:     	adrp	x0, 0x104570000 <_xmlXPathRegisterNs+0x104570000>
1018caa30:     	add	x0, x0, #0x580
1018caa34:     	adrp	x1, 0x10373d000 <_xmlXPathRegisterNs+0x10373d000>
1018caa38:     	add	x1, x1, #0x1f0
1018caa3c:     	bl	0x100005134 <__text+0x1ffc>
1018caa40:     	mov	w1, #0x48               ; =72
1018caa44:     	mov	w2, #0x7                ; =7
1018caa48:     	bl	0x1035ae548 <_xmlXPathRegisterNs+0x1035ae548>
1018caa4c:     	mov	x19, x0
1018caa50:     	adrp	x8, 0x103614000 <_xmlXPathRegisterNs+0x103614000>
1018caa54:     	ldr	q0, [x8, #0xf20]
1018caa58:     	str	q0, [x0, #0x10]
1018caa5c:     	adrp	x8, 0x104164000 <_xmlXPathRegisterNs+0x104164000>
1018caa60:     	ldr	x8, [x8, #0xe78]
1018caa64:     	str	x8, [x0, #0x38]
1018caa68:     	bl	0x1018c8f28 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf84588>
1018caa6c:     	str	x0, [x19, #0x40]
1018caa70:     	stp	x22, x23, [x19, #0x20]
1018caa74:     	mov	x0, x20
1018caa78:     	mov	x1, x21
1018caa7c:     	mov	x2, x19
1018caa80:     	bl	0x1035a7b10 <_xmlXPathRegisterNs+0x1035a7b10>
1018caa84:     	mov	x19, x0
1018caa88:     	mov	x20, x1
1018caa8c:     	mov	x0, x21
1018caa90:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018caa94:     	mov	x1, x20
1018caa98:     	mov	x0, x19
1018caa9c:     	b	0x1018caf50 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf865b0>
1018caaa0:     	ldp	x0, x21, [x19, #0x8]
1018caaa4:     	ldr	x19, [x19, #0x18]
1018caaa8:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018caaac:     	mov	x8, #-0x2000000000000000 ; =-2305843009213693952
1018caab0:     	stp	xzr, x8, [x29, #-0x40]
1018caab4:     	sub	x20, x29, #0x40
1018caab8:     	mov	w0, #0x15               ; =21
1018caabc:     	bl	0x1035a9fac <_xmlXPathRegisterNs+0x1035a9fac>
1018caac0:     	ldur	x0, [x29, #-0x38]
1018caac4:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018caac8:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018caacc:     	add	x8, x8, #0x1c0
1018caad0:     	sub	x8, x8, #0x20
1018caad4:     	orr	x8, x8, #0x8000000000000000
1018caad8:     	mov	x22, #0x11              ; =17
1018caadc:     	movk	x22, #0xd000, lsl #48
1018caae0:     	orr	x9, x22, #0x2
1018caae4:     	stp	x9, x8, [x29, #-0x40]
1018caae8:     	mov	x0, x21
1018caaec:     	mov	x1, x19
1018caaf0:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018caaf4:     	mov	x0, x19
1018caaf8:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018caafc:     	ldp	x19, x20, [x29, #-0x40]
1018cab00:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018cab04:     	add	x8, x8, #0x960
1018cab08:     	sub	x8, x8, #0x20
1018cab0c:     	orr	x23, x8, #0x8000000000000000
1018cab10:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018cab14:     	ldr	x0, [x8, #0xc28]
1018cab18:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018cab1c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018cab20:     	mov	x29, x29
1018cab24:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018cab28:     	mov	x21, x0
1018cab2c:     	str	x23, [sp, #-0x10]!
1018cab30:     	add	x7, x22, #0x34
1018cab34:     	b	0x1018cac84 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf862e4>
1018cab38:     	mov	x0, x19
1018cab3c:     	bl	0x1018c3f4c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf7f5ac>
1018cab40:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018cab44:     	add	x8, x8, #0xc0
1018cab48:     	sub	x20, x8, #0x20
1018cab4c:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018cab50:     	add	x8, x8, #0x9d0
1018cab54:     	sub	x8, x8, #0x20
1018cab58:     	orr	x21, x8, #0x8000000000000000
1018cab5c:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018cab60:     	ldr	x0, [x8, #0xc28]
1018cab64:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018cab68:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018cab6c:     	mov	x29, x29
1018cab70:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018cab74:     	mov	x19, x0
1018cab78:     	mov	x8, #0x11               ; =17
1018cab7c:     	movk	x8, #0xd000, lsl #48
1018cab80:     	str	x21, [sp, #-0x10]!
1018cab84:     	orr	x1, x20, #0x8000000000000000
1018cab88:     	add	x7, x8, #0x1c
1018cab8c:     	b	0x1018cad20 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf86380>
1018cab90:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018cab94:     	add	x8, x8, #0x260
1018cab98:     	sub	x20, x8, #0x20
1018cab9c:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018caba0:     	add	x8, x8, #0x280
1018caba4:     	sub	x8, x8, #0x20
1018caba8:     	orr	x21, x8, #0x8000000000000000
1018cabac:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018cabb0:     	ldr	x0, [x8, #0xc28]
1018cabb4:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018cabb8:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018cabbc:     	mov	x29, x29
1018cabc0:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018cabc4:     	mov	x19, x0
1018cabc8:     	mov	x8, #0x11               ; =17
1018cabcc:     	movk	x8, #0xd000, lsl #48
1018cabd0:     	sub	x0, x8, #0x1
1018cabd4:     	str	x21, [sp, #-0x10]!
1018cabd8:     	orr	x1, x20, #0x8000000000000000
1018cabdc:     	add	x7, x8, #0x1c
1018cabe0:     	b	0x1018caf1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8657c>
1018cabe4:     	ldp	x0, x21, [x19, #0x8]
1018cabe8:     	ldr	x19, [x19, #0x18]
1018cabec:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018cabf0:     	mov	x8, #-0x2000000000000000 ; =-2305843009213693952
1018cabf4:     	stp	xzr, x8, [x29, #-0x40]
1018cabf8:     	sub	x20, x29, #0x40
1018cabfc:     	mov	w0, #0x13               ; =19
1018cac00:     	bl	0x1035a9fac <_xmlXPathRegisterNs+0x1035a9fac>
1018cac04:     	ldur	x0, [x29, #-0x38]
1018cac08:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018cac0c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018cac10:     	add	x8, x8, #0x260
1018cac14:     	sub	x8, x8, #0x20
1018cac18:     	orr	x8, x8, #0x8000000000000000
1018cac1c:     	mov	x22, #0x11              ; =17
1018cac20:     	movk	x22, #0xd000, lsl #48
1018cac24:     	sub	x9, x22, #0x1
1018cac28:     	stp	x9, x8, [x29, #-0x40]
1018cac2c:     	mov	x0, x21
1018cac30:     	mov	x1, x19
1018cac34:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018cac38:     	mov	x0, x19
1018cac3c:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018cac40:     	mov	w0, #0x2e               ; =46
1018cac44:     	mov	x1, #-0x1f00000000000000 ; =-2233785415175766016
1018cac48:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018cac4c:     	ldp	x19, x20, [x29, #-0x40]
1018cac50:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018cac54:     	add	x8, x8, #0x2e0
1018cac58:     	sub	x8, x8, #0x20
1018cac5c:     	orr	x23, x8, #0x8000000000000000
1018cac60:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018cac64:     	ldr	x0, [x8, #0xc28]
1018cac68:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018cac6c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018cac70:     	mov	x29, x29
1018cac74:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018cac78:     	mov	x21, x0
1018cac7c:     	str	x23, [sp, #-0x10]!
1018cac80:     	add	x7, x22, #0x31
1018cac84:     	mov	x0, x19
1018cac88:     	mov	x1, x20
1018cac8c:     	mov	x2, #0x0                ; =0
1018cac90:     	mov	x3, #0x0                ; =0
1018cac94:     	mov	x4, x21
1018cac98:     	mov	x5, #0x0                ; =0
1018cac9c:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018caca0:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018caca4:     	add	sp, sp, #0x10
1018caca8:     	mov	x19, x0
1018cacac:     	mov	x22, x1
1018cacb0:     	mov	x0, x20
1018cacb4:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018cacb8:     	mov	x0, x21
1018cacbc:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018cacc0:     	mov	x1, x22
1018cacc4:     	mov	x0, x19
1018cacc8:     	b	0x1018caf50 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf865b0>
1018caccc:     	mov	x0, x19
1018cacd0:     	bl	0x1018c3f4c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf7f5ac>
1018cacd4:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018cacd8:     	add	x8, x8, #0x130
1018cacdc:     	sub	x20, x8, #0x20
1018cace0:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018cace4:     	add	x8, x8, #0x150
1018cace8:     	sub	x8, x8, #0x20
1018cacec:     	orr	x21, x8, #0x8000000000000000
1018cacf0:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018cacf4:     	ldr	x0, [x8, #0xc28]
1018cacf8:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018cacfc:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018cad00:     	mov	x29, x29
1018cad04:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018cad08:     	mov	x19, x0
1018cad0c:     	mov	x8, #0x11               ; =17
1018cad10:     	movk	x8, #0xd000, lsl #48
1018cad14:     	str	x21, [sp, #-0x10]!
1018cad18:     	orr	x1, x20, #0x8000000000000000
1018cad1c:     	add	x7, x8, #0x17
1018cad20:     	mov	x0, #0x11               ; =17
1018cad24:     	movk	x0, #0xd000, lsl #48
1018cad28:     	b	0x1018caf1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8657c>
1018cad2c:     	ldrb	w21, [x19]
1018cad30:     	ldr	x0, [x19, #0x8]
1018cad34:     	ldr	x20, [x0, #0x10]
1018cad38:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
1018cad3c:     	cmp	w21, #0x1
1018cad40:     	b.ne	0x1018caf68 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf865c8>
1018cad44:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018cad48:     	ldr	x0, [x8, #0xc28]
1018cad4c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018cad50:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018cad54:     	mov	x29, x29
1018cad58:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018cad5c:     	mov	x19, x0
1018cad60:     	cmp	x20, #0x2
1018cad64:     	b.lo	0x1018cb034 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf86694>
1018cad68:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018cad6c:     	add	x8, x8, #0x690
1018cad70:     	adrp	x9, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018cad74:     	add	x9, x9, #0x6c0
1018cad78:     	sub	x8, x8, #0x20
1018cad7c:     	sub	x9, x9, #0x20
1018cad80:     	orr	x9, x9, #0x8000000000000000
1018cad84:     	mov	w10, #0x65              ; =101
1018cad88:     	mov	x11, #0x12              ; =18
1018cad8c:     	movk	x11, #0x1000, lsl #48
1018cad90:     	mov	x12, #0x11              ; =17
1018cad94:     	movk	x12, #0xd000, lsl #48
1018cad98:     	str	x9, [sp, #-0x10]!
1018cad9c:     	add	x0, x12, #0x12
1018cada0:     	orr	x1, x8, #0x8000000000000000
1018cada4:     	orr	x7, x11, x10
1018cada8:     	b	0x1018cb0c4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf86724>
1018cadac:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018cadb0:     	add	x8, x8, #0x140
1018cadb4:     	sub	x20, x8, #0x20
1018cadb8:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018cadbc:     	add	x8, x8, #0x180
1018cadc0:     	sub	x8, x8, #0x20
1018cadc4:     	orr	x21, x8, #0x8000000000000000
1018cadc8:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018cadcc:     	ldr	x0, [x8, #0xc28]
1018cadd0:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018cadd4:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018cadd8:     	mov	x29, x29
1018caddc:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018cade0:     	mov	x19, x0
1018cade4:     	mov	x8, #0x11               ; =17
1018cade8:     	movk	x8, #0xd000, lsl #48
1018cadec:     	mov	w9, #0x28               ; =40
1018cadf0:     	str	x21, [sp, #-0x10]!
1018cadf4:     	add	x0, x8, #0x21
1018cadf8:     	orr	x1, x20, #0x8000000000000000
1018cadfc:     	orr	x7, x8, x9
1018cae00:     	b	0x1018caf1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8657c>
1018cae04:     	ldr	x21, [x19, #0x8]
1018cae08:     	cmp	x21, #0x1
1018cae0c:     	b.gt	0x1018cafd0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf86630>
1018cae10:     	cbz	x21, 0x1018cb17c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf867dc>
1018cae14:     	cmp	x21, #0x1
1018cae18:     	b.ne	0x1018cb0fc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8675c>
1018cae1c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018cae20:     	add	x8, x8, #0x7e0
1018cae24:     	sub	x20, x8, #0x20
1018cae28:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018cae2c:     	add	x8, x8, #0x830
1018cae30:     	sub	x8, x8, #0x20
1018cae34:     	orr	x21, x8, #0x8000000000000000
1018cae38:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018cae3c:     	ldr	x0, [x8, #0xc28]
1018cae40:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018cae44:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018cae48:     	mov	x29, x29
1018cae4c:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018cae50:     	mov	x19, x0
1018cae54:     	mov	x8, #0x12               ; =18
1018cae58:     	movk	x8, #0x1000, lsl #48
1018cae5c:     	mov	x9, #0x11               ; =17
1018cae60:     	movk	x9, #0xd000, lsl #48
1018cae64:     	str	x21, [sp, #-0x10]!
1018cae68:     	add	x0, x8, #0x36
1018cae6c:     	orr	x1, x20, #0x8000000000000000
1018cae70:     	add	x7, x9, #0x13
1018cae74:     	b	0x1018caf1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8657c>
1018cae78:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018cae7c:     	add	x8, x8, #0x510
1018cae80:     	sub	x20, x8, #0x20
1018cae84:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018cae88:     	add	x8, x8, #0x540
1018cae8c:     	sub	x8, x8, #0x20
1018cae90:     	orr	x21, x8, #0x8000000000000000
1018cae94:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018cae98:     	ldr	x0, [x8, #0xc28]
1018cae9c:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018caea0:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018caea4:     	mov	x29, x29
1018caea8:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018caeac:     	mov	x19, x0
1018caeb0:     	mov	x8, #0x11               ; =17
1018caeb4:     	movk	x8, #0xd000, lsl #48
1018caeb8:     	str	x21, [sp, #-0x10]!
1018caebc:     	add	x0, x8, #0x1d
1018caec0:     	orr	x1, x20, #0x8000000000000000
1018caec4:     	add	x7, x8, #0x3c
1018caec8:     	b	0x1018caf1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8657c>
1018caecc:     	adrp	x8, 0x1039a8000 <_xmlXPathRegisterNs+0x1039a8000>
1018caed0:     	add	x8, x8, #0x2e0
1018caed4:     	sub	x20, x8, #0x20
1018caed8:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018caedc:     	add	x8, x8, #0x810
1018caee0:     	sub	x8, x8, #0x20
1018caee4:     	orr	x21, x8, #0x8000000000000000
1018caee8:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018caeec:     	ldr	x0, [x8, #0xc28]
1018caef0:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018caef4:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018caef8:     	mov	x29, x29
1018caefc:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018caf00:     	mov	x19, x0
1018caf04:     	mov	x8, #0x11               ; =17
1018caf08:     	movk	x8, #0xd000, lsl #48
1018caf0c:     	str	x21, [sp, #-0x10]!
1018caf10:     	orr	x0, x8, #0xc
1018caf14:     	orr	x1, x20, #0x8000000000000000
1018caf18:     	add	x7, x8, #0x34
1018caf1c:     	mov	x2, #0x0                ; =0
1018caf20:     	mov	x3, #0x0                ; =0
1018caf24:     	mov	x4, x19
1018caf28:     	mov	x5, #0x0                ; =0
1018caf2c:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018caf30:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018caf34:     	add	sp, sp, #0x10
1018caf38:     	mov	x20, x0
1018caf3c:     	mov	x21, x1
1018caf40:     	mov	x0, x19
1018caf44:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018caf48:     	mov	x1, x21
1018caf4c:     	mov	x0, x20
1018caf50:     	sub	sp, x29, #0x30
1018caf54:     	ldp	x29, x30, [sp, #0x30]
1018caf58:     	ldp	x20, x19, [sp, #0x20]
1018caf5c:     	ldp	x22, x21, [sp, #0x10]
1018caf60:     	ldp	x24, x23, [sp], #0x40
1018caf64:     	ret
1018caf68:     	cmp	x20, #0x2
1018caf6c:     	b.lo	0x1018cb074 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf866d4>
1018caf70:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018caf74:     	add	x8, x8, #0x5b0
1018caf78:     	sub	x8, x8, #0x20
1018caf7c:     	orr	x20, x8, #0x8000000000000000
1018caf80:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018caf84:     	ldr	x0, [x8, #0xc28]
1018caf88:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018caf8c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018caf90:     	mov	x29, x29
1018caf94:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018caf98:     	mov	x19, x0
1018caf9c:     	mov	w8, #0x2a               ; =42
1018cafa0:     	mov	x9, #0x11               ; =17
1018cafa4:     	movk	x9, #0xd000, lsl #48
1018cafa8:     	str	x20, [sp, #-0x10]!
1018cafac:     	mov	x0, #0x6f43             ; =28483
1018cafb0:     	movk	x0, #0x6970, lsl #16
1018cafb4:     	movk	x0, #0x6465, lsl #32
1018cafb8:     	movk	x0, #0x5520, lsl #48
1018cafbc:     	mov	x1, #0x4c52             ; =19538
1018cafc0:     	movk	x1, #0x73, lsl #16
1018cafc4:     	movk	x1, #0xeb00, lsl #48
1018cafc8:     	orr	x7, x9, x8
1018cafcc:     	b	0x1018cb0c4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf86724>
1018cafd0:     	cmp	x21, #0x2
1018cafd4:     	b.eq	0x1018cb1c8 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf86828>
1018cafd8:     	cmp	x21, #0x3
1018cafdc:     	b.ne	0x1018cb0fc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8675c>
1018cafe0:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018cafe4:     	add	x8, x8, #0x710
1018cafe8:     	sub	x20, x8, #0x20
1018cafec:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018caff0:     	add	x8, x8, #0x740
1018caff4:     	sub	x8, x8, #0x20
1018caff8:     	orr	x21, x8, #0x8000000000000000
1018caffc:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018cb000:     	ldr	x0, [x8, #0xc28]
1018cb004:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018cb008:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018cb00c:     	mov	x29, x29
1018cb010:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018cb014:     	mov	x19, x0
1018cb018:     	mov	x8, #0x11               ; =17
1018cb01c:     	movk	x8, #0xd000, lsl #48
1018cb020:     	str	x21, [sp, #-0x10]!
1018cb024:     	add	x0, x8, #0x1d
1018cb028:     	orr	x1, x20, #0x8000000000000000
1018cb02c:     	add	x7, x8, #0x14
1018cb030:     	b	0x1018caf1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8657c>
1018cb034:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018cb038:     	add	x8, x8, #0x5f0
1018cb03c:     	sub	x8, x8, #0x20
1018cb040:     	adrp	x9, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018cb044:     	add	x9, x9, #0x620
1018cb048:     	sub	x9, x9, #0x20
1018cb04c:     	orr	x9, x9, #0x8000000000000000
1018cb050:     	mov	x10, #0x12              ; =18
1018cb054:     	movk	x10, #0x1000, lsl #48
1018cb058:     	mov	x11, #0x11              ; =17
1018cb05c:     	movk	x11, #0xd000, lsl #48
1018cb060:     	str	x9, [sp, #-0x10]!
1018cb064:     	add	x0, x11, #0x13
1018cb068:     	orr	x1, x8, #0x8000000000000000
1018cb06c:     	add	x7, x10, #0x56
1018cb070:     	b	0x1018cb0c4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf86724>
1018cb074:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018cb078:     	add	x8, x8, #0x550
1018cb07c:     	sub	x20, x8, #0x20
1018cb080:     	adrp	x8, 0x1039aa000 <_xmlXPathRegisterNs+0x1039aa000>
1018cb084:     	add	x8, x8, #0x570
1018cb088:     	sub	x8, x8, #0x20
1018cb08c:     	orr	x21, x8, #0x8000000000000000
1018cb090:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018cb094:     	ldr	x0, [x8, #0xc28]
1018cb098:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018cb09c:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018cb0a0:     	mov	x29, x29
1018cb0a4:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018cb0a8:     	mov	x19, x0
1018cb0ac:     	mov	x8, #0x11               ; =17
1018cb0b0:     	movk	x8, #0xd000, lsl #48
1018cb0b4:     	str	x21, [sp, #-0x10]!
1018cb0b8:     	add	x0, x8, #0x1
1018cb0bc:     	orr	x1, x20, #0x8000000000000000
1018cb0c0:     	orr	x7, x8, #0x20
1018cb0c4:     	mov	x2, #0x0                ; =0
1018cb0c8:     	mov	x3, #0x0                ; =0
1018cb0cc:     	mov	x4, x19
1018cb0d0:     	mov	x5, #0x0                ; =0
1018cb0d4:     	mov	x6, #-0x2000000000000000 ; =-2305843009213693952
1018cb0d8:     	bl	0x1035a2cf8 <_xmlXPathRegisterNs+0x1035a2cf8>
1018cb0dc:     	add	sp, sp, #0x10
1018cb0e0:     	mov	x20, x0
1018cb0e4:     	mov	x21, x1
1018cb0e8:     	mov	x0, x19
1018cb0ec:     	bl	0x1035ade64 <_xmlXPathRegisterNs+0x1035ade64>
1018cb0f0:     	mov	x0, x20
1018cb0f4:     	mov	x1, x21
1018cb0f8:     	b	0x1018caf50 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf865b0>
1018cb0fc:     	ldr	x19, [x19]
1018cb100:     	mov	x8, #-0x2000000000000000 ; =-2305843009213693952
1018cb104:     	stp	xzr, x8, [x29, #-0x40]
1018cb108:     	sub	x20, x29, #0x40
1018cb10c:     	mov	w0, #0x4d               ; =77
1018cb110:     	bl	0x1035a9fac <_xmlXPathRegisterNs+0x1035a9fac>
1018cb114:     	ldp	x8, x9, [x29, #-0x40]
1018cb118:     	stp	x8, x9, [x29, #-0x40]
1018cb11c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018cb120:     	add	x8, x8, #0x860
1018cb124:     	sub	x8, x8, #0x20
1018cb128:     	mov	x9, #0x11               ; =17
1018cb12c:     	movk	x9, #0xd000, lsl #48
1018cb130:     	add	x0, x9, #0x1e
1018cb134:     	orr	x1, x8, #0x8000000000000000
1018cb138:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018cb13c:     	mov	x0, x19
1018cb140:     	mov	x1, x21
1018cb144:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018cb148:     	mov	x0, x19
1018cb14c:     	mov	x1, x21
1018cb150:     	bl	0x1018c9388 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf849e8>
1018cb154:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018cb158:     	add	x8, x8, #0x890
1018cb15c:     	sub	x8, x8, #0x20
1018cb160:     	mov	x9, #0x12               ; =18
1018cb164:     	movk	x9, #0x1000, lsl #48
1018cb168:     	add	x0, x9, #0xa
1018cb16c:     	orr	x1, x8, #0x8000000000000000
1018cb170:     	bl	0x1035a7e10 <_xmlXPathRegisterNs+0x1035a7e10>
1018cb174:     	ldp	x0, x1, [x29, #-0x40]
1018cb178:     	b	0x1018caf50 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf865b0>
1018cb17c:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018cb180:     	add	x8, x8, #0x8b0
1018cb184:     	sub	x20, x8, #0x20
1018cb188:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018cb18c:     	add	x8, x8, #0x8d0
1018cb190:     	sub	x8, x8, #0x20
1018cb194:     	orr	x21, x8, #0x8000000000000000
1018cb198:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018cb19c:     	ldr	x0, [x8, #0xc28]
1018cb1a0:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018cb1a4:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018cb1a8:     	mov	x29, x29
1018cb1ac:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018cb1b0:     	mov	x19, x0
1018cb1b4:     	mov	x8, #0x11               ; =17
1018cb1b8:     	movk	x8, #0xd000, lsl #48
1018cb1bc:     	str	x21, [sp, #-0x10]!
1018cb1c0:     	orr	x0, x8, #0xe
1018cb1c4:     	b	0x1018caf14 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf86574>
1018cb1c8:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018cb1cc:     	add	x8, x8, #0x770
1018cb1d0:     	sub	x20, x8, #0x20
1018cb1d4:     	adrp	x8, 0x1039a9000 <_xmlXPathRegisterNs+0x1039a9000>
1018cb1d8:     	add	x8, x8, #0x7b0
1018cb1dc:     	sub	x8, x8, #0x20
1018cb1e0:     	orr	x21, x8, #0x8000000000000000
1018cb1e4:     	adrp	x8, 0x10446f000 <_xmlXPathRegisterNs+0x10446f000>
1018cb1e8:     	ldr	x0, [x8, #0xc28]
1018cb1ec:     	bl	0x1035ade4c <_xmlXPathRegisterNs+0x1035ade4c>
1018cb1f0:     	bl	0x1035c5260 <_xmlXPathRegisterNs+0x1035c5260>
1018cb1f4:     	mov	x29, x29
1018cb1f8:     	bl	0x1035ade94 <_xmlXPathRegisterNs+0x1035ade94>
1018cb1fc:     	mov	x19, x0
1018cb200:     	mov	x8, #0x11               ; =17
1018cb204:     	movk	x8, #0xd000, lsl #48
1018cb208:     	str	x21, [sp, #-0x10]!
1018cb20c:     	add	x0, x8, #0x2b
1018cb210:     	orr	x1, x20, #0x8000000000000000
1018cb214:     	add	x7, x8, #0x1b
1018cb218:     	b	0x1018caf1c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0xf8657c>
