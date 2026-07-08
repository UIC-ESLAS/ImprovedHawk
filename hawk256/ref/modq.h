/*
 * This file is supposed to be included only with the Q macro already
 * defined to the value of the modulus (as a literal constant).
 * Moreover, Q is explicitly undefined at the end of this file.
 *
 * It is assumed that the file that includes this file already included
 * "ng_inner.h".
 */

#ifndef Q
#error Modulus was not defined!
#endif

/*
 * Q0I = -1/q mod 2^32
 * R = 2^32 mod q
 * R2 = 2^64 mod q
 * MSF = multiplier for mq_set()
 */
#if Q == 12289
#define Q0I   4143984639
#define R          10952
#define R2          5664
#define MSF           13
#elif Q == 18433
#define Q0I   3955247103
#define R           4564
#define R2           806
#define MSF           19
#else
#error Unknown modulus
#endif

#define Q0Ilo   ((uint32_t)Q0I & 0xFFFF)
#define Q0Ihi   ((uint32_t)Q0I >> 16)
#define Zq(name)              Zq_(Q, name)
#define Zq_(modulus, name)    Zq__(modulus, name)
#define Zq__(modulus, name)   mq ## modulus ## _ ## name

/*
 * To avoid spurious warnings about unused functions, we tag them with
 * a specific attribute.
 */
#if defined __GNUC__ || defined __clang__
#define MQ_UNUSED   __attribute__ ((unused))
#else
#define MQ_UNUSED
#endif

/*
 * IMPLEMENTATION NOTES:
 * ---------------------
 *
 * Values are kept in the [1..q] range (i.e. 0 is represented as q, not as 0).
 * Montgomery reduction of an integer x is:
 *    x <- x * Q0I
 *    x <- (x >> 16) * Q
 *    x <- (x >> 16) + 1
 * This works for all x in the [1..m] range, with:
 *    m = 2^32 - (2^16 - 1)*(q - 1)
 * The output is in the expected [1..q] range. Note that it does not work
 * for x = 0 (it returns 1 in that case, which is wrong). For the supported
 * values q (up to 18433), this implies that we can add together up to 9
 * products of reduced values, and apply one mutualized Montgomery reduction.
 *
 * When using AVX2, we keep values over 16 bits each, and can perform 16
 * Montgomery reductions in parallel.
 */

MQ_UNUSED
static inline uint32_t
Zq(add)(uint32_t x, uint32_t y)
{
	x = Q - (x + y);
	x += Q & (x >> 16);
	return Q - x;
}

MQ_UNUSED
static inline uint32_t
Zq(sub)(uint32_t x, uint32_t y)
{
	y -= x;
	y += Q & (y >> 16);
	return Q - y;
}

MQ_UNUSED
static inline uint32_t
Zq(neg)(uint32_t x)
{
	return Zq(sub)(Q, x);
}

MQ_UNUSED
static inline uint32_t
Zq(half)(uint32_t x)
{
	return (x >> 1) + (((Q + 1) >> 1) & -(x & 1));
}

MQ_UNUSED
static inline uint32_t
Zq(montyred)(uint32_t x)
{
	x *= Q0I;
	x = (x >> 16) * Q;
	return (x >> 16) + 1;
}

MQ_UNUSED
static inline uint32_t
Zq(montymul)(uint32_t x, uint32_t y)
{
	return Zq(montyred)(x * y);
}

MQ_UNUSED
static inline uint32_t
Zq(montysqr)(uint32_t x)
{
	return Zq(montyred)(x * x);
}

MQ_UNUSED
static inline uint32_t
Zq(tomonty)(uint32_t x)
{
	return Zq(montyred(x * R2));
}

/*
 * Reduce an integer x (signed) modulo q, into the [1..q] range.
 * Maximum input range for |x| is:
 *    q      max(|x|)
 *   12289    158876
 *   18433    326159
 */
MQ_UNUSED
static inline uint32_t
Zq(set)(int32_t x)
{
	return Zq(montyred)((uint32_t)(x + (int32_t)Q * MSF) * R);
}

/*
 * Same as mq_set(), but for a small input guaranteed to be lower than
 * q/2 (e.g. x is really an int8_t).
 */
MQ_UNUSED
static inline int16_t
Zq(set_small)(int x)
{
	return (int16_t)x;
}

/*
 * Convert back an integer from [1..q] representation to [0..q-1]
 * representation.
 */
MQ_UNUSED
static inline uint32_t
Zq(unorm)(uint32_t x)
{
	return x & ((x - Q) >> 16);
}

/*
 * Convert back an integer from [1..q] representation to a signed
 * value in [-(q-1)/2..+(q-1)/2].
 */
MQ_UNUSED
static inline int32_t
Zq(snorm)(uint32_t x)
{
	x -= Q & (((Q >> 1) - x) >> 16);
	return *(int32_t *)&x;
}

/*
 * Division modulo q. If the divisor is not invertible (i.e. it is zero),
 * then zero is returned (represented as q).
 */
MQ_UNUSED
static uint32_t
Zq(div)(uint32_t x, uint32_t y)
{
	/* TODO: try binary GCD */
#if Q == 12289
	uint32_t y1, y2, y3, y163, y323, yt;
	y1 = Zq(tomonty(y));            /* y in Montgomery representation */
	y2 = Zq(montysqr)(y1);          /* y^2 */
	y3 = Zq(montymul)(y2, y1);      /* y^3 */
	yt = Zq(montymul)(y3, y2);      /* y^5 */
	yt = Zq(montysqr)(yt);          /* y^10 */
	yt = Zq(montysqr)(yt);          /* y^20 */
	yt = Zq(montysqr)(yt);          /* y^40 */
	yt = Zq(montysqr)(yt);          /* y^80 */
	yt = Zq(montysqr)(yt);          /* y^160 */
	y163 = Zq(montymul)(yt, y3);    /* y^163 */
	y323 = Zq(montymul)(y163, yt);  /* y^323 */
	yt = Zq(montysqr)(y323);        /* y^646 */
	yt = Zq(montysqr)(yt);          /* y^1292 */
	yt = Zq(montymul)(yt, y163);    /* y^1455 */
	yt = Zq(montysqr)(yt);          /* y^2910 */
	yt = Zq(montysqr)(yt);          /* y^5820 */
	yt = Zq(montymul)(yt, y323);    /* y^6143 */
	yt = Zq(montysqr)(yt);          /* y^12286 */
	yt = Zq(montymul)(yt, y1);      /* y^12287 = 1/y */
	return Zq(montymul)(yt, x);
#elif Q == 18433
	uint32_t y1, y7, y28, y35, y63, yt;
	y1 = Zq(tomonty(y));            /* y in Montgomery representation */
	yt = Zq(montysqr)(y1);          /* y^2 */
	yt = Zq(montymul)(yt, y1);      /* y^3 */
	yt = Zq(montysqr)(yt);          /* y^6 */
	y7 = Zq(montymul)(yt, y1);      /* y^7 */
	yt = Zq(montysqr)(y7);          /* y^14 */
	y28 = Zq(montysqr)(yt);         /* y^28 */
	y35 = Zq(montymul)(y28, y7);    /* y^35 */
	y63 = Zq(montymul)(y35, y28);   /* y^63 */
	yt = Zq(montysqr)(y63);         /* y^126 */
	yt = Zq(montysqr)(yt);          /* y^252 */
	yt = Zq(montymul)(yt, y35);     /* y^287 */
	yt = Zq(montysqr)(yt);          /* y^574 */
	yt = Zq(montysqr)(yt);          /* y^1148 */
	yt = Zq(montysqr)(yt);          /* y^2296 */
	yt = Zq(montysqr)(yt);          /* y^4592 */
	yt = Zq(montysqr)(yt);          /* y^9184 */
	yt = Zq(montysqr)(yt);          /* y^18368 */
	yt = Zq(montymul)(yt, y63);     /* y^18431 = 1/y */
	return Zq(montymul)(yt, x);
#else
#error Unknown modulus
#endif
}

/* TODO: div_x16() */

/*
 * mq_GM[x] = (2^32)*(g^rev(x)) mod q, with g a 2048-th root of 1 modulo q,
 * and rev() is the bit-reversal function over 10 bits.
 *     q      g
 *   12289    7
 *   18433   19
 */

static const int32_t zetas_asm_plant[256] = {349497, 3778061394, 2496456294, 1413015932, 3838873853, 252336756, 2004714168, 2850147148, 1237917989, 3070330190, 3405497708, 1265528244, 3719695414, 423590233, 1116642568, 2048051783, 2610042784, 810483291, 3886055934, 440366083, 1533592359, 1618869601, 2283612688, 839142036, 154477626, 2512183654, 3922054114, 136303788, 270161097, 2955345713, 1320399255, 922322296, 3961197765, 4018864752, 847879459, 116731962, 499081561, 592746728, 123721900, 1698904389, 3277232349, 1991433287, 1751678419, 3427865509, 999211612, 3929743045, 3377537957, 3176227748, 1053383631, 703537242, 3145472021, 254783234, 1132719425, 355438339, 2587674983, 570378927, 2518125102, 9436417, 3223409828, 2979810495, 3791691773, 3963294747, 1777541189, 3831534419, 1006900544, 1147747791, 2515329126, 3564868291, 537176722, 84578248, 1647528346, 2847001676, 3359014622, 1294536486, 1754124897, 4104491491, 4098200547, 1693661935, 3334899336, 3003925780, 2484922897, 3680202265, 2999382321, 350195885, 1751328922, 1778240183, 2797722615, 2555870766, 3733325792, 2973869048, 3989157517, 3255214045, 3199294543, 1297332461, 1181998487, 4170895900, 3404449218, 2816245950, 3443243373, 1274265666, 2104670279, 1043947215, 3398158274, 3530617595, 2184355571, 3448485826, 3244379642, 1679332563, 3053204842, 1271120194, 1208909747, 50677050, 2358055525, 3922753107, 748971838, 4153770552, 2671554237, 408212369, 1844295095, 3873124549, 1135165903, 3335947827, 3923801598, 3493221428, 3340491287, 2920745520, 2585927499, 2229091173, 172301968, 2863428030, 2392306221, 832152098, 2779199279, 4142936149, 481606717, 668238056, 2001918193, 1080294891, 4266658048, 3301697132, 167758508, 357185823, 3145473, 757010267, 1368280330, 4255474148, 2575792089, 4239047794, 1100565711, 4293918806, 1550717707, 2690427069, 2785140727, 3945470405, 3432408969, 118479447, 2023936497, 190126309, 1270770697, 1725815649, 1849188052, 945039594, 3796584730, 2668408765, 581213331, 3673911321, 1755522885, 3259408008, 2583830517, 3710258998, 1495147701, 2431799369, 2551327306, 1175707543, 590300250, 1417908888, 3151762965, 3299949647, 2752288019, 759806242, 1528000409, 2036867882, 3228652281, 826909645, 2835118782, 3042370438, 482655207, 3412487646, 2532803971, 3489376962, 1416510901, 924419278, 1815636350, 3323365939, 2584180014, 518653387, 3131841643, 3883609456, 2807858024, 3961896759, 2985052948, 289033930, 2015548572, 3160150891, 3356218647, 2904668663, 3257311027, 3466659664, 1001308594, 1863517424, 1226734089, 2275923756, 3723539879, 3327559902, 865354303, 41240634, 767844670, 2524066549, 569679933, 3551936906, 1889729691, 1113497096, 3891997381, 3287018262, 3508948788, 2880203881, 2555171772, 4246037732, 3647349557, 1380163224, 3143025543, 1555960160, 837394552, 3456524255, 3106677866, 2480728934, 3198945046, 3246476623, 234512414, 1054082624, 84927745, 472170301, 2683437131, 4041232553, 2773257832, 45434596, 991522681, 2416771003, 2352114078, 146788695, 3533763067, 539623201, 1392745112, 1714282252, 1234073523, 166360521};

/*
 * mq_iGM[x] = (2^32)*((1/g)^rev(x)) mod q.
 */

static const int32_t zetas_inv_asm_plant[256] = {4128606776, 3060893774, 2580685045, 2902222185, 3755344096, 761204230, 4148178602, 1942853219, 1878196294, 3303444616, 4249532701, 1521709465, 253734744, 1611530166, 3822796996, 4210039552, 3240884673, 4060454883, 1048490674, 1096022251, 1814238363, 1188289431, 838443042, 3457572745, 2739007137, 1151941754, 2914804073, 647617740, 48929565, 1739795525, 1414763416, 786018509, 1007949035, 402969916, 3181470201, 2405237606, 743030391, 3725287364, 1770900748, 3527122627, 4253726663, 3429612994, 967407395, 571427418, 2019043541, 3068233208, 2431449873, 3293658703, 828307633, 1037656270, 1390298634, 938748650, 1134816406, 2279418725, 4005933367, 1309914349, 333070538, 1487109273, 411357841, 1163125654, 3776313910, 1710787283, 971601358, 2479330947, 3370548019, 2878456396, 805590335, 1762163326, 882479651, 3812312090, 1252596859, 1459848515, 3468057652, 1066315016, 2258099415, 2766966888, 3535161055, 1542679278, 995017650, 1143204332, 2877058409, 3704667047, 3119259754, 1743639991, 1863167928, 2799819596, 584708299, 1711136780, 1035559289, 2539444412, 621055976, 3713753966, 1626558532, 498382567, 3349927703, 2445779245, 2569151648, 3024196600, 4104840988, 2271030800, 4176487850, 862558328, 349496892, 1509826570, 1604540228, 2744249590, 1048491, 3194401586, 55919503, 1719175208, 39493149, 2926686967, 3537957030, 4291821824, 3937781474, 4127208789, 993270165, 28309249, 3214672406, 2293049104, 3626729241, 3813360580, 152031148, 1515768018, 3462815199, 1902661076, 1431539267, 4122665329, 2065876124, 1709039798, 1374221777, 954476010, 801745869, 371165699, 959019470, 3159801394, 421842748, 2450672202, 3886754928, 1623413060, 141196745, 3545995459, 372214190, 1936911772, 4244290247, 3086057550, 3023847103, 1241762455, 2615634734, 1050587655, 846481471, 2110611726, 764349702, 896809023, 3251020082, 2190297018, 3020701631, 851723924, 1478721347, 890518079, 124071397, 3112968810, 2997634836, 1095672754, 1039753252, 305809780, 1321098249, 561641505, 1739096531, 1497244682, 2516727114, 2543638375, 3944771412, 1295584976, 614765032, 1810044400, 1291041517, 960067961, 2601305362, 196766750, 190475806, 2540842400, 3000430811, 935952675, 1447965621, 2647438951, 4210389049, 3757790575, 730099006, 1779638171, 3147219506, 3288066753, 463432878, 2517426108, 331672550, 503275524, 1315156802, 1071557469, 4285530880, 1776842195, 3724588370, 1707292314, 3939528958, 3162247872, 4040184063, 1149495276, 3591430055, 3241583666, 1118739549, 917429340, 365224252, 3295755685, 867101788, 2543288878, 2303534010, 1017734948, 2596062908, 4171245397, 3702220569, 3795885736, 4178235335, 3447087838, 276102545, 333769532, 3372645001, 2974568042, 1339621584, 4024806200, 4158663509, 372913183, 1782783643, 4140489671, 3455825261, 2011354609, 2676097696, 2761374938, 3854601214, 408911363, 3484484006, 1684924513, 3029439053, 889469589, 1224637107, 3057049308, 4042630541, 456093444, 1798511003, 2246915514, 3178324729, 3871377064, 575271883, 1444820149, 2290253129, 2881951365, 516905903, 3340491287};

extern void ntt_fast_sign_plant(int16_t *, const int32_t *);
MQ_UNUSED
static inline void
Zq(NTT)(unsigned logn, int16_t *a)
{
        if (logn != 8) {
                return;
        } else {
                ntt_fast_sign_plant(a, zetas_asm_plant);
        }
}

extern void mul_fast_sign_plant(int16_t *, int16_t *);
MQ_UNUSED
static inline void
Zq(plantmul)(int16_t *a, int16_t *b)
{
        mul_fast_sign_plant(a, b);
}

extern void mulsub_fast_sign_plant(int16_t *, int16_t *, int16_t *);
MQ_UNUSED
static inline void
Zq(plantmulsub)(int16_t *a, int16_t *b, int16_t *c)
{
        mulsub_fast_sign_plant(a, b, c);
}

extern void intt_fast_sign_plant(int16_t *, const int32_t *);
MQ_UNUSED
static inline void
Zq(iNTT)(unsigned logn, int16_t *a)
{
        if (logn != 8) {
                return;
        } else {
                intt_fast_sign_plant(a, zetas_inv_asm_plant);
        }             
}

MQ_UNUSED
static inline void
Zq(poly_set_small)(unsigned logn, int16_t *d, const int8_t *a)
{
	size_t n = (size_t)1 << logn;
	for (size_t u = 0; u < n; u ++) {
		d[u] = Zq(set_small)(a[u]);
	}
}

/*
 * Convert a small polynomial (signed 8-bit coefficients) to a mod q
 * representation that _starts_ at the same address (i.e. the n first
 * bytes of d are read, and 2*n bytes are written into d).
 */
MQ_UNUSED
static inline void
Zq(poly_set_small_inplace_low)(unsigned logn, int16_t *d)
{
	size_t n = (size_t)1 << logn;
	size_t u = n;
	while (u > 0) {
		u -= 2;
		uint32_t x = d[u >> 1];
		uint8_t x0 = (uint8_t)x;
		uint8_t x1 = (uint8_t)(x >> 8);
		d[u + 0] = Zq(set_small)(*(int8_t *)&x0);
		d[u + 1] = Zq(set_small)(*(int8_t *)&x1);
	}
}

/*
 * Convert a small polynomial (signed 8-bit coefficients) to a mod q
 * representation that _ends_ at the same address (i.e. the n last
 * bytes of d are read, and 2*n bytes are written into d).
 */
MQ_UNUSED
static inline void
Zq(poly_set_small_inplace_high)(unsigned logn, int16_t *d)
{
	size_t n = (size_t)1 << logn;
	size_t hn = n >> 1;
	for (size_t u = 0; u < n; u += 2) {
		uint32_t x = d[hn + (u >> 1)];
		uint8_t x0 = (uint8_t)x;
		uint8_t x1 = (uint8_t)(x >> 8);
		d[u + 0] = Zq(set_small)(*(int8_t *)&x0);
		d[u + 1] = Zq(set_small)(*(int8_t *)&x1);
	}
}

MQ_UNUSED
static inline void
Zq(poly_snorm)(unsigned logn, uint16_t *d)
{
	size_t n = (size_t)1 << logn;
	for (size_t u = 0; u < n; u ++) {
		d[u] = (uint16_t)Zq(snorm)(d[u]);
	}
}

#undef Q
#undef Q0I
#undef R
#undef R2
#undef MSF
#undef Q0Ilo
#undef Q0Ihi
#undef Zq
#undef MQ_UNUSED
