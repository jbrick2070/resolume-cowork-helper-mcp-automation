'use strict';
const el = id => document.getElementById(id);
const flag = (id,on) => el(id).setAttribute('aria-pressed', String(on));
const pieces = [
  ['Borrowed Sky', 6.2, 'Motion transfer',
   'The swifts fly over the bridge. For a moment the bridge flies with them. Each block borrows a different span of the flock’s flight, right down to the reflection in the river.',
   'Bass opens the flock. Mids bend its path. Highs spread the wings and catch the water. Watch which pieces of the skyline follow the birds.'],
  ['Gilded Loss', 1, 'Parallel quality',
   'Two carp swim through a band of coarse colour. The fine and coarse images disagree at the edges of each scale. Gold gathers wherever the most detail has gone missing.',
   'Bass bends the tails, mids fan the fins and highs catch the scales. Past pitches assign a separate colour budget to each patch of water.'],
  ['Cantilever', 6, 'Differential delay',
   'Thirty-eight pairs of vanes read the same score at different times. The tiny brass slides inside their slots measure how far apart the two readings are.',
   'Bass twists the pairs apart. Mids change the openings and highs light the markers. Follow a note from ivory to copper, 24 history columns later.'],
  ['Aftercurrent', 1, 'Lossy feedback',
   'Two sheets of ink turn through each other. Each receives an upside-down, colour-swapped print of the other’s wake. Look for the little fragments that survive the crossing.',
   'Bass turns the cool current. Mids steer the warm one. Highs reveal suspended grains. A low note returns later to tighten the opposite plume.']
];
const keys = Object.keys(sources);
const canvas = el('view');
const gl = canvas.getContext('webgl2', {alpha:false, antialias:false, preserveDrawingBuffer:true});
let W, H;
const programs = [], frames = [], levels = new Float32Array(3);
const spectrum = new Float32Array(32*64);
const meters = Array.from(document.querySelectorAll('#meter em'));
const header = '#version 300 es\nprecision highp float;\nprecision highp int;\nprecision highp sampler2D;\n';
const full = header + `
out vec2 uv;
void main() {
  uv=vec2((gl_VertexID<<1)&2,gl_VertexID&2);
  gl_Position=vec4(uv*2.-1.,0.,1.);
}`;

// A separate foreground draw, excluded from the feedback surface.
const knot = header + `
uniform float clock;
out vec3 norm;
vec3 curve(float a){
    float r=.95+.38*cos(3.*a);
    return vec3(r*cos(2.*a),r*sin(2.*a),.49*sin(3.*a));
}
mat2 spin(float a){return mat2(cos(a),sin(a),-sin(a),cos(a));}
void main(){
    int v=gl_VertexID%6, cell=gl_VertexID/6;
    int x=cell/32+int(v==1||v==2||v==4), y=cell%32+int(v==2||v==4||v==5);
    float a=6.2831853*float(x)/256., b=6.2831853*float(y)/32.;
    vec3 d=normalize(curve(a+.001)-curve(a-.001));
    vec3 n=normalize(cross(d,vec3(0,0,1)));
    norm=n*cos(b)+cross(n,d)*sin(b);
    vec3 q=curve(a)+.195*norm;
    mat2 yaw=spin(clock*.36), tilt=spin(.38*sin(clock*.71));
    q.xz=yaw*q.xz; norm.xz=yaw*norm.xz;
    q.yz=tilt*q.yz; norm.yz=tilt*norm.yz;
    gl_Position=vec4(q.x*.206,q.y*.366,-q.z*.17,1.-q.z*.118);
}`;
const silverShader = header + `
uniform sampler2D plate;
in vec3 norm;
out vec4 result;
void main(){
    vec3 n=normalize(norm);
    vec3 r=reflect(vec3(0,0,-1),n);
    vec3 c=texture(plate,.5+.47*r.xy).rgb;
    float box=smoothstep(.55,.63,r.y);
    float strip=1.-smoothstep(.055,.11,abs(r.y+.38));
    float fresnel=pow(1.-abs(n.z),3.);
    vec3 silver=mix(.18*c,.68*c+.19,smoothstep(-.2,.09,r.y));
    result=vec4(mix(silver,vec3(.94,.96,1.),.9*box+.89*strip)+.52*fresnel,1.);
}`;
let metal, sound, active, index=0, mode='demo', running=true, comparing=false, object=false;
let time=0, previous=0, head=0, ready=false, dirty=true, column=0;
let stream, audio, analyser, bins, request=0;
let budget=[], maxAuto=3;
const sizes=[288,540,720,1080];
function compile(vs,fs){
  const prog=gl.createProgram();
  for (const [kind,src] of [[gl.VERTEX_SHADER,vs],[gl.FRAGMENT_SHADER,fs]]){
    const sh=gl.createShader(kind);
    gl.shaderSource(sh,src);
    gl.compileShader(sh);
    if (!gl.getShaderParameter(sh,gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(sh));
    gl.attachShader(prog,sh);
    gl.deleteShader(sh);
  }
  gl.linkProgram(prog);
  if (!gl.getProgramParameter(prog,gl.LINK_STATUS)) throw Error(gl.getProgramInfoLog(prog));
  gl.useProgram(prog);
  const loc={};
  for (let i=0;i<gl.getProgramParameter(prog,gl.ACTIVE_UNIFORMS);i++){
    const name=gl.getActiveUniform(prog,i).name;
    loc[name]=gl.getUniformLocation(prog,name);
  }
  return {prog,loc};
}
function texture(w,h,data){
  const tex=gl.createTexture();
  gl.bindTexture(gl.TEXTURE_2D,tex);
  for(const param of [gl.TEXTURE_MIN_FILTER,gl.TEXTURE_MAG_FILTER])
    gl.texParameteri(gl.TEXTURE_2D,param,data?gl.NEAREST:gl.LINEAR);
  for(const param of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])
    gl.texParameteri(gl.TEXTURE_2D,param,gl.CLAMP_TO_EDGE);
  gl.texImage2D(gl.TEXTURE_2D,0,data?gl.R32F:gl.RGBA8,w,h,0,
                data?gl.RED:gl.RGBA,data?gl.FLOAT:gl.UNSIGNED_BYTE,null);
  return tex;
}
function setup(){
  if(!gl) throw Error('WebGL 2 is unavailable.');
  metal=compile(knot,silverShader);
  sound=texture(64,32,true);
  resize(540);
  ready=true;
}
function resize(height){
  budget=[];
  if(H===height) return;
  const old=frames.splice(0), oldW=W, oldH=H;
  H=canvas.height=height;
  W=canvas.width=height*16/9;
  gl.viewport(0,0,W,H);
  for(let i=0;i<2;i++){
    const tex=texture(W,H,false), fb=gl.createFramebuffer();
    gl.bindFramebuffer(gl.FRAMEBUFFER,fb);
    gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,gl.TEXTURE_2D,tex,0);
    if(gl.checkFramebufferStatus(gl.FRAMEBUFFER)!==gl.FRAMEBUFFER_COMPLETE) throw Error('Framebuffer unavailable');
    frames.push({tex,fb});
  }
  if(old.length){
    // Preserve the feedback across quality changes without capturing the foreground.
    gl.bindFramebuffer(gl.READ_FRAMEBUFFER,old[0].fb);
    gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER,frames[0].fb);
    gl.blitFramebuffer(0,0,oldW,oldH,0,0,W,H,gl.COLOR_BUFFER_BIT,gl.LINEAR);
    old.forEach(f=>{gl.deleteFramebuffer(f.fb);gl.deleteTexture(f.tex)});
  }
  dirty=true;
}
function adapt(dt){
  if(el('quality').value!=='auto') return;
  const i=sizes.indexOf(H);
  budget.push(dt);
  const n=budget.length;
  if(n>=5 && budget.slice(-5).every(ms=>ms>43) && i>0){
    maxAuto=i-1;
    resize(sizes[maxAuto]);
  }else if(n>=60){
    if(budget.reduce((a,b)=>a+b,0)/n<22 && i<maxAuto) resize(sizes[i+1]);
    budget=[];
  }
}
function stepAudio(t){
  head=(head+1)%64;
  if(mode==='mic' && analyser) analyser.getByteFrequencyData(bins);
  for(let y=0;y<32;y++){
    let val=0;
    if(mode==='demo'){
      const a=(.5+.5*Math.sin(4.24*t-y*.28))**3;
      const b=(.5+.5*Math.cos(6.61*t+y*.65))**4;
      val=Math.min(1,(.58-.4*Math.cos(1.48*t))*(.11+.56*a+.32*b));
    }else if(mode==='mic' && analyser){
      const bin=pos=>Math.max(1,Math.floor(42*Math.pow(352,pos/32)*analyser.fftSize/audio.sampleRate));
      for(let j=bin(y);j<Math.min(bins.length,Math.max(bin(y)+1,bin(y+1)));j++)
        val=Math.max(val,bins[j]/255);
    }
    spectrum[64*y+head]=val;
  }
  for(let i=0;i<3;i++){
    const band=i===0?[0,8]:i===1?[8,21]:[21,32];
    let peak=0;
    for(let y=band[0];y<band[1];y++) peak=Math.max(peak,spectrum[64*y+head]);
    levels[i]+=(peak-levels[i])*(peak>levels[i] ? .42 : .17);
  }
}
function resetHistory(){
  spectrum.fill(0); levels.fill(0); column=Math.round(time*60);
  if(mode==='demo') for(let i=63;i>=0;i--) stepAudio(time-i/60);
}
function draw(){
  const {prog,loc}=active;
  gl.useProgram(prog);
  gl.disable(gl.DEPTH_TEST);
  gl.bindFramebuffer(gl.FRAMEBUFFER,frames[1].fb);
  gl.activeTexture(gl.TEXTURE0);
  gl.bindTexture(gl.TEXTURE_2D,frames[0].tex);
  gl.activeTexture(gl.TEXTURE1);
  gl.bindTexture(gl.TEXTURE_2D,sound);
  gl.texSubImage2D(gl.TEXTURE_2D,0,0,0,64,32,gl.RED,gl.FLOAT,spectrum);
  gl.uniform1i(loc.Sound,1);
  if(loc.Last) gl.uniform1i(loc.Last,0);
  gl.uniform1f(loc.SoundNow,(head+.5)/64);
  gl.uniform1f(loc.Time,time);
  gl.uniform2f(loc.Size,W,H);
  ['Bass','Mids','Highs'].forEach((key,i)=>gl.uniform1f(loc[key],levels[i]));
  gl.drawArrays(gl.TRIANGLES,0,3);
  frames.reverse();
}
function present(){
  gl.bindFramebuffer(gl.READ_FRAMEBUFFER,frames[0].fb);
  gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER,null);
  gl.blitFramebuffer(0,0,W,H,0,0,W,H,gl.COLOR_BUFFER_BIT,gl.NEAREST);
  gl.bindFramebuffer(gl.FRAMEBUFFER,null);
  if(object){
    gl.clear(gl.DEPTH_BUFFER_BIT);
    gl.enable(gl.DEPTH_TEST);
    gl.activeTexture(gl.TEXTURE0);
    gl.bindTexture(gl.TEXTURE_2D,frames[0].tex);
    gl.useProgram(metal.prog);
    gl.uniform1f(metal.loc.clock,time);
    gl.uniform1i(metal.loc.plate,0);
    gl.drawArrays(gl.TRIANGLES,0,256*32*6);
  }
}
function loop(now){
  requestAnimationFrame(loop);
  if(!ready || !active || comparing || document.hidden){previous=0;return}
  if(!running && !dirty){previous=0;return}
  if(previous && now-previous<14) return;
  if(running && previous){
    adapt(now-previous);
    time+=Math.min(.15,(now-previous)/1000);
  }
  previous=now;
  while(column<Math.round(time*60)) stepAudio(++column/60);
  draw(); present(); dirty=false;
  el('time').textContent=time.toFixed(1)+' s';
  levels.forEach((v,i)=>meters[i].style.transform='scaleX('+v+')');
}
function toggleWipe(on){
  comparing=on;
  el('compare').hidden=!on;
  flag('wipe',on);
  el('toggle').disabled=el('mesh').disabled=el('quality').disabled=on;
  for(const id of ['silent','demo','mic']) el(id).disabled=on;
  el('meter').hidden=on;
  if(on) el('time').textContent=pieces[index][1].toFixed(1)+' s';
  else { dirty=true; previous=0 }
}
function select(i){
  index=i;
  const [name,t,tech,story,notes]=pieces[i];
  for(const [key,v] of Object.entries({name,tech,story,notes,number:'0'+(i+1)})) el(key).textContent=v;
  keys.forEach((key,k)=>flag(key,i===k));
  el('source').href='../shaders/'+keys[i]+'.glsl';
  for(const m of ['quiet','loud']) el(m).src='../renders/'+keys[i]+'_'+m+'.png';
  if(!ready){toggleWipe(true);return}
  try{
    const src=sources[keys[i]].replace(/^#version 410 core\s*/,header);
    active=programs[i]??(programs[i]=compile(full,src));
    for(const f of frames){gl.bindFramebuffer(gl.FRAMEBUFFER,f.fb);gl.clear(gl.COLOR_BUFFER_BIT)}
    time=t;previous=0;budget=[];maxAuto=3;
    resetHistory();
    if(mode!=='mic') el('status').textContent='';
    el('wipe').disabled=false;
    toggleWipe(comparing);
  }catch(err){
    active=null;toggleWipe(true);el('wipe').disabled=true;
    el('status').textContent='Showing stills. '+err.message;
  }
}
function stopAudio(){
  if(stream) stream.getTracks().forEach(track=>track.stop());
  if(audio) audio.close();
  stream=audio=analyser=bins=null;
}
async function input(next){
  const id=++request;
  stopAudio();
  el('status').textContent='';
  mode=next;
  if(next==='mic'){
    mode='silent';
    try{
      const s=await navigator.mediaDevices.getUserMedia({audio:true,video:false});
      if(request!==id){s.getTracks().forEach(track=>track.stop());return}
      stream=s;audio=new AudioContext();
      analyser=audio.createAnalyser();analyser.fftSize=4096;analyser.smoothingTimeConstant=.62;
      bins=new Uint8Array(analyser.frequencyBinCount);
      audio.createMediaStreamSource(stream).connect(analyser);
      await audio.resume();
      if(id!==request) return;
      mode='mic';
      el('status').textContent='Microphone active. Select Silence or Demo FFT to disconnect.';
    }catch(err){
      if(id!==request) return;
      stopAudio();
      el('status').textContent='Microphone unavailable. '+err.message;
    }
  }
  for(const key of ['silent','demo','mic']) flag(key,key===mode);
  resetHistory();dirty=true;
}
keys.forEach((key,i)=>{
  const b=document.createElement('button');
  b.id=key;
  b.innerHTML='<img alt="" src="../renders/'+key+'_quiet.png"><span><span class="micro">0'+(i+1)+'</span><b>'+pieces[i][0]+'</b></span>';
  b.onclick=()=>select(i);
  el('works').appendChild(b);
});
el('toggle').onclick=()=>{
  running=!running;previous=0;
  el('toggle').textContent=running?'Ⅱ':'▶';
  el('toggle').setAttribute('aria-label',running?'Pause':'Play');
};
el('mesh').onclick=()=>{object=!object;flag('mesh',object);if(active) present()};
el('expand').onclick=()=>document.fullscreenElement?document.exitFullscreen():el('stage').requestFullscreen();
el('wipe').onclick=()=>{
  if(!comparing && (mode==='mic'||stream)) input('silent');
  toggleWipe(!comparing);
};
el('quality').onchange=e=>{
  maxAuto=3;
  resize(e.target.value==='auto'?540:parseInt(e.target.value,10));
};
el('slider').oninput=e=>el('compare').style.setProperty('--slice',e.target.value+'%');
for(const id of ['silent','demo','mic']) el(id).onclick=()=>input(id);
window.addEventListener('pagehide',()=>{request++;stopAudio()});
window.addEventListener('keydown',e=>{
  if(e.ctrlKey||e.altKey||e.metaKey||e.repeat||e.target.tagName==='SELECT') return;
  if(/^[1234]$/.test(e.key)) select(Number(e.key)-1);
  if(e.key.toLowerCase()==='c') el('wipe').click();
  if(e.key.toLowerCase()==='f') el('expand').click();
  if(e.key===' ' && e.target.tagName!=='BUTTON'){e.preventDefault();el('toggle').click()}
});
try{setup()}catch(err){
  el('status').textContent='Showing stills. '+err.message;
  el('wipe').disabled=true;
}
input('demo');
select(0);
requestAnimationFrame(loop);
