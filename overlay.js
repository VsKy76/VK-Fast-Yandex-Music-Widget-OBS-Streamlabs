'use strict';
// A single monotonic clock per playing track. Repeated raw timeline snapshots
// are NOT seeks. Real backward seeks are confirmed by a moving next snapshot.
function createTrackClock(){
 let state=null;
 const valid=n=>typeof n==='number'&&Number.isFinite(n);
 const limit=(v,d)=>Math.max(0,d>0?Math.min(d,v):v);
 function current(now){
  if(!state)return 0;
  return limit(state.position+Math.max(0,now-state.anchor)/1000,state.duration);
 }
 function update(track,now){
  if(!track||!track.playing){state=null;return 0}
  const pos=valid(track.position)?Math.max(0,track.position):0;
  const raw=valid(track.positionRaw)?Math.max(0,track.positionRaw):pos;
  const duration=valid(track.duration)?Math.max(0,track.duration):0;
  const provider=track.positionProvider||'legacy';
  if(!state||state.id!==track.id){
   state={id:track.id,position:limit(pos,duration),anchor:now,duration,raw,provider,pending:null};
   return current(now);
  }
  state.duration=duration;
  const predicted=current(now),delta=raw-state.raw,diff=pos-predicted;
  const reset=()=>{
   state.position=limit(pos,duration);state.anchor=now;state.pending=null;
  };
  if(provider!==state.provider){
   // A matching live PulseSync sample can correct a stale Windows session.
   // Losing PulseSync must not reset a track to the Windows session's old zero.
   if(provider==='pulse'&&Math.abs(diff)>0.20)reset();
   state.pending=null;state.raw=raw;state.provider=provider;
   return current(now);
  }
  if(state.pending){
   const elapsed=Math.max(0,(now-state.pending.at)/1000);
   const fromCandidate=raw-state.pending.raw;
   if(fromCandidate>0.08&&Math.abs(fromCandidate-elapsed)<=2){
    reset();state.raw=raw;return current(now);
   }
   if(raw>state.pending.raw+3||elapsed>4)state.pending=null;
  }
  if(delta < -0.75&&diff < -1.5){
   state.pending={raw,at:now};
  }else if(delta>0.08&&diff>0.20){
   // Forward seeks or fresh samples can advance the estimate immediately.
   reset();
  }
  // Suppress stale/repeated or slowly advancing samples which would rewind
  // the displayed position (including Yandex Music's repeated zero).
  if(Math.abs(delta)>0.08)state.raw=raw;
  return current(now);
 }
 return {update,current};
}
if(typeof module==='object'&&module.exports){module.exports={createTrackClock}}else{
const p=new URLSearchParams(location.search),style=['classic','glass','minimal','spotify','pulse','vinyl'].includes(p.get('style'))?p.get('style'):'classic',source=['vk','yandex','auto'].includes(p.get('source'))?p.get('source'):'auto',demo=p.get('demo')==='1';const q=s=>document.getElementById(s),card=q('card'),art=q('art');card.classList.add(style);const clock=createTrackClock();let last=null,artKey='',failed=0,pausedDemo=false;const textSlots=[q('title'),q('artist')];let measureFrame=0;function measureText(){measureFrame=0;for(const slot of textSlots){const span=slot.firstElementChild;if(!span)continue;const travel=Math.max(0,Math.ceil(span.getBoundingClientRect().width-slot.clientWidth));const old=Number(slot.dataset.travel||0);if(travel===old)continue;slot.dataset.travel=String(travel);slot.classList.toggle('marquee',travel>1);span.style.setProperty('--travel',(-travel)+'px');span.style.setProperty('--scroll-time',Math.max(3.2,travel/28+2)+'s')}}function scheduleMeasure(){if(!measureFrame)measureFrame=requestAnimationFrame(measureText)}function setLabel(slot,value){if(slot.dataset.label===value&&slot.firstElementChild)return;slot.dataset.label=value;slot.classList.remove('marquee');slot.dataset.travel='0';const span=document.createElement('span');span.className='label-inner';span.textContent=value;slot.replaceChildren(span);scheduleMeasure()}if(typeof ResizeObserver==='function'){const observer=new ResizeObserver(scheduleMeasure);textSlots.forEach(slot=>observer.observe(slot))}window.addEventListener('resize',scheduleMeasure);if(document.fonts)document.fonts.ready.then(scheduleMeasure);function fmt(s){s=Math.max(0,Math.floor(s||0));return Math.floor(s/60)+':'+String(s%60).padStart(2,'0')}function display(now){if(!last||!last.playing)return;let t=clock.current(now);q('current').textContent=fmt(t);q('duration').textContent=fmt(last.duration);const percent=(last.duration?Math.min(100,t/last.duration*100):0)+'%';q('fill').style.width=percent;card.style.setProperty('--progress',percent)}function accent(){try{const c=document.createElement('canvas');c.width=c.height=16;const x=c.getContext('2d');x.drawImage(art,0,0,16,16);const a=x.getImageData(0,0,16,16).data;let r=0,g=0,b=0,w=0;for(let i=0;i<a.length;i+=4){let n=Math.max(a[i],a[i+1],a[i+2])-Math.min(a[i],a[i+1],a[i+2])+15;r+=a[i]*n;g+=a[i+1]*n;b+=a[i+2]*n;w+=n}let rgb=[r/w,g/w,b/w];let max=Math.max(...rgb);if(max<145)rgb=rgb.map(v=>v*145/Math.max(1,max));rgb=rgb.map(v=>Math.round(Math.min(255,v)));card.style.setProperty('--rgb',rgb.join(','));card.style.setProperty('--accent','rgb('+rgb.join(',')+')')}catch{card.style.removeProperty('--accent');card.style.removeProperty('--rgb')}}art.onload=accent;art.onerror=()=>{if(!art.src.endsWith('/art.svg'))art.src='/art.svg'};function apply(d){const now=performance.now();clock.update(d,now);if(!d||!d.playing){last=null;card.classList.add('hidden');return}last=d;setLabel(q('title'),d.title||'Без названия');setLabel(q('artist'),style==='spotify'&&d.artist?'· '+d.artist:(d.artist||''));const key=d.cover||'/art.svg';if(artKey!==key){artKey=key;art.src=key}card.classList.remove('hidden');display(now)}const demoStart=performance.now();function mock(){return{playing:!pausedDemo,id:'demo',title:'Night Drive — Demo With a Very Long Track Title',artist:'Demo Artist & Another Very Long Artist Name',position:72+(performance.now()-demoStart)/1000%80,duration:212,cover:'/art.svg'}};async function poll(){try{let d;if(demo){d=mock()}else{const ctrl=new AbortController();const timeout=setTimeout(()=>ctrl.abort(),2200);try{const r=await fetch('/api/track?source='+source,{cache:'no-store',signal:ctrl.signal});if(!r.ok)throw Error('HTTP '+r.status);d=await r.json()}finally{clearTimeout(timeout)}}failed=0;apply(d)}catch{if(++failed>=2)apply(null)}finally{setTimeout(poll,700)}}window.addEventListener('message',e=>{if(e.origin===location.origin&&demo&&e.data&&e.data.type==='demo-pause'){pausedDemo=e.data.paused;apply(mock())}});setInterval(()=>display(performance.now()),100);poll();
}
