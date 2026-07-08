#include "macros.i"
#include "macros_ntt.i"

.syntax unified
.cpu cortex-m4
.thumb

.global ntt_fast_256
.type ntt_fast_256, %function
.align 2
ntt_fast_256:
	push {r4-r11, r14}
	
	poly        .req r0
	twiddle_ptr .req r1
	q           .req r2
	qinv        .req r3
	poly0       .req r4
	poly1       .req r5
	poly2       .req r6
	poly3       .req r7
	poly4       .req r8
	poly5       .req r9
	poly6      .req r10
	poly7      .req r11
	twiddle    .req r12
	tmp        .req r14
	tmp2        .req r0
	
	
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
		
		
		### 8-NTT on a1, a3, ..., a15
		
		### layer 0
		vmov twiddle, s9
		butterfly poly0, poly4, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly5, twiddle, q, qinv, tmp, tmp2
		butterfly poly2, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly3, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 1
		vmov twiddle, s10
		butterfly poly0, poly2, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s11
		butterfly poly4, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly5, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 2
		vmov twiddle, s12
		butterfly poly0, poly1, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s13
		butterfly poly2, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s14
		butterfly poly4, poly5, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s15
		butterfly poly6, poly7, twiddle, q, qinv, tmp, tmp2
		
		
		### multiply coeffs by layer 3 twiddles for later use
		
		vmov twiddle, s16
		mont_red_mul poly0, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s17
		mont_red_mul poly1, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s18
		mont_red_mul poly2, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s19
		mont_red_mul poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s20
		mont_red_mul poly4, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s21
		mont_red_mul poly5, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s22
		mont_red_mul poly6, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s23
		mont_red_mul poly7, twiddle, q, qinv, tmp, tmp2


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
		
		
		### 8-NTT on a0, a2, ..., a14
		
		### layer 0
		vmov twiddle, s9
		butterfly poly0, poly4, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly5, twiddle, q, qinv, tmp, tmp2
		butterfly poly2, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly3, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 1
		vmov twiddle, s10
		butterfly poly0, poly2, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s11
		butterfly poly4, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly5, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 2
		vmov twiddle, s12
		butterfly poly0, poly1, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s13
		butterfly poly2, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s14
		butterfly poly4, poly5, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s15
		butterfly poly6, poly7, twiddle, q, qinv, tmp, tmp2


		### layer 3 - 1
		### addsub: (a2, a6, a10, a14), (a3, a7, a11, a15)
		
		vmov tmp, s1 // load a3
		mont_add_sub poly1, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #distance/4+offset]
		str poly1, [poly, #distance/4]

		vmov tmp, s3 // load a7
		mont_add_sub poly3, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #3*distance/4+offset]
		str poly3, [poly, #3*distance/4]
		
		vmov tmp, s5 // load a11
		mont_add_sub poly5, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #5*distance/4+offset]
		str poly5, [poly, #5*distance/4]
		
		vmov tmp, s7 // load a15
		mont_add_sub poly7, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #7*distance/4+offset]
		str poly7, [poly, #7*distance/4]


		### layer 3 - 2
		### addsub: (a0, a4, a8, a12), (a1, a5, a9, a13)
		
		vmov tmp, s2 // load a5
		mont_add_sub poly2, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #2*distance/4+offset]
		str poly2, [poly, #2*distance/4]

		vmov tmp, s4 // load a9
		mont_add_sub poly4, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #distance+offset]
		str poly4, [poly, #distance]

		vmov tmp, s6 // load a13
		mont_add_sub poly6, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #6*distance/4+offset]
		str poly6, [poly, #6*distance/4]
		
		vmov tmp, s0 // load a1
		mont_add_sub poly0, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #offset]
		str poly0, [poly], #strincr
		
		vmov tmp, s8
		cmp poly, tmp
		
	bne 1b

	sub poly, #16*strincr


	### LAYER 4+5+6+7
	
	.equ distance, distance/16
	.equ offset, offset/16
	.equ strincr, strincr*16
	
	movw tmp, #0
	
	2:
	
		vmov s8, tmp
		vmov s24, poly
		
	
		### prepare twiddle factors for each iteration
		
		lsl tmp2, tmp, #2
		add twiddle, twiddle_ptr, tmp2
		vldm twiddle, {s9}
		
		add twiddle, twiddle_ptr, #64
		lsl tmp2, tmp, #3
		add twiddle, tmp2
		vldm twiddle, {s10-s11}
		
		add twiddle, twiddle_ptr, #192
		lsl tmp2, tmp, #4
		add twiddle, tmp2
		vldm twiddle, {s12-s15}
		
		add twiddle, twiddle_ptr, #448
		lsl tmp2, tmp, #5
		add twiddle, tmp2
		vldm twiddle, {s16-s23}
		
	
		vmov poly, s24

		### load a1, a3, ..., a15
		
		load poly, poly0, poly1, poly2, poly3, #offset, #distance/4+offset, #2*distance/4+offset, #3*distance/4+offset
		load poly, poly4, poly5, poly6, poly7, #distance+offset, #5*distance/4+offset, #6*distance/4+offset, #7*distance/4+offset
		
		
		### 8-NTT on a1, a3, ..., a15
		
		### layer 4
		vmov twiddle, s9
		butterfly poly0, poly4, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly5, twiddle, q, qinv, tmp, tmp2
		butterfly poly2, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly3, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 5
		vmov twiddle, s10
		butterfly poly0, poly2, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s11
		butterfly poly4, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly5, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 6
		vmov twiddle, s12
		butterfly poly0, poly1, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s13
		butterfly poly2, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s14
		butterfly poly4, poly5, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s15
		butterfly poly6, poly7, twiddle, q, qinv, tmp, tmp2
		
		
		### multiply coeffs by layer 7 twiddles for later use
		
		vmov twiddle, s16
		mont_red_mul poly0, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s17
		mont_red_mul poly1, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s18
		mont_red_mul poly2, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s19
		mont_red_mul poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s20
		mont_red_mul poly4, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s21
		mont_red_mul poly5, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s22
		mont_red_mul poly6, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s23
		mont_red_mul poly7, twiddle, q, qinv, tmp, tmp2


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
		
		
		### 8-NTT on a0, a2, ..., a14
		
		### layer 4
		vmov twiddle, s9
		butterfly poly0, poly4, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly5, twiddle, q, qinv, tmp, tmp2
		butterfly poly2, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly3, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 5
		vmov twiddle, s10
		butterfly poly0, poly2, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s11
		butterfly poly4, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly5, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 6
		vmov twiddle, s12
		butterfly poly0, poly1, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s13
		butterfly poly2, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s14
		butterfly poly4, poly5, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s15
		butterfly poly6, poly7, twiddle, q, qinv, tmp, tmp2


		### layer 7 - 1
		### addsub: (a2, a6, a10, a14), (a3, a7, a11, a15)
		
		vmov tmp, s1 // load a3
		mont_add_sub poly1, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #distance/4+offset]
		str poly1, [poly, #distance/4]

		vmov tmp, s3 // load a7
		mont_add_sub poly3, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #3*distance/4+offset]
		str poly3, [poly, #3*distance/4]
		
		vmov tmp, s5 // load a11
		mont_add_sub poly5, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #5*distance/4+offset]
		str poly5, [poly, #5*distance/4]
		
		vmov tmp, s7 // load a15
		mont_add_sub poly7, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #7*distance/4+offset]
		str poly7, [poly, #7*distance/4]


		### layer 7 - 2
		### addsub: (a0, a4, a8, a12), (a1, a5, a9, a13)
		
		vmov tmp, s2 // load a5
		mont_add_sub poly2, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #2*distance/4+offset]
		str poly2, [poly, #2*distance/4]

		vmov tmp, s4 // load a9
		mont_add_sub poly4, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #distance+offset]
		str poly4, [poly, #distance]

		vmov tmp, s6 // load a13
		mont_add_sub poly6, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #6*distance/4+offset]
		str poly6, [poly, #6*distance/4]
		
		vmov tmp, s0 // load a1
		mont_add_sub poly0, tmp, q, tmp2
		vmov poly, s24
		str tmp, [poly, #offset]
		str poly0, [poly], #strincr
		
		vmov tmp, s8
		add tmp, #1
		cmp tmp, #16
		
	bne 2b

	pop {r4-r11, pc}
