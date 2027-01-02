shader_type sky;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
void sky(){
	vec3 v=EYEDIR;
	float h=max(v.y,0.);
	float sun=max(0.,dot(v,LIGHT0_DIRECTION));
	vec3 upper=mix(vec3(.98,.90,.82),vec3(.045,.205,.51),pow(smoothstep(.0,.73,h),.31));
	vec2 uv=v.xz/(h+.06)*vec2(.19,.28);
	float vapor=texture(mineral,uv).a*.68+texture(mineral,uv*2.31).a*.25+texture(mineral,uv*5.35).a*.07;
	float wisps=texture(mineral,uv*vec2(9.,17.)).a;
	float cloud=smoothstep(.465,.605,vapor+.12*(wisps-.5))*smoothstep(.012,.29,h);
	float silver=pow(sun,6.)*(1.-cloud);
	float density=smoothstep(.51,.69,vapor);
	vec3 cloud_light=mix(vec3(1.53,1.47,1.39),vec3(.54,.61,.72),density);
	upper=mix(upper,cloud_light+vec3(1.,.81,.55)*silver,cloud*.95);
	upper+=vec3(1.,.74,.42)*(.16*pow(sun,7.)+1.9*pow(sun,120.)+10.5*smoothstep(.99986,.99997,sun));
	upper+=vec3(.18,.11,.07)*pow(sun,2.5)*.12;
	// Warm ground return transitions to cooler skylight near the horizon.
	// Broad layers leave a readable horizon behind the distant roofline.
	vec3 bounce=mix(vec3(.22,.18,.15),vec3(.56,.62,.71),smoothstep(-.75,0.,v.y));
	float haze=1.-smoothstep(.015,.245,h);
	upper=mix(upper,vec3(.64,.717,.79)+vec3(.24,.17,.09)*silver,.44*haze);
	COLOR=mix(bounce,upper,smoothstep(-.03,.02,v.y));
}
