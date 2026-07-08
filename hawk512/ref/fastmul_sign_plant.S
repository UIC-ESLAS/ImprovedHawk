.syntax unified
.cpu cortex-m4
.thumb


.macro double_plant_red a0, a1, q, qa, qinv
	mul \a0, \a0, \qinv
	smlatt \a0, \a0, \q, \qa
	mul \a1, \a1, \qinv
	smlatt \a1, \a1, \q, \qa
	pkhtb \a0, \a0, \a1, asr #16
.endm


.global mul_fast_sign_plant
.type mul_fast_sign_plant, %function
.align 2
mul_fast_sign_plant:
	push {r4-r11, lr}

	a_ptr     .req r0
	b_ptr     .req r1
	poly0     .req r2
	poly1     .req r3
	poly2     .req r4
	poly3     .req r5
	q         .req r6
	qa        .req r7
	qinv      .req r8
	tmp0      .req r9
	tmp1      .req r10
	tmp2      .req r11
	loop      .req r12

	movt q, #12289
	movw qa, #24578
	movw qinv, #53249
	movt qinv, #2303

	movw loop, #128
	    
	1:
	
		ldrd poly0, poly1, [a_ptr]
		ldrd poly2, poly3, [b_ptr], #8

		smultt tmp0, poly0, poly2
		smulbb tmp1, poly0, poly2
		double_plant_red tmp0, tmp1, q, qa, qinv

		smultt tmp1, poly1, poly3
		smulbb tmp2, poly1, poly3
		double_plant_red tmp1, tmp2, q, qa, qinv

		strd tmp0, tmp1, [a_ptr], #8

		subs.w loop, #1
	
	bne.w 1b

	pop {r4-r11, pc}
