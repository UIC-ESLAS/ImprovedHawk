#include "macros.i"

.syntax unified
.cpu cortex-m4
.thumb


.macro full_plant a0, a1, a2, a3, a4, a5, a6, a7, q, qa, tmp, plantconst
	movw \plantconst, #21817
	movt \plantconst, #5
	double_plant \a0, \q, \qa, \tmp, \plantconst
	double_plant \a1, \q, \qa, \tmp, \plantconst
	double_plant \a2, \q, \qa, \tmp, \plantconst
	double_plant \a3, \q, \qa, \tmp, \plantconst
	double_plant \a4, \q, \qa, \tmp, \plantconst
	double_plant \a5, \q, \qa, \tmp, \plantconst
	double_plant \a6, \q, \qa, \tmp, \plantconst
	double_plant \a7, \q, \qa, \tmp, \plantconst
.endm

.macro double_plant a, q, qa, tmp, plantconst
	smulwb \tmp, \plantconst, \a
	smulwt \a, \plantconst, \a
	smlabt \tmp, \tmp, \q, \qa
	smlabt \a, \a, \q, \qa
	pkhtb \a, \a, \tmp, asr #16
.endm

.macro mul_twiddle_plant a, twiddle, q, qa, tmp
	smulwb \tmp, \twiddle, \a
	smulwt \a, \twiddle, \a
	smlabt \tmp, \tmp, \q, \qa
	smlabt \a, \a, \q, \qa
	pkhtb \a, \a, \tmp, asr #16
.endm

.macro double_butterfly_plant a0, a1, twiddle, q, qa, tmp
	smulwb \tmp, \twiddle, \a1
	smulwt \a1, \twiddle, \a1
	smlabt \tmp, \tmp, \q, \qa
	smlabt \a1, \a1, \q, \qa
	pkhtb \tmp, \a1, \tmp, asr #16
	usub16 \a1, \a0, \tmp
	uadd16 \a0, \a0, \tmp
.endm

.macro two_double_butterfly_plant a0, a1, a2, a3, twiddle0, twiddle1, q, qa, tmp
	double_butterfly_plant \a0, \a1, \twiddle0, \q, \qa, \tmp
	double_butterfly_plant \a2, \a3, \twiddle1, \q, \qa, \tmp
.endm

.macro butterfly_plant a, twiddle, q, qa, tmp
	smulwt \tmp, \twiddle, \a
	smlabt \tmp, \tmp, \q, \qa
	add \twiddle, \a, \tmp, asr #16
	sub \tmp, \a, \tmp, asr #16
	pkhbt \a, \twiddle, \tmp, lsl #16
.endm

.macro two_butterfly_plant a0, a1, twiddle0, twiddle1, q, qa, tmp
	butterfly_plant \a0, \twiddle0, \q, \qa, \tmp
	butterfly_plant \a1, \twiddle1, \q, \qa, \tmp
.endm


.global ntt_fast_sign_plant
.type ntt_fast_sign_plant, %function
.align 2
ntt_fast_sign_plant:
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
	twiddle0   .req r10
	twiddle1   .req r11
	q          .req r12
	qa          .req r0
	tmp        .req r14
	plantconst .req r10

	movt q, #12289
	
	
	### LAYER 0+1+2+3
	
	.equ distance, 512
	.equ offset, 64
	.equ strincr, 4
	
	vldm twiddle_ptr!, {s8-s23}
	
	add tmp, poly, #strincr*16
	vmov s8, tmp
	
	1:

		vmov s24, poly

		### load a1, a3, ..., a15
		
		load poly, poly0, poly1, poly2, poly3, #offset, #distance/4+offset, #2*distance/4+offset, #3*distance/4+offset
		load poly, poly4, poly5, poly6, poly7, #distance+offset, #5*distance/4+offset, #6*distance/4+offset, #7*distance/4+offset
		
		movw qa, #24578
		
		### 8-NTT on a1, a3, ..., a15
		
		### layer 0
		vmov twiddle0, s9
		two_double_butterfly_plant poly0, poly4, poly1, poly5, twiddle0, twiddle0, q, qa, tmp
		two_double_butterfly_plant poly2, poly6, poly3, poly7, twiddle0, twiddle0, q, qa, tmp
		
		### layer 1
		vmov twiddle0, s10
		vmov twiddle1, s11
		two_double_butterfly_plant poly0, poly2, poly1, poly3, twiddle0, twiddle0, q, qa, tmp
		two_double_butterfly_plant poly4, poly6, poly5, poly7, twiddle1, twiddle1, q, qa, tmp
		
		### layer 2
		vmov twiddle0, s12
		vmov twiddle1, s13
		two_double_butterfly_plant poly0, poly1, poly2, poly3, twiddle0, twiddle1, q, qa, tmp
		vmov twiddle0, s14
		vmov twiddle1, s15
		two_double_butterfly_plant poly4, poly5, poly6, poly7, twiddle0, twiddle1, q, qa, tmp
		
		
		### multiply coeffs by layer 3 twiddles for later use
		
		vmov twiddle0, s16
		vmov twiddle1, s17
		mul_twiddle_plant poly0, twiddle0, q, qa, tmp
		mul_twiddle_plant poly1, twiddle1, q, qa, tmp

		vmov twiddle0, s18
		vmov twiddle1, s19
		mul_twiddle_plant poly2, twiddle0, q, qa, tmp
		mul_twiddle_plant poly3, twiddle1, q, qa, tmp

		vmov twiddle0, s20
		vmov twiddle1, s21
		mul_twiddle_plant poly4, twiddle0, q, qa, tmp
		mul_twiddle_plant poly5, twiddle1, q, qa, tmp

		vmov twiddle0, s22
		vmov twiddle1, s23
		mul_twiddle_plant poly6, twiddle0, q, qa, tmp
		mul_twiddle_plant poly7, twiddle1, q, qa, tmp


		vmov s0, poly0 // a1
		vmov s1, poly1 // a3
		vmov s2, poly2 // a5
		vmov s3, poly3 // a7
		vmov s4, poly4 // a9
		vmov s5, poly5 // a11
		vmov s6, poly6 // a13
		vmov s7, poly7 // a15
		
		
		vmov poly, s24
		
		### load a0, a2, ..., a14
		
		load poly, poly0, poly1, poly2, poly3, #0, #distance/4, #2*distance/4, #3*distance/4
		load poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		
		movw qa, #24578
		
		### 8-NTT on a0, a2, ..., a14
		
		### layer 0
		vmov twiddle0, s9
		two_double_butterfly_plant poly0, poly4, poly1, poly5, twiddle0, twiddle0, q, qa, tmp
		two_double_butterfly_plant poly2, poly6, poly3, poly7, twiddle0, twiddle0, q, qa, tmp
		
		### layer 1
		vmov twiddle0, s10
		vmov twiddle1, s11
		two_double_butterfly_plant poly0, poly2, poly1, poly3, twiddle0, twiddle0, q, qa, tmp
		two_double_butterfly_plant poly4, poly6, poly5, poly7, twiddle1, twiddle1, q, qa, tmp
		
		### layer 2
		vmov twiddle0, s12
		vmov twiddle1, s13
		two_double_butterfly_plant poly0, poly1, poly2, poly3, twiddle0, twiddle1, q, qa, tmp
		vmov twiddle0, s14
		vmov twiddle1, s15
		two_double_butterfly_plant poly4, poly5, poly6, poly7, twiddle0, twiddle1, q, qa, tmp


                vmov poly, s24

		### layer 3 - 1
		### addsub: (a2, a6, a10, a14), (a3, a7, a11, a15)
		
		vmov twiddle0, s1 // load a3
		uadd16 tmp, poly1, twiddle0
		usub16 poly1, poly1, twiddle0
		str tmp, [poly, #distance/4]
		str poly1, [poly, #distance/4+offset]

		vmov twiddle0, s3 // load a7
		uadd16 tmp, poly3, twiddle0
		usub16 poly3, poly3, twiddle0
		str tmp, [poly, #3*distance/4]
		str poly3, [poly, #3*distance/4+offset]
		
		vmov twiddle0, s5 // load a11
		uadd16 tmp, poly5, twiddle0
		usub16 poly5, poly5, twiddle0
		str tmp, [poly, #5*distance/4]
		str poly5, [poly, #5*distance/4+offset]
		
		vmov twiddle0, s7 // load a15
		uadd16 tmp, poly7, twiddle0
		usub16 poly7, poly7, twiddle0
		str tmp, [poly, #7*distance/4]
		str poly7, [poly, #7*distance/4+offset]


		### layer 3 - 2
		### addsub: (a0, a4, a8, a12), (a1, a5, a9, a13)
		
		vmov twiddle0, s2 // load a5
		uadd16 tmp, poly2, twiddle0
		usub16 poly2, poly2, twiddle0
		str tmp, [poly, #2*distance/4]
		str poly2, [poly, #2*distance/4+offset]

		vmov twiddle0, s4 // load a9
		uadd16 tmp, poly4, twiddle0
		usub16 poly4, poly4, twiddle0
		str tmp, [poly, #distance]
		str poly4, [poly, #distance+offset]

		vmov twiddle0, s6 // load a13
		uadd16 tmp, poly6, twiddle0
		usub16 poly6, poly6, twiddle0
		str tmp, [poly, #6*distance/4]
		str poly6, [poly, #6*distance/4+offset]
		
		vmov twiddle0, s0 // load a1
		uadd16 tmp, poly0, twiddle0
		usub16 poly0, poly0, twiddle0
		str poly0, [poly, #offset]
		str tmp, [poly], #strincr
		
		vmov tmp, s8
		cmp.w poly, tmp
		
	bne.w 1b

	sub.w poly, #16*strincr


	### LAYER 4+5+6+7
	
	.equ distance, distance/16
	.equ offset, offset/16
	.equ strincr, strincr*16

	add tmp, poly, #strincr*16
	vmov s8, tmp
	
	2:
		
		vldm twiddle_ptr!, {s9-s23}
	
		vmov s24, poly

		### load a1, a3, ..., a15
		
		load poly, poly0, poly1, poly2, poly3, #offset, #distance/4+offset, #2*distance/4+offset, #3*distance/4+offset
		load poly, poly4, poly5, poly6, poly7, #distance+offset, #5*distance/4+offset, #6*distance/4+offset, #7*distance/4+offset
		
		movw qa, #24578
		
		full_plant poly0, poly1, poly2, poly3, poly4, poly5, poly6, poly7, q, qa, tmp, plantconst
		
		### 8-NTT on a1, a3, ..., a15
		
		### layer 4
		vmov twiddle0, s9
		two_double_butterfly_plant poly0, poly4, poly1, poly5, twiddle0, twiddle0, q, qa, tmp
		two_double_butterfly_plant poly2, poly6, poly3, poly7, twiddle0, twiddle0, q, qa, tmp
		
		### layer 5
		vmov twiddle0, s10
		vmov twiddle1, s11
		two_double_butterfly_plant poly0, poly2, poly1, poly3, twiddle0, twiddle0, q, qa, tmp
		two_double_butterfly_plant poly4, poly6, poly5, poly7, twiddle1, twiddle1, q, qa, tmp
		
		### layer 6
		vmov twiddle0, s12
		vmov twiddle1, s13
		two_double_butterfly_plant poly0, poly1, poly2, poly3, twiddle0, twiddle1, q, qa, tmp
		vmov twiddle0, s14
		vmov twiddle1, s15
		two_double_butterfly_plant poly4, poly5, poly6, poly7, twiddle0, twiddle1, q, qa, tmp
		
		
		### multiply coeffs by layer 7 twiddles for later use
		
		vmov twiddle0, s16
		vmov twiddle1, s17
		mul_twiddle_plant poly0, twiddle0, q, qa, tmp
		mul_twiddle_plant poly1, twiddle1, q, qa, tmp

		vmov twiddle0, s18
		vmov twiddle1, s19
		mul_twiddle_plant poly2, twiddle0, q, qa, tmp
		mul_twiddle_plant poly3, twiddle1, q, qa, tmp

		vmov twiddle0, s20
		vmov twiddle1, s21
		mul_twiddle_plant poly4, twiddle0, q, qa, tmp
		mul_twiddle_plant poly5, twiddle1, q, qa, tmp

		vmov twiddle0, s22
		vmov twiddle1, s23
		mul_twiddle_plant poly6, twiddle0, q, qa, tmp
		mul_twiddle_plant poly7, twiddle1, q, qa, tmp


		vmov s0, poly0 // a1
		vmov s1, poly1 // a3
		vmov s2, poly2 // a5
		vmov s3, poly3 // a7
		vmov s4, poly4 // a9
		vmov s5, poly5 // a11
		vmov s6, poly6 // a13
		vmov s7, poly7 // a15
		
		
		vmov poly, s24
		
		### load a0, a2, ..., a14
		
		load poly, poly0, poly1, poly2, poly3, #0, #distance/4, #2*distance/4, #3*distance/4
		load poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		
		movw qa, #24578
		
		full_plant poly0, poly1, poly2, poly3, poly4, poly5, poly6, poly7, q, qa, tmp, plantconst
		
		### 8-NTT on a0, a2, ..., a14
		
		### layer 4
		vmov twiddle0, s9
		two_double_butterfly_plant poly0, poly4, poly1, poly5, twiddle0, twiddle0, q, qa, tmp
		two_double_butterfly_plant poly2, poly6, poly3, poly7, twiddle0, twiddle0, q, qa, tmp
		
		### layer 5
		vmov twiddle0, s10
		vmov twiddle1, s11
		two_double_butterfly_plant poly0, poly2, poly1, poly3, twiddle0, twiddle0, q, qa, tmp
		two_double_butterfly_plant poly4, poly6, poly5, poly7, twiddle1, twiddle1, q, qa, tmp

		### layer 6
		vmov twiddle0, s12
		vmov twiddle1, s13
		two_double_butterfly_plant poly0, poly1, poly2, poly3, twiddle0, twiddle1, q, qa, tmp
		vmov twiddle0, s14
		vmov twiddle1, s15
		two_double_butterfly_plant poly4, poly5, poly6, poly7, twiddle0, twiddle1, q, qa, tmp


                vmov poly, s24

		### layer 7 - 1
		### addsub: (a2, a6, a10, a14), (a3, a7, a11, a15)
		
		vmov twiddle0, s1 // load a3
		uadd16 tmp, poly1, twiddle0
		usub16 poly1, poly1, twiddle0
		str tmp, [poly, #distance/4]
		str poly1, [poly, #distance/4+offset]

		vmov twiddle0, s3 // load a7
		uadd16 tmp, poly3, twiddle0
		usub16 poly3, poly3, twiddle0
		str tmp, [poly, #3*distance/4]
		str poly3, [poly, #3*distance/4+offset]
		
		vmov twiddle0, s5 // load a11
		uadd16 tmp, poly5, twiddle0
		usub16 poly5, poly5, twiddle0
		str tmp, [poly, #5*distance/4]
		str poly5, [poly, #5*distance/4+offset]
		
		vmov twiddle0, s7 // load a15
		uadd16 tmp, poly7, twiddle0
		usub16 poly7, poly7, twiddle0
		str tmp, [poly, #7*distance/4]
		str poly7, [poly, #7*distance/4+offset]


		### layer 7 - 2
		### addsub: (a0, a4, a8, a12), (a1, a5, a9, a13)
		
		vmov twiddle0, s2 // load a5
		uadd16 tmp, poly2, twiddle0
		usub16 poly2, poly2, twiddle0
		str tmp, [poly, #2*distance/4]
		str poly2, [poly, #2*distance/4+offset]

		vmov twiddle0, s4 // load a9
		uadd16 tmp, poly4, twiddle0
		usub16 poly4, poly4, twiddle0
		str tmp, [poly, #distance]
		str poly4, [poly, #distance+offset]

		vmov twiddle0, s6 // load a13
		uadd16 tmp, poly6, twiddle0
		usub16 poly6, poly6, twiddle0
		str tmp, [poly, #6*distance/4]
		str poly6, [poly, #6*distance/4+offset]
		
		vmov twiddle0, s0 // load a1
		uadd16 tmp, poly0, twiddle0
		usub16 poly0, poly0, twiddle0
		str poly0, [poly, #offset]
		str tmp, [poly], #strincr
		
		vmov tmp, s8
		cmp.w poly, tmp
		
	bne.w 2b
	
	sub.w poly, #16*strincr
	
	
	### LAYER 8
	
	.equ distance, distance/2
	.equ strincr, 32

	add tmp, poly, #strincr*32
	vmov s8, tmp
	
	3:
	
		vmov s24, poly
	
		load poly, poly0, poly1, poly2, poly3, #0, #distance/4, #2*distance/4, #3*distance/4
		load poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		
		movw qa, #24578
		
		full_plant poly0, poly1, poly2, poly3, poly4, poly5, poly6, poly7, q, qa, tmp, plantconst
		
		### layer 8
		ldrd twiddle0, twiddle1, [twiddle_ptr], #8
		two_butterfly_plant poly0, poly1, twiddle0, twiddle1, q, qa, tmp
		ldrd twiddle0, twiddle1, [twiddle_ptr], #8
		two_butterfly_plant poly2, poly3, twiddle0, twiddle1, q, qa, tmp
		ldrd twiddle0, twiddle1, [twiddle_ptr], #8
		two_butterfly_plant poly4, poly5, twiddle0, twiddle1, q, qa, tmp
		ldrd twiddle0, twiddle1, [twiddle_ptr], #8
		two_butterfly_plant poly6, poly7, twiddle0, twiddle1, q, qa, tmp
		
		vmov poly, s24
		
		store poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		str poly1, [poly, #distance/4]
		str poly2, [poly, #2*distance/4]
		str poly3, [poly, #3*distance/4]
		str poly0, [poly], #strincr
		
		vmov tmp, s8
		cmp.w poly, tmp
		
	bne.w 3b

	pop {r4-r11, pc}
