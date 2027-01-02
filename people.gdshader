shader_type spatial;
render_mode cull_disabled;
uniform bool fine_detail = false;
uniform bool shooter = false;
uniform bool direct_phase = false;
uniform bool filtered_skin = false;
uniform vec2 detail_range = vec2(5.,13.);
uniform bool portrait = false;
uniform bool low_detail = false;
uniform float walk_time = -1.;
uniform int walk_frames = 32;
uniform vec2 fade_range;
varying flat float coverage;
uniform sampler2D relief : filter_linear_mipmap, repeat_disable;
uniform float mip_bias = 0.0;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D atlas_normal : filter_linear_mipmap, repeat_disable;
uniform sampler2D atlas_roughness : filter_linear_mipmap, repeat_disable;
uniform bool use_pbr_maps = false;
uniform highp sampler2D walk : filter_nearest, repeat_disable;
uniform highp sampler2D stride : filter_linear, repeat_disable;
varying vec3 surface_pos;
varying flat float style;
varying flat float fabric;
uniform sampler2D abdomen_map : filter_linear_mipmap, repeat_disable;
varying flat float adornment;
varying flat float variation;
varying flat float wardrobe;
mat4 pose(int bone,int frame){
	int x=bone*3;
	return transpose(mat4(texelFetch(walk,ivec2(x,frame),0),texelFetch(walk,ivec2(x+1,frame),0),texelFetch(walk,ivec2(x+2,frame),0),vec4(0,0,0,1)));
}
// Each 33rd row repeats frame zero of the same rig. Let the texture unit
// interpolate both poses, including across the seam between gait cycles.
mat4 filtered_pose(int bone, float y){
	vec2 p=vec2((float(bone)*3.+.5)/45.,y);
	vec2 dx=vec2(1./45.,0.);
	return transpose(mat4(textureLod(stride,p,0.),textureLod(stride,p+dx,0.),textureLod(stride,p+2.*dx,0.),vec4(0,0,0,1)));
}
uniform highp sampler2D rag_pose : filter_nearest, repeat_disable;
varying flat float closure;
int segment_of(int bone){
	const int part[15]=int[15](0,0,1,4,5,5,2,3,3,8,9,9,6,7,7);
	return part[bone];
}
// Odd distal segments 3,5,7,9 inherit their upper limb until cut.
int island(int part,int cuts){
	if(part==0 || (cuts & (1<<part))!=0) return part;
	if(part>=3 && (part%2)==1 && (cuts & (1<<(part-1)))!=0) return part-1;
	return 0;
}
mat4 rag(int part,int row){
	int x=3*part;
	return transpose(mat4(texelFetch(rag_pose,ivec2(x,row),0),texelFetch(rag_pose,ivec2(x+1,row),0),texelFetch(rag_pose,ivec2(x+2,row),0),vec4(0,0,0,1)));
}
// Bind-space sculpt, in metres. Apply the same displacement field to lids,
// brows and eyes. The two independent shape axes avoid scaling a whole face.
vec3 sculpt_face(vec3 p,float build,float profile,float expression){
	float x=abs(p.x);
	float front=smoothstep(.067,.124,p.z);
	float cheek=(1.-smoothstep(.009,.041,length(vec2(x-.048,p.y-1.615))))*front;
	float jaw=(1.-smoothstep(.016,.07,abs(p.y-1.566)))*smoothstep(.004,.065,p.z);
	float nose=(1.-smoothstep(.006,.024,x))*(1.-smoothstep(.004,.042,abs(p.y-1.613)))*front;
	float lip=(1.-smoothstep(.009,.034,x))*(1.-smoothstep(.003,.021,abs(p.y-1.584)))*front;
	float brow=(1.-smoothstep(.004,.023,abs(p.y-1.666)))*front;
	float ear=smoothstep(.065,.087,x)*(1.-smoothstep(.012,.047,abs(p.y-1.62)));
	float corner=lip*smoothstep(.002,.021,x);
	vec3 offset=vec3(
		p.x*(jaw*.105*build+cheek*.076*profile+nose*.21*build+lip*.14*profile+ear*.048*build),
		.005*profile*nose-.007*build*jaw+.003*brow*(profile+sign(p.x)*expression)
			+corner*(.005*expression+.0016*sign(p.x)),
		.007*profile*nose+.005*cheek*build+.003*lip*(1.-profile)+.005*jaw*build);
	return offset*smoothstep(1.515,1.55,p.y);
}
void vertex(){
	// One coverage value for the whole walker, including eyes, hair and clothing.
	float proximity=distance(CAMERA_POSITION_WORLD.xz,MODEL_MATRIX[3].xz)/length(MODEL_MATRIX[0].xyz);
	coverage=walk_time<0.?1.:smoothstep(fade_range.x,fade_range.y,proximity);
	surface_pos=VERTEX;
	closure=0.;
	style=mod(floor(UV2.x/256.0),64.);
	fabric=floor(UV2.y/256.0);
	adornment=round(INSTANCE_CUSTOM.a*128.0);
	float turn=filtered_skin?(INSTANCE_CUSTOM.a*128.-adornment)*2.66667:0.;
	float palette_seed=fract(INSTANCE_CUSTOM.b*4.);
	wardrobe=floor(min(INSTANCE_CUSTOM.b,.999)*4.);
	float identity=shooter?palette_seed:INSTANCE_CUSTOM.r;
	variation=fract(identity*5.7+palette_seed*.71+style*.37);
	float personality=variation*2.-1.;
	bool down=INSTANCE_CUSTOM.g<0.;
	float animation_time=walk_time<0.?TIME:walk_time;
	float profile=fract(style*.618034+identity*.74)*2.-1.;
	if(shooter && !low_detail){
		if(VERTEX.y>1.515){
			float expression=.54*personality;
			if(!down) expression+=.42*sin(animation_time*.93+identity*37.);
			VERTEX+=sculpt_face(VERTEX,personality,profile,expression);
			// Move roots and scalp together. A lateral shift of hair alone
			// uncovers the temple on the closely cropped profiles.
			VERTEX.x+=.021*profile*smoothstep(1.675,1.775,surface_pos.y);
		}
		// Shape head, neck, accessories and scalp as one volume in bind space.
		float head_mask=smoothstep(1.49,1.6,VERTEX.y);
		float jaw=head_mask*(1.-smoothstep(1.55,1.65,VERTEX.y));
		VERTEX.x*=1.+.045*personality*head_mask+.073*jaw*(variation-.35);
		VERTEX.y+=.008*head_mask*personality;
		VERTEX.z+=head_mask*.005*personality;
		float shoulders=smoothstep(1.17,1.4,VERTEX.y)*(1.-smoothstep(1.44,1.56,VERTEX.y));
		VERTEX.x*=1.+.039*shoulders*personality;
		if(fabric==3.){
			float crown=smoothstep(1.53,1.72,VERTEX.y);
			vec3 radial=normalize(VERTEX-vec3(0.,1.614,.022));
			NORMAL=normalize(mix(NORMAL,radial,clamp(.34*crown,0.,.35)));
			VERTEX+=radial*(.003+.003*variation)*crown;
			// Asymmetric crown and a separate weight for the loose lengths.
			float fringe=smoothstep(.055,.14,surface_pos.z)*smoothstep(1.658,1.71,surface_pos.y);
			float part=surface_pos.x-.037*profile;
			float tuft=sin(part*196.+surface_pos.z*38.+style);
			VERTEX.y+=smoothstep(1.69,1.776,surface_pos.y)*(.028*variation+.004*tuft);
			VERTEX.y-=fringe*(.006+.005*sin(42.*part));
			VERTEX.z+=fringe*(.008+.002*tuft);
			float tips=1.-smoothstep(1.31,1.57,surface_pos.y);
			VERTEX.y+=tips*(.094*profile+.012*tuft);
			VERTEX.x+=tips*profile*.025;
		}
		if(fabric==1.){
			float tension=smoothstep(.0,.14,abs(VERTEX.x));
			float fold=.0016*sin(VERTEX.y*96.+VERTEX.x*31.+style)*tension;
			VERTEX+=NORMAL*(.0019+fold);
		}
		// Relax distal fingers toward the palm, leaving the wrist and thumb web fixed.
		if(fabric==0. && abs(surface_pos.x)>.235 && surface_pos.y<1.01){
			float curl=smoothstep(.218,.364,surface_pos.z)*smoothstep(.235,.266,abs(surface_pos.x));
			float amount=curl*(.014+.018*variation);
			VERTEX.x-=sign(VERTEX.x)*amount;
			VERTEX.z-=curl*amount*.45;
		}
	}
	if(!low_detail){
	// Shape the trunk in bind pose. Keep the tracked navel and both hems fixed.
	float body_seed=variation*2.-1.;
	float shoulder_band=smoothstep(1.24,1.44,VERTEX.y)*(1.-smoothstep(1.46,1.62,VERTEX.y));
	float hip_band=smoothstep(.78,.96,VERTEX.y)*(1.-smoothstep(1.02,1.18,VERTEX.y));
	float limb_band=smoothstep(.12,.92,VERTEX.y)*(1.-smoothstep(1.05,1.45,VERTEX.y))*step(.11,abs(VERTEX.x));
	VERTEX.x*=1.+.032*body_seed*shoulder_band-.018*body_seed*hip_band;
	VERTEX.x*=1.+.012*limb_band*body_seed;
	VERTEX.y*=1.+.01*body_seed*smoothstep(.2,1.7,VERTEX.y);
	if(adornment>=64. && fabric==0. && VERTEX.y>.91 && VERTEX.y<1.24 && abs(VERTEX.x)<.22){
		float y=VERTEX.y;
		float flat_belly=step(32.,mod(adornment,64.));
		float trained=step(16.,mod(adornment,32.));
		float shape=max(flat_belly,trained);
		float torso=1.-smoothstep(.17,.22,abs(VERTEX.x));
		float waist=smoothstep(.985,1.116,y)*(1.-smoothstep(1.116,1.217,y));
		float taper=(.012+shape*(.022+.039*variation))*torso;
		VERTEX.x*=1.-waist*taper;
		float lower=smoothstep(.974,1.025,y)*(1.-smoothstep(1.025,1.073,y));
		VERTEX.z+=lower*(.004-shape*(.010+.003*variation))*smoothstep(.08,.146,VERTEX.z)*torso;
		// Keep the hip inside the waistband as the pelvis turns.
		VERTEX.x*=1.-.024*smoothstep(.91,.946,y)*(1.-smoothstep(.964,1.015,y))*torso;
	}
	}
	float gait_freq=down?0.:max(abs(INSTANCE_CUSTOM.g),.01);
	float speed_visual=clamp((gait_freq-.72)/.72,0.,1.);
	float move_amount=down?0.:smoothstep(.05,.35,gait_freq);
	if(!low_detail && !down && VERTEX.y>1.5 && (fabric<.5 || fabric>5.5)){
		float period=3.1+2.2*variation;
		// Alternate intervals and opening durations without resetting the clock.
		float elapsed=mod(animation_time+identity*period+style*.47,2.*period);
		if(elapsed>period*.79) elapsed-=period*.79;
		float close=smoothstep(.0,.056,elapsed)*(1.-smoothstep(.076,.188+.055*variation,elapsed));
		VERTEX+=CUSTOM0.xyz*close;
	}
	// Distance travelled per stride already includes the instance scale.
	float cycle=direct_phase?INSTANCE_CUSTOM.r:animation_time*INSTANCE_CUSTOM.g+INSTANCE_CUSTOM.r;
	float phase=fract(down ? -1.-INSTANCE_CUSTOM.g : cycle)*float(walk_frames);
	float gait_phase=phase*(6.28318530718/float(walk_frames));
	float posture=variation-.5;
	if(!low_detail && !down && VERTEX.y>1.52){
		float look=animation_time*(.62+.18*variation)+identity*29.;
		float glance=((.09+.12*variation)*sin(look)*smoothstep(.10,.74,sin(look*.61+style))-.17*turn)*smoothstep(1.52,1.60,VERTEX.y);
		float nod=.006*sin(animation_time*(.92+.16*personality)+identity*13.)*smoothstep(1.56,1.72,VERTEX.y);
		mat2 yaw=mat2(vec2(cos(glance),sin(glance)),vec2(-sin(glance),cos(glance)));
		VERTEX.xz=yaw*(VERTEX.xz-vec2(0,.04))+vec2(0,.04);
		NORMAL.xz=yaw*NORMAL.xz;
		VERTEX.y+=nod;
	}
	// Subtle breathing keeps idle/walking bodies from looking frozen.
	if(!low_detail && !down && fabric!=3.0){
		float breath=.0016*sin(animation_time*(1.35+.22*variation)+identity*11.)*smoothstep(1.0,1.35,VERTEX.y)*(1.-smoothstep(1.55,1.72,VERTEX.y));
		VERTEX.z+=breath*step(.04,abs(VERTEX.z));
	}
	float blend=mod(UV2.y,256.0)/255.0;
	int row=int(style)*walk_frames;
	int f=row+int(phase);
	int g=row+(int(phase)+1)%walk_frames;
	ivec2 bones=ivec2(int(UV2.x)/16%16,int(UV2.x)%16);
	if(!low_detail && fabric==3.0){
		// Punk crops have a swept raised crest; bohemian hair has longer loose ends.
		if(wardrobe==1.){
			float crest=smoothstep(1.62,1.76,VERTEX.y)*(1.-smoothstep(.029,.091,abs(VERTEX.x)));
			VERTEX.y+=.075*crest;
			VERTEX.x+=.022*crest*personality;
		} else if(wardrobe==2.){
			VERTEX.y-=.032*(1.-smoothstep(1.36,1.61,VERTEX.y));
		}
		// Only the hanging ends lag behind the head.
		float ends=1.-smoothstep(1.29,1.59,VERTEX.y);
		float sway=sin(gait_phase-.8)*(.012+.006*speed_visual);
		VERTEX.x+=ends*(.010+sway);
		VERTEX.z-=ends*(.008+.006*abs(sin(gait_phase*2.))*move_amount);
	}
	mat4 m;
	if(filtered_skin){
		float y=(style*float(walk_frames+1)+phase+.5)/float(textureSize(stride,0).y);
		m=filtered_pose(bones.x,y);
		if(blend<1.) m=m*blend+filtered_pose(bones.y,y)*(1.-blend);
		// Restore a little volume lost to linear skinning around flexed joints.
		float joint=4.*blend*(1.-blend);
		VERTEX+=NORMAL*(.0032*joint*(1.-smoothstep(1.42,1.52,VERTEX.y)));
	}else{
		m=pose(bones.x,f)*blend+pose(bones.y,f)*(1.0-blend);
		mat4 n=pose(bones.x,g)*blend+pose(bones.y,g)*(1.0-blend);
		m=m*(1.0-fract(phase))+n*fract(phase);
	}
	VERTEX=(m*vec4(VERTEX,1)).xyz*vec3(-1,1,-1);
	VERTEX.z+=posture*.062*max(0.,VERTEX.y-.92);
	VERTEX.x+=posture*.018*sin(gait_phase)*smoothstep(.15,1.3,VERTEX.y);
	NORMAL=normalize(mat3(m)*NORMAL)*vec3(-1,1,-1);
	// Procedural secondary motion: deterministic per NPC, visual-only.
	if(!low_detail && !down){
		float upper=smoothstep(.72,1.52,VERTEX.y);
		float lower=smoothstep(.10,.95,VERTEX.y)*(1.-smoothstep(1.05,1.45,VERTEX.y));
		float head=smoothstep(1.52,1.72,VERTEX.y);
		float torso_band=smoothstep(.92,1.28,VERTEX.y)*(1.-smoothstep(1.32,1.58,VERTEX.y));
		float step_bob=(.0035+.0025*speed_visual)*sin(gait_phase*2.+.25)*move_amount;
		float hip_sway=(.004+.003*variation)*sin(gait_phase)*move_amount;
		float shoulder_twist=(.006+.004*speed_visual)*sin(gait_phase+1.5707963+personality*.35)*upper*move_amount;
		float torso_counter=(.003+.002*speed_visual)*sin(gait_phase+3.14159)*torso_band*move_amount;
		float head_counter=(.0025+.0015*speed_visual)*sin(gait_phase+2.4)*head*move_amount;
		VERTEX.y+=step_bob*upper;
		VERTEX.x+=hip_sway*lower+shoulder_twist+torso_counter-head_counter*.6;
		VERTEX.z+=(.002+.0015*speed_visual)*sin(gait_phase*2.+.8)*torso_band*move_amount;
		// Small speed-responsive arm energy (visual only; bones already carry the swing).
		float limb=smoothstep(.72,.92,VERTEX.y)*(1.-smoothstep(1.42,1.60,VERTEX.y))*step(.14,abs(VERTEX.x));
		VERTEX.x+=sign(VERTEX.x)*(.0015+.0025*speed_visual)*sin(gait_phase*2.+.4)*limb*move_amount;
		if(shooter){
			float hurry=smoothstep(1.38,2.1,gait_freq);
			// The shoulder drops opposite the loaded hip. Forearm flexion
			// follows the elbow weight, never the position of a nearby thigh.
			float load=sin(gait_phase-.16)*move_amount;
			float bank=(.046+.025*profile)*load*upper*(1.-.83*head);
			VERTEX.y+=bank*VERTEX.x;
			NORMAL.x-=bank*NORMAL.y;
			float forearm=(1.-smoothstep(.96,1.17,surface_pos.y))*smoothstep(.19,.26,abs(surface_pos.x))*smoothstep(.67,.82,surface_pos.y);
			float flex=forearm*(.014+.025*variation+.084*hurry)*move_amount;
			VERTEX.y+=flex*(.78+.22*sign(VERTEX.x)*load);
			VERTEX.z-=flex*.52;
			VERTEX.x+=load*(.009+.005*profile)*(lower-.58*upper);
			VERTEX.x-=.029*turn*upper;
			float reach=limb*smoothstep(.14,.27,abs(VERTEX.x));
			// Counter-rotate the upper body against the supporting hip.
			// Keep the phase, planted foot, root and down poses untouched.
			float counter=.044*sin(gait_phase+.74+personality*.18)*upper*move_amount;
			vec2 pivot=vec2(0.,-.015);
			vec2 axis=vec2(cos(counter),sin(counter));
			mat2 roll=mat2(axis,vec2(-axis.y,axis.x));
			VERTEX.xz=roll*(VERTEX.xz-pivot)+pivot;
			NORMAL.xz=roll*NORMAL.xz;
			float swing=cos(gait_phase+.36);
			VERTEX.z+=(.012+.011*speed_visual)*reach*sign(VERTEX.x)*swing*move_amount;
			VERTEX.x+=.004*head*sin(gait_phase-.36)*move_amount;
			VERTEX.y+=.007*reach*sin(2.*gait_phase-.19)*move_amount;
		}
	}
	if(down && shooter && INSTANCE_CUSTOM.r < -0.5){
		int id=int(round(-INSTANCE_CUSTOM.r))-1;
		int cuts=int(texelFetch(rag_pose,ivec2(30,id),0).r);
		int a=segment_of(bones.x);
		int b=segment_of(bones.y);
		if(cuts!=0){
			// Boundary copies store ownership above the original UV2 bits.
			int code=int(UV2.x/16384.);
			int owner=code==0?(blend>=.5?a:b):((code-1)%10);
			int group=island(owner,cuts);
			if(code>10){
				int neighbor=((code-11)/10)%10;
				closure=1.;
				if(group==island(neighbor,cuts)){
					// Collapse both unused end faces to one point.
					VERTEX=vec3(0.);
					a=owner;
					b=owner;
				}
			}
			bool use_a=island(a,cuts)==group;
			bool use_b=island(b,cuts)==group;
			if(!use_a) a=use_b?b:owner;
			if(!use_b) b=use_a?a:owner;
		}
		mat4 correction=rag(a,id);
		if(a!=b && blend<1.) correction=correction*blend+rag(b,id)*(1.-blend);
		// The long hem on profiles 18/38 spans both thighs in one triangle.
		// Follow their mean motion only while the legs share the same island.
		if((style==18. || style==38.) && fabric==1. && cuts==0 && surface_pos.y<.94){
			float hem=smoothstep(.48,.58,surface_pos.y)*(1.-smoothstep(.83,.94,surface_pos.y));
			correction=correction*(1.-hem)+(rag(4,id)+rag(8,id))*(.5*hem);
		}
		// Keep the inner garment seams on the torso. Only attenuate the
		// post-skin displacement, never the gait or a detached island.
		if(a==2 || a==6 || b==2 || b==6){
			float underarm=smoothstep(1.14,1.28,surface_pos.y)*(1.-smoothstep(1.32,1.43,surface_pos.y));
			float seam=underarm*(1.-smoothstep(.12,.215,abs(surface_pos.x)));
			if(island(a,cuts)==0) correction=correction*(1.-seam)+mat4(1.)*seam;
		}
		if(a==4 || a==8 || b==4 || b==8){
			float seam=smoothstep(.71,.85,surface_pos.y)*(1.-smoothstep(.012,.105,abs(surface_pos.x)));
			if(island(a,cuts)==0) correction=correction*(1.-seam)+mat4(1.)*seam;
		}
		VERTEX=(correction*vec4(VERTEX,1.)).xyz;
		NORMAL=normalize(mat3(correction)*NORMAL);
		// Final skin clearance for cuffs, soles and hair outside the capsules.
		vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		if(world.y<.30){
			vec2 grid=abs(mod(world.xz+24.,48.)-24.);
			float pavement=.1455*smoothstep(6.32,6.55,min(grid.x,grid.y));
			vec2 market=abs(world.xz-vec2(16.,-16.))-vec2(6.50,6.45);
			float floor_y=mix(.29,pavement,smoothstep(0.,.13,max(market.x,market.y)));
			// Inverse of a rotated, non-uniformly scaled basis applied to world up.
			vec3 up=vec3(MODEL_MATRIX[0].y,MODEL_MATRIX[1].y,MODEL_MATRIX[2].y);
			vec3 scale2=vec3(dot(MODEL_MATRIX[0].xyz,MODEL_MATRIX[0].xyz),
				dot(MODEL_MATRIX[1].xyz,MODEL_MATRIX[1].xyz),dot(MODEL_MATRIX[2].xyz,MODEL_MATRIX[2].xyz));
			VERTEX+=up/scale2*max(0.,floor_y+.001-world.y);
		}
	}else if(down){
		// Packed hit code: whole 2.0 steps above the frozen phase (crowd.gd).
		float hit_code=floor((-1.-INSTANCE_CUSTOM.g)*.5);
		float hit_zone=floor(hit_code/10.);
		float hit_rem=hit_code-hit_zone*10.;
		float hit_variant=floor(hit_rem/2.);
		float hit_side=mod(hit_rem,2.)>.5?1.:-1.;
		// Fold at the knees and hips as the MultiMesh tilts. The feet and
		// shoulder line settle separately, without another animation texture.
		float up=clamp(normalize(MODEL_MATRIX[1].xyz).y,0.,1.);
		float bend=4.*up*(1.-up);
		float knee=1.-smoothstep(.46,.98,VERTEX.y);
		float shin=smoothstep(.03,.48,VERTEX.y);
		VERTEX.z-=.30*bend*knee*shin;
		VERTEX.y-=.13*bend*shin;
		VERTEX.z-=.16*bend*smoothstep(.99,1.68,VERTEX.y);
		// Ease the trailing foot down to the street instead of clipping through it.
		VERTEX.z=mix(VERTEX.z,min(VERTEX.z,.165),1.-smoothstep(0.,.25,up));
		if(hit_code>.5){
			// Per-zone folds: head snap, torso curl, wounded-leg fold harder
			// than the healthy one, and the hit arm clutching to the torso.
			float zone_head=1.-smoothstep(0.,.1,abs(hit_zone));
			float zone_torso=1.-smoothstep(0.,.1,abs(hit_zone-1.));
			float zone_legs=1.-smoothstep(0.,.1,abs(hit_zone-2.));
			float zone_arms=1.-smoothstep(0.,.1,abs(hit_zone-3.));
			float zone_feet=1.-smoothstep(0.,.1,abs(hit_zone-4.));
			float settle_f=1.-up;
			float transient=bend*(shooter?1.06:1.6)+settle_f;
			float snap_head=zone_head*(.09+.02*hit_variant)*transient;
			float headw=smoothstep(1.40,1.58,VERTEX.y);
			float snap_dir=mod(hit_variant,2.)<.5?-1.:1.;
			VERTEX.z+=snap_dir*snap_head*headw;
			VERTEX.x+=hit_side*snap_head*.5*headw;
			VERTEX.y-=snap_head*.4*headw;
			float curl_t=zone_torso*(.05+.02*hit_variant)*transient;
			float spinew=smoothstep(.95,1.45,VERTEX.y);
			float curl_dir=mod(hit_variant,3.)<1.5?1.:-1.;
			VERTEX.z+=curl_dir*curl_t*spinew;
			VERTEX.x+=hit_side*curl_t*.4*spinew;
			VERTEX.y-=curl_t*.6*spinew;
			float side_match=.35+.65*step(0.,VERTEX.x*hit_side);
			float knee_w=(1.-smoothstep(.40,.95,VERTEX.y))*smoothstep(.05,.40,VERTEX.y);
			float zone_legall=max(zone_legs,zone_feet);
			float leg_fold=zone_legall*side_match*(.08+.025*hit_variant)*transient;
			VERTEX.z-=leg_fold*knee_w*1.6;
			VERTEX.y-=leg_fold*knee_w*.7;
			float hip_w=smoothstep(.55,.95,VERTEX.y)*(1.-smoothstep(.95,1.05,VERTEX.y));
			VERTEX.z-=leg_fold*hip_w*.8;
			// A ruined foot folds the whole shin back and buckles both knees.
			float foot_w=(1.-smoothstep(.06,.26,VERTEX.y))*side_match;
			float foot_fold=zone_feet*(.10+.03*hit_variant)*transient;
			VERTEX.z-=foot_fold*foot_w*1.8;
			VERTEX.y-=foot_fold*foot_w*.5;
			VERTEX.z-=foot_fold*knee_w*.9;
			float arm_w=step(.14,abs(VERTEX.x))*(.35+.65*step(0.,VERTEX.x*hit_side))*smoothstep(.85,1.05,VERTEX.y)*(1.-smoothstep(1.45,1.58,VERTEX.y));
			float clutch=zone_arms*(.07+.02*hit_variant)*transient;
			VERTEX.x-=sign(VERTEX.x)*clutch*arm_w*1.4;
			VERTEX.y+=clutch*arm_w*.9;
			VERTEX.z-=clutch*arm_w*.7;
			float shoulder_w=step(1.25,VERTEX.y)*step(.10,abs(VERTEX.x))*step(0.,VERTEX.x*hit_side);
			VERTEX.y-=zone_arms*.05*settle_f*shoulder_w;
		}
		if(shooter){
			float arm=smoothstep(.16,.27,abs(VERTEX.x))*smoothstep(.61,1.,VERTEX.y);
			VERTEX.x+=sign(VERTEX.x)*arm*(.114*bend+.058*(1.-up));
			VERTEX.y+=arm*.1*bend;
			// Relax the limbs against the landing plane after the impulse.
			vec3 vertical=vec3(MODEL_MATRIX[0].y,MODEL_MATRIX[1].y,MODEL_MATRIX[2].y);
			float below=max(0.,-dot(vertical,VERTEX)-.143);
			VERTEX+=normalize(vertical)*below*(1.-smoothstep(.0,.21,up));
		}
	}
}
void fragment(){
	// Stable screen-door fade keeps depth writes and the opaque MultiMesh batches.
	if(coverage<1.){
		float threshold=fract(52.982*fract(dot(floor(FRAGCOORD.xy),vec2(.06711,.00584))));
		if(coverage<=threshold) discard;
	}
	vec4 tex=texture(atlas,UV,mip_bias);
	if(closure<.5 && tex.a < (fabric>4.5?.24:(fabric==3.0?.32:.43))) discard;

	vec3 p=surface_pos;
	float detail=low_detail?0.:1.0-smoothstep(detail_range.x,detail_range.y,length(VERTEX));
	vec3 tint=tex.rgb;
	vec3 micro=vec3(0.);
	float grain=fract(52.982*fract(dot(floor(UV*4096.),vec2(.06711,.00584))));
	float micro_noise=(grain-.5)*detail;
	if(fine_detail){
		// Cotangent frame from the animated surface; no extra tangent stream on Web.
		vec3 dx=dFdx(VERTEX), dy=dFdy(VERTEX);
		vec2 du=dFdx(UV), dv=dFdy(UV);
		vec3 u=cross(dy,NORMAL), v=cross(NORMAL,dx);
		vec3 tangent=u*du.x+v*dv.x;
		vec3 bitangent=u*du.y+v*dv.y;
		float scale=inversesqrt(max(max(dot(tangent,tangent),dot(bitangent,bitangent)),1e-16));
		micro=(texture(relief,UV,mip_bias).rgb-vec3(.502))*2.*detail;
		vec3 nmap = vec3(0.0,0.0,1.0);
		if(use_pbr_maps){
			nmap = texture(atlas_normal,UV,mip_bias).rgb*2.0-1.0;
			// Normal Z is not a brightness channel. Fade both slopes before the mesh swap.
			micro.xy = mix(micro.xy, nmap.xy*detail, 0.55);
		}
		if(fabric<=2.){
			float gain=fabric==0.?.42:(fabric==1.?1.02:.72);
			NORMAL=normalize(NORMAL+(tangent*micro.r-bitangent*micro.g)*scale*gain);
			tint*=1.+(fabric==0.?.22:.38)*micro.b;
		}
	}
	if(fabric>4.5){
		vec3 base=mix(vec3(.101,.061,.042),vec3(.198,.129,.075),variation);
		tint=mix(base,tint*.6,tex.a*.75)*(fabric>5.5?.85:1.);
	}
	// The eye tile has a separate iris for each side.
	if(fabric>3.5 && fabric<4.5){
		vec2 tile=fract(UV*16.0);
		vec2 eye=tile-(tile.x>.5?vec2(.706,.297):vec2(.291,.706));
		float radius=length(eye);
		float iris=1.0-smoothstep(.103,.119,radius);
		float pupil=smoothstep(.031,.045,radius);
		vec3 hue=mod(style,5.)<.5?vec3(.10,.215,.19):vec3(.29,.15,.065);
		float fibers=dot(tint,vec3(.48,.4,.12));
		vec3 color=hue*(.25+fibers*4.)*pupil*(1.-smoothstep(.085,.116,radius));
		tint=mix(tint*vec3(1.16,1.21,1.25),color+vec3(.013,.009,.008),iris);
		float glint=1.-smoothstep(.009,.022,length(eye-vec2(-.032,-.04)));
		tint+=vec3(.62,.71,.79)*glint;
		if(shooter){
			float spoke=sin(atan(eye.y,eye.x+.00001)*31.+radius*42.);
			vec3 iris_tone=mix(vec3(.046,.112,.104),vec3(.139,.06,.023),smoothstep(.08,.45,variation));
			float pupil_edge=smoothstep(.038,.052,radius);
			vec3 radial=iris_tone*(.86+.25*spoke)*pupil_edge*(1.-smoothstep(.082,.109,radius));
			tint=mix(vec3(.38,.343,.30),radial+.006,1.-smoothstep(.115,.128,radius));
			tint*=.37+.63*smoothstep(-.076,.043,eye.y);
			// Reconstruct a smooth corneal dome on the low-poly eyeball.
			vec2 slope=clamp(eye*3.7,vec2(-.8),vec2(.8));
			vec3 dome=normalize(vec3(slope.x,-slope.y,1.));
			float sky=pow(max(0.,dot(dome,normalize(vec3(-.18,.26,1.)))),68.);
			tint+=vec3(.16,.19,.22)*sky*detail+vec3(.41,.45,.49)*glint*detail;
			if(OUTPUT_IS_SRGB) tint=sqrt(tint);
		}
	}
	EMISSION=vec3(0.);
	float rough=.78;
	float spec=.29;
	float rim=.0;
	float rim_tint=.35;
	if(fabric>3.5 && fabric<4.5){rough=shooter?.145:.22;spec=.56;rim=.08;rim_tint=.25;}
	if(fabric<.5){
		float edge=1.-max(0.,dot(NORMAL,VIEW));
		float soft=edge*edge*detail;
		float shadow_wrap=clamp(.5+.35*dot(NORMAL,vec3(.12,.9,.28)),0.,1.);
		rough=clamp(.58-.13*micro.b-.04*soft+micro_noise*.03,.40,.72);
		spec=mix(.18,.30,soft);
		tint*=mix(vec3(.90,.78,.72),vec3(.96,.86,.82),shadow_wrap);
		if(adornment>=64.) tint*=mix(vec3(.90,.83,.79),vec3(1.04,1.03,1.01),variation);
		// Subtle warm bounce to avoid plastic skin.
		tint+=tint*vec3(.14,.06,.04)*soft;
		tint+=vec3(.015,.006,.004)*shadow_wrap*detail;
		rim=.12;
		rim_tint=.45;
		if(shooter){
			float face=smoothstep(1.51,1.57,p.y)*smoothstep(.065,.117,p.z);
			vec2 orbit=(vec2(abs(p.x),p.y)-vec2(.032,1.647))/vec2(.032,.019);
			float socket=1.-smoothstep(.25,1.22,length(orbit));
			float blush=1.-smoothstep(.01,.041,length(vec2(abs(p.x)-.044,p.y-1.611)));
			tint*=mix(vec3(.81,.72,.67),vec3(.99,.94,.92),variation);
			tint*=1.-.14*socket*face;
			tint*=1.+face*blush*vec3(.048,-.071,-.086);
			tint*=.74+.26*smoothstep(1.48,1.56,p.y)+.26*(1.-smoothstep(1.37,1.48,p.y));
			rough=clamp(.67-.095*micro.b-.09*face+.1*socket,.52,.82);
			spec=.21;
			if(portrait && detail>.01 && face>.01){
				// Broad form first, fine surface tone only when the face fills pixels.
				float cheek=1.-smoothstep(.18,1.0,length((vec2(abs(p.x),p.y)-vec2(.047,1.615))/vec2(.040,.027)));
				float bridge=(1.-smoothstep(.012,.031,abs(p.x))) * smoothstep(1.608,1.638,p.y);
				float temple=smoothstep(.041,.076,abs(p.x))*smoothstep(1.634,1.673,p.y);
				float facial_detail=face*detail;
				float lip=1.-smoothstep(.4,1.,length(vec2(p.x/.027,(p.y-1.586)/.009)));
				float brow=1.-smoothstep(.22,1.1,length((orbit-vec2(0.,1.12))*vec2(.92,2.65)));
				float male=mod(style,2.);
				float age=step(20.,style)*.33+step(9.5,mod(style,20.))*(1.-step(11.5,mod(style,20.)))*.67;
				float muzzle=1.-smoothstep(.021,.044,abs(p.x));
				float beard=smoothstep(1.53,1.561,p.y)*(1.-smoothstep(1.561,1.585,p.y-.016*muzzle));
				beard=max(beard,smoothstep(.027,.056,abs(p.x))*(1.-smoothstep(1.578,1.634,p.y)));
				float stubble=beard*male*(1.-lip)*smoothstep(.19,.71,fract(style*.317+variation*.6));
				float line=1.-smoothstep(.0,.004,abs(p.y-1.583-.002*cos(p.x*215.)));
				float trough=1.-smoothstep(.001,.006,abs(p.y-1.624-.13*abs(p.x)));
				tint*=1.-facial_detail*(lip*vec3(.06+.08*line,.24,.19)+.13*brow+.20*age*trough*socket);
				tint*=1.-facial_detail*stubble*vec3(.35,.29,.24)*(.83+.64*micro_noise);
				float nose_zone=1.-smoothstep(.006,.022,abs(p.x));
				rough-=facial_detail*(.11*nose_zone+.14*lip);
				spec+=.07*facial_detail*cheek;
				spec+=facial_detail*(.075*bridge+.045*lip);
				tint*=1.+facial_detail*(cheek*vec3(.058,.023,-.017)+bridge*vec3(.036,.030,.025)-temple*vec3(.034,.048,.047));
				rough=clamp(rough+facial_detail*(.061*cheek-.043*bridge),.49,.84);
			}
			// Diffuse return at thin edges. Keep shadow colour coupled to illumination.
			float ear=smoothstep(.067,.087,abs(p.x))*smoothstep(1.555,1.616,p.y);
			tint*=1.+vec3(.36,.073,.034)*soft*(.54+ear);
			float value=dot(tint,vec3(.24,.67,.09));
			tint*=1.+.51*(1.-smoothstep(.018,.105,value));
			rim=.105;
		}
		if(fine_detail){
			// Attenuate pore detail once the pixel footprint exceeds a millimetre.
			float pore=fract(52.982*fract(dot(floor(UV*19500.),vec2(.06711,.00584))));
			tint*=1.+(pore-.5)*.052*(1.-smoothstep(.00045,.0016,length(fwidth(p))));
		}
	} else if(fabric<1.5){
		if(p.y>.82 && style!=0.0){
			float luma=dot(tint,vec3(.3,.55,.15));
			vec3 dye=vec3(.7)+.48*cos(vec3(.1,2.2,4.3)+style*2.3);
			tint=mix(tint,luma*dye,smoothstep(.82,1.03,p.y)*(style==1.0?.25:.84));
		}
		float weave=sin((p.y+p.x*.3)*2400.0)*cos((p.x+p.z)*1850.0);
		float fold=sin((p.x*14.+p.y*21.)+style)*.5+.5;
		float thread=1.0+(.075+.03*fold)*weave*(1.0-smoothstep(.0006,.003,fwidth(p.y)));
		tint*=thread;
		rough=clamp(.84-.10*fold+micro_noise*.04,.68,.94);
		spec=mix(.16,.24,1.-fold);
		rim=.06;
	} else if(fabric==2.){
		float upper=smoothstep(.018,.042,p.y);
		float leather=step(2.,mod(style,4.));
		rough=mix(.93,mix(.64,.41,leather),upper);
		spec=mix(.14,.42,upper);
		float welt=1.-smoothstep(.001,.004+fwidth(p.y),abs(p.y-.029));
		tint*=mix(.61,1.05,upper)*(1.-.36*welt*detail);
		rough-=.13*welt*detail;
		tint*=1.-.13*smoothstep(.099,.15,p.y);
		tint*=1.-smoothstep(.087,.123,p.y)*leather*.55;
		if(leather>.5 && tex.r>.6 && tex.b>.52) tint*=vec3(.21,.15,.11);
		tint*=1.+micro_noise*.05;
		rim=mix(.03,.08,upper);
	} else if(fabric>2.5 && fabric<3.5){
		// Break up the uniform gloss along the direction of the locks.
		float strand=sin((UV.x*1.7+UV.y*.31)*17820.)*sin(UV.y*1640.);
		float sheen=pow(max(0.,1.-abs(dot(NORMAL,VIEW))),2.2);
		float roots=smoothstep(1.52,1.73,p.y);
		if(shooter){
			float a=atan(p.x,p.z-.015)+.52*p.y;
			float comb=a*153.+.73*sin(p.y*34.+a*11.);
			float fade=1.-smoothstep(.65,3.14,fwidth(comb));
			strand=(.74*sin(comb)+.26*sin(comb*2.9))*fade;
			tint*=.89+.22*variation+.14*sin(a*21.)*detail;
		}
		tint*=mix(1.14,.70,roots)*(1.+(shooter?.24:.14)*strand*detail);
		float locks=0.;
		if(!low_detail){
			float phase=atan(p.x,p.z-.015)*37.+p.y*21.;
			locks=sin(phase)*(1.-smoothstep(.8,3.,fwidth(phase)));
		}
		if(shooter && portrait && detail>.01){
			// A broad sheet glints across a combed crown; keep the scalp edge
			// and the nape matte. Rest-space ties it to the hair rather than
			// painting a uniform rim around every silhouette in camera space.
			float part=(variation-.5)*.08;
			float sweep=p.y+.25*(p.x-part)+.10*p.z;
			float band=1.-smoothstep(.014,.067,abs(sweep-1.69));
			float clump=.72+.28*locks;
			float crown=smoothstep(1.50,1.62,p.y);
			sheen=(.56*sheen+.32*band*clump)*crown;
			tint+=sqrt(max(tint,vec3(0.)))*vec3(.044,.035,.029)*band*clump*detail;
			// Directional response around the fibre axis, anchored to the scalp.
			vec3 axis=normalize(dFdy(VERTEX)*dFdx(sweep)-dFdx(VERTEX)*dFdy(sweep)+vec3(1e-10));
			vec3 fiber=cross(axis,NORMAL);
			float shine=1.-abs(dot(fiber,VIEW)+.14*locks);
			shine=pow(max(shine,0.),6.)*detail*clump;
			tint+=sqrt(max(tint,vec3(0.)))*vec3(.155,.128,.106)*shine;
			NORMAL=normalize(NORMAL+axis*(.16*strand+.078*locks)*detail);
		}
		tint+=sqrt(max(tint,vec3(.0)))*vec3(.19,.158,.123)*sheen*detail*(1.+.42*locks);
		tint*=1.+.13*detail*locks;
		rough=clamp(.57+.10*strand-.06*locks*detail,.41,.74);
		spec=.26;
		rim=.10;
		if(mod(style,20.)==2.0 || mod(style,20.)==12.0 || mod(style,20.)==18.0) tint*=vec3(1.85,1.24,.95);
	}
	if(wardrobe>0.5 && fabric==1.){
		float luma=dot(tint,vec3(.28,.58,.14));
		float torso=smoothstep(.79,1.05,p.y)*(1.-smoothstep(1.45,1.59,p.y));
		if(wardrobe==1.){
			vec3 charcoal=mix(vec3(.040,.043,.062),vec3(.082,.041,.068),variation);
			tint=mix(tint*.63,charcoal*(.76+luma*.73),torso);
			float patch=1.-smoothstep(.033,.039,length(vec2(((shooter?p.x:abs(p.x))-.079)*1.06,p.y-(shooter?1.379:1.32))));
			float rivet=1.-smoothstep(.004,.008,abs(fract((p.y+.011)*34.)-.5)*.029);
			float seam=1.-smoothstep(.005,.012,abs(p.x));
			tint+=torso*smoothstep(.06,.115,p.z)*(vec3(.57,.12,.28)*patch*.65+vec3(.35)*seam*rivet*.5);
			rough=mix(rough,.54,torso);
		} else if(wardrobe==2.){
			vec2 coord=vec2(p.x*1.13,p.y-1.29);
			float swirl=fract(length(coord)*9.0+atan(coord.y,coord.x)*.33+.16*sin(coord.x*29.));
			vec3 ochre=mix(vec3(.62,.30,.09),vec3(.11,.48,.40),variation);
			vec3 woven=mix(ochre,mix(vec3(.73,.53,.28),vec3(.54,.26,.49),variation),smoothstep(.22,.7,swirl));
			tint=mix(tint,woven*(.64+luma*.79),torso*.88);
		} else {
			vec3 jersey=mix(vec3(.08,.30,.69),vec3(.55,.10,.12),variation);
			float side=abs(p.x);
			float stripe=1.-smoothstep(.010,.018,abs(side-.16));
			float chest=smoothstep(1.22,1.245,p.y)*(1.-smoothstep(1.28,1.295,p.y));
			vec3 panel=mix(jersey,vec3(.73,.78,.80),max(stripe,chest*.38)*.91);
			tint=mix(tint,panel*(.74+luma*.72),torso*.89);
		}
	} else if(wardrobe==1. && fabric==3.){
		vec3 dye=mix(vec3(.77,.08,.31),vec3(.13,.62,.62),step(.49,variation));
		float crest=smoothstep(1.63,1.75,p.y)*(1.-smoothstep(.034,.084,abs(p.x)));
		tint=mix(tint,dye*(.55+dot(tint,vec3(.24,.56,.20))*.69),crest*.94);
	} else if(wardrobe==2. && (fabric==3. || (fabric==0. && p.z>.08))){
		float band_y=p.y-(shooter?.057:0.);
		float band=smoothstep(1.621,1.636,band_y)*(1.-smoothstep(1.665,1.681,band_y));
		vec3 textile=mix(vec3(.22,.53,.34),vec3(.79,.29,.12),variation);
		tint=mix(tint,textile*(.76+.24*sin(p.x*77.+p.z*62.)),band*.91);
	}
	if(adornment>=64. && fabric<.5 && detail>.01 && p.z>.055 && p.y>.94 && p.y<1.24 && abs(p.x)<.166){
		vec2 navel=vec2(p.x,p.y-1.073);
		float trained=step(16.,mod(adornment,32.));
		float flat_belly=step(32.,mod(adornment,64.));
		float definition=mix(.06+(.16+.23*variation)*flat_belly,1.36+.35*variation,trained);
		float front=detail*smoothstep(.055,.115,p.z)*(1.-smoothstep(.13,.164,abs(p.x)));
		vec2 coord=navel*vec2(1.06-.12*variation,.97+.06*variation);
		vec4 anatomy=texture(abdomen_map,.5+coord/.32,mip_bias);
		// Convert rest-space slopes to a view-space surface gradient after skinning.
		vec3 dx=dFdx(VERTEX), dy=dFdy(VERTEX);
		vec3 u=cross(dy,NORMAL), v=cross(NORMAL,dx);
		float det=dot(dx,u);
		vec2 slope=(anatomy.rg-vec2(.502))*definition;
		vec2 pit=navel*vec2(1.16+.26*variation,.84);
		pit.x+=.16*navel.y;
		float cavity=length(pit);
		float dip=1.-smoothstep(.002,.011,cavity);
		float rim=1.-smoothstep(.0,.005,abs(cavity-.010));
		slope+=pit*85.*(dip-.16*rim);
		vec3 grad=u*dot(slope,dFdx(p.xy))+v*dot(slope,dFdy(p.xy));
		NORMAL=normalize(NORMAL-front*grad*sign(det)/max(abs(det),1e-10));
		float form=(.12*anatomy.b-.195*anatomy.a)*definition;
		float occlusion=.49*dip+.13*rim*clamp(navel.y*115.,-1.,1.);
		float seams=.19*smoothstep(1.178,1.219,p.y)+.16*(1.-smoothstep(.952,.992,p.y));
		tint*=1.+front*(form-occlusion-seams)*(OUTPUT_IS_SRGB?.58:1.);
		rough+=front*(.08*dip-.045*definition*anatomy.b);
		float tattoo=mod(adornment,4.0);
		float pierce=mod(floor(adornment/4.0),4.0);
		p.y+=.055;
		float ink=0.0;
		if(tattoo>0.5 && tattoo<1.5){
			vec2 q=vec2(p.x+0.052,p.y-1.154);
			ink=(1.0-smoothstep(.011,.014,length(q)))*smoothstep(.009,.013,length(q-vec2(.004,.003)));
		} else if(tattoo>1.5 && tattoo<2.5){
			vec2 q=vec2(p.x-0.047,p.y-1.117);
			float stem=abs(q.x-q.y*.54+.002*cos(q.y*110.));
			ink=(1.0-smoothstep(.0017,.0038,stem))*(1.0-smoothstep(.021,.027,abs(q.y)));
			for(int k=0;k<3;k++){
				float side=k==1?-1.:1.;
				float offset=(float(k)-1.)*.014;
				vec2 leaf=q-vec2(offset*.54+side*.007,offset);
				leaf.y-=side*leaf.x*.56;
				ink=max(ink,(1.0-smoothstep(.009,.013,length(leaf*vec2(.85,1.60))))*.94);
			}
		} else if(tattoo>2.5){
			vec2 q=vec2(p.x-0.074,p.y-1.115);
			float a=atan(q.y,q.x);
			float petal=abs(length(q)-(.014+.007*cos(a*5.0)));
			float core=1.-smoothstep(.002,.004,length(q));
			ink=core+(1.0-smoothstep(.0013,.0033,petal))*(1.0-smoothstep(.045,.056,length(q)));
			ink=max(ink,(1.0-smoothstep(.003,.005,abs(q.y+q.x*.44)))*(1.0-smoothstep(.034,.046,abs(q.x))));
		}
		tint=mix(tint,tint*vec3(.04,.085,.13)+vec3(.005,.009,.014),min(ink,1.)*detail*mix(.87,.98,step(1.5,tattoo)));
		float jewel=0.0;
		vec3 metal=vec3(.73,.83,.87);
		vec2 local=navel;
		if(pierce>0.5 && pierce<1.5){
			jewel=(1.0-smoothstep(.0011,.0024,abs(length(navel-vec2(0,-.006))-.0065)))*step(-.012,navel.y);
		} else if(pierce>1.5 && pierce<2.5){
			metal=vec3(.94,.53,.085);
			local.y+=navel.y>0.?-.007:.006;
			jewel=max(1.0-smoothstep(.003,.005,length(navel-vec2(0,.007))),1.0-smoothstep(.0035,.0054,length(navel+vec2(0,.006))));
		} else if(pierce>2.5){
			metal=vec3(.063,.51,.85);
			local.y+=.004;
			jewel=1.0-smoothstep(.005,.0075,abs(navel.x)+abs(navel.y+.004));
		}
		float shine=.5+.5*sin((local.x+local.y*.6)*620.);
		float sparkle=1.-smoothstep(.0004,.0023,length(local-vec2(.001,.0018)));
		vec3 facet=metal*(.32+shine*.84)+vec3(sparkle*.85);
		tint=mix(tint,facet,jewel*detail);
		EMISSION=facet*jewel*detail*.14;
		rough=mix(rough,.19,jewel);
		spec=mix(spec,.65,jewel);
	}

	if(shooter && portrait && fabric==1. && detail>.01){
		// Garment construction in rest-space. Keep the color, print and pocket
		// placement of each atlas; bend cloth where a sleeve, hip or knee flexes.
		float sx=abs(p.x);
		float shoulder=smoothstep(1.33,1.44,p.y)*(1.-smoothstep(1.52,1.57,p.y));
		float elbow=1.-smoothstep(.015,.10,abs(p.y-1.14));
		float knee=1.-smoothstep(.025,.13,abs(p.y-.48));
		float waist=1.-smoothstep(.022,.09,abs(p.y-.96));
		float stress=.14+.69*elbow*smoothstep(.175,.24,sx)+.56*knee+.51*waist;
		float fold_phase=(p.y+.34*sx)*76.+p.z*28.+style;
		float fold=sin(fold_phase+.75*sin(fold_phase*.47));
		float folds=fold*min(stress,1.)*(1.-smoothstep(.9,3.4,fwidth(fold_phase)));
		// Shoulder/sleeve assembly terminates at the shoulder; it shouldn't
		// look like two uninterrupted stitched lines painted on every outfit.
		float line=sx-(.172+.32*(1.46-p.y));
		float width=clamp(fwidth(line),.0013,.006);
		float seam=(1.-smoothstep(width,2.5*width,abs(line)))*shoulder;
		float stitch_phase=(p.y+.16*p.z)*161.;
		float stitch=smoothstep(.16,.76,cos(stitch_phase))*(1.-smoothstep(.68,2.4,fwidth(stitch_phase)));
		// Broad knee fading on dyed denim only; no new maps, fits or skin masks.
		float blue=smoothstep(.015,.105,tint.b-tint.r);
		float knee_face=smoothstep(.0,.065,p.z)*knee*blue;
		tint=mix(tint,tint*.89+vec3(.073,.077,.076),.43*knee_face*detail);
		tint*=1.+detail*(.112*folds+seam*(.22*stitch-.085));
		// Cloth relief follows the rest pose without adding tangent attributes.
		vec3 dx=dFdx(VERTEX), dy=dFdy(VERTEX);
		vec3 u=cross(dy,NORMAL), v=cross(NORMAL,dx);
		float det=dot(dx,u);
		vec3 gradient=u*dFdx(folds)+v*dFdy(folds);
		NORMAL=normalize(NORMAL-.0016*detail*gradient*sign(det)/max(abs(det),1e-9));
		float grazing=1.-clamp(dot(NORMAL,VIEW),0.,1.);
		tint+=tint*(.045*detail)*grazing*grazing;
		float denim=blue*(1.-smoothstep(.82,.98,p.y));
		float shell=step(2.5,wardrobe)*smoothstep(1.,1.22,p.y);
		float edge=1.-smoothstep(.002,.006+width,abs(p.y-.95));
		float hem=edge*(1.-smoothstep(.14,.19,sx));
		float metal=0.;
		float placket=0.;
		float shirt=mod(style,20.);
		if((shirt==3. || shirt==11. || shirt==19.) && wardrobe==0.){
			float front=smoothstep(.075,.116,p.z)*smoothstep(.94,1.,p.y)*(1.-smoothstep(1.35,1.4,p.y));
			placket=(1.-smoothstep(.002,.005+width,abs(sx-.014)))*front;
			vec2 button=vec2(p.x,fract((p.y-.014)*11.)/11.-.04545);
			metal=(1.-smoothstep(.004,.006+width,length(button)))*front;
		}
		tint*=1.-(.35*hem+.28*placket)*detail;
		tint=mix(tint,vec3(.26,.24,.21),metal*detail);
		spec+=detail*(.16*shell+.24*metal+.035*denim);
		rough=clamp(rough+detail*(.072*folds+.067*denim-.19*shell-.39*metal),.31,.95);
	}
	float rough_map = 1.0;
	if(use_pbr_maps){
		rough_map = texture(atlas_roughness,UV,mip_bias).r;
		rough = clamp(rough * (1.+.3*(rough_map-.5)*detail), 0.18, 0.98);
	}
	if(closure>.5){
		tint=vec3(.095,.002,.006)*(.78+.32*grain);
		rough=.68;
		spec=.09;
		rim=0.;
	}
	ALBEDO=tint;
	ROUGHNESS=rough;
	SPECULAR=spec;
	RIM=rim;
	RIM_TINT=rim_tint;
}
