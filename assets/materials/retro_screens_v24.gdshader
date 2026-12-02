shader_type spatial;
render_mode unshaded;
uniform float style = 0.0;
float rect(vec2 p,vec2 c,vec2 s){vec2 q=abs(p-c)-s;return 1.-smoothstep(-.006,.006,max(q.x,q.y));}
float segment(vec2 p,vec2 a,vec2 b,float r){vec2 d=b-a;return 1.-smoothstep(r-.005,r+.005,length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.,1.)));}
float fighter(vec2 p,float x,float facing,float phase){
 float sway=sin(phase)*.014;vec2 hip=vec2(x,.63);vec2 neck=vec2(x+sway,.39);
 float c=1.-smoothstep(.041,.051,length(p-neck+vec2(0,.057)));
 c=max(c,segment(p,neck,hip,.043));
 c=max(c,segment(p,neck+vec2(0,.026),neck+vec2(facing*.12,-.015+sin(phase)*.014),.021));
 c=max(c,segment(p,hip,vec2(x-.063,.83),.027));c=max(c,segment(p,hip,vec2(x+.08,.83),.027));
 return c;
}
vec3 picture(vec2 p){
 if(style<.5){
  vec3 c=mix(vec3(.17,.21,.29),vec3(.45,.28,.20),p.y);
  c=mix(c,vec3(.14,.14,.19),rect(p,vec2(.5,.70),vec2(.5,.11)));
  c+=vec3(.18,.14,.12)*rect(p,vec2(.5,.92),vec2(.5,.06));
  for(int i=0;i<10;i++){float x=float(i)*.11;c+=vec3(.035,.04,.05)*rect(p,vec2(x,.32),vec2(.024,.19));}
  float a=sin(TIME*1.5)*.025;
  c=mix(c,vec3(.68,.25,.19),fighter(p,.32+a,1.,TIME*4.));
  c=mix(c,vec3(.19,.34,.55),fighter(p,.69-a,-1.,TIME*4.+2.));
  c=mix(c,vec3(.62,.56,.25),rect(p,vec2(.24,.10),vec2(.19,.018)));
  c=mix(c,vec3(.48,.57,.32),rect(p,vec2(.76,.10),vec2(.18,.018)));
  return c;
 }
 if(style<1.5){
  vec3 c=vec3(.29,.33,.35);float horizon=.43;
  c=mix(c,vec3(.30,.26,.21),step(horizon,p.y));
  c=mix(c,vec3(.51,.43,.32),rect(p,vec2(.18,.37),vec2(.20,.32)));
  c=mix(c,vec3(.42,.36,.27),rect(p,vec2(.84,.38),vec2(.18,.33)));
  c=mix(c,vec3(.22,.21,.18),rect(p,vec2(.51,.36),vec2(.10,.19)));
  c+=vec3(.018)*step(.95,fract(p.y*22.));
  c=mix(c,vec3(.21,.18,.13),rect(p,vec2(.35,.66),vec2(.09,.09)));
  c=mix(c,vec3(.075,.085,.080),segment(p,vec2(.76,1.0),vec2(.61,.61),.055));
  c=mix(c,vec3(.16,.19,.19),segment(p,vec2(.69,.92),vec2(.53,.90),.040));
  c+=vec3(.40,.46,.30)*(rect(p,vec2(.5,.50),vec2(.022,.002))+rect(p,vec2(.5,.50),vec2(.002,.023)));
  c+=vec3(.18,.20,.13)*rect(p,vec2(.13,.94),vec2(.075,.008));return c;
 }
 vec3 c=vec3(.012,.025,.040);
 for(int lane=0;lane<4;lane++){
  float x=.18+float(lane)*.215;float y=fract(TIME*.42+float(lane)*.23);
  float arrow=max(rect(p,vec2(x,y),vec2(.012,.036)),segment(p,vec2(x-.027,y-.008),vec2(x,y-.038),.010));
  arrow=max(arrow,segment(p,vec2(x+.027,y-.008),vec2(x,y-.038),.010));
  c+=arrow*mix(vec3(.21,.64,.69),vec3(.78,.32,.20),float(lane%2));
  c+=vec3(.10,.16,.17)*rect(p,vec2(x,.15),vec2(.036,.004));
 }return c;
}
void fragment(){
 vec2 uv=(floor(vec2(UV.x,1.-UV.y)*vec2(128.,80.))+.5)/vec2(128.,80.);
 vec3 c=(picture(uv)*2.+picture(uv+vec2(.009,0))+picture(uv-vec2(.009,0)))*.25;
 c*=.86+.14*step(.35,fract(UV.y*160.));
 ALBEDO=c*.72;EMISSION=c*.30;
}
