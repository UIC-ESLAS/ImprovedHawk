#ifndef MACROS_I
#define MACROS_I

.macro load a, a0, a1, a2, a3, mem0, mem1, mem2, mem3
	ldr.w \a0, [\a, \mem0]
	ldr.w \a1, [\a, \mem1]
	ldr.w \a2, [\a, \mem2]
	ldr.w \a3, [\a, \mem3]
.endm

.macro loadh a, a0, a1, a2, a3, mem0, mem1, mem2, mem3
	ldrh \a0, [\a, \mem0]
	ldrh \a1, [\a, \mem1]
	ldrh \a2, [\a, \mem2]
	ldrh \a3, [\a, \mem3]
.endm

.macro store a, a0, a1, a2, a3, mem0, mem1, mem2, mem3
	str.w \a0, [\a, \mem0]
	str.w \a1, [\a, \mem1]
	str.w \a2, [\a, \mem2]
	str.w \a3, [\a, \mem3]
.endm

.macro storeh a, a0, a1, a2, a3, mem0, mem1, mem2, mem3
	strh \a0, [\a, \mem0]
	strh \a1, [\a, \mem1]
	strh \a2, [\a, \mem2]
	strh \a3, [\a, \mem3]
.endm

#endif /* MACROS_I */
