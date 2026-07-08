.syntax unified
.cpu cortex-m4
.thumb


.macro compare_78_bit result, hi, lo_hi, lo_lo, s_odd, s0_odd, s1_odd, thi, tlo0, tlo1, tlo2, tlo3, cc, x0, x1, x2, x3, x4
	vmov \tlo0, \tlo1, \x0, \x1
	vmov \tlo2, \tlo3, \x2, \x3
	vmov \thi, \x4
	mul \tlo0, \tlo0, \s0_odd
	mla \tlo0, \tlo1, \s1_odd, \tlo0
	mul \tlo2, \tlo2, \s0_odd
	mla \tlo2, \tlo3, \s1_odd, \tlo2
	smuadx \thi, \thi, \s_odd
	subs \cc, \tlo0, \lo_lo
	sbcs \cc, \tlo2, \lo_hi
	sbcs \cc, \thi, \hi
	adc \result, \result, #0
.endm

.macro compare_64_bit result, lo_hi, lo_lo, s0_odd, s1_odd, tlo0, tlo1, tlo2, tlo3, cc, s_nz
	mul \tlo0, \tlo0, \s0_odd
	mla \tlo0, \tlo1, \s1_odd, \tlo0
	mul \tlo2, \tlo2, \s0_odd
	mla \tlo2, \tlo3, \s1_odd, \tlo2
	subs \cc, \lo_lo, \tlo0
	sbc \cc, \lo_hi, \tlo2
	and \cc, \s_nz, \cc, lsr #31
	add \result, \result, \cc
.endm

.macro compare_32_bit result, lo_lo, s0_odd, s1_odd, tlo0, tlo1, cc, s_nz, x0, x1
	vmov \tlo0, \tlo1, \x0, \x1
	mul \tlo0, \tlo0, \s0_odd
	mla \tlo0, \tlo1, \s1_odd, \tlo0
	sub \cc, \lo_lo, \tlo0
	and \cc, \s_nz, \cc, lsr #31
	add \result, \result, \cc
.endm


.global fast_gauss
.type fast_gauss, %function
.align 2
fast_gauss:
	push {r4-r11, lr}

	result    .req r0
	hi        .req r1
	lo_hi     .req r2
	lo_lo     .req r3
	s0_odd    .req r4
	s1_odd    .req r5
	thi       .req r6
	tlo0      .req r7
	tlo1      .req r8
	tlo2      .req r9
	tlo3      .req r10
	cc        .req r11
	s_nz      .req r12
	s_odd     .req r14
	tablo_ptr .req r14

	ldr s_odd, [sp, #36]
	### To get bottom 16-bit value (0 or 1) of s_odd
	uxth s0_odd, s_odd
	### To get top 16-bit value (0 or 1) of s_odd
	lsr s1_odd, s_odd, #16
	
	
	compare_78_bit result, hi, lo_hi, lo_lo, s_odd, s0_odd, s1_odd, thi, tlo0, tlo1, tlo2, tlo3, cc, s6, s7, s8, s9, s1
	compare_78_bit result, hi, lo_hi, lo_lo, s_odd, s0_odd, s1_odd, thi, tlo0, tlo1, tlo2, tlo3, cc, s10, s11, s12, s13, s2
	compare_78_bit result, hi, lo_hi, lo_lo, s_odd, s0_odd, s1_odd, thi, tlo0, tlo1, tlo2, tlo3, cc, s14, s15, s16, s17, s3
	compare_78_bit result, hi, lo_hi, lo_lo, s_odd, s0_odd, s1_odd, thi, tlo0, tlo1, tlo2, tlo3, cc, s18, s19, s20, s21, s4
	compare_78_bit result, hi, lo_hi, lo_lo, s_odd, s0_odd, s1_odd, thi, tlo0, tlo1, tlo2, tlo3, cc, s22, s23, s24, s25, s5
	
	sub s_nz, hi, #1
	lsr s_nz, s_nz, #31
	
	vmov tablo_ptr, s0
	
	ldm tablo_ptr!, {r7-r10}
	compare_64_bit result, lo_hi, lo_lo, s0_odd, s1_odd, tlo0, tlo1, tlo2, tlo3, cc, s_nz
	ldm tablo_ptr!, {r7-r10}
	compare_64_bit result, lo_hi, lo_lo, s0_odd, s1_odd, tlo0, tlo1, tlo2, tlo3, cc, s_nz
	ldm tablo_ptr!, {r7-r10}
	compare_64_bit result, lo_hi, lo_lo, s0_odd, s1_odd, tlo0, tlo1, tlo2, tlo3, cc, s_nz
	ldm tablo_ptr!, {r7-r10}
	compare_64_bit result, lo_hi, lo_lo, s0_odd, s1_odd, tlo0, tlo1, tlo2, tlo3, cc, s_nz
	ldm tablo_ptr!, {r7-r10}
	compare_64_bit result, lo_hi, lo_lo, s0_odd, s1_odd, tlo0, tlo1, tlo2, tlo3, cc, s_nz
	
	sub lo_hi, lo_hi, #1
	and s_nz, s_nz, lo_hi, lsr #31
	
	compare_32_bit result, lo_lo, s0_odd, s1_odd, tlo0, tlo1, cc, s_nz, s26, s27
	compare_32_bit result, lo_lo, s0_odd, s1_odd, tlo0, tlo1, cc, s_nz, s28, s29
	compare_32_bit result, lo_lo, s0_odd, s1_odd, tlo0, tlo1, cc, s_nz, s30, s31
	

	pop {r4-r11, pc}
