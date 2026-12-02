shader_type sky;
void sky(){
    float h=clamp(EYEDIR.y,0.0,1.0);
    vec3 horizon=vec3(.30,.40,.48);
    vec3 zenith=vec3(.075,.18,.34);
    vec3 color=mix(horizon,zenith,pow(h,.48));
    if(EYEDIR.y<0.0)color=mix(horizon,vec3(.095,.12,.10),clamp(-EYEDIR.y*4.0,0.0,1.0));
    COLOR=color;
}
