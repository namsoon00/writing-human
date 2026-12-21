/* Shared Flutter geometry, rendered with WebGL depth instead of CPU polygon BSP. */
(() => {
  'use strict';
  const vertex = `#version 300 es
  precision highp float;
  layout(location=0) in vec3 position;
  layout(location=1) in vec3 normal;
  layout(location=2) in vec2 uv;
  layout(location=3) in vec4 color;
  layout(location=4) in vec4 options;
  uniform vec3 eye, right, up, forward;
  uniform vec2 focal;
  uniform float omit, omitSecondary;
  out vec2 texcoord;
  out vec4 shade;
  out vec3 point, norm;
  out float lightMode, roomX;
  void main() {
    vec3 d=position-eye;
    float z=dot(d,forward);
    float near=.06, far=110.;
    gl_Position=vec4(dot(d,right)*focal.x,dot(d,up)*focal.y,
      ((far+near)/(far-near))*z-2.*far*near/(far-near),z);
    gl_Position.z-=options.z*.000004*z;
    if((omit>0. && abs(options.y-omit)<.1) || (omitSecondary>0. && abs(options.y-omitSecondary)<.1)) gl_Position=vec4(3.,3.,3.,1.);
    texcoord=uv; shade=color; point=position; norm=normal; lightMode=options.x;roomX=options.w;
  }`;
  const fragment = `#version 300 es
  precision highp float;
  in vec2 texcoord;
  in vec4 shade;
  in vec3 point, norm;
  in float lightMode, roomX;
  uniform sampler2D image;
  uniform bool textured, cutout, outside;
  uniform int mood, lampCount, wallCount;
  uniform vec4 lamps[32], walls[12];
  uniform vec3 tint, daylight, veranda;
  uniform vec4 verandaBay, verandaExtent;
  uniform vec3 verandaBounce;
  uniform vec2 windowZ;
  uniform float lampScale, brightness, warmth, night, dusk, windowBreeze;
  out vec4 result;
  const vec2 foliage[6]=vec2[6](vec2(-.10,.16),vec2(-.25,.55),vec2(.12,.85),
    vec2(.35,.38),vec2(.58,.68),vec2(.92,.91));
  float windowShadow(vec3 n) {
    if(outside || mood==2 || night>.98 || n.y<.8 || roomX> -1.8 || roomX< -4.4 ||
      !(point.y<.025 || (point.y>.70 && point.y<.85))) return 1.;
    vec2 p=vec2(roomX+3.65-dusk*.35-.055*sin(windowBreeze*.45),
      mod(dot(point.xz,windowZ)+.04*sin(windowBreeze*.3),1.15));
    float shadeAmount=0.;
    for(int i=0;i<6;i++) {
      vec2 delta=p-foliage[i];
      vec2 ellipse=vec2(.86*delta.x+.5*delta.y,-.5*delta.x+.86*delta.y)/vec2(.24,.11);
      shadeAmount=max(shadeAmount,clamp(1.-dot(ellipse,ellipse),0.,1.));
    }
    return 1.-shadeAmount*(mood==0?.30:.09)*(1.-dusk*.6);
  }
  vec2 verandaLighting() {
    vec2 offset=point.xz-verandaBay.xy, outward=verandaBay.zw;
    float depth=dot(offset,outward);
    float across=abs(dot(offset,vec2(-outward.y,outward.x)));
    float reach=depth<0.?verandaExtent.x:verandaExtent.y;
    float weight=(1.-smoothstep(0.,reach,abs(depth)))*
      (1.-smoothstep(verandaExtent.z,verandaExtent.w,across));
    float bounce=(1.-smoothstep(verandaBounce.x,verandaBounce.y,depth))*verandaBounce.z;
    return vec2(weight,bounce);
  }
  void main() {
    vec4 c=shade*(textured?texture(image,texcoord):vec4(1.));
    if(cutout && c.a<.34) discard;
    if(c.a<.008) discard;
    bool ground=lightMode>6.5;
    if(!ground) {
      if(lightMode>5.5) c.rgb=mix(c.rgb,vec3(.929,.714,.471),night);
      else if(lightMode>4.5) c.rgb=mix(c.rgb,vec3(1.,.800,.502),night);
      else if(lightMode>3.5) c.rgb=mix(c.rgb,vec3(.510,.600,.667),night);
      else if(lightMode>2.5) c.rgb*=tint;
      else if(lightMode>1.5) c.rgb=mix(c.rgb,vec3(.686,.549,.384),night);
    }
    if(lightMode<.5 || ground) {
      vec3 n=normalize(norm);
      float sun=max(0.,dot(n,daylight));
      float fill=outside?((mood==0?.80:.49)+.18*sun+.08*max(0.,n.y)):
        ((mood==0?.87:(mood==1?.74:.69))+.11*sun*exp(-max(0.,roomX+4.4)/4.5)+.035*max(0.,n.y));
      float warm=0.;
      for(int i=0;i<32;i++) {
        if(i>=lampCount) break;
        float gain=lamps[i].w;
        if(gain<=0.) continue;
        vec3 delta=lamps[i].xyz-point;
        if(outside) {
          warm+=gain*.65*max(0.,dot(n,normalize(delta)))/(1.+dot(delta,delta)*2.4);
        } else {
          float radius=.40+max(0.,delta.y)*.75;
          float radial2=dot(delta.xz,delta.xz);
          if(radial2>=radius*radius) continue;
          float cone=1.-sqrt(radial2)/radius;
          warm+=1.45*gain*(mood==0 || lamps[i].y<1.8?1.:.45)*cone*cone*
            max(0.,dot(n,normalize(delta)))/(1.+.45*dot(delta,delta));
        }
      }
      float pathLight=0.;
      if(!outside || night>0.) {
        for(int i=0;i<12;i++) {
          if(i>=wallCount) break;
          if(walls[i].w<=0.) continue;
          vec3 delta=walls[i].xyz-point;
          float toward=max(0.,dot(n,normalize(delta)));
          float squared=dot(delta,delta);
          if(outside) pathLight+=walls[i].w*toward/(1.+1.15*squared);
          else warm+=.70*walls[i].w*toward/(1.+3.2*squared);
        }
      }
      vec3 ambient=outside?vec3(fill*(mood==0?1.:.93),fill*.978,fill*(mood==0?.925:1.08)):
          vec3(fill,fill*.96,fill*.89);
      vec3 glow=outside?vec3(warm,warm*.76,warm*.43):
          vec3(warm,warm*(.86-warmth*.08),warm*(.69-warmth*.16));
      vec3 localLight=vec3(1.,.76,.43)*pathLight*night;
      vec3 light=clamp(ambient*tint+glow*lampScale+localLight,0.,1.45)*(outside?1.:brightness);
      light=lightMode<-.5?min(light,vec3(1.)):light;
      vec2 bayLight=ground?verandaLighting():vec2(0.);
      light=mix(light,veranda+vec3(bayLight.y*(1.-dusk)),bayLight.x);
      c.rgb=min(c.rgb*light,vec3(1.))*mix(windowShadow(n),1.,bayLight.x);
    }
    result=c;
  }`;

  globalThis.writingCafeGpuCreate = canvas => {
    const gl=canvas.getContext('webgl2',{alpha:false,antialias:true,depth:true,powerPreference:'high-performance'});
    if(!gl) return null;
    const anisotropy=gl.getExtension('EXT_texture_filter_anisotropic');
    const shader=(type,source)=>{
      const s=gl.createShader(type); gl.shaderSource(s,source); gl.compileShader(s);
      if(!gl.getShaderParameter(s,gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(s));
      return s;
    };
    let program;
    try {
      const v=shader(gl.VERTEX_SHADER,vertex), f=shader(gl.FRAGMENT_SHADER,fragment);
      program=gl.createProgram(); gl.attachShader(program,v);gl.attachShader(program,f);gl.linkProgram(program);
      gl.deleteShader(v); gl.deleteShader(f);
      if(!gl.getProgramParameter(program,gl.LINK_STATUS)) throw Error(gl.getProgramInfoLog(program));
    } catch(e) { console.warn('Cafe GPU unavailable:',String(e));return null; }
    const skyProgram=gl.createProgram();
    const skyV=shader(gl.VERTEX_SHADER,`#version 300 es
      out vec2 uv;
      void main(){vec2 p=vec2(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.);uv=p*.5+.5;gl_Position=vec4(p,0.,1.);}`);
    const skyF=shader(gl.FRAGMENT_SHADER,`#version 300 es
      precision highp float;in vec2 uv;uniform vec3 topColor,bottomColor;uniform vec2 shift;uniform float cloudLight;out vec4 color;
      void main(){vec2 p=uv+shift;float t=clamp((p.y-.28)*1.35,0.,1.);
        vec3 c=mix(bottomColor,topColor,t);
        float cloud=exp(-pow((p.x-.22)*5.,2.)-pow((p.y-.76)*24.,2.))+
          .7*exp(-pow((p.x-.70)*6.,2.)-pow((p.y-.88)*28.,2.));
        color=vec4(mix(c,vec3(1.,.97,.9),clamp(cloud*.35,0.,.45)*cloudLight),1.);}`);
    gl.attachShader(skyProgram,skyV);gl.attachShader(skyProgram,skyF);gl.linkProgram(skyProgram);
    gl.deleteShader(skyV);gl.deleteShader(skyF);
    const skyTop=gl.getUniformLocation(skyProgram,'topColor'),skyBottom=gl.getUniformLocation(skyProgram,'bottomColor'),skyShift=gl.getUniformLocation(skyProgram,'shift');
    const skyCloud=gl.getUniformLocation(skyProgram,'cloudLight');
    const starsProgram=gl.createProgram();
    const starsV=shader(gl.VERTEX_SHADER,`#version 300 es
      layout(location=0) in vec4 star;
      uniform vec2 focal;uniform float density;out float intensity;
      void main(){
        gl_Position=vec4(star.xy*focal,0.,1.);
        gl_PointSize=max(1.,star.z*1.95*density);
        intensity=star.w;
      }`);
    const starsF=shader(gl.FRAGMENT_SHADER,`#version 300 es
      precision mediump float;
      in float intensity;out vec4 color;
      void main(){
        float radius=length(gl_PointCoord-.5)*2.;
        color=vec4(.824,.878,.937,intensity*(1.-smoothstep(.18,1.,radius)));
      }`);
    gl.attachShader(starsProgram,starsV);gl.attachShader(starsProgram,starsF);
    gl.linkProgram(starsProgram);gl.deleteShader(starsV);gl.deleteShader(starsF);
    const starsFocal=gl.getUniformLocation(starsProgram,'focal');
    const starsDensity=gl.getUniformLocation(starsProgram,'density');
    const starsBuffer=gl.createBuffer(),starsVao=gl.createVertexArray();
    gl.bindVertexArray(starsVao);gl.bindBuffer(gl.ARRAY_BUFFER,starsBuffer);
    gl.enableVertexAttribArray(0);gl.vertexAttribPointer(0,4,gl.FLOAT,false,16,0);
    gl.bindVertexArray(null);
    const uniform={};
    for(const n of ['eye','right','up','forward','focal','omit','omitSecondary','image','textured','cutout','outside',
      'mood','lampCount','wallCount','lamps','walls','tint','lampScale','brightness','warmth','night',
      'daylight','windowZ','windowBreeze','dusk','veranda','verandaBay','verandaExtent','verandaBounce']) uniform[n]=gl.getUniformLocation(program,n);
    const textures=new Map(), statics=[], dynamics=[];
    let disposed=false, lost=false, frameNumber=0;
    canvas.addEventListener('webglcontextlost',event=>{event.preventDefault();lost=true;});
    // Flutter replaces this surface with its native Canvas fallback on context loss.
    const remove=list=>{for(const b of list){gl.deleteBuffer(b.buffer);gl.deleteVertexArray(b.vao);}list.length=0;};
    const batch=(list,key,data,room,alpha,cutout,detail)=>{
      let b=list.find(x=>x.key===key);
      if(!b){
        b={key,textureKey:key.split(':',1)[0],buffer:gl.createBuffer(),vao:gl.createVertexArray()};
        list.push(b);
        gl.bindVertexArray(b.vao);gl.bindBuffer(gl.ARRAY_BUFFER,b.buffer);
        for(const [loc,count,offset] of [[0,3,0],[1,3,3],[2,2,6],[3,4,8],[4,4,12]]) {
          gl.enableVertexAttribArray(loc);gl.vertexAttribPointer(loc,count,gl.FLOAT,false,64,offset*4);
        }
        gl.bindVertexArray(null);
      }
      b.room=room;b.alpha=alpha;b.cutout=cutout;b.detail=detail;b.count=data.length/16;
      // Stationary avatar batches keep their typed array across camera turns.
      if(b.data===data)return;
      b.data=data;
      gl.bindBuffer(gl.ARRAY_BUFFER,b.buffer);
      gl.bufferData(gl.ARRAY_BUFFER,data,list===statics?gl.STATIC_DRAW:gl.DYNAMIC_DRAW);
    };
    const api={
      texture(id,width,height,bytes,clamp,printedInk){
        const previous=textures.get(id);if(previous)gl.deleteTexture(previous);
        const t=gl.createTexture();textures.set(id,t);gl.bindTexture(gl.TEXTURE_2D,t);
        gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,false);
        gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,width,height,0,gl.RGBA,gl.UNSIGNED_BYTE,bytes);
        gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_S,clamp?gl.CLAMP_TO_EDGE:gl.REPEAT);
        gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_WRAP_T,clamp?gl.CLAMP_TO_EDGE:gl.REPEAT);
        gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);
        gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MAG_FILTER,gl.LINEAR);
        if(printedInk && anisotropy){
          const max=gl.getParameter(anisotropy.MAX_TEXTURE_MAX_ANISOTROPY_EXT);
          gl.texParameterf(gl.TEXTURE_2D,anisotropy.TEXTURE_MAX_ANISOTROPY_EXT,Math.min(8,max));
        }
        gl.generateMipmap(gl.TEXTURE_2D);
      },
      keepTextures(ids){for(const [key,t] of textures){if(!ids.includes(key)){gl.deleteTexture(t);textures.delete(key);}}},
      clear(){remove(statics);remove(dynamics);},
      batch(key,data,room,alpha,cutout,detail){batch(statics,key,data,room,alpha,cutout,detail);},
      begin(){for(const b of dynamics)b.count=0;},
      dynamic(key,data,room,alpha,cutout){batch(dynamics,key,data,room,alpha,cutout);},
      draw(camera,width,height,ratio,rooms,omit,buildMs,visibleRooms=3,economy=false,omitSecondary=0){
        if(disposed||lost)return;
        const started=performance.now();
        const w=Math.max(1,Math.round(width*Math.min(ratio,1.75))),h=Math.max(1,Math.round(height*Math.min(ratio,1.75)));
        if(canvas.width!==w||canvas.height!==h){canvas.width=w;canvas.height=h;}
        gl.viewport(0,0,w,h);gl.clear(gl.DEPTH_BUFFER_BIT);gl.disable(gl.DEPTH_TEST);gl.disable(gl.BLEND);
        gl.useProgram(skyProgram);
        const sky=rooms[0];
        gl.uniform3fv(skyTop,sky.skyTop??[.72,.83,.88]);
        gl.uniform3fv(skyBottom,sky.skyHorizon??[1.,.93,.79]);
        gl.uniform1f(skyCloud,sky.skyCloud??1);
        gl.uniform2f(skyShift,Math.atan2(camera[9],-camera[11])*.12,camera[10]*.7);
        gl.bindVertexArray(null);gl.drawArrays(gl.TRIANGLES,0,3);
        if(sky.skyStars?.length){
          gl.useProgram(starsProgram);
          gl.uniform2f(starsFocal,camera[12],camera[13]);
          gl.uniform1f(starsDensity,w/width);
          gl.bindVertexArray(starsVao);gl.bindBuffer(gl.ARRAY_BUFFER,starsBuffer);
          gl.bufferData(gl.ARRAY_BUFFER,new Float32Array(sky.skyStars),gl.STREAM_DRAW);
          gl.enable(gl.BLEND);gl.blendFunc(gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA);
          gl.drawArrays(gl.POINTS,0,sky.skyStars.length/4);
          gl.disable(gl.BLEND);gl.bindVertexArray(null);
        }
        gl.enable(gl.DEPTH_TEST);gl.depthFunc(gl.LEQUAL);gl.disable(gl.CULL_FACE);gl.useProgram(program);
        const set3=(n,v)=>gl.uniform3fv(uniform[n],v);
        set3('eye',camera.subarray(0,3));set3('right',camera.subarray(3,6));
        set3('up',camera.subarray(6,9));set3('forward',camera.subarray(9,12));
        gl.uniform4fv(uniform.verandaBay,sky.verandaBay);
        gl.uniform4fv(uniform.verandaExtent,sky.verandaExtent);
        set3('verandaBounce',sky.verandaBounce);
        gl.uniform2f(uniform.focal,camera[12],camera[13]);gl.uniform1f(uniform.omit,omit);gl.uniform1f(uniform.omitSecondary,omitSecondary);gl.uniform1i(uniform.image,0);
        let selected=-1, drawCalls=0, vertices=0;
        const xPad=Math.hypot(camera[12],1), yPad=Math.hypot(camera[13],1);
        const draw=b=>{
          if(!b.count || !(visibleRooms & (1<<b.room)))return;
          if(b.detail){
            const [cx,cy,cz,r,range]=b.detail;
            const x=cx-camera[0],y=cy-camera[1],z=cz-camera[2];
            if(economy && x*x+z*z>(range+r)**2)return;
            const depth=x*camera[9]+y*camera[10]+z*camera[11];
            if(depth < -r ||
              Math.abs(x*camera[3]+y*camera[4]+z*camera[5])*camera[12] > depth+r*xPad ||
              Math.abs(x*camera[6]+y*camera[7]+z*camera[8])*camera[13] > depth+r*yPad)return;
          }
          const cfg=rooms[b.room];
          if(selected!==b.room){
            selected=b.room;gl.uniform1i(uniform.outside,cfg.outside);gl.uniform1i(uniform.mood,cfg.mood);
            gl.uniform1i(uniform.lampCount,cfg.lamps.length/4);if(cfg.lamps.length)gl.uniform4fv(uniform.lamps,cfg.packedLamps??=new Float32Array(cfg.lamps));
            gl.uniform1i(uniform.wallCount,cfg.walls.length/4);if(cfg.walls.length)gl.uniform4fv(uniform.walls,cfg.packedWalls??=new Float32Array(cfg.walls));
            set3('tint',cfg.tint);set3('daylight',cfg.daylight);set3('veranda',cfg.veranda);
            gl.uniform2fv(uniform.windowZ,cfg.windowZ);
            gl.uniform1f(uniform.windowBreeze,cfg.windowBreeze);
            gl.uniform1f(uniform.dusk,cfg.dusk);
            gl.uniform1f(uniform.lampScale,cfg.lampScale);
            gl.uniform1f(uniform.brightness,cfg.brightness);gl.uniform1f(uniform.warmth,cfg.warmth);
            gl.uniform1f(uniform.night,cfg.night??0);
          }
          const tex=textures.get(b.textureKey);
          gl.activeTexture(gl.TEXTURE0);gl.bindTexture(gl.TEXTURE_2D,tex||null);
          gl.uniform1i(uniform.textured,!!tex);gl.uniform1i(uniform.cutout,b.cutout);
          gl.bindVertexArray(b.vao);gl.drawArrays(gl.TRIANGLES,0,b.count);
          drawCalls++;vertices+=b.count;
        };
        gl.disable(gl.BLEND);gl.depthMask(true);
        for(const b of statics)if(!b.alpha)draw(b);
        for(const b of dynamics)if(!b.alpha)draw(b);
        gl.enable(gl.BLEND);gl.blendFunc(gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA);gl.depthMask(false);
        for(const b of statics)if(b.alpha)draw(b);
        for(const b of dynamics)if(b.alpha)draw(b);
        gl.depthMask(true);gl.bindVertexArray(null);
        canvas.dataset.cafeRenderer='webgl2';canvas.dataset.cafeFrame=String(++frameNumber);
        canvas.dataset.cafeSubmitMs=(performance.now()-started).toFixed(2);
        canvas.dataset.cafeBuildMs=Number(buildMs).toFixed(2);
        if(frameNumber===1 || frameNumber%30===0){
          canvas.dataset.cafeDrawCalls=String(drawCalls);
          canvas.dataset.cafeVertices=String(vertices);
          canvas.dataset.cafeRooms=String(visibleRooms);
          canvas.dataset.cafeQuality=economy?'economy':'normal';
        }
        // Reading GL errors may synchronize the driver. Sample for diagnostics.
        if(frameNumber===1 || frameNumber%120===0){
          const error=gl.getError();if(error!==gl.NO_ERROR)canvas.dataset.cafeGlError=String(error);
        }
      },
      dispose(){disposed=true;remove(statics);remove(dynamics);for(const t of textures.values())gl.deleteTexture(t);gl.deleteProgram(program);gl.deleteProgram(skyProgram);gl.deleteProgram(starsProgram);gl.deleteBuffer(starsBuffer);gl.deleteVertexArray(starsVao);gl.getExtension('WEBGL_lose_context')?.loseContext();}
    };
    return api;
  };
})();
