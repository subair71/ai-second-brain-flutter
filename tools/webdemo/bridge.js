(()=>{
 let stream,context,processor,source,chunks=[];
 function cancel(){
   if(processor){processor.onaudioprocess=null;processor.disconnect()}
   if(source)source.disconnect();
   if(stream)stream.getTracks().forEach(t=>t.stop());
   if(context)context.close().catch(()=>{});
   stream=context=processor=source=null;chunks=[];
 }
 async function start(){
   cancel();
   try{
     context=new (window.AudioContext||window.webkitAudioContext)();
     await context.resume();
     stream=await navigator.mediaDevices.getUserMedia({audio:{channelCount:1,echoCancellation:true},video:false});
     source=context.createMediaStreamSource(stream);
     processor=context.createScriptProcessor(4096,1,1);
     processor.onaudioprocess=e=>chunks.push(new Float32Array(e.inputBuffer.getChannelData(0)));
     source.connect(processor);processor.connect(context.destination);
     return '';
   }catch(e){cancel();return 'Open in Safari and allow microphone access in Website Settings. You can also type a command.'}
 }
 async function end(){
   if(!context||!chunks.length){cancel();return ''}
   const rate=context.sampleRate;
   let samples=new Float32Array(chunks.reduce((n,c)=>n+c.length,0)),offset=0;
   for(const c of chunks){samples.set(c,offset);offset+=c.length}cancel();
   const step=rate/16000,n=Math.floor(samples.length/step),bytes=new Uint8Array(44+n*2),v=new DataView(bytes.buffer);
   const str=(o,t)=>{for(let i=0;i<t.length;i++)bytes[o+i]=t.charCodeAt(i)};
   str(0,'RIFF');v.setUint32(4,36+2*n,true);str(8,'WAVEfmt ');v.setUint32(16,16,true);v.setUint16(20,1,true);v.setUint16(22,1,true);v.setUint32(24,16000,true);v.setUint32(28,32000,true);v.setUint16(32,2,true);v.setUint16(34,16,true);str(36,'data');v.setUint32(40,2*n,true);
   let peak=0;
   for(let i=0;i<n;i++){let a=Math.floor(i*step),b=Math.max(a+1,Math.floor((i+1)*step)),x=0;for(let j=a;j<b;j++)x+=samples[j];x/=b-a;peak=Math.max(peak,Math.abs(x));v.setInt16(44+2*i,Math.max(-1,Math.min(1,x))*32767,true)}
   if(peak<0.001)return '';
   let raw='';for(let i=0;i<bytes.length;i+=8192)raw+=String.fromCharCode(...bytes.subarray(i,i+8192));return btoa(raw);
 }
 window.addEventListener('pagehide',cancel);
 window.bilvok={start,end,cancel,
   read(k){try{return localStorage.getItem(k)||''}catch{return ''}},
   save(k,v){try{localStorage.setItem(k,v)}catch{}},
   stopSpeaking(){window.speechSynthesis?.cancel()},
   speak(words,lang){if(!window.speechSynthesis)return;speechSynthesis.cancel();const msg=new SpeechSynthesisUtterance(words);msg.lang=lang;speechSynthesis.speak(msg)},
   download(bytes,name){const a=document.createElement('a');a.href=URL.createObjectURL(new Blob([bytes],{type:'application/pdf'}));a.download=name;document.body.appendChild(a);a.click();a.remove();setTimeout(()=>URL.revokeObjectURL(a.href),60000)}
 };
})();
