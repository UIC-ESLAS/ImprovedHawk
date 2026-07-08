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


.global mulsub_fast_sign_plant
.type mulsub_fast_sign_plant, %function
.align 2
mulsub_fast_sign_plant:
	push {r4-r11, lr}

	a_ptr     .req r0
	b_ptr     .req r1
	c_ptr     .req r2
	poly0     .req r3
	poly1     .req r4
	poly2     .req r5
	poly3     .req r6
	q         .req r7
	qa        .req r8
	qinv      .req r9
	tmp0      .req r10
	tmp1      .req r11
	tmp2      .req r12
	loop      .req r14

	movt q, #12289
	movw qa, #24578
	movw qinv, #53249
	movt qinv, #2303

	movw loop, #128
	    
	1:
	
		ldrd poly0, poly1, [a_ptr], #8
		ldrd poly2, poly3, [b_ptr]

		smultt tmp0, poly0, poly2
		smulbb tmp1, poly0, poly2
		double_plant_red tmp0, tmp1, q, qa, qinv
		
		ldrd poly0, poly2, [c_ptr], #8
		
		usub16 tmp0, tmp0, poly0

		smultt tmp1, poly1, poly3
		smulbb tmp2, poly1, poly3
		double_plant_red tmp1, tmp2, q, qa, qinv

		usub16 tmp1, tmp1, poly2
		
		strd tmp0, tmp1, [b_ptr], #8

		subs.w loop, #1
	
	bne.w 1b

	pop {r4-r11, pc}
