// Exact string-reference candidates: [{"string": "timeLastActiveAt", "string_address": "0x103953cd0", "adrp": "0x100cea2e4", "add": "0x100cea2e8", "function_start": "0x100cea280", "function_end": "0x100cea42c", "bytes": 428}]

/Volumes/T7Shield/work/git/ghidra/projects/arc-replica/analysis/Arc.arm64:	file format mach-o arm64

Disassembly of section __TEXT,__text:

00000001009449a0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC>:
100cea280:     	stp	x20, x19, [sp, #-0x20]!
100cea284:     	stp	x29, x30, [sp, #0x10]
100cea288:     	add	x29, sp, #0x10
100cea28c:     	mov	x19, x1
100cea290:     	mov	w8, #0x6469             ; =25705
100cea294:     	cmp	x0, x8
100cea298:     	mov	x8, #-0x1e00000000000000 ; =-2161727821137838080
100cea29c:     	ccmp	x1, x8, #0x0, eq
100cea2a0:     	b.eq	0x100cea2c4 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a5924>
100cea2a4:     	mov	x20, x0
100cea2a8:     	mov	w0, #0x6469             ; =25705
100cea2ac:     	mov	x1, #-0x1e00000000000000 ; =-2161727821137838080
100cea2b0:     	mov	x2, x20
100cea2b4:     	mov	x3, x19
100cea2b8:     	mov	w4, #0x0                ; =0
100cea2bc:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cea2c0:     	tbz	w0, #0x0, 0x100cea2dc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a593c>
100cea2c4:     	mov	x0, x19
100cea2c8:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cea2cc:     	mov	w0, #0x0                ; =0
100cea2d0:     	ldp	x29, x30, [sp, #0x10]
100cea2d4:     	ldp	x20, x19, [sp], #0x20
100cea2d8:     	ret
100cea2dc:     	mov	x8, #0x10               ; =16
100cea2e0:     	movk	x8, #0xd000, lsl #48
100cea2e4:     	adrp	x9, 0x103953000 <_xmlXPathRegisterNs+0x103953000>
100cea2e8:     	add	x9, x9, #0xcd0
100cea2ec:     	sub	x9, x9, #0x20
100cea2f0:     	orr	x1, x9, #0x8000000000000000
100cea2f4:     	cmp	x20, x8
100cea2f8:     	b.ne	0x100cea304 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a5964>
100cea2fc:     	cmp	x1, x19
100cea300:     	b.eq	0x100cea320 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a5980>
100cea304:     	mov	x0, #0x10               ; =16
100cea308:     	movk	x0, #0xd000, lsl #48
100cea30c:     	mov	x2, x20
100cea310:     	mov	x3, x19
100cea314:     	mov	w4, #0x0                ; =0
100cea318:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cea31c:     	tbz	w0, #0x0, 0x100cea330 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a5990>
100cea320:     	mov	x0, x19
100cea324:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cea328:     	mov	w0, #0x1                ; =1
100cea32c:     	b	0x100cea2d0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a5930>
100cea330:     	mov	x1, #0x7461             ; =29793
100cea334:     	movk	x1, #0x61, lsl #16
100cea338:     	movk	x1, #0xeb00, lsl #48
100cea33c:     	mov	x0, #0x6973             ; =26995
100cea340:     	movk	x0, #0x6564, lsl #16
100cea344:     	movk	x0, #0x6162, lsl #32
100cea348:     	movk	x0, #0x4472, lsl #48
100cea34c:     	cmp	x20, x0
100cea350:     	b.ne	0x100cea35c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a59bc>
100cea354:     	cmp	x19, x1
100cea358:     	b.eq	0x100cea370 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a59d0>
100cea35c:     	mov	x2, x20
100cea360:     	mov	x3, x19
100cea364:     	mov	w4, #0x0                ; =0
100cea368:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cea36c:     	tbz	w0, #0x0, 0x100cea380 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a59e0>
100cea370:     	mov	x0, x19
100cea374:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cea378:     	mov	w0, #0x2                ; =2
100cea37c:     	b	0x100cea2d0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a5930>
100cea380:     	mov	w8, #0x6c73             ; =27763
100cea384:     	movk	w8, #0x6775, lsl #16
100cea388:     	cmp	x20, x8
100cea38c:     	b.ne	0x100cea39c <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a59fc>
100cea390:     	mov	x8, #-0x1c00000000000000 ; =-2017612633061982208
100cea394:     	cmp	x19, x8
100cea398:     	b.eq	0x100cea3bc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a5a1c>
100cea39c:     	mov	w0, #0x6c73             ; =27763
100cea3a0:     	movk	w0, #0x6775, lsl #16
100cea3a4:     	mov	x1, #-0x1c00000000000000 ; =-2017612633061982208
100cea3a8:     	mov	x2, x20
100cea3ac:     	mov	x3, x19
100cea3b0:     	mov	w4, #0x0                ; =0
100cea3b4:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cea3b8:     	tbz	w0, #0x0, 0x100cea3cc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a5a2c>
100cea3bc:     	mov	x0, x19
100cea3c0:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cea3c4:     	mov	w0, #0x3                ; =3
100cea3c8:     	b	0x100cea2d0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a5930>
100cea3cc:     	mov	x0, #0x7561             ; =30049
100cea3d0:     	movk	x0, #0x6874, lsl #16
100cea3d4:     	movk	x0, #0x726f, lsl #32
100cea3d8:     	cmp	x20, x0
100cea3dc:     	b.ne	0x100cea3fc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a5a5c>
100cea3e0:     	mov	x8, #-0x1a00000000000000 ; =-1873497444986126336
100cea3e4:     	cmp	x19, x8
100cea3e8:     	b.ne	0x100cea3fc <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a5a5c>
100cea3ec:     	mov	x0, x19
100cea3f0:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cea3f4:     	mov	w0, #0x4                ; =4
100cea3f8:     	b	0x100cea2d0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a5930>
100cea3fc:     	mov	x1, #-0x1a00000000000000 ; =-1873497444986126336
100cea400:     	mov	x2, x20
100cea404:     	mov	x3, x19
100cea408:     	mov	w4, #0x0                ; =0
100cea40c:     	bl	0x1035aaed0 <_xmlXPathRegisterNs+0x1035aaed0>
100cea410:     	mov	x20, x0
100cea414:     	mov	x0, x19
100cea418:     	bl	0x1035ae5d8 <_xmlXPathRegisterNs+0x1035ae5d8>
100cea41c:     	tst	w20, #0x1
100cea420:     	mov	w8, #0x4                ; =4
100cea424:     	cinc	w0, w8, eq
100cea428:     	b	0x100cea2d0 <_$s9SwiftSoup9CollectorCACyc33_16ACBA5C8C4953C436DA9B6E381DAC5DLlfC+0x3a5930>
