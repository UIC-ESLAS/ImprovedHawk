#include "macros.i"

.syntax unified
.cpu cortex-m4
.thumb


.macro full_plant a0, a1, a2, a3, q, qa, tmp, plantconst
	movw \plantconst, #21817
	movt \plantconst, #5
	double_plant \a0, \q, \qa, \tmp, \plantconst
	double_plant \a1, \q, \qa, \tmp, \plantconst
	double_plant \a2, \q, \qa, \tmp, \plantconst
	double_plant \a3, \q, \qa, \tmp, \plantconst
.endm

.macro double_plant a, q, qa, tmp, plantconst
	smulwb \tmp, \plantconst, \a
	smulwt \a, \plantconst, \a
	smlabt \tmp, \tmp, \q, \qa
	smlabt \a, \a, \q, \qa
	pkhtb \a, \a, \tmp, asr #16
.endm

.macro double_butterfly_plant_last a0, a1, twiddle, q, qa, tmp, x0, x1
	usub16 \tmp, \a0, \a1
	uadd16 \a0, \a0, \a1
	vmov \twiddle, \x0
	smulwb \a1, \twiddle, \tmp
	smulwt \tmp, \twiddle, \tmp
	smlabt \a1, \a1, \q, \qa
	smlabt \tmp, \tmp, \q, \qa
	// twiddle = PLANT^2 * N^-1 % Q
	vmov \twiddle, \x1
	smulwt \tmp, \twiddle, \tmp
	smulwt \a1, \twiddle, \a1
	smlabt \tmp, \tmp, \q, \qa
	smlabt \a1, \a1, \q, \qa
	pkhtb \a1, \tmp, \a1, asr #16
	smulwb \tmp, \twiddle, \a0
	smulwt \a0, \twiddle, \a0
	smlabt \tmp, \tmp, \q, \qa
	smlabt \a0, \a0, \q, \qa
	pkhtb \a0, \a0, \tmp, asr #16
.endm

.macro double_butterfly_plant a0, a1, twiddle, q, qa, tmp
	usub16 \tmp, \a0, \a1
	uadd16 \a0, \a0, \a1
	smulwb \a1, \twiddle, \tmp
	smulwt \tmp, \twiddle, \tmp
	smlabt \a1, \a1, \q, \qa
	smlabt \tmp, \tmp, \q, \qa
	pkhtb \a1, \tmp, \a1, asr #16
.endm

.macro two_double_butterfly_plant a0, a1, a2, a3, twiddle0, twiddle1, q, qa, tmp
	double_butterfly_plant \a0, \a1, \twiddle0, \q, \qa, \tmp
	double_butterfly_plant \a2, \a3, \twiddle1, \q, \qa, \tmp
.endm

.macro butterfly_plant a, twiddle, q, qa, tmp
	sub \tmp, \a, \a, asr #16
	smulwb \tmp, \twiddle, \tmp
	smlabt \tmp, \tmp, \q, \qa
	add \twiddle, \a, \a, asr #16
	pkhtb \a, \tmp, \twiddle
.endm

.macro two_butterfly_plant a0, a1, twiddle0, twiddle1, q, qa, tmp
	butterfly_plant \a0, \twiddle0, \q, \qa, \tmp
	butterfly_plant \a1, \twiddle1, \q, \qa, \tmp
.endm


.global intt_fast_sign_plant
.type intt_fast_sign_plant, %function
.align 2
intt_fast_sign_plant:
	push {r4-r11, r14}
	
	poly        .req r0
	twiddle_ptr .req r1
	poly0       .req r2
	poly1       .req r3
	poly2       .req r4
	poly3       .req r5
	poly4       .req r6
	poly5       .req r7
	poly6       .req r8
	poly7       .req r9
	twiddle0    .req r10
	twiddle1    .req r11
	q           .req r12
	qa          .req r0
	qa1         .req r1
	tmp         .req r14
	plantconst  .req r10
	plantconst1 .req r11

	movt q, #12289
	

	### LAYER 8
	
	.equ distance, 16
	.equ strincr, 32

	add tmp, poly, #strincr*32
	vmov s24, tmp
	
	1:
	
		vmov s25, poly
	
		load poly, poly0, poly1, poly2, poly3, #0, #distance/4, #2*distance/4, #3*distance/4
		load poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		
		movw qa, #24578
		
		### layer 8
		ldrd twiddle0, twiddle1, [twiddle_ptr], #8
		two_butterfly_plant poly0, poly1, twiddle0, twiddle1, q, qa, tmp
		ldrd twiddle0, twiddle1, [twiddle_ptr], #8
		two_butterfly_plant poly2, poly3, twiddle0, twiddle1, q, qa, tmp
		ldrd twiddle0, twiddle1, [twiddle_ptr], #8
		two_butterfly_plant poly4, poly5, twiddle0, twiddle1, q, qa, tmp
		ldrd twiddle0, twiddle1, [twiddle_ptr], #8
		two_butterfly_plant poly6, poly7, twiddle0, twiddle1, q, qa, tmp
		
		full_plant poly0, poly1, poly2, poly3, q, qa, tmp, plantconst
		full_plant poly4, poly5, poly6, poly7, q, qa, tmp, plantconst
		
		vmov poly, s25
		
		store poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		str poly1, [poly, #distance/4]
		str poly2, [poly, #2*distance/4]
		str poly3, [poly, #3*distance/4]
		str poly0, [poly], #strincr
		
		vmov tmp, s24
		cmp.w poly, tmp
		
	bne.w 1b
	
	
	sub.w poly, #strincr*32
	
	
	### LAYER 7+6+5+4

	.equ offset, 32
	.equ strincr, strincr*2
	
	movw plantconst1, #21817
	movt plantconst1, #5
	vmov s25, plantconst1

	add tmp, poly, #strincr*16
	vmov s24, tmp
	
	2:
	
		vldm twiddle_ptr!, {s8-s22}
		vmov s23, twiddle_ptr
		
		movw qa1, #24578

		### load a1, a3, ..., a15
		
		load poly, poly0, poly1, poly2, poly3, #offset, #distance/4+offset, #2*distance/4+offset, #3*distance/4+offset
		load poly, poly4, poly5, poly6, poly7, #distance+offset, #5*distance/4+offset, #6*distance/4+offset, #7*distance/4+offset
		
		### 8-NTT on a1, a3, ..., a15
		
		### layer 7
		vmov twiddle0, s12
		vmov twiddle1, s13
		two_double_butterfly_plant poly0, poly1, poly2, poly3, twiddle0, twiddle1, q, qa1, tmp
		vmov twiddle0, s14
		vmov twiddle1, s15
		two_double_butterfly_plant poly4, poly5, poly6, poly7, twiddle0, twiddle1, q, qa1, tmp
		
		### layer 6
		vmov twiddle0, s18
		vmov twiddle1, s19
		two_double_butterfly_plant poly0, poly2, poly1, poly3, twiddle0, twiddle0, q, qa1, tmp
		two_double_butterfly_plant poly4, poly6, poly5, poly7, twiddle1, twiddle1, q, qa1, tmp
		
		full_plant poly0, poly1, poly4, poly5, q, qa1, tmp, plantconst
		
		### layer 5
		vmov twiddle0, s21
		two_double_butterfly_plant poly0, poly4, poly1, poly5, twiddle0, twiddle0, q, qa1, tmp
		two_double_butterfly_plant poly2, poly6, poly3, poly7, twiddle0, twiddle0, q, qa1, tmp
		

		vmov s0, poly0 // a1
		vmov s1, poly1 // a3
		vmov s2, poly2 // a5
		vmov s3, poly3 // a7
		vmov s4, poly4 // a9
		vmov s5, poly5 // a11
		vmov s6, poly6 // a13
		vmov s7, poly7 // a15
		
		
		### load a0, a2, ..., a14
		
		load poly, poly0, poly1, poly2, poly3, #0, #distance/4, #2*distance/4, #3*distance/4
		load poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		
		### 8-NTT on a0, a2, ..., a14
		
		### layer 7
		vmov twiddle0, s8
		vmov twiddle1, s9
		two_double_butterfly_plant poly0, poly1, poly2, poly3, twiddle0, twiddle1, q, qa1, tmp
		vmov twiddle0, s10
		vmov twiddle1, s11
		two_double_butterfly_plant poly4, poly5, poly6, poly7, twiddle0, twiddle1, q, qa1, tmp
		
		### layer 6
		vmov twiddle0, s16
		vmov twiddle1, s17
		two_double_butterfly_plant poly0, poly2, poly1, poly3, twiddle0, twiddle0, q, qa1, tmp
		two_double_butterfly_plant poly4, poly6, poly5, poly7, twiddle1, twiddle1, q, qa1, tmp
		
		full_plant poly0, poly1, poly4, poly5, q, qa1, tmp, plantconst
		
		### layer 5
		vmov twiddle0, s20
		two_double_butterfly_plant poly0, poly4, poly1, poly5, twiddle0, twiddle0, q, qa1, tmp
		two_double_butterfly_plant poly2, poly6, poly3, poly7, twiddle0, twiddle0, q, qa1, tmp


		vmov twiddle0, s22

		### layer 4 - 1
		### addsub: (a2, a6, a10, a14), (a3, a7, a11, a15)
		
		vmov twiddle1, s1 // load a3
		double_butterfly_plant poly1, twiddle1, twiddle0, q, qa1, tmp
		### store a2/a3
		str twiddle1, [poly, #distance/4+offset]
		vmov plantconst1, s25
		double_plant poly1, q, qa1, tmp, plantconst1
		str poly1, [poly, #distance/4]

		vmov twiddle1, s3 // load a7
		double_butterfly_plant poly3, twiddle1, twiddle0, q, qa1, tmp
		### store a6/a7
		str twiddle1, [poly, #3*distance/4+offset]
		vmov plantconst1, s25
		double_plant poly3, q, qa1, tmp, plantconst1
		str poly3, [poly, #3*distance/4]
		
		vmov twiddle1, s5 // load a11
		double_butterfly_plant poly5, twiddle1, twiddle0, q, qa1, tmp
		### store a10/a11
		str twiddle1, [poly, #5*distance/4+offset]
		vmov plantconst1, s25
		double_plant poly5, q, qa1, tmp, plantconst1
		str poly5, [poly, #5*distance/4]
		
		vmov twiddle1, s7 // load a15
		double_butterfly_plant poly7, twiddle1, twiddle0, q, qa1, tmp
		### store a14/a15
		str twiddle1, [poly, #7*distance/4+offset]
		vmov plantconst1, s25
		double_plant poly7, q, qa1, tmp, plantconst1
		str poly7, [poly, #7*distance/4]


		### layer 4 - 2
		### addsub: (a0, a4, a8, a12), (a1, a5, a9, a13)
		
		vmov twiddle1, s2 // load a5
		double_butterfly_plant poly2, twiddle1, twiddle0, q, qa1, tmp
		### store a4/a5
		str twiddle1, [poly, #2*distance/4+offset]
		vmov plantconst1, s25
		double_plant poly2, q, qa1, tmp, plantconst1
		str poly2, [poly, #2*distance/4]

		vmov twiddle1, s4 // load a9
		double_butterfly_plant poly4, twiddle1, twiddle0, q, qa1, tmp
		### store a8/a9
		str twiddle1, [poly, #distance+offset]
		vmov plantconst1, s25
		double_plant poly4, q, qa1, tmp, plantconst1
		str poly4, [poly, #distance]

		vmov twiddle1, s6 // load a13
		double_butterfly_plant poly6, twiddle1, twiddle0, q, qa1, tmp
		### store a12/a13
		str twiddle1, [poly, #6*distance/4+offset]
		vmov plantconst1, s25
		double_plant poly6, q, qa1, tmp, plantconst1
		str poly6, [poly, #6*distance/4]
		
		vmov twiddle1, s0 // load a1
		double_butterfly_plant poly0, twiddle1, twiddle0, q, qa1, tmp
		### store a0/a1
		str twiddle1, [poly, #offset]
		vmov plantconst1, s25
		double_plant poly0, q, qa1, tmp, plantconst1
		str poly0, [poly], #strincr
		
		
		vmov twiddle_ptr, s23
		
		vmov tmp, s24
		cmp.w poly, tmp
		
	bne.w 2b
	
	
	sub.w poly, #strincr*16
	
	
	### LAYER 3+2+1+0
	
	.equ distance, distance*16
	.equ offset, offset*16
	.equ strincr, strincr/16
	
	vldm twiddle_ptr!, {s8-s23}
	
	movw qa1, #24578
	
	add tmp, poly, #strincr*16
	vmov s24, tmp
	
	3:

		### load a1, a3, ..., a15
		
		load poly, poly0, poly1, poly2, poly3, #offset, #distance/4+offset, #2*distance/4+offset, #3*distance/4+offset
		load poly, poly4, poly5, poly6, poly7, #distance+offset, #5*distance/4+offset, #6*distance/4+offset, #7*distance/4+offset
		
		
		### 8-NTT on a1, a3, ..., a15
		
		### layer 3
		vmov twiddle0, s8
		vmov twiddle1, s9
		two_double_butterfly_plant poly0, poly1, poly2, poly3, twiddle0, twiddle1, q, qa1, tmp
		vmov twiddle0, s10
		vmov twiddle1, s11
		two_double_butterfly_plant poly4, poly5, poly6, poly7, twiddle0, twiddle1, q, qa1, tmp
		
		### layer 2
		vmov twiddle0, s12
		vmov twiddle1, s13
		two_double_butterfly_plant poly0, poly2, poly1, poly3, twiddle0, twiddle0, q, qa1, tmp
		two_double_butterfly_plant poly4, poly6, poly5, poly7, twiddle1, twiddle1, q, qa1, tmp
		
		full_plant poly0, poly1, poly4, poly5, q, qa1, tmp, plantconst
		
		### layer 1
		vmov twiddle0, s14
		two_double_butterfly_plant poly0, poly4, poly1, poly5, twiddle0, twiddle0, q, qa1, tmp
		two_double_butterfly_plant poly2, poly6, poly3, poly7, twiddle0, twiddle0, q, qa1, tmp
		

		vmov s0, poly0 // a1
		vmov s1, poly1 // a3
		vmov s2, poly2 // a5
		vmov s3, poly3 // a7
		vmov s4, poly4 // a9
		vmov s5, poly5 // a11
		vmov s6, poly6 // a13
		vmov s7, poly7 // a15
		
		
		### load a0, a2, ..., a14
		
		load poly, poly0, poly1, poly2, poly3, #0, #distance/4, #2*distance/4, #3*distance/4
		load poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		
		
		### 8-NTT on a0, a2, ..., a14
		
		### layer 3
		vmov twiddle0, s15
		vmov twiddle1, s16
		two_double_butterfly_plant poly0, poly1, poly2, poly3, twiddle0, twiddle1, q, qa1, tmp
		vmov twiddle0, s17
		vmov twiddle1, s18
		two_double_butterfly_plant poly4, poly5, poly6, poly7, twiddle0, twiddle1, q, qa1, tmp
		
		### layer 2
		vmov twiddle0, s19
		vmov twiddle1, s20
		two_double_butterfly_plant poly0, poly2, poly1, poly3, twiddle0, twiddle0, q, qa1, tmp
		two_double_butterfly_plant poly4, poly6, poly5, poly7, twiddle1, twiddle1, q, qa1, tmp
		
		full_plant poly0, poly1, poly4, poly5, q, qa1, tmp, plantconst
		
		### layer 1
		vmov twiddle0, s21
		two_double_butterfly_plant poly0, poly4, poly1, poly5, twiddle0, twiddle0, q, qa1, tmp
		two_double_butterfly_plant poly2, poly6, poly3, poly7, twiddle0, twiddle0, q, qa1, tmp


		### layer 0 - 1
		### addsub: (a2, a6, a10, a14), (a3, a7, a11, a15)
		
		vmov twiddle1, s1 // load a3
		double_butterfly_plant_last poly1, twiddle1, twiddle0, q, qa1, tmp, s22, s23
		### store a2/a3
		str twiddle1, [poly, #distance/4+offset]
		str poly1, [poly, #distance/4]

		vmov twiddle1, s3 // load a7
		double_butterfly_plant_last poly3, twiddle1, twiddle0, q, qa1, tmp, s22, s23
		### store a6/a7
		str twiddle1, [poly, #3*distance/4+offset]
		str poly3, [poly, #3*distance/4]
		
		vmov twiddle1, s5 // load a11
		double_butterfly_plant_last poly5, twiddle1, twiddle0, q, qa1, tmp, s22, s23
		### store a10/a11
		str twiddle1, [poly, #5*distance/4+offset]
		str poly5, [poly, #5*distance/4]
		
		vmov twiddle1, s7 // load a15
		double_butterfly_plant_last poly7, twiddle1, twiddle0, q, qa1, tmp, s22, s23
		### store a14/a15
		str twiddle1, [poly, #7*distance/4+offset]
		str poly7, [poly, #7*distance/4]


		### layer 0 - 2
		### addsub: (a0, a4, a8, a12), (a1, a5, a9, a13)
		
		vmov twiddle1, s2 // load a5
		double_butterfly_plant_last poly2, twiddle1, twiddle0, q, qa1, tmp, s22, s23
		### store a4/a5
		str twiddle1, [poly, #2*distance/4+offset]
		str poly2, [poly, #2*distance/4]

		vmov twiddle1, s4 // load a9
		double_butterfly_plant_last poly4, twiddle1, twiddle0, q, qa1, tmp, s22, s23
		### store a8/a9
		str twiddle1, [poly, #distance+offset]
		str poly4, [poly, #distance]

		vmov twiddle1, s6 // load a13
		double_butterfly_plant_last poly6, twiddle1, twiddle0, q, qa1, tmp, s22, s23
		### store a12/a13
		str twiddle1, [poly, #6*distance/4+offset]
		str poly6, [poly, #6*distance/4]
		
		vmov twiddle1, s0 // load a1
		double_butterfly_plant_last poly0, twiddle1, twiddle0, q, qa1, tmp, s22, s23
		### store a0/a1
		str twiddle1, [poly, #offset]
		str poly0, [poly], #strincr
		
		
		vmov tmp, s24
		cmp.w poly, tmp
		
	bne.w 3b

	pop {r4-r11, pc}
