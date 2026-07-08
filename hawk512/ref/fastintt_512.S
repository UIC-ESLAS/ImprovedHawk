#include "macros.i"
#include "macros_intt.i"

.syntax unified
.cpu cortex-m4
.thumb

.global intt_fast_512
.type intt_fast_512, %function
.align 2
intt_fast_512:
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

	
	### LAYER 8+7+6
	
	.equ distance, 16
	.equ strincr, 32
	
	movw tmp, #0
	
	1:
	
		vmov s8, tmp
		vmov s17, poly
		
		### prepare twiddle factors for each iteration
		
		add twiddle, twiddle_ptr, #256
		lsl tmp2, tmp, #2
		add twiddle, tmp2
		vldm twiddle, {s9}
		
		add twiddle, twiddle_ptr, #512
		lsl tmp2, tmp, #3
		add twiddle, tmp2
		vldm twiddle, {s10-s11}
		
		add twiddle, twiddle_ptr, #1024
		lsl tmp2, tmp, #4
		add twiddle, tmp2
		vldm twiddle, {s12-s15}
		
	
		vmov poly, s17
	
		load poly, poly0, poly1, poly2, poly3, #0, #distance/4, #2*distance/4, #3*distance/4
		load poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		
		### layer 8
		vmov twiddle, s12
		butterfly poly0, poly1, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s13
		butterfly poly2, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s14
		butterfly poly4, poly5, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s15
		butterfly poly6, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 7
		vmov twiddle, s10
		butterfly poly0, poly2, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s11
		butterfly poly4, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly5, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 6
		vmov twiddle, s9
		butterfly poly0, poly4, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly5, twiddle, q, qinv, tmp, tmp2
		butterfly poly2, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly3, poly7, twiddle, q, qinv, tmp, tmp2
		
		vmov poly, s17
		
		store poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		str poly1, [poly, #distance/4]
		str poly2, [poly, #2*distance/4]
		str poly3, [poly, #3*distance/4]
		str poly0, [poly], #strincr
		
		vmov tmp, s8
		add tmp, #1
		cmp tmp, #64
		
	bne 1b
	
	
	sub poly, #2048
	
	
	### LAYER 5+4+3
	
	.equ distance, distance*8
	.equ strincr, strincr/8
	
	movw tmp, #0
	
	2:
	
		vmov s8, tmp
		vmov s17, poly
		
		### prepare twiddle factors for each iteration
		
		add twiddle, twiddle_ptr, #32
		lsl tmp2, tmp, #2
		add twiddle, tmp2
		vldm twiddle, {s9}
		
		add twiddle, twiddle_ptr, #64
		lsl tmp2, tmp, #3
		add twiddle, tmp2
		vldm twiddle, {s10-s11}
		
		add twiddle, twiddle_ptr, #128
		lsl tmp2, tmp, #4
		add twiddle, tmp2
		vldm twiddle, {s12-s15}
		
		
		vmov poly, s17
		add tmp, poly, #strincr*8
		vmov s16, tmp
	
		3:
		
			load poly, poly0, poly1, poly2, poly3, #0, #distance/4, #2*distance/4, #3*distance/4
			load poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
			
			### layer 5
			vmov twiddle, s12
			butterfly poly0, poly1, twiddle, q, qinv, tmp, tmp2
			vmov twiddle, s13
			butterfly poly2, poly3, twiddle, q, qinv, tmp, tmp2
			vmov twiddle, s14
			butterfly poly4, poly5, twiddle, q, qinv, tmp, tmp2
			vmov twiddle, s15
			butterfly poly6, poly7, twiddle, q, qinv, tmp, tmp2
			
			### layer 4
			vmov twiddle, s10
			butterfly poly0, poly2, twiddle, q, qinv, tmp, tmp2
			butterfly poly1, poly3, twiddle, q, qinv, tmp, tmp2
			vmov twiddle, s11
			butterfly poly4, poly6, twiddle, q, qinv, tmp, tmp2
			butterfly poly5, poly7, twiddle, q, qinv, tmp, tmp2
			
			### layer 3
			vmov twiddle, s9
			butterfly poly0, poly4, twiddle, q, qinv, tmp, tmp2
			butterfly poly1, poly5, twiddle, q, qinv, tmp, tmp2
			butterfly poly2, poly6, twiddle, q, qinv, tmp, tmp2
			butterfly poly3, poly7, twiddle, q, qinv, tmp, tmp2
			
			vmov poly, s17
			
			store poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
			str poly1, [poly, #distance/4]
			str poly2, [poly, #2*distance/4]
			str poly3, [poly, #3*distance/4]
			str poly0, [poly], #strincr
			
			vmov s17, poly
			
			vmov tmp, s16
			cmp poly, tmp
			
		bne 3b
		
		add poly, #224
		
		vmov tmp, s8
		add tmp, #1
		cmp tmp, #8
	
	bne 2b
	
	
	sub poly, #2048
	
	
	### LAYER 2+1+0
	
	.equ distance, distance*8
	
	vldm twiddle_ptr!, {s8-s15}
	
	add tmp, poly, #strincr*64
	vmov s16, tmp
	
	4:

		vmov s17, poly
	
		load poly, poly0, poly1, poly2, poly3, #0, #distance/4, #2*distance/4, #3*distance/4
		load poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		
		### layer 2
		vmov twiddle, s12
		butterfly poly0, poly1, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s13
		butterfly poly2, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s14
		butterfly poly4, poly5, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s15
		butterfly poly6, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 1
		vmov twiddle, s10
		butterfly poly0, poly2, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly3, twiddle, q, qinv, tmp, tmp2
		vmov twiddle, s11
		butterfly poly4, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly5, poly7, twiddle, q, qinv, tmp, tmp2
		
		### layer 0
		vmov twiddle, s9
		butterfly poly0, poly4, twiddle, q, qinv, tmp, tmp2
		butterfly poly1, poly5, twiddle, q, qinv, tmp, tmp2
		butterfly poly2, poly6, twiddle, q, qinv, tmp, tmp2
		butterfly poly3, poly7, twiddle, q, qinv, tmp, tmp2
		
		vmov poly, s17
		
		store poly, poly4, poly5, poly6, poly7, #distance, #5*distance/4, #6*distance/4, #7*distance/4
		str poly1, [poly, #distance/4]
		str poly2, [poly, #2*distance/4]
		str poly3, [poly, #3*distance/4]
		str poly0, [poly], #strincr
		
		vmov tmp, s16
		cmp poly, tmp
		
	bne 4b

	pop {r4-r11, pc}
