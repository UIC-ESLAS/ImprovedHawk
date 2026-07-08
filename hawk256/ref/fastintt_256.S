#include "macros.i"
#include "macros_intt.i"

.syntax unified
.cpu cortex-m4
.thumb

.global intt_fast_256
.type intt_fast_256, %function
.align 2
intt_fast_256:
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

	
	### LAYER 7+6+5+4
	
	.equ strincr, 64
	.equ distance, 16
	.equ offset, 32
	
	vmov s25, twiddle_ptr
	
	movw tmp, #0
	
	1:
	
		vmov s8, tmp
		vmov s24, poly
		
	
		### prepare twiddle factors for each iteration
		
		add twiddle, twiddle_ptr, #512
		lsl tmp2, tmp, #5
		add twiddle, tmp2
		vldm twiddle, {s9-s16}
		
		add twiddle, twiddle_ptr, #256
		lsl tmp2, tmp, #4
		add twiddle, tmp2
		vldm twiddle, {s17-s20}
		
		add twiddle, twiddle_ptr, #128
		lsl tmp2, tmp, #3
		add twiddle, tmp2
		vldm twiddle, {s21-s22}
		
		add twiddle, twiddle_ptr, #64
		lsl tmp2, tmp, #2
		add twiddle, tmp2
		vldm twiddle, {s23}
		
	
		vmov poly, s24

		### load a1, a3, ..., a15
		
		load poly, poly0, poly1, poly2, poly3, #offset, #distance/4+offset, #2*distance/4+offset, #3*distance/4+offset
		load poly, poly4, poly5, poly6, poly7, #distance+offset, #5*distance/4+offset, #6*distance/4+offset, #7*distance/4+offset
		
		
		### 8-NTT on a1, a3, ..., a15
		
		### layer 7
		vmov twiddle, s13
		butterfly poly0, poly1, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s14
		butterfly poly2, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s15
		butterfly poly4, poly5, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s16
		butterfly poly6, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 6
		vmov twiddle, s19
		butterfly poly0, poly2, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s20
		butterfly poly4, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly5, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 5
		vmov twiddle, s22
		butterfly poly0, poly4, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly5, twiddle, q, qinv, tmp, tmp2
		butterfly poly2, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly3, poly7, twiddle, q, qinv, tmp, tmp2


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
		
		### layer 7
		vmov twiddle, s9
		butterfly poly0, poly1, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s10
		butterfly poly2, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s11
		butterfly poly4, poly5, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s12
		butterfly poly6, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 6
		vmov twiddle, s17
		butterfly poly0, poly2, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s18
		butterfly poly4, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly5, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 5
		vmov twiddle, s21
		butterfly poly0, poly4, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly5, twiddle, q, qinv, tmp, tmp2
		butterfly poly2, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly3, poly7, twiddle, q, qinv, tmp, tmp2


		### layer 4
		
		vmov twiddle, s23
		
		vmov twiddle_ptr, s1 // load a3
		butterfly poly1, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a2/a3
		vmov poly, s24
		str twiddle_ptr, [poly, #distance/4+offset]
		str poly1, [poly, #distance/4]

		vmov twiddle_ptr, s3 // load a7
		butterfly poly3, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a6/a7
		vmov poly, s24
		str twiddle_ptr, [poly, #3*distance/4+offset]
		str poly3, [poly, #3*distance/4]
		
		vmov twiddle_ptr, s5 // load a11
		butterfly poly5, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a10/a11
		vmov poly, s24
		str twiddle_ptr, [poly, #5*distance/4+offset]
		str poly5, [poly, #5*distance/4]
		
		vmov twiddle_ptr, s7 // load a15
		butterfly poly7, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a14/a15
		vmov poly, s24
		str twiddle_ptr, [poly, #7*distance/4+offset]
		str poly7, [poly, #7*distance/4]
		
		vmov twiddle_ptr, s2 // load a5
		butterfly poly2, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a4/a5
		vmov poly, s24
		str twiddle_ptr, [poly, #2*distance/4+offset]
		str poly2, [poly, #2*distance/4]

		vmov twiddle_ptr, s4 // load a9
		butterfly poly4, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a8/a9
		vmov poly, s24
		str twiddle_ptr, [poly, #distance+offset]
		str poly4, [poly, #distance]

		vmov twiddle_ptr, s6 // load a13
		butterfly poly6, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a12/a13
		vmov poly, s24
		str twiddle_ptr, [poly, #6*distance/4+offset]
		str poly6, [poly, #6*distance/4]
		
		vmov twiddle_ptr, s0 // load a1
		butterfly poly0, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a0/a1
		vmov poly, s24
		str twiddle_ptr, [poly, #offset]
		str poly0, [poly], #strincr
		
		
		vmov twiddle_ptr, s25
		
		vmov tmp, s8
		add tmp, #1
		cmp tmp, #16
		
	bne 1b
	
	
	sub poly, #16*strincr
	add twiddle_ptr, #4
	
	
	### LAYER 3+2+1+0
	
	.equ strincr, strincr/16
	.equ distance, distance*16
	.equ offset, offset*16
	
	vldm twiddle_ptr!, {s9-s23}
	
	add tmp, poly, #strincr*16
	vmov s8, tmp
	
	2:

		vmov s24, poly

		### load a1, a3, ..., a15
		
		load poly, poly0, poly1, poly2, poly3, #offset, #distance/4+offset, #2*distance/4+offset, #3*distance/4+offset
		load poly, poly4, poly5, poly6, poly7, #distance+offset, #5*distance/4+offset, #6*distance/4+offset, #7*distance/4+offset
		
		
		### 8-NTT on a1, a3, ..., a15
		
		### layer 3
		vmov twiddle, s20
		butterfly poly0, poly1, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s21
		butterfly poly2, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s22
		butterfly poly4, poly5, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s23
		butterfly poly6, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 2
		vmov twiddle, s14
		butterfly poly0, poly2, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s15
		butterfly poly4, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly5, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 1
		vmov twiddle, s11
		butterfly poly0, poly4, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly5, twiddle, q, qinv, tmp, tmp2
		butterfly poly2, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly3, poly7, twiddle, q, qinv, tmp, tmp2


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
		
		### layer 3
		vmov twiddle, s16
		butterfly poly0, poly1, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s17
		butterfly poly2, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s18
		butterfly poly4, poly5, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s19
		butterfly poly6, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 2
		vmov twiddle, s12
		butterfly poly0, poly2, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s13
		butterfly poly4, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly5, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 1
		vmov twiddle, s10
		butterfly poly0, poly4, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly5, twiddle, q, qinv, tmp, tmp2
		butterfly poly2, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly3, poly7, twiddle, q, qinv, tmp, tmp2


		### layer 0
		
		vmov twiddle, s9
		
		vmov twiddle_ptr, s1 // load a3
		butterfly poly1, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a2/a3
		vmov poly, s24
		str twiddle_ptr, [poly, #distance/4+offset]
		str poly1, [poly, #distance/4]

		vmov twiddle_ptr, s3 // load a7
		butterfly poly3, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a6/a7
		vmov poly, s24
		str twiddle_ptr, [poly, #3*distance/4+offset]
		str poly3, [poly, #3*distance/4]
		
		vmov twiddle_ptr, s5 // load a11
		butterfly poly5, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a10/a11
		vmov poly, s24
		str twiddle_ptr, [poly, #5*distance/4+offset]
		str poly5, [poly, #5*distance/4]
		
		vmov twiddle_ptr, s7 // load a15
		butterfly poly7, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a14/a15
		vmov poly, s24
		str twiddle_ptr, [poly, #7*distance/4+offset]
		str poly7, [poly, #7*distance/4]
		
		vmov twiddle_ptr, s2 // load a5
		butterfly poly2, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a4/a5
		vmov poly, s24
		str twiddle_ptr, [poly, #2*distance/4+offset]
		str poly2, [poly, #2*distance/4]

		vmov twiddle_ptr, s4 // load a9
		butterfly poly4, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a8/a9
		vmov poly, s24
		str twiddle_ptr, [poly, #distance+offset]
		str poly4, [poly, #distance]

		vmov twiddle_ptr, s6 // load a13
		butterfly poly6, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a12/a13
		vmov poly, s24
		str twiddle_ptr, [poly, #6*distance/4+offset]
		str poly6, [poly, #6*distance/4]
		
		vmov twiddle_ptr, s0 // load a1
		butterfly poly0, twiddle_ptr, twiddle, q, qinv, tmp, tmp2
		### store a0/a1
		vmov poly, s24
		str twiddle_ptr, [poly, #offset]
		str poly0, [poly], #strincr
		
		
		vmov tmp, s8
		cmp poly, tmp
		
	bne 2b

	pop {r4-r11, pc}
