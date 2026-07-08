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
	
	
	### LAYER 0+1+2
	
	.equ distance, 1024
	.equ strincr, 4
	
	vldm twiddle_ptr!, {s8-s15}
	
	add tmp, poly, #strincr*64
	vmov s16, tmp
	
	1:

		vmov s17, poly
	
		load poly, poly0, poly1, poly2, poly3, #0, #distance/4, #2*distance/4, #3*distance/4
		load poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		
		movw qa, #24578
		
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
		
		full_plant poly0, poly1, poly2, poly3, poly4, poly5, poly6, poly7, q, qa, tmp, plantconst
		
		vmov poly, s17
		
		store poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		str poly1, [poly, #distance/4]
		str poly2, [poly, #2*distance/4]
		str poly3, [poly, #3*distance/4]
		str poly0, [poly], #strincr
		
		vmov tmp, s16
		cmp.w poly, tmp
		
	bne.w 1b

	sub.w poly, #64*strincr


	### LAYER 3+4+5
	
	.equ distance, distance/8

	movw tmp, #0

	2:

		vmov s8, tmp
		
		vldm twiddle_ptr!, {s9-s15}

		add tmp, poly, #strincr*8
		vmov s16, tmp
		
		3:
			
			vmov s17, poly
		
			load poly, poly0, poly1, poly2, poly3, #0, #distance/4, #2*distance/4, #3*distance/4
			load poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
			
			movw qa, #24578
		
		        ### layer 3
		        vmov twiddle0, s9
		        two_double_butterfly_plant poly0, poly4, poly1, poly5, twiddle0, twiddle0, q, qa, tmp
		        two_double_butterfly_plant poly2, poly6, poly3, poly7, twiddle0, twiddle0, q, qa, tmp
		        
		        ### layer 4
		        vmov twiddle0, s10
		        vmov twiddle1, s11
		        two_double_butterfly_plant poly0, poly2, poly1, poly3, twiddle0, twiddle0, q, qa, tmp
		        two_double_butterfly_plant poly4, poly6, poly5, poly7, twiddle1, twiddle1, q, qa, tmp
		        
		        ### layer 5
		        vmov twiddle0, s12
		        vmov twiddle1, s13
		        two_double_butterfly_plant poly0, poly1, poly2, poly3, twiddle0, twiddle1, q, qa, tmp
		        vmov twiddle0, s14
		        vmov twiddle1, s15
		        two_double_butterfly_plant poly4, poly5, poly6, poly7, twiddle0, twiddle1, q, qa, tmp
			
			vmov poly, s17
			
			store poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
			str poly1, [poly, #distance/4]
			str poly2, [poly, #2*distance/4]
			str poly3, [poly, #3*distance/4]
			str poly0, [poly], #strincr
			
			vmov tmp, s16
			cmp.w poly, tmp
			
		bne.w 3b
		
		add poly, #224
		
		vmov tmp, s8
		add tmp, #1
		cmp tmp, #8
		
	bne.w 2b
	
	sub.w poly, #2048
	
	
	### LAYER 6+7+8+9
	
	.equ distance, distance/8
	.equ strincr, strincr*8

	add tmp, poly, #strincr*64
	vmov s16, tmp
	
	3:
	
		vmov s17, poly
	
		load poly, poly0, poly1, poly2, poly3, #0, #distance/4, #2*distance/4, #3*distance/4
		load poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		
		movw qa, #24578
		
		### layer 6
		ldr twiddle0, [twiddle_ptr], #4
		two_double_butterfly_plant poly0, poly4, poly1, poly5, twiddle0, twiddle0, q, qa, tmp
		two_double_butterfly_plant poly2, poly6, poly3, poly7, twiddle0, twiddle0, q, qa, tmp
		
		full_plant poly0, poly1, poly2, poly3, poly4, poly5, poly6, poly7, q, qa, tmp, plantconst
		
		### layer 7
		ldrd twiddle0, twiddle1, [twiddle_ptr], #8
		two_double_butterfly_plant poly0, poly2, poly1, poly3, twiddle0, twiddle0, q, qa, tmp
		two_double_butterfly_plant poly4, poly6, poly5, poly7, twiddle1, twiddle1, q, qa, tmp
		
		### layer 8
		ldrd twiddle0, twiddle1, [twiddle_ptr], #8
		two_double_butterfly_plant poly0, poly1, poly2, poly3, twiddle0, twiddle1, q, qa, tmp
		ldrd twiddle0, twiddle1, [twiddle_ptr], #8
		two_double_butterfly_plant poly4, poly5, poly6, poly7, twiddle0, twiddle1, q, qa, tmp
		
		### layer 9
		ldrd twiddle0, twiddle1, [twiddle_ptr], #8
		two_butterfly_plant poly0, poly1, twiddle0, twiddle1, q, qa, tmp
		ldrd twiddle0, twiddle1, [twiddle_ptr], #8
		two_butterfly_plant poly2, poly3, twiddle0, twiddle1, q, qa, tmp
		ldrd twiddle0, twiddle1, [twiddle_ptr], #8
		two_butterfly_plant poly4, poly5, twiddle0, twiddle1, q, qa, tmp
		ldrd twiddle0, twiddle1, [twiddle_ptr], #8
		two_butterfly_plant poly6, poly7, twiddle0, twiddle1, q, qa, tmp
		
		vmov poly, s17
		
		store poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		str poly1, [poly, #distance/4]
		str poly2, [poly, #2*distance/4]
		str poly3, [poly, #3*distance/4]
		str poly0, [poly], #strincr
		
		vmov tmp, s16
		cmp.w poly, tmp
		
	bne.w 3b

	pop {r4-r11, pc}
