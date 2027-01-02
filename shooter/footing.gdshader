shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
varying vec2 offset;
varying flat vec4 feet;
varying flat float strength;

// Stance is 56% of the 1.23 m IK cycle. Fade towards toe-off, and
// concentrate the occlusion under the supporting shoe rather than both.
void vertex(){
	vec2 t=fract(INSTANCE_CUSTOM.r+vec2(0.,.5));
	feet=vec4(1.23*(t-.28)-.077,smoothstep(vec2(.0),vec2(.07),t)*(1.-smoothstep(vec2(.42),vec2(.56),t)));
	offset=VERTEX.xz;
	vec3 center=MODEL_MATRIX[3].xyz;
	vec2 grid=abs(mod(center.xz+24.,48.)-24.);
	float curb=abs(min(grid.x,grid.y)-6.55);
	float dist=distance(center,CAMERA_POSITION_WORLD);
	strength=(1.-smoothstep(6.,18.,dist))*smoothstep(.08,.54,curb)*smoothstep(.46,.96,dist);
}
void fragment(){
	vec2 dx=(offset.x+vec2(.066,-.066))*7.2;
	vec2 dz=(offset.y-feet.xy)*3.65;
	vec2 sole=max(vec2(0.),1.-dx*dx-dz*dz);
	float shade=max(0.,1.-dot(offset,offset)*2.45);
	ALBEDO=vec3(.011,.013,.017);
	ALPHA=strength*(.19*shade*shade+.36*dot(sole*sole,feet.zw));
}
