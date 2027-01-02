shader_type spatial;
uniform sampler2D mineral : filter_linear_mipmap_anisotropic, repeat_enable;
// Asphalt 02, Rob Tuytel (CC0), 3 m. Only diffuse is sRGB.
uniform sampler2D asphalt : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D finish_map : filter_linear_mipmap, repeat_enable;
uniform vec4 base : source_color;
uniform int kind;
uniform vec2 courses;
uniform float gloss;
varying vec3 world;
varying vec3 face;
varying float overhang;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	overhang=(.5-VERTEX.y)*length(MODEL_MATRIX[1].xyz);
	face=normalize(mat3(MODEL_MATRIX)*NORMAL);
}
float hash(vec2 a) {return fract(52.982*fract(dot(a,vec2(.06711,.00584))));}
void fragment(){
	bool up=abs(face.y)>.7;
	bool side=abs(face.x)>.7;
	vec2 p=up?world.xz:(side?world.zy:world.xy);
	vec4 grit=texture(mineral,p*.179);
	vec4 patina=texture(mineral,p.yx*.037);
	float damp=smoothstep(.46,.68,.75*patina.a+.25*grit.a);
	vec3 tint=base.rgb;
	float tone=.76+.52*patina.a;
	float rough=gloss;
	float metal=0.;
	float pixel=max(.0001,max(length(dFdx(p)),length(dFdy(p))));
	float near_detail=1.-smoothstep(.012,.066,pixel);
	vec2 bump=(grit.rg-.5);
	float ao=1.;
	float variation=grit.b-.5;
	if(kind==0 || kind==3){
		vec2 lane=abs(mod(p+24.,48.)-24.);
		float road=min(lane.x,lane.y);
		float track=1.-smoothstep(.08,.63,abs(abs(road-2.86)-.85));
		float shoulder=smoothstep(5.1,6.4,road);
		// A skew-free rotation keeps the scan off the grid of traffic markings.
		mat2 spin=mat2(vec2(.96,.28),vec2(-.28,.96));
		// Continuous domain warp breaks up parallel cracks without UV seams.
		vec2 uv=spin*(p+.18*sin(.72*p.yx+.24*p)+.085*sin(1.35*p))/3.;
		vec3 aggregate=texture(asphalt,uv).rgb;
		vec2 slope=texture(relief,uv).rg*2.-1.;
		float tar=texture(finish_map,uv).r;
		// Moisture collects at the gutter and in worn wheel tracks; do not
		// make the middle of every sunny block look like a mirror. Reuse
		// the existing material samples (no additional taps or uniforms).
		float drainage=mix(.33,1.,max(shoulder,.49*track));
		float water=smoothstep(.61,.78,patina.a*.60+grit.a*.40+shoulder*.12)*drainage;
		float patch=smoothstep(.53,.56,patina.a*.73+grit.a*.27+variation*.09);
		float gutter=smoothstep(5.89,5.93,road)*(1.-smoothstep(6.31,6.36,road));
		tint=aggregate*vec3(.51,.57,.66);
		tone*=1.+variation*.61+.12*shoulder-.17*track-.32*water-.15*patch+.35*gutter;
		// Asphalt remains diffuse when dry. Exposed aggregate and fresh tar
		// must not read as the same polished material at grazing angles.
		rough=mix(clamp(.34+.62*tar-.065*track+.045*patch,.49,.96),.34,water);
		// GL +Y points against increasing texture rows.
		bump=transpose(spin)*(slope*vec2(1.,-1.))*(.78-.60*water)+bump*.13;
		ao=1.-.48*smoothstep(6.05,6.4,road);
		// Trench reinstatement parallel to the gutter. Keep it off the crossing
		// and vary the position and length per block, on either axis.
		float along=max(lane.x,lane.y);
		float section=hash(floor(p/48.));
		vec2 cut=abs(vec2(road-4.38+.46*section,along-14.-4.*section))-vec2(.39,2.2+2.*section);
		float joint=max(cut.x,cut.y)+.075*variation+.046*(grit.a-.5);
		float seal=(1.-smoothstep(.009,.028+pixel,abs(joint)))*near_detail;
		float fill=1.-smoothstep(-.012-pixel,.012+pixel,joint);
		tone*=1.-.18*fill-.39*seal;
		rough+=.072*fill-.21*seal;
		bump*=1.-.39*fill;
		if(kind==3){
			float worn=smoothstep(.32,.52,grit.b*.56+.25*patina.a+.19*tar);
			float scuff=smoothstep(.38,.65,.52*grit.a+.27*tar+.21*patina.a);
			worn*=1.-(.19+.46*track)*scuff;
			tint=mix(tint,base.rgb,worn);
			tone=mix(tone,.91+variation*.88,worn);
			rough=mix(rough,.63,worn);
		}
	}else{
		bool walk=kind==4;
		bool curb=kind==5;
		bool panel=kind==6;
		vec2 st=p*courses;
		vec2 id=floor(st);
		if(kind==2) st.x+=mod(id.y,2.)*.5;
		id=floor(st);
		vec2 f=fract(st)-.5;
		vec2 edge=(.5-abs(f))/courses;
		float width=clamp(.46*pixel,.0004,.07);
		float d=min(edge.x,edge.y)+variation*.007;
		float seam=(1.-smoothstep(.001-width,.005+width,d))*near_detail;
		float bevel=1.-smoothstep(.001,.012+width,d);
		float block=mix(.5,hash(id+vec2(4.7,9.1)),1.-smoothstep(.33,1.1,pixel*courses.y));
		float fade=1.-smoothstep(.016,.067,width);
		vec2 uv=p*(panel?.41:.63);
		vec2 grain=texture(relief,uv).rg-.5;
		float pores=texture(finish_map,uv).r-.77;
		tone*=.81+block*.31+variation*.66-.19*damp-.42*pores;
		bump=bump*.22+grain*vec2(.68,-.68);
		if(walk){
			// Baldosas de nueve panes, with longitudinal grooves on alternate blocks.
			vec2 lot=floor(world.xz/48.);
			float ribs=step(.52,hash(lot+3.7));
			vec2 cuts=vec2(mix(3.,6.,ribs),mix(3.,1.,ribs));
			vec2 sub=fract(st*cuts)-.5;
			vec2 groove=(.5-abs(sub))/(cuts*courses);
			float joint=1.-smoothstep(.0004-width,.002+width,min(groove.x,groove.y));
			tone*=.94+.13*hash(floor(st*.25))-.53*joint*near_detail;
			bump+=sign(sub)*(groove.x<groove.y?vec2(1.,0.):vec2(0.,1.))*joint*.29*near_detail;
			tint*=mix(vec3(1.),vec3(.84,.87,.91),ribs);
			if(OUTPUT_IS_SRGB) tint*=.86;
			// Replaced slabs, chipped corner fractures and rain-darkened edges.
			float repair=step(.88,hash(floor(st*vec2(.50,.34))+3.1));
			float worn=step(.81,block)*near_detail;
			float fissure=abs(f.y-(step(.5,hash(id+5.))-.5)*1.31*f.x+.14+variation*.19+(grit.a-.5)*.21)*.4;
			float crack=(1.-smoothstep(.001,.003+width,fissure))*worn*(1.-repair);
			tone*=1.-.55*crack-.21*repair+.10*repair*joint*near_detail;
			ao*=1.-.37*crack;
			rough-=.17*repair;
			tint*=mix(vec3(1.),vec3(.84,.92,.98),repair);
			// Cast iron inspection covers, inset in the same walking surface.
			vec2 street=abs(mod(p+24.,48.)-24.);
			vec2 q=street.x<street.y?street:street.yx;
			float dirt=1.-smoothstep(6.55,6.77+.37*patina.a,q.x);
			ao*=1.-.24*dirt;
			tone*=1.-.25*dirt-.27*smoothstep(.57,.79,.59*grit.a+.41*patina.a);
			// Tactile warning tiles at the chamfer between crossings.
			vec2 corner=q-vec2(6.99,6.99);
			float tactile=1.-smoothstep(.36-width,.36+width,max(abs(corner.x),abs(corner.y)));
			vec2 stud=(fract((corner+.36)/.06)-.5)*.06;
			float crown=(1.-smoothstep(.008,.016+width,length(stud)))*near_detail;
			tint=mix(tint,vec3(.59,.331,.074)*(.83+.26*crown),tactile);
			bump+=stud*24.*crown*tactile;
			vec2 lid=q-vec2(7.16,15.7);
			float radius=length(lid);
			float iron=1.-smoothstep(.32-width,.32+width,radius);
			float ring=1.-smoothstep(.002,.008+width,abs(radius-.285));
			vec2 tread=abs(fract(vec2(lid.x+lid.y,lid.x-lid.y)*24.)-.5);
			float studs=smoothstep(.31,.48,max(tread.x,tread.y))*(1.-smoothstep(.009,.024,pixel));
			tint=mix(tint,vec3(.044,.041,.039)*(.81+.45*studs-.54*ring),iron);
			metal=.65*iron;
			rough=mix(rough,.64,iron);
			seam*=1.-iron;
			bevel*=1.-iron;
			bump=mix(bump,lid*ring+grain*.4,iron);
		}else if(curb){
			vec2 lane=abs(mod(world.xz+24.,48.)-24.);
			float block_gap=abs(fract(max(lane.x,lane.y)*.83)-.5);
			float cut=1.-smoothstep(.002,.009+width,block_gap);
			float chip=smoothstep(.57,.74,.65*grit.a+.35*patina.a);
			tone*=.64+.32*grit.a+.19*smoothstep(.1,.16,world.y)-.48*cut*near_detail-.23*chip;
			float lip=1.-smoothstep(.0,.04+pixel,abs(min(lane.x,lane.y)-6.37));
			bump+=sign(mod(world.xz+24.,48.)-24.)*(lane.x<lane.y?vec2(-1.,0.):vec2(0.,-1.))*lip*.53;
			rough-=.13*lip;
		}else{
			// Vertical rain marks and splashback at the foot of masonry.
			float runoff=texture(mineral,p*vec2(.48,.038)).a;
			float base_dirt=1.-smoothstep(.16,.88+.64*grit.a,world.y);
			tone*=1.-.26*base_dirt-.32*smoothstep(.48,.75,runoff+.16*variation);
			// Dust collects below the coping, and runoff trails the sill.
			float soffit=(1.-smoothstep(.0,.46,overhang))*(up?0.:1.);
			float trail=smoothstep(.5,.69,runoff+.12*variation)*(1.-smoothstep(.04,.69,mod(4.45-world.y,2.55)));
			tone*=1.-.27*soffit-.16*trail;
			rough+=.08*soffit-.11*trail;
			if(panel){
				metal=.56;
				bump*=.23;
				rough-=.08;
			}
			if(kind==2){
				tint*=mix(vec3(.83,.76,.69),vec3(1.15,1.08,1.),block);
				tint=mix(tint,vec3(.32,.28,.235),seam*fade*.68);
			}
		}
		tone*=1.-fade*((kind==2?.23:.51)*seam+.13*bevel);
		bump+=sign(f)*(edge.x<edge.y?vec2(1.,0.):vec2(0.,1.))*bevel*.41*fade;
		rough+=.13*seam-.16*damp+.58*pores;
		ao*=up?1.:.56+.44*smoothstep(.14,.85,world.y);
		ao*=1.-.24*seam*fade;
	}
	METALLIC=metal;
	vec3 dir=up?vec3(bump.x,0.,bump.y):(side?vec3(0.,bump.y,bump.x):vec3(bump,0.));
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*dir);
	ALBEDO=tint*max(.15,tone);
	ROUGHNESS=clamp(rough,.18,.96);
	SPECULAR=.39;
	AO=ao;
}
