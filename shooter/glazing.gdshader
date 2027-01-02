shader_type spatial;
uniform sampler2D mineral : filter_linear_mipmap, repeat_enable;
uniform sampler2D fractures : filter_nearest, repeat_disable;
varying flat vec4 strikes;
varying flat vec2 damage;
varying flat vec3 info;
varying vec3 local_ray;
varying flat vec2 pane_size;
varying vec3 ray;
varying vec3 world;
varying flat vec3 front;
void vertex(){
	float code=round(INSTANCE_CUSTOM.g*5.);
	info=vec3(INSTANCE_CUSTOM.r,step(3.,code),mod(code,3.)*.5);
	ivec2 cell=ivec2(round(INSTANCE_CUSTOM.ba*255.));
	strikes=texelFetch(fractures,ivec2(cell.x*2,cell.y),0);
	damage=vec2(round(texelFetch(fractures,ivec2(cell.x*2+1,cell.y),0).r*3.),mod(float(cell.x+cell.y*256),13.));
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	pane_size=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	front=normalize(MODEL_MATRIX[2].xyz);
	ray=world-CAMERA_POSITION_WORLD;
	local_ray=vec3(dot(ray,normalize(MODEL_MATRIX[0].xyz)),ray.y,dot(ray,front));
}
float random(vec2 a){return fract(52.982*fract(dot(a,vec2(.06711,.00584))));}
float line(float x,float w,float aa){return 1.-smoothstep(w-aa,w+aa,abs(x));}
// Broken spokes, short branching cracks and a scalloped penetration edge.
vec3 fracture(vec2 p,float width,float seed){
	float radius=length(p);
	float angle=atan(p.y,p.x+.000001);
	float cut=(1.+.17*sin(7.*angle+damage.y)+.12*sin(11.*angle))*(damage.x<1.5?.034:.137);
	float torn=radius-cut;
	float spoke=angle*1.91+seed*13.+.12*sin(angle*5.+radius*18.)+.045*sin(radius*71.);
	float d=abs(fract(spoke)-.5)*radius*.52;
	float branch=abs(fract(8.*radius+.27*sin(spoke*3.)+seed)-.5)*.125;
	float extent=.18+.29*fract(sin(floor(spoke)*57.+seed)*255.);
	float cracks=line(min(d,branch+max(0.,d-.015)),.0015,width)* (1.-smoothstep(extent*.65,extent,radius));
	return vec3(step(torn,0.),cracks,line(torn,.004,width));
}
// A second plane inside the shop, ahead of the ray-box intersection.
// All coordinates move with the view. Items, pendant and counter are
// occluded by the side walls at oblique angles and survive glass breakage.
vec3 display_case(vec3 inside,vec2 uv,vec3 facing,float seed,float detail,vec2 aa,float shop_type){
	float depth=.31+.19*seed;
	vec2 q=uv+depth*facing.xy/max(.01,abs(facing.z));
	float width=max(aa.x,aa.y);
	float mask=1.-smoothstep(.49-width,.5+width,max(abs(q.x-.5),abs(q.y-.5)));
	float x=q.x-.25-.51*seed;
	float h=.75-.125*seed;
	float wire=line(x,.002,width)*step(h,q.y);
	float dome=1.-smoothstep(.087-width,.088+width,length(vec2(x,(q.y-h)*1.26)));
	dome*=smoothstep(h-width,h+width,q.y);
	vec3 amber=vec3(1.,.61,.29);
	float cone=clamp(h-q.y,0.,.5);
	float pool=1.-smoothstep(.0,.08+cone*.67,abs(x));
	inside+=mask*amber*pool*step(q.y,h)*(.24-.32*cone);
	inside=mix(inside,vec3(.022,.014,.01),max(dome,wire)*mask);
	inside+=mask*amber*line(q.y-h,.006,width)*line(x,.077,width)*1.3;
	float counter=.16+.085*seed;
	float board=1.-smoothstep(counter-width,counter+width,q.y);
	float grain=sin(q.x*183.+seed*51.)*detail;
	vec3 wood=vec3(.129,.054,.022)*(.62+pool*.6+.135*grain);
	wood*=.74+.26*smoothstep(.025,.115,q.y);
	inside=mix(inside,wood,board*mask);
	inside+=mask*line(q.y-counter,.009,width)*vec3(.26,.151,.084);
	float count=shop_type<1.5?floor(4.+2.*seed):floor(7.+5.*seed);
	float row=q.x*count;
	float kind=random(vec2(floor(row),seed));
	float dx=abs(fract(row)-.5)/count;
	float dy=q.y-counter;
	float tall=.047+.123*kind;
	float bottle=step(.5,seed);
	float extent=mix(.038,.024,bottle)*(1.-.57*bottle*smoothstep(.67*tall,.83*tall,dy));
	float product=line(dx,extent,width)*line(dy-tall*.5,tall*.5,width);
	vec3 paint=mix(vec3(.036,.073,.055),vec3(.46,.161,.028),kind);
	paint=mix(paint,vec3(.65,.48,.27),.84*line(dy-.43*tall,.016,width));
	paint*=.53+.49*pool+.18*line(dx-.013,.004,width);
	if(shop_type==1.){
		// Slashed crust and flour along the crown of the bakery display.
		vec2 bun=vec2(dx/(.056+.023*kind),(dy-.012)/(.025+.018*kind));
		float crust=dot(bun,bun);
		product=(1.-smoothstep(.72,1.+width*18.,crust))*step(.0,dy);
		float slash=line(fract((fract(row)-.5)*4.2+dy*13.+kind)-.5,.065,width*13.);
		paint=vec3(.68,.27,.058)*(.49+.39*bun.y-.24*crust+.21*pool+.16*kind);
		paint+=vec3(.103,.078,.035)*slash*smoothstep(.0,.015,dy);
	}else if(shop_type==0.){
		float pot=line(dx,.035+.2*dy,width)*line(dy-.039,.039,width);
		vec2 plant=vec2((fract(row)-.5)*2.6,(dy-.124-kind*.042)*10.);
		float angle=atan(plant.y,plant.x+.0001);
		float leaves=1.-smoothstep(.60,.75+width*9.,length(plant)+.14*sin(angle*13.+kind*14.)+.09*sin(angle*5.+kind*5.));
		product=max(pot,leaves)*step(.0,dy);
		paint=mix(vec3(.025,.078,.019)*(.87+kind+plant.y*.52+.28*sin(angle*16.)),vec3(.31,.092,.035),pot);
	}else if(shop_type==3.){
		float cup=line(dx,.023+dy*.13,width)*line(dy-.027,.027,width);
		product=max(cup,line(dx,.041,width)*line(dy-.004,.004,width));
		paint=vec3(.53,.45,.34)*(.86-dx*13.+pool*.42);
	}
	inside=mix(inside,paint,product*mask*detail*step(.08,kind));
	return inside;
}
void fragment(){
	float seed=info.x;
	bool shop=info.y>.5;
	float packed_shop=round(seed*255.);
	float shop_type=floor(packed_shop/64.);
	if(shop) seed=mod(packed_shop,64.)/63.;
	vec2 uv=vec2(UV.x,1.-UV.y);
	vec2 aa=clamp(fwidth(uv)*.52,vec2(.0001),vec2(.17));
	vec2 inner=abs(uv-.5);
	float rim=max(smoothstep(.453-aa.x,.47+aa.x,inner.x),smoothstep(.44-aa.y,.47+aa.y,inner.y));
	float mullion=max(line(uv.x-(shop?.65:.5),.011,aa.x),line(uv.y-.77,.013,aa.y));
	float frame=max(rim,mullion);
	vec3 facing=normalize(local_ray/vec3(pane_size,1.));
	// Intersect a recessed box per window to reveal the ceiling and side walls in motion.
	vec3 inv=1./max(abs(facing),vec3(.001));
	vec3 hit=(vec3(.5,.5,shop?1.3:.7)-vec3(uv-.5,0.)*sign(facing))*inv;
	float dist=min(hit.z,min(hit.x,hit.y));
	vec3 room=vec3(uv,0.)+dist*facing;
	float side=step(hit.x,hit.z)*step(hit.x,hit.y);
	float wall=mix(.65,1.,smoothstep(.01,.27,room.y))*(1.-side*.48);
	float shade=1.-.83*smoothstep(.43,.5,max(inner.x,inner.y));
	float blinds=smoothstep(.25,.7,seed)*smoothstep(.86-seed*.38-aa.y,.86-seed*.38+aa.y,uv.y);
	float slat=.58+.33*sin(uv.y*109.)*(1.-smoothstep(.008,.025,aa.y));
	float lamps=line(room.y-.81,.024,aa.y)*line(room.x-.5,.22,aa.x);
	lamps+=step(.98,room.y)*line(room.z+.41,.042,aa.x)*line(room.x-.5,.29,aa.x);
	float shelf=step(.06,room.y)*step(room.y,.65)*smoothstep(.08,.19,fract(room.y*6.));
	float detail=1.-smoothstep(.007,.034,max(aa.x,aa.y));
	// On a side wall room.x sits exactly on the cell boundary. Use depth
	// there so round-off cannot toggle shelf colours as the camera moves.
	vec2 shelf_uv=vec2(mix(room.x,abs(room.z),side),min(room.y,.999));
	float boxes=.31+.62*random(floor(shelf_uv*vec2(12.,6.)));
	vec3 warm=mix(vec3(1.,.58,.27),vec3(.47,.78,.92),step(.75,info.z));
	float power=shop?.48+.58*seed:step(.26,info.z)*(.26+.5*seed);
	vec3 inside=warm*power*shade*mix(wall*(.19+lamps*1.9),slat*.7,blinds);
	if(shop){
		// Recessed joinery, darker kickboard and mixed stock on the back wall.
		float rack=step(.09,fract(shelf_uv.x*3.))*detail;
		float goods=step(.16,fract(shelf_uv.x*12.))*step(fract(room.y*6.),.36+.65*boxes);
		vec3 pack=mix(vec3(.38,.15,.042),vec3(.043,.15,.135),fract(boxes*6.));
		inside*=.25+.22*seed;
		float shelf_light=.25+.75*step(.36,seed);
		if(shop_type==1.) pack=mix(vec3(.21,.066,.019),vec3(.57,.276,.073),boxes);
		if(shop_type==0.) pack=mix(vec3(.025,.038,.018),vec3(.085,.19,.032),boxes);
		inside+=shelf*boxes*(.09+.91*rack)*mix(vec3(.037,.021,.014),pack,goods*detail)*shelf_light;
		inside+=warm*lamps*.19;
		if(detail>.001) inside=mix(inside,display_case(inside,uv,facing,seed,detail,aa,shop_type),detail);
	}else{
		float fold=sin(uv.x*79.+seed*24.)*detail;
		float curtain=smoothstep(.21,.26,inner.x+seed*.15-.055*sin(uv.y*4.)+.014*fold)*step(.34,seed);
		vec3 cloth=mix(vec3(.19,.16,.125),vec3(.084,.117,.135),step(.72,seed));
		inside=mix(inside,cloth*(.74+.32*fold)*shade,curtain*.91);
		// The recessed frame casts a soft directional shadow across the reveal.
		vec2 opening=room.xy+vec2(.32,.56)*abs(room.z);
		float sun=1.-smoothstep(.37,.52,max(abs(opening.x-.5),abs(opening.y-.5)));
		inside+=sun*vec3(.115,.079,.042)*(1.-curtain)*(1.-blinds)*step(.37,seed);
	}
	// Reflected street canyon, in world space so adjacent panes agree.
	vec3 r=reflect(normalize(ray),front);
	vec2 axis=abs(front.x)>.5?r.zy:r.xy;
	float t=19./max(.035,dot(r,front));
	vec2 other=vec2(abs(front.x)>.5?world.z:world.x,world.y)+axis*t;
	vec2 st=other/vec2(2.7,2.55);
	float silhouette=step(21.+floor(random(vec2(floor(st.x/6.),1.))*8.)*2.55,other.y);
	vec2 edge=abs(fract(st)-.5);
	float clarity=1.-smoothstep(.18,.65,length(fwidth(st)));
	float windows=mix(.39,1.-smoothstep(.26,.36,max(edge.x,edge.y)),clarity);
	vec3 mirror=mix(vec3(.145,.19,.23)*(.62+.3*seed),vec3(.035,.065,.092),windows);
	mirror+=clarity*windows*step(.84,random(floor(st)))*vec3(.2,.152,.086);
	mirror*=1.-clarity*.25*smoothstep(.39,.46,edge.y);
	mirror=mix(mirror,mix(vec3(.72,.79,.85),vec3(.17,.41,.74),smoothstep(.03,.58,r.y)),silhouette);
	// Below the reflected horizon the ray reaches pavement before the opposite building.
	mirror=mix(vec3(.048,.056,.064),mirror,smoothstep(-.12,.0,other.y));
	float fresnel=pow(max(0.,1.-abs(dot(normalize(ray),front))),3.);
	float dust=texture(mineral,uv*vec2(1.8,.21)+seed).a;
	float sediment=(1.-smoothstep(.035,.18,uv.y))*smoothstep(.3,.7,dust);
	float reflectivity=(shop?.145:.21)+.71*fresnel+.09*seed;
	// A darker lip under the transom and at the recessed edges.
	float contact=max(line(uv.y-.747,.012,aa.y),smoothstep(.386,.465,max(inner.x,inner.y)));
	vec3 light=mix(inside*(1.-.44*contact),mirror,reflectivity)*(.82+.32*dust);
	float gap=0.;
	float split=0.;
	float glint=0.;
	if(damage.x>0.){
		float width=max(aa.x,aa.y);
		if(damage.x>2.5){
			// Thin remnants held in the frame seal, beyond the ballistic opening.
			vec2 band=abs(uv-.5);
			float side=max(band.x,band.y+.005);
			float s=(band.x>band.y?uv.y:uv.x)*25.+seed*13.;
			float point=1.-abs(2.*fract(s)-1.);
			float depth=.065*pow(random(vec2(floor(s),seed+step(.5,uv.x))),3.);
			float chip=.464-depth*point;
			glint=line(side-chip,.002,width)*smoothstep(.004,.022,depth);
			gap=1.-smoothstep(chip-width,chip+width,side);
		}else{
			vec3 marks=fracture(uv-strikes.xy,width,seed);
			if(damage.x>1.5) marks=max(marks,fracture(uv-strikes.zw,width,seed+.49));
			gap=marks.x;
			split=marks.y;
			glint=marks.z;
		}
		light=mix(light,inside*.83+vec3(.008,.012,.016)*wall,gap);
		light+=vec3(.5,.84,.78)*(.36*split*(1.-gap)+.47*glint);
	}
	light+=vec3(.024,.078,.062)*rim*(1.-gap);
	ALBEDO=mix(vec3(.009,.019,.025)+sediment*.039,vec3(.12,.137,.14)*(.7+.55*dust),frame);
	METALLIC=.75*frame;
	ROUGHNESS=mix(mix(.064+.11*dust+.31*sediment,.88,gap),.32+.11*dust,frame);
	SPECULAR=mix(.26,.03,gap*(1.-frame));
	EMISSION=(OUTPUT_IS_SRGB?sqrt(max(light,vec3(0.))):light)*(1.-frame);
}
