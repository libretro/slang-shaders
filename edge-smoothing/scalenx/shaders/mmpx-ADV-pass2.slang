#version 450
precision mediump float;

/* =========================================================================
 * MMPX Advanced - Pass 2
 * =========================================================================
 * 2nd pass for MMPX Advanced. Brings total scaling from 2x to 4x.
 *
 * Built on the MMPX framework, using custom algorithms.
 *
 * Further refines edges from the 1st pass.
 *
 * Copyright (c) 2025-2026 by crashGG.
 * License: MIT
 * ========================================================================= */

layout(push_constant) uniform Push
{
    vec4 SourceSize;
    vec4 OriginalSize;
    vec4 OutputSize;
    uint FrameCount;
} params;

layout(std140, set = 0, binding = 0) uniform UBO
{
    mat4 MVP;
} global;

#pragma stage vertex
layout(location = 0) in vec4 Position;
layout(location = 1) in vec2 TexCoord;
layout(location = 0) out vec2 vTexCoord;

void main()
{
   gl_Position = global.MVP * Position;
   vTexCoord = TexCoord;
}

#pragma stage fragment
layout(location = 0) in vec2 vTexCoord;
layout(location = 0) out vec4 FragColor;
layout(set = 0, binding = 2) uniform sampler2D Source;


float luma(vec3 col){
	//*	BT.601 standard
	float colBT601 = dot(col, vec3(0.299, 0.587, 0.114));

	//*	x2 value for pure blue
	return colBT601 * (1.0 + step(col.r+col.g, 0.01));
}

/* Constant Descriptions:
 * 0.145898    : (~0.382) ^2
 * 0.8541      : 1.0 -(~0.382) ^2
 * 0.0638587   : (RGB Euclidean distance scaled by ~0.382 twice) ^2
 * 0.75        : (RGB Euclidean distance scaled by  0.500) ^2
 */

bool simL2(vec3 col1, vec3 col2) {

	highp vec3 diff = col1 - col2;

	float delta_range = max(diff.r, max(diff.g, diff.b)) - min(diff.r, min(diff.g, diff.b));

	highp float dot_diff = dot(diff, diff);

	highp float factor = (delta_range * delta_range) * 2.618034;

	return dot_diff < mix(1.145898, 0.0, factor);
}

float mixGateL2(vec3 col1, vec3 col2) {

	highp vec3 diff = col1 - col2;

	float delta_range = max(diff.r, max(diff.g, diff.b)) - min(diff.r, min(diff.g, diff.b));

	highp float dot_diff = dot(diff, diff);

	highp float factor = (delta_range * delta_range) * 2.618034;

	return step(dot_diff, mix(1.145898, 0.0, factor));
}

#define eq(a,b) (a==b)

#define ne(a,b) (a!=b)

#define any_eq2(a, b1, b2) (eq(a,b1)||eq(a,b2))
#define not_eq2(a, b1, b2)  (ne(a,b1) && ne(a,b2))

#define all_eq2(a, b1, b2) \
	( eq(a,b1) && eq(a,b2) )

bool checkeq(vec3 a, vec3 b) {
	uvec3 diff = floatBitsToUint(a) ^ floatBitsToUint(b);
	return ((diff.r | diff.g | diff.b) == 0u);
}

//* Debug Hooks
const vec3 testcolor  = vec3(1.0, 0.0, 1.0);
const vec3 testcolor2 = vec3(0.0, 1.0, 1.0);
const vec3 testcolor3 = vec3(1.0, 1.0, 0.0);
const vec3 testcolor4 = vec3(1.0, 1.0, 1.0);


#define mixXE mix(vX,vE,mixFactor)

vec3 admixL2( uint A, uint B, uint C, uint D, uint E, uint G
		  , uint PA, uint QA, uint AA
		  , float Bl, float Dl
		  , vec3 vE, vec3 vB, vec3 vD
		  ) {

	bool simBD = simL2(vB,vD);

	vec3 vX = Bl>Dl ? vD : vB ;

	vX = all_eq2(A,D,G) ?  vB :
		 all_eq2(A,B,C) ?  vD :
		 simBD||not_eq2(A,B,D) ? vX :
		 vE;

	float mixFactor = 0.145898 * mixGateL2(vX,vE);

	float xross = float(eq(B,PA) && eq(D,QA) && eq(E,AA));
	mixFactor = mixFactor * (1.0 + 0.618034 * xross) + 0.145898 * xross;

	bool bad = eq(B,C) && eq(D,G) || eq(E,A);
	mixFactor = max(mixFactor, float(bad));

	return mixXE;

}	//* admixL2


//**************************************************************************************************zz**

void main()
{
#define srcf(c,d) texture(Source, vTexCoord + vec2(c,d) * params.SourceSize.zw).rgb
#define src(c,d) packUnorm4x8(vec4(srcf(c,d), 1.0))

	vec3 vE = srcf(0.0, 0.0);
	vec3 vB = srcf(0.0, -1.0);
	vec3 vD = srcf(-1.0, 0.0);
	vec3 vF = srcf(+1.0, 0.0);
	vec3 vH = srcf(0.0, +1.0);

    FragColor = vec4(vE, 1.0);

    uint E = packUnorm4x8(vec4(vE, 1.0));
    uint B = packUnorm4x8(vec4(vB, 1.0));
    uint D = packUnorm4x8(vec4(vD, 1.0));
    uint F = packUnorm4x8(vec4(vF, 1.0));
    uint H = packUnorm4x8(vec4(vH, 1.0));


bool skiprest = all_eq2(E,D,F) || all_eq2(E,B,H) ;
if (!skiprest) {


	uint A = src(-1.0, -1.0);
	uint C = src(+1.0, -1.0);
	uint G = src(-1.0, +1.0);
	uint I = src(+1.0, +1.0);


	uint P  = src( 0.0, -2.0);
	uint Q  = src(-2.0,  0.0);
	uint R  = src(+2.0,  0.0);
	uint S  = src( 0.0, +2.0);



    vec2 pixelPos = vTexCoord * params.SourceSize.xy;


    float Bl = luma(vB);
    float Dl = luma(vD);
    float El = luma(vE);
    float Fl = luma(vF);
    float Hl = luma(vH);

    vec3 J = vE;    vec3 K = vE;    vec3 L = vE;    vec3 M = vE;


	uint PA = src(-1.0, -2.0);
	uint PC = src(+1.0, -2.0);
	uint QA = src(-2.0, -1.0);
	uint QG = src(-2.0, +1.0); //*             AA   PA   [P]  PC   CC
	uint RC = src(+2.0, -1.0); //*               -|----|----|----|-
	uint RI = src(+2.0, +1.0); //*             QA |  A |  B | C  | RC
	uint SG = src(-1.0, +2.0); //*               -|----|----|----|-
	uint SI = src(+1.0, +2.0); //*            [Q] |  D |  E | F  | [R]
	uint AA = src(-2.0, -2.0); //*               -|----|----|----|-
	uint CC = src(+2.0, -2.0); //*             QG |  G |  H | I  | RI
	uint GG = src(-2.0, +2.0); //*               -|----|----|----|-
	uint II = src(+2.0, +2.0); //*             GG   SG   [S]  SI   II


//*	B - D
	bool slope1 = ( ne(D,H) && ne(B,F) && ne(B,H) && ne(D,F) && El<min(Bl,Dl) && 
				( eq(B,D) || eq(F,H)&&any_eq2(F,RC,SG) || any_eq2(E,C,G) || all_eq2(A,P,Q) )
				);
//*	B - F
	bool slope2 = ( ne(B,D) && ne(F,H) && ne(B,H) && ne(D,F) && El<min(Bl,Fl) &&
				( eq(B,F) || eq(D,H)&&any_eq2(D,QA,SI) || any_eq2(E,A,I) || all_eq2(C,P,R) )
				);
//*	D - H
	bool slope3 = ( ne(F,H) && ne(B,D) && ne(B,H) && ne(D,F) && El<min(Dl,Hl) &&
				( eq(D,H) || eq(B,F)&&any_eq2(F,PA,RI) || any_eq2(E,A,I) || all_eq2(G,Q,S) )
				);
//*	F - H
	bool slope4 = ( ne(B,F) && ne(D,H) && ne(B,H) && ne(D,F) && El<min(Fl,Hl) &&
				( eq(F,H) || eq(B,D)&&any_eq2(D,PC,QG) || any_eq2(E,C,G) || all_eq2(I,R,S) )
				);


	if (slope1) {
		J=admixL2(A,B,C,D,E,G
				,PA,QA,AA
				,Bl,Dl
				,vE,vB,vD
				);
		bool isCopy=checkeq(J,vD);
		vec3 mixL2 = mix(J,vE,0.145898);
		bool longH = all_eq2(D,C,Q) && ne(D,QG) && ne(D,R);
		bool longV = all_eq2(D,G,P) && ne(D,PC) && ne(D,S);
		K= longH ? isCopy ? J : mixL2 : K;
		L= longV ? isCopy ? J : mixL2 : L;
	}

	if (slope2) {
		K=admixL2(C,F,I,B,E,A
				,RC,PC,CC
				,Fl,Bl
				,vE,vF,vB
				);

		bool isCopy=checkeq(K,vF);
		vec3 mixL2 = mix(K,vE,0.145898);
		bool longH = all_eq2(F,A,R) && ne(F,RI) && ne(F,Q);
		bool longV = all_eq2(F,I,P) && ne(F,PA) && ne(F,S);
		J= longH ? isCopy ? K : mixL2 : J;
		M= longV ? isCopy ? K : mixL2 : M;
	}

	if (slope3) {
		L=admixL2(G,D,A,H,E,I
				,QG,SG,GG
				,Dl,Hl
				,vE,vD,vH
				);

		bool isCopy=checkeq(L,vD);
		vec3 mixL2 = mix(L,vE,0.145898);
		bool longH = all_eq2(D,I,Q) && ne(D,QA) && ne(D,R);
		bool longV = all_eq2(D,A,S) && ne(D,SI) && ne(D,P);
		M= longH ? isCopy ? L : mixL2 : M;
		J= longV ? isCopy ? L : mixL2 : J;
	}

	if (slope4) {
		M=admixL2(I,H,G,F,E,C
				,SI,RI,II
				,Hl,Fl
				,vE,vH,vF
				);

		bool isCopy=checkeq(M,vF);
		vec3 mixL2 = mix(M,vE,0.145898);
		bool longH = all_eq2(F,G,R) && ne(F,RC) && ne(F,Q);
		bool longV = all_eq2(F,C,S) && ne(F,SG) && ne(F,P);
		L= longH ? isCopy ? M : mixL2 : L;
		K= longV ? isCopy ? M : mixL2 : K;
	}


	//*	final write
	vec2 fpart = fract(pixelPos);

	FragColor.rgb = (fpart.x < 0.5) ? (fpart.y < 0.5 ? J : L) : (fpart.y < 0.5 ? K : M);


}
}
