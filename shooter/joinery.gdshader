shader_type spatial;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
varying vec2 plane;
varying flat float finish;
void vertex(){
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	plane=vec2(world.x+world.z,world.y);
	// Blue steel, stained wood or pale limestone. The trim batch uses
	// linear instance colours multiplied by the mesh's cavity shading.
	finish=COLOR.b>COLOR.r?2.:(COLOR.r<.22?1.:0.);
}
void fragment(){
	vec4 grain=texture(mineral,plane*vec2(1.7,.32));
	float metal=step(1.5,finish);
	float wood=step(.5,finish)-metal;
	float vein=sin(plane.x*215.+grain.a*21.+plane.y*3.);
	float patina=grain.b-.5;
	float streak=vein*(1.-smoothstep(.003,.016,fwidth(plane.x)));
	ALBEDO=COLOR.rgb*COLOR.a*(.94+.32*patina+wood*(.14*streak+.22*(grain.a-.5)));
	if(OUTPUT_IS_SRGB) ALBEDO=sqrt(max(ALBEDO,vec3(0.)));
	METALLIC=metal*.76;
	ROUGHNESS=clamp(.73-.35*metal-.19*wood+.21*patina,.2,.94);
	AO=.84+.16*grain.a;
}
