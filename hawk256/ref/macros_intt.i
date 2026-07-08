#ifndef MACROS_NTT_I
#define MACROS_NTT_I

.macro mont_red_half a, q, tmp
	and \tmp, \a, #1
	mla \a, \q, \tmp, \a
	lsr \a, \a, #1
.endm

.macro mont_red_mul a, twiddle, q, qinv, tmp, tmp2
	umull \a, \tmp, \a, \twiddle
	mul \tmp2, \a, \qinv
	umlal \a, \tmp, \tmp2, \q
	sub \tmp2, \tmp, \q
	and \tmp, \q, \tmp2, asr #31
	add \a, \tmp2, \tmp
.endm

.macro mont_add_sub a0, a1, q, tmp
	add \tmp, \a0, \a1
	sub \tmp, \tmp, \q
	sub \a1, \a0, \a1
	and \a0, \q, \tmp, asr #31
	add \a0, \tmp, \a0
	and \tmp, \q, \a1, asr #31
	add \a1, \a1, \tmp
.endm

.macro butterfly a0, a1, twiddle, q, qinv, tmp, tmp2
	mont_add_sub \a0, \a1, \q, \tmp
	mont_red_half \a0, \q, \tmp
	mont_red_mul \a1, \twiddle, \q, \qinv, \tmp, \tmp2
.endm

#endif /* MACROS_NTT_I */
