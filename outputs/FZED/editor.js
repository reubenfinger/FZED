"use strict";
(() => {
const $ = id => document.getElementById(id);
const profile = window.FZ_PROFILE;
const groups = [
 ['voice','Filter / Keys'],['adsr','ADSR'],['envelope','Envelope stages'],['lfo1','LFO 1'],['lfo2','LFO 2'],['velocity','Key / Velocity'],['controllers','Controllers'],['matrix','Mod matrix'],['loop','Play / Loop'],['stretch','Stretch'],['record','Record'],['capture','Capture'],['chop','Chop / Pattern'],['slices','Slices'],['fx','FX'],['bank','Bank builder'],['user','User presets']
];
const bankCodes=[[1547,'voice'],[1548,'bank'],[16,'bank'],[382,'slices'],[14,'voice'],[15,'voice'],[1550,'chop'],[1551,'chop']];  // the Bank builder page, in build order
const bankOnly=new Set([1547,14,15]);
const pageDescriptions = {
 voice:'Filter, tape speed and the voice’s key range. Choosing, adding and playing banks is on Bank builder.',
 stretch:'Stretch cuts the play range into 2-8 segments, one FZ loop each. Each segment holds for its loop time (about 19.8 ms a step) plus roughly one and a half grain passes, then moves on. TRACE plays on to a later loop, SKIP jumps; a loop earlier in the sample is always a jump. CUT LEAD-IN starts the note at the first loop (for Reverse and Shuffle). Off puts the voice’s own loops (and start) back.',
 slices:'The slices of the last chop: choose a slice, move it to another key, set its lowest / highest key in semitones and its output. Filter / env / LFO1 chooses whether edits go to every slice or the chosen one. Copy voice makes a copy sharing the same sample memory.',
 bank:'Build a bank of sounds without leaving the optional software. The steps below run top to bottom; the MIDI channel chosen in CH (top bar) is the channel each voice is added on.',
 adsr:'A simplified envelope for shaping amplifier and filter attack, decay, sustain, and release. Use Envelope stages for the full eight-stage FZ envelope.',
 velocity:'Set signed key-follow and velocity response. Zero is neutral; negative and positive values act in opposite directions.',
 capture:'Alternating record & playback: record a sample for the set duration, then automatically replay notes or chords using the selected rate, hold, intervals, and release behavior. (FZ is silent during recording).',
 lfo2:'LFO 2 can modulate a direct destination and a second Mod Matrix destination. Warble attempts to emulate tape warble. Set Mode to MIDI Clock to use clock divisions; otherwise Rate / Division sets free-running speed.',
 record:'Norm Filter at RATE CUT follows the recording rate: 36 kHz has no anti-aliasing filter; 18, 9, and 4.5 kHz use an appropriate filter slope. Override the cutoff to retain filtering with a higher cutoff and more grit.',
 chop:'Chop divides a sample into slices. Pattern is a rhythmic sequence of steps that can trigger or modulate sound; select a pattern, set its rate (free ms/step or MIDI-clock division), and route it where wanted in the Mod Matrix.',
 fx:'P1 selects the effect, P6 sets dry/wet, and P10 renders. Pockey2 is render-only; TapeHack > Pockey2 runs only its TapeHack stage live. Filter and Pockey2 are render-only. CC94 matrix routings are audible only with Ring Mod, Karplus-Strong, or Filter.'
};
const STORAGE = 'fz-perf38x-editor-v1';
const fxOrder = [1,5,14,9,10,3,11,12,13,4,7,6,8,2,0];
const fxUsedSlots={1:[0,3,4,5,6,9],5:[0,3,4,5,6,9],14:[0,3,4,5,6,9],9:[0,3,4,5,6,9],10:[0,3,5,6,9],3:[0,1,2,5,6,9],11:[0,3,4,5,6,9],12:[0,2,3,4,5,6,9],13:[0,3,4,5,6,9],4:[0,3,4,5,6,9],7:[0,3,4,5,6,9],6:[0,3,4,5,6,9],8:[0,2,3,4,5,6,9],2:[0,1,2,3,4,5,6,9],0:[0,1,2,5,6,9]};
const actionCodes = new Set([15,16,98,100,101,106,107,108,109,118,263,382,1548,1549,1551]);
const mux=(k,v)=>[[10,88],[11,k],[10,89],[11,v]];
function commandPackets(d,raw){  // the exact messages for a command (re-arm first where the FZ needs a rising edge)
 if(d.code===108&&d.group==='capture')return raw>=64?mux(7,127):[[108,0]];  // capture on is a PERF control since PERF40K
 if(d.code===1549)return raw===0?mux(13,0):[...mux(14,raw===1?0:raw===2?64:127),...mux(13,127)];
 if(d.code===1548||d.code===1551)return encode(d,127);
 const packets=encode(d,raw);
 if([16,100,101,106,107,109,118,263,382].includes(d.code))packets.unshift(...encode(d,0));
  if(d.code===15&&raw!==64)packets.unshift(...encode(d,64));
 return packets;
}
const state = {values:{}, mappings:{}, group:'voice', variants:{envelope:1,controllers:0,matrix:0,capture:1,fx:-1}, channel:0};
let access=null, armed=false, learning=null, midiActionsEnabled=false, queue=[], timer=null, octave=3, dialogResolve=null;
const actionEdges=new Map();
let pageFollowTimer=null,lastFollowPageAt=-Infinity,pendingFollowDescriptor=null;
const followPairs=new Map();
const held = new Map(), noteEndpoints = new Map();
let userBank=null;
function status(text){$('status').textContent=text;}
function icons(){window.lucide?.createIcons();}
function node(tag, attrs={}, text){const el=document.createElement(tag);for(const [key,value] of Object.entries(attrs)){if(key==='class')el.className=value;else el.setAttribute(key,String(value));}if(text!==undefined)el.textContent=text;return el;}
function button(text,icon,handler,title=text){const b=node('button',{type:'button',title});if(icon)b.append(node('i',{'data-lucide':icon}));b.append(document.createTextNode(text));b.onclick=handler;return b;}
function current(){if(state.group==='capture'){const primary=profile.controls.filter(d=>d.group==='capture'&&d.variant===1&&d.code!==110);const ordered=[...primary.filter(d=>d.code===108||d.code===109),...primary.filter(d=>d.code!==108&&d.code!==109)];return [...ordered,...profile.controls.filter(d=>d.group==='capture2'&&d.variant===2&&(d.slot<4||d.code===41)).map(d=>({...d,sourceSlot:d.slot,slot:d.code===41?14:d.slot+10}))];}if(state.group==='fx'){const raw=state.values['cc:112'];const variant=raw===undefined?1:fxVariant(raw);return profile.controls.filter(d=>d.group==='fx'&&d.variant===variant&&d.code!==100&&d.code!==101&&fxUsedSlots[d.variant]?.includes(d.slot));}if(state.group==='bank')return bankCodes.map(([code,group],i)=>{const d=profile.controls.find(c=>c.code===code&&c.group===group);return d?{...d,sourceSlot:d.slot,slot:i}:null;}).filter(Boolean);
 return profile.controls.filter(d=>d.group===state.group&&d.variant===(state.variants[state.group]??0)&&d.code!==1280&&!(state.group==='voice'&&bankOnly.has(d.code))).map(d=>d.code===71?{...d,label:'TAPE SPEED'}:d.code===1541?stretchSustain(d):d);}
// Stretch SUSTAIN AT: FZED splits 0-127 into Segments + 1 bands (none, then segment 1-N), so the choices follow Segments
function stretchSustain(d){const n=2+(((state.values['cc:1536']??127)*7)>>7);   // segments, as liveSteps (FZED starts at 8)
const values=d.wireValues.map(w=>{const a=(w*(n+1)*2)>>8;return a?`HOLD SEGMENT ${a}`:'NO SUSTAIN';});return {...d,values};}
function key(d){if(d.code===111)return 'cc:111';if(d.code===1024)return 'param:119';if(d.code===110)return 'cc:110';if(d.group==='capture'||d.group==='capture2')return `${d.group}:${d.code}`;if(d.group==='fx'&&[113,114,115,116,94,95,117,119].includes(d.code))return `fx:${d.variant}:${d.code}`;if(d.sequence.length===2&&d.sequence[0][0]===10)return `param:${d.sequence[0][1]}`;return `cc:${d.code}`;}
function mapKey(d,actionRaw=null){const base=`${d.group}:${d.sourceSlot??d.slot}`;return actionRaw===null?base:`${base}:action:${actionRaw}`;}
function isAction(d){return actionCodes.has(d.code);}
function encode(d,raw){if(!Number.isInteger(raw)||raw<0||raw>127)throw Error('Invalid MIDI value');return d.sequence.map(([cc,value])=>[cc,value===null?d.wireValues[raw]:value]);}
const validKeys=new Set(profile.controls.map(key));
const validMapKeys=new Set(profile.controls.flatMap(d=>isAction(d)?actionOptions(d).map(([raw])=>mapKey(d,raw)):[mapKey(d)]));
function validate(data){
 if(!data||data.format!==STORAGE||!data.values||typeof data.values!=='object'||Array.isArray(data.values))throw Error('Not a FZED settings file');
 const values={},mappings={};
 const moved=data.layout===110?null:{"voice":{"4":5,"5":7,"7":4},"envelope":{"2":5,"3":6,"5":2,"6":3},"lfo1":{"2":5,"3":6,"4":7,"5":8,"6":2,"7":3,"8":4},"lfo2":{"1":6,"2":1,"3":5,"5":2,"6":3},"velocity":{"0":4,"1":5,"2":6,"3":7,"4":8,"5":0,"6":1,"7":2,"8":3},"controllers":{"4":6,"5":7,"6":8,"7":4,"8":9,"9":5},"loop":{"2":5,"3":6,"4":7,"5":8,"6":2,"7":3,"8":4},"record":{"4":5,"5":6,"6":7,"7":8,"8":4}};  // Core 110 moved pots: carry older Learn assignments to the same control
 const remap=k=>{if(!moved)return k;const p=k.split(':');const t=moved[p[0]]?.[p[1]];if(t===undefined)return k;p[1]=String(t);return p.join(':');};
 for(const [k,v] of Object.entries(data.values)){if(!validKeys.has(k)||!Number.isInteger(v)||v<0||v>127)throw Error('Invalid parameter value');values[k]=v;}
 for(const [k,m] of Object.entries(data.mappings??{})){if(!validMapKeys.has(remap(k))||!m||typeof m.input!=='string'||m.input.length>300||!Number.isInteger(m.channel)||m.channel<0||m.channel>15||!Number.isInteger(m.cc)||m.cc<0||m.cc>119)throw Error('Invalid MIDI Learn mapping');mappings[remap(k)]={input:m.input,channel:m.channel,cc:m.cc};}
 return {values,mappings};
}
function save(){try{localStorage.setItem(STORAGE,JSON.stringify({format:STORAGE,layout:110,values:state.values,mappings:state.mappings}));}catch{status('Settings storage unavailable');}}
try{const data=localStorage.getItem(STORAGE);if(data)Object.assign(state,validate(JSON.parse(data)));}catch{status('Stored settings ignored: invalid format');}
function output(){return access?.outputs.get($('outputPort').value);}
function cancelQueue(){queue=[];if(timer!==null)clearTimeout(timer);timer=null;}
// ---- Expected FZ screen: what FZED shows for the messages the editor sends or receives (16 x 8 characters),
// worked out from the messages, not read back from the FZ (see fzEcho for the line layout).
const fzLines=['FZED','','','','','','',''],fzSt={psel:0,mux:null,rate:0,len:4,gain:0,trig:64,state:'IDLE ',fx:1,live:false,cap:null};
const fzFxNames=['TAPEHACK','WAVEFOLDER','XOVER FUZZ','RECTIFIER','DECIMATOR','LINEAR CRUSH','BIT MANGLE','ECHO / COMB','POSITION','RING MOD','TUBE2','FILTER','FILTER','TAPE>POCKEY','POCKEY2'];
const d3=n=>String(Math.max(0,Math.min(999,n))).padStart(3,'0');
function fzLine(i,text){fzLines[i]=String(text).slice(0,16);}
function fzRecord(){
 const rate=['36K','18K','9K','4.5K'][Math.min(3,fzSt.rate>>5)],secs=(fzSt.len+1)*0.1*[1,2,4,8][Math.min(3,fzSt.rate>>5)];
 fzLine(5,`REC ${rate.padEnd(4)} ${secs.toFixed(1).padStart(5,'0')}S`);
 fzLine(6,`${fzSt.state}${(fzSt.gain>=64?'-20DB':'0DB').padStart(6)} T${d3(fzSt.trig)}`);
}
// FZ SCREEN: what FZED draws, as its emulator shows. Line 3 is FZED's message line, line 4 its C=ccc vvv / P=ppp vvv echo
// (FZED leaves the echo out when a control's message is a paced one: FX values, capture and chord settings). Lines 5-6: record.
const fzFxMode=[1,5,14,9,10,3,11,12,13,4,7,8,8,2,0],fzFxBy=['POCKEY2','TAPEHACK','TAPE>POCKEY','LINEAR CRUSH','RING MOD','WAVEFOLDER','KARPLUS-STRG','TUBE2','FILTER','RECTIFIER','DECIMATOR','BIT MANGLE','ECHO / COMB','POSITION','XOVER FUZZ'];
const fzRingT=[3,3,4,4,4,5,5,5,6,6,7,7,8,8,9,10,10,11,12,13,14,15,16,17,18,20,21,23,25,27,29,31,33,36,38,41,44,48,51,55,59,64,69,74,79,85,92,99,106,114,123,132,142,153,165,177,190,205,220,237,255,274,295,317,341,367,395,425,457,492,529,569,612,658,708,762,819,881,948,1020,1097,1180,1269,1365,1469,1580,1699,1828,1966,2115,2275,2447,2633,2832,3046,3277,3525,3792,4079,4387,4719,5077,5461,5874,6319,6797,7312,7865,8460,9101,9789,10530,11328,12185,13107,14099,15166,16314,17549,18878,20306,21843,23497,25275,27188,29246,31460,33841];
const fzCapMs=[10,20,30,50,75,100,150,200,300,500,750,1000,1500,2000,3000,4000],fzHold='x1x2x4x82s4s8sRC',fzSync='FSEQH124',fzChord='ORIGOCTS5+8 MAJ MIN MAJ7MIN75-8-WIDE',fzVel='SAMRNDFALRIS';
const fzStag=[0,1,2,3,4,6,8,10,15,20,25,30,40,60,90,120],fzFade=[0,1,2,4,8,16,24,32];
const pct=v=>Math.floor(v*100/127);
function fzCapLine(){const c=fzSt.cap;return `C${String(fzCapMs[c.len]).padStart(4,'0')} ${fzHold.substr(c.hold*2,2)} ${c.tr<0?'-':'+'}${String(Math.abs(c.tr)).padStart(2,'0')} ${fzSync[c.sync]}`;}
function fzChordLine(){const c=fzSt.cap;return `${fzChord.substr(c.cch*4,4)} ${fzVel.substr(c.cvm*3,3)} ${String(fzStag[c.csg]*20).padStart(4,'0')}MS`;}
function fzEcho(cc,v){
 let echo=true;const msg=t=>fzLine(3,t.padEnd(15)),quiet=t=>{msg(t);echo=false;},cap=fzSt.cap;
 if(cc===10)fzSt.psel=v;
 else if(cc===11){
  const p=fzSt.psel;
  if(p===88)fzSt.mux=v;
  else if(p===89&&fzSt.mux===6)msg(v>=64?'CHOP INTO TARGET':'CHOP INTO: OWN  ');
  else if(p===89&&fzSt.mux===7&&v>=64&&!cap){fzSt.cap={len:Math.min(15,fzSt.len>>3),hold:Math.min(7,fzSt.trig>>5),tr:0,sync:0,cch:0,cvm:0,csg:0,fad:0};quiet(fzCapLine());}
  else if(p===89&&fzSt.mux===10&&v>=64)msg('SLICES: OWN F/E');
  else if(p===89&&fzSt.mux===15&&v>=64)msg('CHOP FROZEN');
  else if(p===121)msg(v<15?'OUTPUT OFF':`OUTPUT ${Math.floor(v*9/128)}`);
  else if(p===7&&v>=120)msg('VOICE INIT: ALL');
 }
 else if(cap&&[102,103,105,23,33].includes(cc)){
  if(cc===103)cap.len=v>>3;else if(cc===105){cap.hold=v>>4;fzSt.trig=Math.min(254,v*2);}else if(cc===23)cap.tr=((v*49*2)>>8)-24;else if(cc===33)cap.sync=v>>4;
  else if(cc===102)fzSt.rate=v;
  quiet(fzCapLine());}
 else if(cap&&[96,97,99].includes(cc)){if(cc===96)cap.cch=(v*9*2)>>8;else if(cc===97)cap.cvm=v>>5;else cap.csg=v>>3;quiet(fzChordLine());}
 else if(cap&&(cc===34||cc===98)){cap.fad=v>>4;quiet(`FADE ${String(fzFade[cap.fad]*50).padStart(4,'0')}MS`);}
 else if(cap&&cc===108&&v<64){fzSt.cap=null;msg('CAPTURE OFF');}
 else if(cap&&[104,109,110,41].includes(cc)){if(cc===104){fzSt.gain=v;}}
 else if(cc===97)msg('CHOP '+['EVEN','EVEN+ZERO','TRANSIENT'][Math.min(2,Math.floor(v*3/128))]);
 else if(cc===99)msg(`CHOP ${String(4<<(v>>5)).padStart(2,'0')} SLICES`);
 else if(cc===98)msg(v>=120?'CHOPPING...':v>=64?'> PLAY SLICES':'> PLAY VOICE');  // '>' lines are the editor's note of what CC98 asked for
 else if(cc===86)quiet(v<43?'ONE-SHOT':v<85?'ORIGINAL':'LOOP');   // loop mode, named by FZED
 else if(cc===70)quiet(['ORIGINAL','REVERSE','CUE','CUE'][v>>5]);   // play mode
 else if(cc===112){fzSt.fx=fzFxMode[Math.min(14,(v*15)>>7)];quiet('FX '+fzFxBy[fzSt.fx]);}
 else if(cc===113)quiet(`BITS ${String(fzSt.fx===3?2+Math.floor(14*v*v/16129):((v*13)>>7)+4).padStart(2,'0')}`);
 else if(cc===114)quiet(`DEFREQ ${d3(v)}`);
 else if(cc===115){const n=d3(pct(v));quiet(fzSt.fx===7?`TUBE PAD ${n}%`:`INPUT x${n.slice(0,2)}.${n[2]}`);}
 else if(cc===116)quiet(fzSt.fx===7?`TUBE AMT ${d3(pct(v))}%`:`OUTPUT ${d3(pct(v))}%`);
 else if(cc===117)quiet(`MIX ${d3(pct(v))}%`);
 else if(cc===94){if(fzSt.fx===6)quiet(`KS NOTE ${d3(v)}`);else{const n=String(Math.floor(fzRingT[v]*10/16)).padStart(5,'0');quiet(`RING ${n.slice(0,4)}.${n[4]}HZ`);}}
 else if(cc===95)quiet(fzSt.fx===6?`KS FDBK ${d3(pct(v))}%`:v>=64?'RING SQUARE':'RING SINE');
 else if(cc===119){if(v>=64){msg(fzSt.fx===0||fzSt.fx===8?'RENDER ONLY':'LIVE FX ON');fzSt.live=fzSt.fx!==0&&fzSt.fx!==8;}else if(fzSt.live){fzSt.live=false;msg('LIVE FX OFF');}}
 else if(cc===14){quiet(v<15?'VOICE MODE':`BANK ${Math.floor(v*9/128)}`);}
 else if(cc===15){if(v<32)quiet('VOICE ADDED');else if(v>=96)quiet(`CH${String(state.channel+1).padStart(2,'0')} CLEARED`);else return drawFz();}  // 32-95 re-arms quietly
 else if(cc===111||cc===9)echo=false;   // preset wave: FZED draws no echo for these
 else if(cc===102){fzSt.rate=v;fzRecord();}
 else if(cc===103){fzSt.len=v;fzRecord();}
 else if(cc===104){fzSt.gain=v;fzRecord();}
 else if(cc===105){fzSt.trig=Math.min(254,v*2);fzRecord();}
 else if(cc===110)fzRecord();
 else if([106,107,108,109].includes(cc)&&v>=64){if(cc===108&&fzSt.state==='IDLE ')msg('NOT ARMED');else{fzSt.state={106:'ARMED',107:'REC  ',108:'WAIT ',109:'DONE '}[cc];fzRecord();}}
 else if(cc===120||cc===123)return;
 if(echo)fzLine(4,cc===11?`P=${d3(fzSt.psel)} ${d3(v)}`:`C=${d3(cc)} ${d3(v)}`);
 drawFz();
}
function drawFz(){const el=$('fzLcd');if(el)el.textContent=fzLines.map(l=>l.padEnd(16)).join('\n');}
function fzObserve(m){if(m&&m.length>=3&&(m[0]&0xf0)===0xb0)fzEcho(m[1],m[2]);}
function sendNow(port,channel,packets){if(!port||port.state==='disconnected')return false;try{for(const packet of packets){const m=[packet[0]|channel,...packet.slice(1)];port.send(m);monitorLog(m,'OUT');}return true;}catch{held.clear();noteEndpoints.clear();status('MIDI send failed; output locked');setArmed(false);return false;}}
function drain(){timer=null;if(!armed||!output()){cancelQueue();return;}const job=queue.shift();if(job){sendNow(job.port,job.channel,job.packets);$('activity').textContent=job.label;}
 if(queue.length)timer=setTimeout(drain,job?.pace??8);
}
function enqueue(packets,label,id=null,pace=8){for(const [cc,v] of packets)fzEcho(cc,v);  // the FZ screen follows every change, output enabled or not
 if(!armed||!output()){lockedNudge();return false;}
 const job={packets:packets.map(([cc,v])=>[0xb0,cc,v]),label,id,pace,port:output(),channel:state.channel};
 if(id!==null){const old=queue.findIndex(x=>x.id===id);if(old>=0)queue[old]=job;else queue.push(job);}else queue.push(job);
 if(queue.length>256){cancelQueue();status('MIDI queue cleared: too many commands');return false;}
 if(timer===null)timer=setTimeout(drain,0);return true;
}
function rememberEndpoint(port,channel){if(port)noteEndpoints.set(port.id+':'+channel,{port,channel});}
function releaseNotes(){for(const h of held.values())sendNow(h.port,h.channel,[[0x80,h.note,0]]);held.clear();for(const h of noteEndpoints.values())sendNow(h.port,h.channel,[[0xb0,64,0]]);noteEndpoints.clear();document.querySelectorAll('.held').forEach(k=>k.classList.remove('held'));}
function setArmed(value){if(!value){cancelQueue();releaseNotes();}armed=!!value;$('arm').setAttribute('aria-pressed',String(armed));$('arm').replaceChildren(node('i',{'data-lucide':armed?'unlock':'lock'}),document.createTextNode(armed?'Output enabled':'Output locked'));icons();}
function lockedNudge(){status(output()?'Output is locked · press Output locked to send':'No MIDI output · press Connect MIDI and choose OUT');const b=$('arm');b.classList.remove('nudge');void b.offsetWidth;b.classList.add('nudge');}  // a control moved while nothing can be sent
function endpointChange(){setArmed(false);status('Endpoint changed · output locked');}
function panic(){cancelQueue();releaseNotes();if(sendNow(output(),state.channel,[[0xb0,64,0],[0xb0,120,0],[0xb0,123,0]]))status('Panic sent · sustain off / CC120 / CC123');else status('No MIDI output available');}
function human(d,raw){
 if(raw===undefined)return '—';
 if(d.clockValues&&state.values['cc:93']>=86)return d.clockValues[raw];
 if(d.code===89&&state.values['cc:93']<86)return `FREE RATE ${raw}`;
 if(d.rateValues){const rate=state.values[d.code===103?'cc:102':'cc:71'];if(rate!==undefined)return d.rateValues[Math.min(3,rate>>5)][raw];}
 const text=d.values[raw]||String(d.wireValues[raw]);
 return /^CC\d+ VAL /.test(text)?String(Number(text.replace(/^CC\d+ VAL /,''))):text;
}
function signedKind(d){if(d.group==='velocity'&&d.label!=='VEL > RES')return 127;if(d.group==='matrix'&&state.variants.matrix===1)return 64;return 0;}
function isSignedControl(d){return signedKind(d)>0;}
function signedValue(d,raw){const limit=signedKind(d);return raw===64?0:raw<64?Math.round((raw-64)*limit/64):Math.round((raw-64)*limit/63);}
function rawForSigned(d,value){const limit=signedKind(d);if(value===0)return 64;return value<0?Math.round(64+value*64/limit):Math.round(64+value*63/limit);}
function change(d,raw,send=true){state.values[key(d)]=raw;if(d.code===1024)state.values['param:99']=32;save();if(send)enqueue(encode(d,raw),`${d.label} · ${human(d,raw)}`,key(d));if(d.code===112){state.variants.fx=fxVariant(raw);render();}else if(d.code===93||d.code===265||d.code===1536||d.code===99)render();else updateControls();}
function captureIsOn(){return (state.values['capture:108']??0)>=64;}
function descriptorPage(d){
 if(d.group==='voice'&&bankOnly.has(d.code))return 'bank';
 if(d.group==='capture2'&&d.code>=264&&d.code<=343)return 'chop';
 return d.group==='capture2'?'capture':d.group;
}
function followPage(d){
 if(!$('followPages').checked)return;
 pendingFollowDescriptor=d;
 const now=performance.now(),delay=Math.max(0,300-(now-lastFollowPageAt));
 if(pageFollowTimer!==null)return;
 pageFollowTimer=setTimeout(()=>{
  pageFollowTimer=null;const target=pendingFollowDescriptor;pendingFollowDescriptor=null;
  if(!$('followPages').checked||!target)return;
  lastFollowPageAt=performance.now();let changed=state.group!==descriptorPage(target);state.group=descriptorPage(target);
  if(target.group==='envelope'&&state.variants.envelope!==target.variant){state.variants.envelope=target.variant;changed=true;}
  if((target.group==='controllers'||target.group==='matrix')&&state.variants[target.group]!==target.variant){state.variants[target.group]=target.variant;changed=true;}
  if(target.group==='fx'&&target.code!==112&&state.variants.fx!==target.variant){state.variants.fx=target.variant;changed=true;}
  if(changed)render();
 },delay);
}
function descriptorRaw(d,wire){
 let raw=d.wireValues.indexOf(wire);if(raw>=0)return raw;
 let distance=Infinity;for(let i=0;i<d.wireValues.length;i++){const next=Math.abs(d.wireValues[i]-wire);if(next<distance){distance=next;raw=i;}}
 return raw;
}
// Incoming values: FZED-aware controllers send the FZED wire value (e.g. 0-5 for the LFO 1 waveform); a plain
// controller sends 0-127 across the whole travel. INPUT VALUES chooses which, so both land on the right setting.
function plainInput(){return $('inputValues')?.value==='plain';}
function directCc(d){return d.sequence.length===1&&d.sequence[0][1]===null?d.sequence[0][0]:null;}
function incomingRaw(d,value,cc=directCc(d)){
 // a learned CC that is not the control's own FZED CC is a plain knob; the control's own CC carries FZED values
 if(plainInput()||cc!==directCc(d))return value;
 return descriptorRaw(d,value);
}
function applyFollowDescriptors(descriptors,wire,plain=false){
 const usable=descriptors.filter(d=>(!isAction(d)||d.code===108)&&d.code!==1280);
 if(!usable.length)return null;
 const preferred=usable.find(d=>descriptorPage(d)===state.group)??usable[0];
 for(const d of usable){const raw=plain?wire:descriptorRaw(d,wire);if(raw>=0)change(d,raw,false);}
 followPage(preferred);
 return preferred;
}
function resolvePlainCc(cc,value){
 let candidates;
 if(cc===112){
  const source=profile.controls.find(d=>d.group==='fx'&&d.code===112&&d.slot===0);
  if(!source)return [];
  const raw=plainInput()?value:descriptorRaw(source,value);
  return raw<0?[]:[{...source,variant:fxVariant(raw)}];
 }else if(cc===110){
  candidates=profile.controls.filter(d=>d.group==='record'&&d.code===110);
 }else if([94,95,115,116].includes(cc)){
  const raw=state.values['cc:112']??0,variant=fxVariant(raw);
  candidates=profile.controls.filter(d=>d.group==='fx'&&d.variant===variant&&d.code===cc&&fxUsedSlots[variant]?.includes(d.slot));
 }else if([96,97,99].includes(cc)){
  const group=captureIsOn()?'capture2':'chop';
  candidates=profile.controls.filter(d=>d.group===group&&d.code===cc);
 }else if((cc===23||cc===33)&&captureIsOn()){
  candidates=profile.controls.filter(d=>d.group==='capture'&&d.code===cc);
 }else{
  candidates=profile.controls.filter(d=>d.code===cc&&d.code<128&&d.group!=='capture2'&&d.group!=='fx');
 }
 return candidates.filter(d=>!isAction(d)||d.code===108);
}
function matchingParameter(id,kind='ordinary'){
 return profile.controls.filter(d=>{
  if(d.sequence.length<2||d.sequence[0][0]!==10||d.sequence[0][1]===null||d.sequence.at(-1)[0]!==11||d.sequence.at(-1)[1]!==null)return false;
  if(kind==='lfo-destination')return d.code===1024&&d.sequence.length===4;
  if(d.sequence[0][1]!==id)return false;
  return kind!=='ordinary'||d.sequence.length===2;
 });
}
function followParameter(input,ch,cc,value){
 const id=`${input.id}:${ch}`;let context=followPairs.get(id);
 if(!context){context={param:null,pendingSource10:null,pendingSourceTimer:null,lfoDestination:false};followPairs.set(id,context);}
 if(cc===10){
  if(context.pendingSource10){
   clearTimeout(context.pendingSourceTimer);context.pendingSourceTimer=null;
   if(value===119)context.lfoDestination=true;
   else{applyFollowDescriptors(matchingParameter(99),context.pendingSource10);context.lfoDestination=false;}
   context.pendingSource10=null;
  }
  context.param=value;return;
 }
 if(cc!==11||context.param===null)return;
 if(context.pendingSource10!==null){clearTimeout(context.pendingSourceTimer);context.pendingSourceTimer=null;applyFollowDescriptors(matchingParameter(99),context.pendingSource10);context.pendingSource10=null;}
 const param=context.param;  // FZED keeps the CC10 choice per channel, so a bare CC11 still edits it
 if(param===88){context.mux=value;return;}  // PERF40F+: parameter 88 chooses a control, 89 sets it
 if(param===89){if(context.mux===undefined||context.mux===null)return;const k=context.mux;if(k===7){const cap=profile.controls.find(d=>d.group==='capture'&&d.code===108);if(cap&&value>=64){change(cap,127,false);followPage(cap);}return;}applyFollowDescriptors(profile.controls.filter(d=>!d.synthetic&&d.sequence.length===4&&d.sequence[0][1]===88&&d.sequence[1][1]===k),value);return;}
 if(param===99&&value===32){
  context.pendingSource10=value;
  context.pendingSourceTimer=setTimeout(()=>{if(context.pendingSource10===32){context.pendingSource10=null;context.pendingSourceTimer=null;applyFollowDescriptors(matchingParameter(99),32);}},35);
  return;
 }
 if(param===119&&context.lfoDestination){context.lfoDestination=false;applyFollowDescriptors(matchingParameter(119,'lfo-destination'),value);return;}
 context.lfoDestination=false;applyFollowDescriptors(matchingParameter(param),value);
}
function forwardIncoming(input,data){
 if(!$('outputPort').value||!armed||input.id===$('outputPort').value)return;
 const port=output();if(!port||port.state==='disconnected')return;
 try{port.send(Array.from(data));monitorLog(data,'OUT');fzObserve(data);$('activity').textContent='Follow · CC'+data[1];}
 catch{held.clear();noteEndpoints.clear();status('MIDI send failed; output locked');setArmed(false);}
}
function learnedDescriptor(input,ch,cc){
 for(const d of current()){
  if(isAction(d)){for(const [raw]of actionOptions(d)){const m=state.mappings[mapKey(d,raw)];if(m&&m.input===input.id&&m.channel===ch&&m.cc===cc)return {...d,learnRaw:raw};}}
  else{const m=state.mappings[mapKey(d)];if(m&&m.input===input.id&&m.channel===ch&&m.cc===cc)return d;}
 }
 for(const d of profile.controls){if(!isAction(d))continue;for(const [raw]of actionOptions(d)){const m=state.mappings[mapKey(d,raw)];if(m&&m.input===input.id&&m.channel===ch&&m.cc===cc)return {...d,learnRaw:raw};}}
 return null;
}
function triggerLearnedAction(d,input,ch,cc,value){
 const id=`${input.id}:${ch}:${cc}`;
 if(d.code===108&&d.group==='capture'){const next=value>=64,previous=actionEdges.get(id)??false;actionEdges.set(id,next);if(next!==previous&&midiActionsEnabled)enqueue(commandPackets(d,d.learnRaw??(next?127:0)),`${d.label} · ${next?'ON':'OFF'}`);return;}
 const high=value>=64,previous=actionEdges.get(id)??false;actionEdges.set(id,high);
 if(!high||previous)return;
 if(!midiActionsEnabled){status('MIDI action ignored · enable MIDI actions first');return;}
 const raw=d.learnRaw??actionOptions(d)[0]?.[0]??127,label=actionOptions(d).find(item=>item[0]===raw)?.[1]??d.label,packets=commandPackets(d,raw);
 if(d.code===98){sendCommand(d,raw,label);return;}
 enqueue(packets,label);
}
function followCc(input,ch,cc,value){
 if(ch!==state.channel)return null;
 if(cc===10||cc===11){if(!plainInput())followParameter(input,ch,cc,value);return null;}
 return applyFollowDescriptors(resolvePlainCc(cc,value),value,plainInput());
}
function updateControls(){for(const d of current()){const tile=document.querySelector(`[data-slot="${d.slot}"]`);if(!tile)continue;const raw=state.values[key(d)];tile.querySelector('output').textContent=d.code===108&&raw!==undefined?(raw>=64?'CAPTURE ON':'CAPTURE OFF'):isAction(d)?'Explicit command':isSignedControl(d)&&raw!==undefined?String(signedValue(d,raw)):human(d,raw);const range=tile.querySelector('input[type=range]');const number=tile.querySelector('input[type=number]');const select=tile.querySelector('select');const widget=tile.querySelector('.knob')??tile.querySelector('.switch');if(widget)widget.show(raw);const signed=isSignedControl(d);if(range)range.value=raw??64;if(number)number.value=signed&&raw!==undefined?signedValue(d,raw):raw??'';if(select&&raw!==undefined){const match=[...select.options].find(o=>Number(o.value)===raw&&o.value!=='')??[...select.options].find(o=>o.textContent===human(d,raw));select.value=match?.value??'';}}drawEnvelope();}
function confirmAction(title,text){if($('confirmation').open)return Promise.resolve(false);$('confirmTitle').textContent=title;$('confirmText').textContent=text;$('confirmation').showModal();return new Promise(resolve=>{dialogResolve=resolve;});}
$('confirmation').addEventListener('close',()=>{dialogResolve?.($('confirmation').returnValue==='confirm');dialogResolve=null;$('confirmation').returnValue='cancel';});
function actionOptions(d){
 if(d.code===15)return [[64,'Re-arm bank add'],[0,'Add this voice to bank'],[127,'Clear this MIDI channel']];
 if(d.code===16)return [[0,'Re-arm new voice'],[127,'Select next empty voice']];
 if(d.code===98)return [[127,'Create slices'],[64,'Play slices'],[0,'Return to voice']];
 if(d.code===108&&d.group==='capture')return [[0,'Leave capture'],[127,'Enter capture']];
 if(d.code===382)return [[127,'Copy voice']];
 if(d.code===1548)return [[127,'Select picked voice']];
 if(d.code===1549)return [[0,'Discard (ESC)'],[1,'Keep sound (ENTER)'],[2,'Keep all of edit voice (ENTER)'],[3,'Keep all (ENTER)']];
 if(d.code===1551)return [[127,'Freeze chop']];
 return [[127,d.label]];
}
async function action(d,raw,label){if(!armed||!output()){status('Enable MIDI output before running a command');return;}
 const warning=d.code===1549?(raw===0?'Leaves the optional software as ESC: edits made in it are put back.':'Leaves the optional software as ENTER, keeping '+(raw===1?'sound edits (loops, start / end and play mode go back).':raw===2?'everything on the edit voice; other bank voices keep sound edits only.':'everything, bank voices included.')):d.code===1551?'The current chop is let go: its slices stay in the bank as plain voices, and the next chop starts new.':d.code===1548?'The voice picked with VOICE PICK becomes the edit voice.':d.code===382?'Copies the edit voice into the first empty voice (sharing its sample memory) and edits the copy.':d.code===16?'Selects the first empty voice; existing voice data is not replaced.':d.code===118?'Render is more reliable than Live FX, but destructively processes the sample. Save an untouched copy before continuing.':'This command changes FZ memory or playback state. Existing sample data may be replaced. Continue?';
 if(await confirmAction(label,warning)){
  sendCommand(d,raw,label);
 }
}
function sendCommand(d,raw,label,send=enqueue){  // CREATE SLICES: re-arm (CC98 < 64) first, then give PERF time before 127
 if(d.code===98&&raw>=120){send([[98,0]],'Chop re-arm',null,150);send(encode(d,raw),label);return;}
 send(commandPackets(d,raw),label);
}
function liveSteps(d){
 if(d.code===1541){const n=2+(((state.values['cc:1536']??127)*7)>>7)+1;return Array.from({length:n},(_,i)=>((i*128+64)/n)|0);}  // SUSTAIN AT: none + each segment
 if(d.code===378){const n=4<<((state.values['cc:99']??40)>>5);return Array.from({length:n},(_,i)=>((i*128+64)/n)|0);}  // slice: the chop's slice count
 return d.steps;
}
const DEST_ORDER=[0,1,2,3,4,5,6,7,9,12,13,14,15,8,10,11];  // RH46c: matrix destinations in this order (Sample Start, Loop Start, Loop End last), each still sent as its own value
function options(d){const values=d.clockValues&&state.values['cc:93']>=86?d.clockValues:d.values;const steps=liveSteps(d);let o;if(steps&&steps.length>=2)o=steps.map(raw=>[raw,values[raw]]);else{const unique=[...new Set(values)];if(unique.length>20||unique.length<2)return null;o=unique.map(text=>[values.indexOf(text),text]);}return ((d.group==='matrix'&&d.variant===2)||d.code===1024)&&o.length===16?DEST_ORDER.map(i=>o[i]):o;}
function stepIndex(steps,raw){if(raw===undefined)return -1;let best=0,dist=Infinity;steps.forEach((r,i)=>{const x=Math.abs(r-raw);if(x<dist){dist=x;best=i;}});return best;}
function makeSwitch(d,opts){  // two choices: a two-way switch
 const box=node('div',{class:'switch',role:'group','aria-label':d.label});
 for(const [raw,text] of opts){const b=button(text,null,()=>change(d,raw));b.dataset.raw=raw;b.setAttribute('aria-pressed','false');box.append(b);}
 box.show=raw=>{const i=stepIndex(opts.map(o=>o[0]),raw);[...box.children].forEach((b,j)=>b.setAttribute('aria-pressed',String(j===i)));};
 return box;
}
function makeKnob(d,opts){  // a stepped pot: drag up / down, mouse wheel or arrow keys, one step at a time
 const steps=opts.map(o=>o[0]),k=node('div',{class:'knob',role:'slider',tabindex:0,'aria-label':d.label,'aria-valuemin':0,'aria-valuemax':steps.length-1});
 const dial=node('div',{class:'knob-dial'}),pointer=node('div',{class:'knob-pointer'});dial.append(pointer);
 k.append(dial,node('span',{class:'knob-steps'},steps.length+' steps'));
 let idx=-1,drag=false,startY=0,startIdx=0;const px=Math.max(3,Math.min(14,Math.round(180/steps.length)));
 k.show=raw=>{idx=stepIndex(steps,raw);pointer.style.transform=`rotate(${idx<0?-135:-135+270*idx/Math.max(1,steps.length-1)}deg)`;pointer.style.opacity=idx<0?'.3':'1';k.setAttribute('aria-valuenow',String(Math.max(0,idx)));k.setAttribute('aria-valuetext',idx<0?'—':opts[idx][1]);};
 k.stepTo=i=>{i=Math.max(0,Math.min(steps.length-1,i));if(i!==idx||state.values[key(d)]===undefined)change(d,steps[i]);};
 k.onpointerdown=e=>{drag=true;startY=e.clientY;startIdx=Math.max(0,idx);try{k.setPointerCapture(e.pointerId);}catch{}e.preventDefault?.();k.focus?.();};
 k.onpointermove=e=>{if(!drag)return;const n=startIdx+Math.round((startY-e.clientY)/px);if(n!==idx)k.stepTo(n);};
 k.onpointerup=k.onpointercancel=()=>{drag=false;};
 k.onwheel=e=>{e.preventDefault?.();k.stepTo(Math.max(0,idx)+(e.deltaY<0?1:-1));};
 k.onkeydown=e=>{const big=Math.max(1,Math.ceil(steps.length/8)),m={ArrowUp:1,ArrowRight:1,ArrowDown:-1,ArrowLeft:-1,PageUp:big,PageDown:-big};
  if(e.key in m){e.preventDefault?.();k.stepTo(Math.max(0,idx)+m[e.key]);}else if(e.key==='Home'){e.preventDefault?.();k.stepTo(0);}else if(e.key==='End'){e.preventDefault?.();k.stepTo(steps.length-1);}};
 return k;
}
function bankGuide(){
 const box=node('div',{class:'bank-guide'});box.append(node('h2',{},'Build sequence'));
 const list=node('ol',{});
 for(const [title,text] of [
  ['Choose the target bank (optional)','BANK SELECT plays a bank and makes it the target for adds. Turn it back to VOICE MODE to keep recording and editing. With no bank chosen, adds go to a bank named FZED BANK, which is created in the first empty bank if there is none.'],
  ['Set the MIDI channel','CH in the top bar is the channel the next voice is added on. One voice per channel: adding again on the same channel replaces that place.'],
  ['Make a sound','NEW VOICE moves editing to the first empty voice, so the voices already in the bank are kept. Then record, load a preset wave or chop. COPY VOICE copies the edit voice (sharing its sample memory). VOICE PICK + VOICE SELECT edits a voice that already exists.'],
  ['Shape it','Use the other pages: filter, envelopes, key range, loops, stretch, FX.'],
  ['Add it','BANK ADD / CLEAR · Add this voice puts the edit voice in the target bank on this channel, with its own key range. Clear this MIDI channel removes that channel’s place.'],
  ['Chops into the bank','CHOP INTO · TARGET BANK puts the slices of the next chop after the places already in the target bank, on this channel. FREEZE CHOP lets the chop go, so the next one starts new (on a different channel, for example).'],
  ['Repeat','Change CH, then NEW VOICE again for the next sound.'],
  ['Play and keep it','BANK SELECT plays the bank. Leave with EXIT FZED on the Record page: KEEP ALL keeps every edit, including the bank voices’ loops and start / end.']
 ]){const li=node('li',{});li.append(node('b',{},title+'. '),document.createTextNode(text));list.append(li);}
 box.append(list,node('p',{class:'fx-warning'},'Recording, NEW VOICE and capture are refused in bank mode: return BANK SELECT to VOICE MODE first. A bank holds 64 places.'));
 return box;
}
function fxVariant(raw){return fxOrder[Math.min(14,(raw*15)>>7)];}
// Page layouts: rows of functional groups (slots). The editor isn't bound to the Gills' pots per page,
// so controls are grouped by what they do. Any slot not listed goes in the last group marked '*'
// (or a final MORE group).
const pageLayouts={  // Gills Core 110: P1-P5 top row, P6-P10 bottom row; slots = pots
 voice:[[['Filter',[0,1]],['Speed',[2]]],[['Keys',[5,6,7]]]],
 adsr:[[['Amp (DCA)',[0,1,2,3,4]]],[['Filter (DCF)',[5,6,7,8,9]]]],
 envelope:[[['Amp (DCA)',[0,1,2,3]]],[['Filter (DCF)',[5,6,7,8]]]],
 lfo1:[[['LFO 1',[0,1,2,3]]],[['Depth',[5,6,7,8]]]],
 lfo2:[[['LFO 2',[0,1,2,3,4]]],[['Route 1',[5,6]],[null,1],['Route 2',[8,9]]]],  // null: an empty pot (P8)
 velocity:[[['Velocity',[0,1,2,3,4]]],[['Amp key',[5,6]],['Filter key',[7,8]]]],
 controllers:[[['LFO depth',[0,1,2,3]],['Glide',[4]]],[['Voice',[5]],['Offset',[6,7,8]],['Glide',[9]]]],
 matrix:[[['Routes 1-5',[0,1,2,3,4]]],[['Routes 6-10',[5,6,7,8,9]]]],
 loop:[[['Sample',[0,1,2]],['Window',[3,4]]],[['Loop',[5,6,7,8]],['Preset wave',[9]]]],
 stretch:[[['Stretch',[0,1]],['Grain',[2,3,4]]],[['Segments',[5,6,7,8]],['On / off',[9]]]],
 record:[[['Setup',[0,1,2,3,4]]],[['Take',[5,6,7,8]],['Exit',[9]]]],
 capture:[[['Capture',[6,7,5]],['Setup',[0,1,2]]],[['Hold / pitch',[3,4,9]]],[['Chord',[10,11,12,13,14]]]],
 chop:[[['Chop',[0,1,2,3,4]]],[['Pattern',[5,6,7]],['Into bank',[8,10]],['Filter',[9]]]],
 slices:[[['Slice',[0,1,2,3]],['Output',[4]]],[['Choke',[5]],['Slice voice',[6,8,9]]]],
 fx:[[['Effect',[0]],['Parameters','*']],[['Output',[5,6,9]]]],
 bank:[[['Voice',[0,1,2,3]]],[['Bank',[4,5]],['Chops',[6,7]]]]
};
function layoutTiles(tiles){
 const box=$('controls'),spec=pageLayouts[state.group];
 if(!spec){box.append(...tiles);return;}
 const bySlot=new Map(tiles.map(t=>[Number(t.getAttribute('data-slot')),t]));const used=new Set();
 for(const row of spec)for(const [,slots] of row)if(Array.isArray(slots))for(const s of slots)used.add(s);
 const rest=tiles.filter(t=>!used.has(Number(t.getAttribute('data-slot'))));let restPlaced=false;
 const group=(title,items)=>{const g=node('section',{class:'control-group',style:`--cols:${items.length}`,'aria-label':title});g.append(node('div',{class:'group-label'},title));const grid=node('div',{class:'group-grid'});grid.append(...items);g.append(grid);return g;};
 for(const row of spec){const r=node('div',{class:'control-row'});
  for(const [title,slots] of row){if(title===null){r.append(node('div',{class:'control-group control-gap',style:`--cols:${slots}`,'aria-hidden':'true'}));continue;}const items=slots==='*'?(restPlaced=true,rest):slots.map(s=>bySlot.get(s)).filter(Boolean);if(items.length)r.append(group(title,items));}
  if(r.children.length)box.append(r);}
 if(!restPlaced&&rest.length){const r=node('div',{class:'control-row'});r.append(group('More',rest));box.append(r);}
}
function render(){
 learning=null;
 const idx=groups.findIndex(g=>g[0]===state.group);$('pageIndex').textContent=`FZ / ${String(idx+1).padStart(2,'0')}`;$('pageTitle').textContent=groups[idx][1];$('pageDescription').textContent=pageDescriptions[state.group]??'';$('pageDescription').hidden=!pageDescriptions[state.group];
 for(const b of $('navigation').children)b.classList.toggle('active',b.dataset.group===state.group);
 $('subviews').replaceChildren();let variants=[];
 if(state.group==='fx')$('subviews').append(node('p',{class:'fx-warning'},'Live FX may not work above 9 kHz; short samples may work. Render is more reliable but destructive. Back up the sample first.'));
 $('sendPage').disabled=state.group==='user';$('clearLearn').disabled=state.group==='user';
 if(state.group==='user'){$('controls').classList.remove('grouped');renderUserBank();icons();return;}
 if(state.group==='envelope')variants=Array.from({length:8},(_,i)=>[i+1,`Step ${i+1}`]);
 if(state.group==='controllers')variants=[[0,'Mod wheel'],[1,'Foot'],[2,'Aftertouch']];
 if(state.group==='matrix')variants=[[0,'Source'],[2,'Destination'],[1,'Amount']];
 if(state.group==='chop'){
  const rate=state.values['cc:265']??0,clock=rate>=64;
  const mode=node('div',{class:'pattern-rate-mode','role':'group','aria-label':'Pattern rate mode'});
  for(const [isClock,label] of [[false,'Free'],[true,'MIDI Clock']]){const b=button(label,null,()=>{const currentRate=state.values['cc:265']??0,offset=isClock?64:0,within=isClock?Math.max(0,currentRate-64):Math.min(63,currentRate);change(profile.controls.find(d=>d.group==='chop'&&d.code===265),offset+within);});b.setAttribute('aria-pressed',String(clock===isClock));mode.append(b);}
  $('subviews').append(mode,node('p',{class:'fx-warning'},'Pattern Rate displays either free milliseconds per step or a MIDI-clock division.'));
 }
 for(const [v,label] of variants){const b=button(label,null,()=>{state.variants[state.group]=v;render();});b.setAttribute('aria-pressed',String(state.variants[state.group]===v));$('subviews').append(b);}
 if(state.group==='matrix'&&state.variants.matrix===1)$('subviews').append(node('p',{class:'fx-warning'},'Amount is bipolar: −64 to +64, with 0 at the center.'));
 if(state.group==='bank')$('subviews').append(bankGuide());
 if(!['user','bank','record','capture'].includes(state.group))$('subviews').append(presetBar());
 if(state.group==='lfo2')$('subviews').append(node('p',{class:'fx-warning'},'Mode selects Free, Free Slow, Note Retrigger, Retrigger Slow or MIDI Clock. The Slow modes run at a sixteenth of the speed. Rate / Division is a free rate index in the Free and Retrigger modes, and a named clock division in MIDI Clock mode.'));
 $('controls').replaceChildren();$('controls').classList.toggle('grouped',!!pageLayouts[state.group]);const pageTiles=[];
 for(const d of current()){
 const tile=node('article',{class:'control'+(isAction(d)?' action-control':''),'data-slot':d.slot});const head=node('div',{class:'control-head'});let label=state.group==='fx'&&d.slot===0?'FX TYPE':d.label;if(state.group==='fx'&&d.variant===2&&d.slot===6)label='LIVE: TAPEHACK ONLY';head.append(node('h3',{},label));
 if(!isAction(d)){const learn=button('','radio',()=>{learning=mapKey(d);document.querySelectorAll('.learn').forEach(x=>x.classList.remove('learning'));learn.classList.add('learning');status('MIDI Learn · move one input control');},`Learn ${label}`);learn.className='learn';head.append(learn);}
 tile.append(head,node('output',{},''));
 if(state.group==='record'&&d.code===110)tile.append(node('p',{class:'control-help'},'At 36 kHz, RATE CUT records without anti-aliasing. At 18, 9, and 4.5 kHz, RATE CUT applies the appropriate slope. A different cutoff keeps filtering while adding grit.'));
 if(state.group==='voice'&&(d.code===66||d.code===67))tile.append(node('p',{class:'control-help'},'The full CC range 0–127 spans FZ key numbers 36–96.'));
 if(isAction(d)){for(const [raw,commandLabel] of actionOptions(d)){const row=node('div',{class:'action-row'});row.append(button(commandLabel,'play',()=>action(d,raw,commandLabel)));const learn=button('','radio',()=>{learning=mapKey(d,raw);document.querySelectorAll('.learn').forEach(x=>x.classList.remove('learning'));learn.classList.add('learning');status(`MIDI Learn · move a control for ${commandLabel}`);},`Learn ${commandLabel}`);learn.className='learn';row.append(learn);tile.append(row);}}
 else{
 const opts=options(d);
 if(opts)tile.append(opts.length===2?makeSwitch(d,opts):makeKnob(d,opts));
 else{const signed=isSignedControl(d),limit=signedKind(d);const slider=node('input',{type:'range',min:0,max:127,value:state.values[key(d)]??64,'aria-label':d.label});slider.oninput=()=>change(d,Number(slider.value));tile.append(slider);if(signed){const scale=node('div',{class:'signed-scale'});scale.append(node('span',{},`−${limit}`),node('span',{},'0'),node('span',{},`+${limit}`));tile.append(scale);}}
 }
 const meta=node('div',{class:'control-meta'});meta.append(node('span',{},d.sequence.map(([cc,v])=>`CC${cc}${v===null?'':':'+v}`).join(' / ')));
 if(!isAction(d)){const signed=isSignedControl(d),limit=signedKind(d);const number=node('input',{type:'number',min:signed?-limit:0,max:signed?limit:127,placeholder:'—','aria-label':signed?`${d.label} signed value −${limit} to +${limit}`:`${d.label} raw MIDI`});number.onchange=()=>{const v=Number(number.value);if(number.value!==''&&Number.isInteger(v)&&v>=(signed?-limit:0)&&v<=(signed?limit:127)){const raw=signed?rawForSigned(d,v):v;if(raw>=0)change(d,raw);else updateControls();}else updateControls();};meta.append(number);}
 const mappings=isAction(d)?actionOptions(d).map(([raw,label])=>({label,m:state.mappings[mapKey(d,raw)]})).filter(x=>x.m):[{m:state.mappings[mapKey(d)]}].filter(x=>x.m);
 for(const {label,m}of mappings)meta.append(node('span',{},`Learn CH${m.channel+1} CC${m.cc}${label?' · '+label:''}`));
 tile.append(meta);pageTiles.push(tile);
 }
 layoutTiles(pageTiles);
 $('extraActions').replaceChildren();   // (RH16: Load selected wave removed: FZED has no preset waves)
 if(state.group==='fx'){
  const raw=state.values['cc:112']??0,variant=fxVariant(raw),selected=profile.controls.find(d=>d.group==='fx'&&d.variant===variant&&d.slot===0),effectName=selected?.values[raw]??'';
  for(const code of [100,101]){const d=profile.controls.find(c=>c.group==='fx'&&c.variant===variant&&c.code===code);if(!d)continue;const [commandRaw,label]=actionOptions(d)[0],command=button(label,'play',()=>action(d,commandRaw,label));const learn=button('','radio',()=>{learning=mapKey(d,commandRaw);document.querySelectorAll('.learn').forEach(x=>x.classList.remove('learning'));learn.classList.add('learning');status(`MIDI Learn · move a control for ${label}`);},`Learn ${label}`);learn.className='learn';$('extraActions').append(command,learn);}
  if(['FILTER','POCKEY2','TAPEHACK > POCKEY2'].includes(effectName))$('extraActions').append(node('p',{class:'fx-mode-note'},effectName==='FILTER'?'Filter is render-only (RH28b): Live FX is refused with RENDER ONLY.':effectName==='POCKEY2'?'Pockey2 runs as a Render effect.':'Live processing runs the TapeHack stage only; bits and DeFreq take effect on Render.'));
 }
 $('diagram').hidden=!['adsr','envelope'].includes(state.group);updateControls();icons();
}
function drawEnvelope(){if($('diagram').hidden)return;const c=$('envelopeCanvas');const ctx=c.getContext('2d');ctx.clearRect(0,0,c.width,c.height);if(state.group==='envelope'){ctx.fillStyle='rgba(24,36,94,.13)';ctx.fillRect(24+(state.variants.envelope-1)*105,12,105,78);}ctx.strokeStyle='rgba(24,36,94,.3)';ctx.lineWidth=1;for(let i=0;i<9;i++){ctx.beginPath();ctx.moveTo(24+i*105,12);ctx.lineTo(24+i*105,90);ctx.stroke();}
 for(const [kind,color] of [[0,'#18245e'],[1,'#3d5aa8']]){ctx.strokeStyle=color;ctx.lineWidth=2;ctx.beginPath();ctx.moveTo(24,88);
  if(state.group==='adsr'){
   const base=kind?82:78,values=[0,1,2,3].map(i=>state.values['cc:'+(base+i)]);
   if(values.some(v=>v!==undefined)){const a=30+(values[0]??0),dec=30+(values[1]??0),r=30+(values[3]??0),scale=840/(a+dec+r+100),s=88-(values[2]??0)*.55;ctx.lineTo(24+a*scale,18);ctx.lineTo(24+(a+dec)*scale,s);ctx.lineTo(24+(a+dec+100)*scale,s);ctx.lineTo(864,88);}
  }else for(let s=1;s<=8;s++){const d=profile.controls.find(d=>d.group==='envelope'&&d.variant===s&&d.slot===(kind?3:1));const v=state.values[key(d)];ctx.lineTo(24+s*105,88-(v??0)*.55);}
  ctx.stroke();}ctx.fillStyle='#18245e';ctx.font='11px "FZED LCD", monospace';ctx.fillText(state.group==='adsr'?'DCA / DCF · local ADSR schematic':'DCA / DCF · local stage levels',32,18);
}
// ---- User presets: the Gills USER_FZ.BIN bank (GLUSER01, 100 slots of 544 bytes). Slot: name (12), device 4, used,
// known / total counts, values[256] (CC 0-127, then parameter 0-127 at 128+; FFh = not set), raw pot positions[256], and
// (FZED / Gills Core 109) STRETCH and per-slice values at bytes 530-541: 'S' then the PERF controls in EXT order.
const BANK_SIZE=54416,SLOT=544,EXT=[0,1,2,3,4,5,6,7,8,10,9];  // Gills STRETCH-view keys; on / off last, so it builds once
const BANK_STORE='fzed-user-bank-v1';
function emptyBank(){const b=new Uint8Array(BANK_SIZE);b.set([...'GLUSER01'].map(c=>c.charCodeAt(0)),0);b[8]=4;b[10]=100;b[12]=SLOT&255;b[13]=SLOT>>8;return b;}
function parseUserBank(bytes){
 if(!(bytes instanceof Uint8Array)||bytes.length!==BANK_SIZE)throw Error('Expected a 54,416-byte USER_FZ.BIN');
 const view=new DataView(bytes.buffer,bytes.byteOffset,bytes.byteLength);
 if(String.fromCharCode(...bytes.subarray(0,8))!=='GLUSER01'||view.getUint16(8,true)!==4||view.getUint16(10,true)!==100||view.getUint16(12,true)!==SLOT)throw Error('Invalid FZ user-bank header');
 const presets=[];
 for(let i=0;i<100;i++){
  const start=16+i*SLOT,used=bytes[start+13];if(used===0)continue;
  if(used!==1||bytes[start+12]!==4)throw Error('Invalid preset device / used flag at slot '+(i+1));
  const nameBytes=bytes.subarray(start,start+12);if([...nameBytes].some(v=>v<32||v>126))throw Error('Invalid preset name');
  const values=[...bytes.subarray(start+18,start+274)],raws=[...bytes.subarray(start+274,start+530)];
  if([...values,...raws].some(v=>v>127&&v!==255))throw Error('Invalid preset value');
  const known=view.getUint16(start+14,true),total=view.getUint16(start+16,true);if(known>256||total>256||known>total)throw Error('Invalid preset parameter count');
  const ext=bytes[start+530]===0x53?[...bytes.subarray(start+531,start+531+EXT.length)].map(v=>v>127?255:v):EXT.map(()=>255);
  presets.push({slot:i+1,name:String.fromCharCode(...nameBytes).trim(),known,total,values,raws,ext});
 }
 return {bytes:new Uint8Array(bytes),presets};
}
const bankExcluded=new Set([9,10,11,14,15,16,98,100,101,106,107,108,109,111,118,120,121,122,123,124,125,126,127,135]);
const safeBankCC=new Set(profile.controls.filter(d=>d.code<128&&!isAction(d)&&!bankExcluded.has(d.code)).map(d=>d.code));
const muxControl=k=>k>=6&&k<=8?k+10:k;  // Gills STRETCH-view key -> PERF control number
function bankEntries(preset){
 const entries=[];
 if(preset.values[248]!==255)entries.push({index:248,value:preset.values[248],packets:[[10,120],[11,preset.values[248]]]});
 for(let k=0;k<256;k++){
  const value=preset.values[k];if(value===255||k===248||bankExcluded.has(k))continue;
  if(k<128){if(safeBankCC.has(k))entries.push({index:k,value,packets:[[k,value]]});}
  else{const id=k-128;if((id<=87&&id!==7)||(id>=90&&id<120))entries.push({index:k,value,packets:[[10,id],[11,value]]});}
 }
 EXT.forEach((k,j)=>{const value=preset.ext?.[j];if(value!==undefined&&value!==255)entries.push({index:'ext:'+k,ext:k,value,packets:mux(muxControl(k),value)});});
 return entries;
}
// where a control lives in a preset slot (null = not stored, as on the Gills: commands, capture, bank actions)
function presetIndex(d){
 if(d.synthetic||isAction(d)||d.group==='capture'||d.group==='capture2')return null;
 const s=d.sequence;
 if(s.length===1&&s[0][1]===null){const cc=s[0][0];return bankExcluded.has(cc)?null:{i:cc};}
 if(s.length===2&&s[0][0]===10&&s[1][0]===11&&s[1][1]===null){const id=s[0][1];return bankExcluded.has(128+id)||id===88||id===89||id>=120?null:{i:128+id};}
 if(s.length===4&&s[0][1]===88&&d.code>=1536&&d.code<1552){const j=EXT.indexOf(d.code-1536);return j<0?null:{x:j};}
 return null;
}
function presetPages(preset){  // the pages that hold every one of the preset's settings (empty for a whole-voice preset)
 let pages=null;
 let matrixOnly=false;
 for(const e of bankEntries(preset)){if(e.index===248)continue;const here=new Set(descriptorsFor(e,preset).map(descriptorPage));
  if(here.has('matrix')){matrixOnly=true;continue;}  // a matrix route that goes with a page's preset (a pattern's route, say)
  pages=pages===null?here:new Set([...pages].filter(p=>here.has(p)));}
 return pages??new Set(matrixOnly?['matrix']:[]);
}
function descriptorsFor(e,preset){
 if(e.ext!==undefined)return profile.controls.filter(d=>d.code===1536+e.ext&&!d.synthetic);
 const fx=fxVariant(preset.values[112]!==255?preset.values[112]:(state.values['cc:112']??0));
 if(typeof e.index==='number'&&e.index<128)return profile.controls.filter(d=>d.code===e.index&&d.sequence.length===1&&!['capture','capture2'].includes(d.group)&&(d.group!=='fx'||d.variant===fx));
 return profile.controls.filter(d=>d.sequence.length===2&&d.sequence[0][0]===10&&d.sequence[0][1]===e.index-128);
}
function openUserPreset(preset,localOnly=true){
 const entries=bankEntries(preset);   // opening sends nothing, so output stays as it was
 if(entries.some(e=>e.index===248&&e.value>=64)){
  for(let id=90;id<120;id++)state.values['param:'+id]=id<100||id>=110?0:64;
  state.values['param:1']=0;state.values['param:2']=0;
 }
 const effect=entries.find(e=>e.index===112)?.value;
 if(effect!==undefined)state.variants.fx=fxVariant(effect);
 for(const e of entries){
  if(e.index===248)continue;
  for(const descriptor of descriptorsFor(e,preset)){const preferred=typeof e.index==='number'?preset.raws[e.index]:e.value;const raw=preferred<=127&&descriptor.wireValues[preferred]===e.value?preferred:descriptor.wireValues.indexOf(e.value);if(raw>=0)state.values[key(descriptor)]=raw;}
 }
 save();render();status(preset.name+(localOnly?' · opened in the editor only · press Send to put it on the FZ':' · preset queued'));
}
async function sendUserPreset(preset){
 if(!armed||!output()){status('Enable output before sending a preset');return;}
 const entries=bankEntries(preset);
 if(await confirmAction('Send '+preset.name+'?', 'Apply '+entries.length+' stored settings to the current FZ voice'+(entries.some(e=>e.index===248)?'. This may clear its mod matrix':'')+'. No sample replacement, recording, render, voice INIT or bank commands are sent.')){
  if(!armed||!output()){status('Preset cancelled · output unavailable');return;}
  cancelQueue();openUserPreset(preset,false);for(const entry of entries)enqueue(entry.packets,preset.name+' · '+entry.index,null,20);
 }
}
function storeBank(){try{localStorage.setItem(BANK_STORE,btoa(String.fromCharCode(...userBank.bytes)));}catch{status('Bank kept for this session only (browser storage unavailable)');}}
function setBank(bytes,message){userBank=parseUserBank(bytes);storeBank();render();if(message)status(message);}
function downloadBank(){if(!userBank)return;const blob=new Blob([userBank.bytes],{type:'application/octet-stream'}),url=URL.createObjectURL(blob);node('a',{href:url,download:'USER_FZ.BIN'}).click();setTimeout(()=>URL.revokeObjectURL(url),1000);}
const PATTERN_CODES=new Set([264,265,343]);
function scopeChoices(){
 const here=state.group,label=groups.find(g=>g[0]===here)?.[1]??here,list=[['all','Whole voice (every page)']];
 if(here!=='user'&&here!=='bank'&&here!=='capture'&&here!=='record')list.unshift(['page','This page: '+label]);
 if(here==='chop')list.splice(1,0,['pattern','Pattern only']);
 return list;
}
function presetSlotBytes(name,scope){  // the current settings, as a slot (or null if nothing is set)
 const slot=new Uint8Array(SLOT);slot.fill(32,0,12);slot.fill(255,18,530);let known=0,ext=false;
 const fx=state.values['cc:112']===undefined?null:fxVariant(state.values['cc:112']);
 for(const d of profile.controls){
  const where=presetIndex(d);if(!where)continue;
  if(d.group==='fx'&&d.code!==112&&d.variant!==fx)continue;
  if(scope==='pattern'&&!PATTERN_CODES.has(d.code))continue;
  if(scope==='page'&&descriptorPage(d)!==state.group)continue;
  const raw=state.values[key(d)];if(raw===undefined)continue;
  if(where.x!==undefined){if(!ext){slot.fill(255,531,531+EXT.length);slot[530]=0x53;ext=true;}slot[531+where.x]=d.wireValues[raw];continue;}
  if(slot[18+where.i]===255)known++;slot[18+where.i]=d.wireValues[raw];slot[274+where.i]=raw;
 }
 if(!ext)slot.fill(0,530,SLOT);
 if(!known&&!ext)return null;
 const clean=(name.toUpperCase().replace(/[^\x20-\x7e]/g,'').slice(0,12)||'USER').padEnd(12,' ');
 for(let i=0;i<12;i++)slot[i]=clean.charCodeAt(i);
 slot[12]=4;slot[13]=1;slot[14]=known&255;slot[15]=known>>8;slot[16]=known&255;slot[17]=known>>8;
 return slot;
}
function writeSlot(n,slotBytes){const b=new Uint8Array(userBank?.bytes??emptyBank());b.set(slotBytes??new Uint8Array(SLOT),16+(n-1)*SLOT);return b;}
function presetDialog(title,{name='',slot=null,scope=null}={}){
 const dlg=$('presetDialog');if(dlg.open)return Promise.resolve(null);
 $('presetTitle').textContent=title;$('presetName').value=name;
 const slots=$('presetSlot');slots.replaceChildren();const used=new Map((userBank?.presets??[]).map(p=>[p.slot,p.name]));
 let first=null;for(let i=1;i<=100;i++){if(first===null&&!used.has(i))first=i;slots.append(node('option',{value:i},String(i).padStart(3,'0')+' · '+(used.get(i)??'empty')));}
 slots.value=String(slot??first??1);$('presetSlotRow').hidden=slot!==null&&scope===null;
 const scopes=$('presetScope');scopes.replaceChildren();for(const [v,t]of scopeChoices())scopes.append(node('option',{value:v},t));
 $('presetScopeRow').hidden=scope===false;if(scope)scopes.value=scope;
 dlg.showModal();
 return new Promise(resolve=>{dlg.onclose=()=>{dlg.onclose=null;resolve(dlg.returnValue==='save'?{name:$('presetName').value,slot:Number(slots.value),scope:scopes.value}:null);dlg.returnValue='';};});
}
async function savePreset(defaultScope){
 const r=await presetDialog('Save as preset',{scope:defaultScope??(scopeChoices()[0][0])});if(!r)return;
 const bytes=presetSlotBytes(r.name,r.scope);if(!bytes){status('Nothing to save: no values set'+(r.scope==='all'?'':' on this page'));return;}
 const old=userBank?.presets.find(p=>p.slot===r.slot);
 if(old&&!await confirmAction('Replace '+old.name+'?','Slot '+r.slot+' already holds '+old.name+'.'))return;
 setBank(writeSlot(r.slot,bytes),'Saved '+r.name.toUpperCase().slice(0,12)+' in slot '+r.slot+' · download USER_FZ.BIN to keep it');
}
async function renamePreset(preset){
 const r=await presetDialog('Rename preset',{name:preset.name,slot:preset.slot,scope:false});if(!r)return;
 const b=new Uint8Array(userBank.bytes),start=16+(preset.slot-1)*SLOT,clean=(r.name.toUpperCase().replace(/[^\x20-\x7e]/g,'').slice(0,12)||'USER').padEnd(12,' ');
 for(let i=0;i<12;i++)b[start+i]=clean.charCodeAt(i);setBank(b,'Renamed to '+clean.trim());
}
async function deletePreset(preset){if(await confirmAction('Delete '+preset.name+'?','Slot '+preset.slot+' becomes empty in the editor’s bank. Download USER_FZ.BIN to keep the change in a file.'))setBank(writeSlot(preset.slot,null),'Deleted '+preset.name);}
function presetTag(preset){const pages=[...presetPages(preset)];if(!pages.length)return bankEntries(preset).length?'Whole voice':'Empty';return pages.map(p=>groups.find(x=>x[0]===p)?.[1]??p).join(' / ');}
function pagePresets(group){if(!userBank)return [];return userBank.presets.filter(p=>presetPages(p).has(group));}
function presetBar(){  // on every editing page: this page's presets and Save as preset
 const bar=node('div',{class:'preset-bar'}),list=pagePresets(state.group);
 bar.append(node('span',{class:'preset-bar-label'},'Presets'));
 if(list.length){const sel=node('select',{'aria-label':'Presets for this page'});sel.append(node('option',{value:''},list.length+' for this page…'));for(const p of list)sel.append(node('option',{value:p.slot},p.name));
  const open=button('Open','folder-open',()=>{const p=list.find(x=>x.slot===Number(sel.value));if(p)openUserPreset(p);else status('Choose a preset first');});
  const send=button('Send','send',()=>{const p=list.find(x=>x.slot===Number(sel.value));if(p)sendUserPreset(p);else status('Choose a preset first');});
  bar.append(sel,open,send);}
 else bar.append(node('span',{class:'preset-bar-empty'},'none for this page yet'));
 bar.append(button('Save as preset…','save',()=>savePreset()));
 return bar;
}
function renderUserBank(){
 $('diagram').hidden=true;$('controls').replaceChildren();$('extraActions').replaceChildren();
 const file=node('input',{type:'file',accept:'.bin,application/octet-stream',hidden:true,id:'bankFile'});
 file.onchange=async()=>{try{const source=file.files[0];if(!source)return;if(source.size!==BANK_SIZE)throw Error('Invalid bank size');const next=new Uint8Array(await source.arrayBuffer());parseUserBank(next);setBank(next,'User bank opened · nothing sent');}catch(e){status('Bank refused: '+e.message);}finally{file.value='';}};
 $('subviews').append(button('Save current voice as preset…','save',()=>savePreset('all')),button('Open USER_FZ.BIN','folder-open',()=>file.click()),button('Download USER_FZ.BIN','download',downloadBank),
  button('Bundled bank','rotate-ccw',async()=>{if(await confirmAction('Load the bundled bank?','Replaces the editor’s bank with the bank that comes with FZED. Download USER_FZ.BIN first to keep the current one.'))setBank(bundledBank(),'Bundled bank loaded');}),
  button('New empty bank','file-plus',async()=>{if(await confirmAction('Start an empty bank?','Replaces the editor’s bank with 100 empty slots. Download the current one first if you want to keep it.'))setBank(emptyBank(),'Empty bank');}),file);
 if(!userBank){$('controls').append(node('p',{},'No user bank'));return;}
 $('subviews').append(node('span',{class:'bank-summary'},userBank.presets.length+' presets / 100 slots · this bank lives in the browser until you download it'));
 for(const preset of userBank.presets){
  const tile=node('article',{class:'control preset'});
  const ext=preset.ext?.some(v=>v!==255)?' · stretch':'';
  tile.append(node('h3',{},String(preset.slot).padStart(3,'0')+' / '+preset.name),node('output',{},presetTag(preset)+' · '+(preset.known+(preset.ext?.filter(v=>v!==255).length??0))+' settings'+ext));
  const row=node('div',{class:'preset-actions'});
  row.append(button('Open','folder-open',()=>openUserPreset(preset)),button('Send','send',()=>sendUserPreset(preset)),button('Rename','pencil',()=>renamePreset(preset)),button('Delete','trash-2',()=>deletePreset(preset)));
  tile.append(row);$('controls').append(tile);
 }
}
function bundledBank(){return window.FZ_USER_BANK?Uint8Array.from(atob(window.FZ_USER_BANK.base64),ch=>ch.charCodeAt(0)):emptyBank();}
function fillPorts(){const oldIn=$('inputPort').value,oldOut=$('outputPort').value;for(const [id,ports]of [['inputPort',access.inputs],['outputPort',access.outputs]]){const select=$(id);select.replaceChildren(node('option',{value:''},'None'));if(id==='inputPort')select.append(node('option',{value:'*'},'All inputs'));for(const port of ports.values())if(port.state!=='disconnected')select.append(node('option',{value:port.id},port.name||port.id));}if(access.inputs.has(oldIn)||oldIn==='*')$('inputPort').value=oldIn;if(access.outputs.has(oldOut))$('outputPort').value=oldOut;for(const input of access.inputs.values()){input.onmidimessage=event=>incoming(input,event.data);midiSeen.add(input);}}
// ---- RH33 FAST MIDI SEND: FZED 45 makes the FZ send its edit voice as FZED System Exclusive (F0 7D 46 5A t ...):
// 1 header (version, 21-bit word count, the voice record packed), 2 data (14-bit number, 49 words packed), 3 end (count,
// 0 done / 1 cancelled). Packed: 7 bytes as 8, the first holding their top bits. Checksum: the bytes after the type,
// before it, & 7Fh. The words are the voice's memory area (record +0 .. +4): start / end / loops are against record +0.
const FZ_RATES=[36000,18000,9000,4500];
const dump={on:false,timer:null};
function fzUnpack(d){const out=[];for(let k=0;k<d.length;k+=8){const top=d[k];for(let i=1;i<8&&k+i<d.length;i++)out.push(d[k+i]|((top>>(i-1))&1)<<7);}return out;}
function fzDumpParse(m){  // one complete message -> {type,...} or {error}
 if(m.length<7||m[m.length-1]!==0xf7)return{error:'incomplete message'};
 const t=m[4],body=Array.from(m.slice(5,m.length-2)),ck=m[m.length-2];
 if(t===3)return{type:3,count:m[5]|m[6]<<7,cancelled:m[7]===1};
 if((body.reduce((a,b)=>a+b,0)&0x7f)!==ck)return{error:'checksum',type:t};
 if(t===1){const rec=fzUnpack(body.slice(4)).slice(0,0xc0);return{type:1,version:body[0],words:body[1]|body[2]<<7|body[3]<<14,rec};}
 if(t===2){const u=fzUnpack(body.slice(2)),w=[];for(let i=0;i+1<98;i+=2){let v=u[i]|u[i+1]<<8;if(v>32767)v-=65536;w.push(v);}return{type:2,q:body[0]|body[1]<<7,w};}
 return{error:'unknown type '+t};
}
const fzDword=(r,o)=>(r[o]|r[o+1]<<8|r[o+2]<<16|r[o+3]<<24)&0x1fffff;
function fzVoiceInfo(rec,n){const a0=fzDword(rec,0);let s=fzDword(rec,8)-a0,e=fzDword(rec,12)-a0;if(s<0||s>=n)s=0;if(e<s||e>=n)e=n-1;
 const name=String.fromCharCode(...rec.slice(0xb2,0xbe)).replace(/[^\x20-\x7e]/g,' ').trim()||'FZ VOICE';
 return{start:s,end:e,rate:FZ_RATES[rec[0xb1]&3],key:rec[0xb0],name};}
function fzWav(words,rate){const n=words.length,b=new ArrayBuffer(44+n*2),v=new DataView(b);const t=(o,s)=>{for(let i=0;i<4;i++)v.setUint8(o+i,s.charCodeAt(i));};
 t(0,'RIFF');v.setUint32(4,36+n*2,true);t(8,'WAVE');t(12,'fmt ');v.setUint32(16,16,true);v.setUint16(20,1,true);v.setUint16(22,1,true);v.setUint32(24,rate,true);v.setUint32(28,rate*2,true);v.setUint16(32,2,true);v.setUint16(34,16,true);t(36,'data');v.setUint32(40,n*2,true);
 for(let i=0;i<n;i++)v.setInt16(44+i*2,words[i],true);return new Blob([b],{type:'audio/wav'});}
function fzVoiceFile(rec,words){const b=new ArrayBuffer(8+0xc0+4+words.length*2),v=new DataView(b),u=new Uint8Array(b);u.set([...'FZEDVOX1'].map(c=>c.charCodeAt(0)),0);u.set(rec,8);v.setUint32(8+0xc0,words.length,true);for(let i=0;i<words.length;i++)v.setInt16(12+0xc0+i*2,words[i],true);return new Blob([b],{type:'application/octet-stream'});}
function fzSave(blob,name){const url=URL.createObjectURL(blob);node('a',{href:url,download:name}).click();setTimeout(()=>URL.revokeObjectURL(url),1000);}
function dumpShow(text,progress=null,actions=[]){const box=$('dumpInfo');if(!box)return;box.hidden=false;box.replaceChildren(node('span',{},text));if(progress!==null){const p=node('progress',{max:'1'});p.value=progress;box.append(p);}if(actions.length){const row=node('div',{class:'dump-actions'});row.append(...actions);box.append(row);}icons();}
function dumpWatch(ms,text){clearTimeout(dump.timer);dump.timer=setTimeout(()=>{if(dump.on){dump.on=false;if(dump.cb){const cb=dump.cb;dump.cb=null;cb.fail(Error(text));}dumpShow(text,null,dump.diag?[dumpDiagButton()]:[]);status(text);}},ms);}
// RH34b: a record of what arrived during a Get voice, to save as a text file (which messages were damaged, how, and what
// else came in on that input meanwhile)
function hex(a,max=400){return Array.from(a.slice(0,max),b=>b.toString(16).padStart(2,'0')).join(' ')+(a.length>max?` … (${a.length} bytes)`:'');}
function dumpDiagIn(data){const d=dump.diag,t=performance.now()-d.t0;d.events++;
 if(data[0]===0xf0&&data[1]===0x7d&&data[2]===0x46&&data[3]===0x5a){const r=fzDumpParse(data),k=r.error?`${r.error} (type ${data[4]}, ${data.length} bytes)`:`type ${r.type} ok, ${data.length} bytes`;d.kinds[k]=(d.kinds[k]||0)+1;d.lens[data.length]=(d.lens[data.length]||0)+1;
  if(r.type===2&&!r.error){if(d.lastQ!==null&&r.q!==d.lastQ+1&&d.gaps.length<40)d.gaps.push(`${t.toFixed(0)} ms: after ${d.lastQ} came ${r.q}`);d.lastQ=r.q;d.good++;}
  if(r.error&&d.bad.length<12){d.bad.push(`${t.toFixed(0)} ms, ${r.error}, ${data.length} bytes (a good data message is 121): ${hex(data)}`);}
  if(r.error&&d.bad.length>=12)d.moreBad++;}
 else{const k=data[0]===0xf0?`other System Exclusive (${data.length} bytes): ${hex(data,24)}`:`status ${data[0].toString(16)}`;d.other[k]=(d.other[k]||0)+1;}}
function dumpDiagText(){const d=dump.diag;if(!d)return'';const L=[`FZED Get voice diagnostic · ${new Date().toISOString()}`,`input: ${$('inputPort').selectedOptions[0]?.textContent||'?'}`,`MIDI events on that input during the receive: ${d.events}`,`header: ${dump.n?dump.n+' words, '+Math.ceil(dump.n/49)+' data messages expected':'not received'}`,`data messages received intact: ${d.good}`,`repeated copies ignored (same message heard twice): ${lastFz.dups+(dump.dups||0)}`,`MIDI inputs listening: ${midiSeen.size}`,'','FZED messages by kind:',...Object.entries(d.kinds).map(([k,v])=>`  ${v} × ${k}`),'','FZED message lengths:',...Object.entries(d.lens).map(([k,v])=>`  ${k} bytes: ${v}`),'','other MIDI on that input meanwhile:',...(Object.keys(d.other).length?Object.entries(d.other).map(([k,v])=>`  ${v} × ${k}`):['  none']),'','gaps in the numbering (first 40):',...(d.gaps.length?d.gaps.map(x=>'  '+x):['  none']),'','damaged messages (first 12, bytes in hex):',...(d.bad.length?d.bad.map(x=>'  '+x):['  none']),d.moreBad?`  … and ${d.moreBad} more`:''];return L.join('\n');}
function dumpDiagButton(){return button('Save diagnostic','file-text',()=>fzSave(new Blob([dumpDiagText()],{type:'text/plain'}),'FZED_get_voice_diagnostic.txt'));}
function fzDump(m){
 if(m[4]===0x21){putReply(m[5],m[6]|m[7]<<7);return;}
 if(m[4]===5||(m[4]===3&&m[7]===2&&vtab.on)){vtabIn(m);return;}
 if(!dump.on){monitorLog([0xf0,0x7d,0x46,0x5a,m[4]]);return;}
 const r=fzDumpParse(m);
 if(r.error){dump.errors.push(r.error);dumpWatch(4000,'Receive stopped: no more data from the FZ');return;}
 if(r.type===1){Object.assign(dump,{slot:r.version>=0x40?r.version-0x3f:0,n:r.words,rec:r.rec,words:new Int16Array(r.words),next:0,lost:0,t0:performance.now(),errors:[]});monitorLog([0xf0,0x7d,0x46,0x5a,1]);dumpShow(`Receiving ${r.words} words…`,0);dumpWatch(4000,'Receive stopped: no more data from the FZ');return;}
 if(!dump.words){clearTimeout(dump.timer);dump.timer=setTimeout(()=>{if(dump.on){dump.on=false;const t='Receive stopped: no header from the FZ. Save the diagnostic and send it to me';dumpShow(t,null,[dumpDiagButton()]);status(t);}},4000);return;}
 if(r.type===2){if(r.q<dump.next){dump.dups=(dump.dups||0)+1;return;}if(r.q!==dump.next)dump.lost+=r.q-dump.next;dump.next=r.q+1;const at=r.q*49;for(let i=0;i<49&&at+i<dump.n;i++)dump.words[at+i]=r.w[i];
  const done=Math.min(1,dump.next*49/dump.n),secs=(performance.now()-dump.t0)/1000,left=done>0?secs*(1-done)/done:0;
  if(r.q%8===0)dumpShow(`Receiving ${Math.round(done*100)}% · ${Math.ceil(left)} s left`,done);dumpWatch(4000,'Receive stopped: no more data from the FZ');return;}
 if(r.type===3){clearTimeout(dump.timer);dump.on=false;monitorLog([0xf0,0x7d,0x46,0x5a,3]);
  const cb=dump.cb;dump.cb=null;
  if(r.cancelled){dumpShow('Cancelled on the FZ');status('MIDI SEND cancelled');if(cb)cb.fail(Error('cancelled on the FZ'));return;}
  const bad=dump.lost+dump.errors.length+(r.count*49<dump.n?1:0);
  if(cb){if(bad)cb.fail(Error(`${Math.max(1,dump.lost,dump.errors.length)} message(s) missing or damaged`));else{const info=fzVoiceInfo(dump.rec,dump.n);cb.ok({rec:Uint8Array.from(dump.rec),words:dump.words,slot:dump.slot,info});}return;}
  if(bad){const t=`${Math.max(1,dump.lost,dump.errors.length)} of ${Math.ceil(dump.n/49)} message(s) missing or damaged. Save the diagnostic and send it to me; the WAV below has silence where they were.`;const info=fzVoiceInfo(dump.rec,dump.n),base=(info.name.replace(/[^A-Za-z0-9_-]+/g,'_')||'FZ_VOICE')+'_GAPS';
   dumpShow(t,null,[dumpDiagButton(),button('Save WAV (with gaps)','download',()=>fzSave(fzWav(dump.words.slice(info.start,info.end+1),info.rate),base+'.wav'))]);status(t);return;}
  const info=fzVoiceInfo(dump.rec,dump.n),words=dump.words,rec=Uint8Array.from(dump.rec),secs=((performance.now()-dump.t0)/1000).toFixed(1);
  const base=info.name.replace(/[^A-Za-z0-9_-]+/g,'_')||'FZ_VOICE',trimmed=words.slice(info.start,info.end+1);
  dumpShow(`${dump.slot?'V'+String(dump.slot).padStart(2,'0')+' ':''}${info.name} · ${(trimmed.length/info.rate).toFixed(2)} s at ${info.rate/1000} kHz · received in ${secs} s`,null,[button('Save WAV','download',()=>fzSave(fzWav(trimmed,info.rate),base+'.wav')),button('Save FZED voice','save',()=>fzSave(fzVoiceFile(rec,words),base+'.fzedv')),dumpDiagButton()]);
  status(`Voice received: ${info.name}`);sampleOpenVoice(rec,words,dump.slot?`V${String(dump.slot).padStart(2,'0')} from the FZ`:'received from the FZ',dump.slot);}
}
async function sysexReady(why){  // System Exclusive access, an input from the FZ and an enabled output (true when all there)
 if(!navigator.requestMIDIAccess)throw Error('Web MIDI requires a supported browser on localhost or HTTPS');
 if(!access||!access.sysexEnabled){const keepIn=$('inputPort').value,keepOut=$('outputPort').value;useAccess(await navigator.requestMIDIAccess({sysex:true}));if(keepIn)$('inputPort').value=keepIn;if(keepOut)$('outputPort').value=keepOut;}
 if(!$('inputPort').value){const t='Choose the MIDI input the FZ\'s MIDI OUT is connected to';status(t);dumpShow(t);return false;}
 if(!armed||!output()){const t='Enable MIDI output first: '+why;status(t);dumpShow(t);return false;}
 return true;
}
async function getVoice(which=0,cb=null){  // RH40: which = 1-64: that voice (FZED 47 SEND WHICH first; FZED RH40 or later), 0 the edit voice
 try{
  if(!await sysexReady('the editor asks the FZ to send')){if(cb)cb.fail(Error('MIDI not ready'));return;}
  Object.assign(dump,{on:true,cb,slot:0,words:null,errors:[],lost:0,n:0,diag:{t0:performance.now(),events:0,kinds:{},lens:{},other:{},gaps:[],bad:[],moreBad:0,good:0,lastQ:null}});
  dumpShow('Asking the FZ (FZED 45 MIDI SEND)…',0);
  enqueue([...(which>0?mux(47,which):[]),...mux(45,0),...mux(45,127)],'MIDI SEND');
  dumpWatch(4000,'No answer from the FZ: check its MIDI OUT goes to the chosen input, and that FZED is RH33 or later');
 }catch(e){status(e.message);dumpShow(e.message);if(cb)cb.fail(e);}
}
function getVoiceP(which){return new Promise((ok,fail)=>getVoice(which,{ok,fail}));}
// ---- RH34 FAST MIDI RECEIVE: the editor sends a voice to the FZ (a new voice, the first empty one): an FZED voice file
// as it was, or any sound file the browser can open (mono, resampled to the chosen FZ rate; the FZ's edit voice gives
// the other settings). F0 7D 46 5A 11 header / 12 data (35 words) / 13 end; the FZ answers each with 21 s q (0 go on,
// q = next wanted; 1 again from q; 2 no memory; 3 recording; 4 done, q = voice; 5 bad header; 6 edit voice empty).
// Two data messages ahead at most (the FZED reader drops a backlog of 200 bytes).
const put={on:false};
const PUT_ERR={2:'No memory or no empty voice on the FZ',3:'The FZ is recording: try again when it is done',5:'The FZ did not take the header: try again',6:'Sound files take their settings from a voice on the FZ, and none holds a sound yet: record or load one first'};
function fzPack(bytes){const out=[];for(let k=0;k<bytes.length;k+=7){const g=bytes.slice(k,k+7);while(g.length<7)g.push(0);out.push(g.reduce((t,b,i)=>t|((b>>7)&1)<<i,0));for(const b of g)out.push(b&0x7f);}return out;}
function fzMsg(t,body){return[0xf0,0x7d,0x46,0x5a,t,...body,body.reduce((a,b)=>a+b,0)&0x7f,0xf7];}
function putHeader(n,rec,given){const r=[...rec];while(r.length<0xc4)r.push(0);return fzMsg(0x11,[1,given===true?1:(given|0),n&0x7f,n>>7&0x7f,n>>14&0x7f,...fzPack(r)]);}
function putData(q,words,at){const b=[];for(let i=0;i<35;i++){const w=at+i<words.length?words[at+i]&0xffff:0;b.push(w&0xff,w>>8);}return fzMsg(0x12,[q&0x7f,q>>7,...fzPack(b)]);}
function putShow(extra=[]){const done=put.n?Math.min(1,put.base/put.n):0,secs=(performance.now()-put.t0)/1000,left=done>0?secs*(1-done)/done:0;dumpShow(`Sending ${put.name} to the FZ: ${Math.round(done*100)}%${done>0?` · ${Math.ceil(left)} s left`:''}`,done,[button('Cancel','x',()=>putStop('Cancelled: the FZ keeps what arrived as an unfinished voice until the next send'))]);}
function putStop(text){put.on=false;clearTimeout(put.timer);dumpShow(text);status(text);if(put.fail){const f=put.fail;put.ok=put.fail=null;f(Error(text));}}
function putSend(bytes){output()?.send(bytes);}
function putPump(){  // keep two data messages in flight
 if(!put.on||put.stage!=='data')return;
 while(put.next<put.n&&put.next<put.base+2){putSend(putData(put.next,put.words,put.next*35));put.next++;}
 if(put.base>=put.n&&put.stage==='data'){put.stage='end';putSend(fzMsg(0x13,[put.n&0x7f,put.n>>7]));}
 putArm();
}
function putArm(){clearTimeout(put.timer);put.timer=setTimeout(()=>{if(!put.on)return;if(++put.tries>8){putStop('No answer from the FZ: check both MIDI cables, and that FZED is RH34 or later');return;}
 if(put.stage==='header'){putSend(put.header);putArm();}else if(put.stage==='end'){putSend(fzMsg(0x13,[put.n&0x7f,put.n>>7]));putArm();}else{put.next=put.base;putPump();}},put.stage==='header'?6000:1500);}
function putReply(s,q){
 if(!put.on){if(bankWait.fn){const f=bankWait.fn;bankWait.fn=null;clearTimeout(bankWait.t);f(s,q);}return;}put.tries=0;
 if(s===4){put.on=false;clearTimeout(put.timer);if(put.ok){const f=put.ok;put.ok=put.fail=null;setTimeout(()=>f(q),0);}const secs=((performance.now()-put.t0)/1000).toFixed(1);dumpShow(`${put.name} is V${String(q).padStart(2,'0')} on the FZ · sent in ${secs} s`);status(`Voice sent: V${String(q).padStart(2,'0')}`);return;}
 if(PUT_ERR[s]){if(s===5&&put.stage==='header'&&put.hdrTries++<2){putSend(put.header);putArm();return;}putStop(PUT_ERR[s]);return;}
 if(put.stage==='header'){if(s===0){put.stage='data';put.t0=performance.now();putPump();putShow();}return;}
 if(s===0){if(q>put.base){put.base=q;if(put.base%16===0||put.base>=put.n)putShow();}putPump();return;}
 if(s===1){put.base=Math.max(put.base,q);put.next=put.base;if(put.stage==='end')put.stage='data';putPump();}
}
async function fzReadSound(file,rate){  // any file the browser decodes, mono, at the FZ rate
 const ctx=new OfflineAudioContext(1,1,rate),buf=await ctx.decodeAudioData(await file.arrayBuffer());
 const n=buf.length,words=new Int16Array(n);
 for(let i=0;i<n;i++){let v=0;for(let c=0;c<buf.numberOfChannels;c++)v+=buf.getChannelData(c)[i];v/=buf.numberOfChannels;words[i]=Math.max(-32768,Math.min(32767,Math.round(v*32767)));}
 return words;
}
function fzName(file){return(file.name.replace(/\.[^.]*$/,'').toUpperCase().replace(/[^A-Z0-9 \-+.]/g,' ').slice(0,12)).padEnd(12,' ');}
async function putStart({words,rec,flags,name}){  // RH36: send prepared words and record (flags: 1 record given, 2 editor's playing settings)
 try{
  if(!await sysexReady('the editor sends to the FZ'))return;
  if(!words.length){putStop('That file holds no sound');return;}
  if(words.length>=0x1fff00){putStop('Too long for the FZ');return;}
  Object.assign(put,{on:true,stage:'header',name,words,n:Math.ceil(words.length/35),base:0,next:0,tries:0,hdrTries:0,t0:performance.now()});
  put.header=putHeader(words.length,rec,flags);
  dumpShow(`Sending ${name}: waiting for the FZ…`,0);putSend(put.header);putArm();
 }catch(e){putStop('Could not send: '+e.message);}
}
async function putVoice(file,rateCode){
 try{
  if(!await sysexReady('the editor sends to the FZ'))return;
  let words,rec,given,name;
  const head=new Uint8Array(await file.slice(0,8).arrayBuffer());
  if(String.fromCharCode(...head)==='FZEDVOX1'){const b=new DataView(await file.arrayBuffer());rec=Array.from(new Uint8Array(b.buffer,8,0xc0));const n=b.getUint32(8+0xc0,true);words=new Int16Array(n);for(let i=0;i<n;i++)words[i]=b.getInt16(12+0xc0+i*2,true);given=true;name=fzVoiceInfo(rec,n).name;}
  else{const rate=FZ_RATES[rateCode];dumpShow(`Reading ${file.name}…`);words=await fzReadSound(file,rate);rec=new Array(0xc0).fill(0);rec[0xb1]=rateCode;const nm=fzName(file);for(let i=0;i<12;i++)rec[0xb2+i]=nm.charCodeAt(i);given=false;name=nm.trim()||'SOUND';}
  if(!words.length){putStop('That file holds no sound');return;}
  if(words.length>=0x1fff00){putStop('Too long for the FZ');return;}
  Object.assign(put,{on:true,stage:'header',name,words,n:Math.ceil(words.length/35),base:0,next:0,tries:0,hdrTries:0,t0:performance.now()});
  put.header=putHeader(words.length,rec,given);
  dumpShow(`Sending ${name}: waiting for the FZ…`,0);putSend(put.header);putArm();
 }catch(e){putStop('Could not send: '+e.message);}
}
function sendVoice(){  // RH36: choose a file; it opens in the sample view (play, shape, then Send to FZ)
 const pick=node('input',{type:'file',accept:'.fzedv,audio/*,.wav,.aif,.aiff,.mp3,.flac,.ogg'});
 pick.onchange=async()=>{const file=pick.files[0];if(!file)return;sampleOpenFile(file);};
 pick.click();
}
// ---- RH36 SAMPLE VIEW: play and shape a sound before it goes to the FZ, or a voice that came from it. The sound is
// kept as floats at its FZ rate (f); markers: start, end, loop start, loop end (loop 1 of the FZ's 8); edits have undo.
// A sound file goes with the editor's playing settings (whole keyboard, the root key found or chosen, loop or one-shot);
// a voice from the FZ (or an FZED voice file) keeps its own record, with these points, loop on / off, key and name.
const smp={on:false,undo:[]};
const NOTE_NAMES=['C','C#','D','D#','E','F','F#','G','G#','A','A#','B'];
const noteName=n=>NOTE_NAMES[n%12]+(Math.floor(n/12)-1);
function smpClamp(){const n=smp.f.length;smp.cuts=(smp.cuts||[]).filter(c=>c>smp.start&&c<=smp.end).sort((a,b)=>a-b);const c=(v,a,b)=>Math.max(a,Math.min(b,Math.round(v)));smp.start=c(smp.start,0,n-1);smp.end=c(smp.end,smp.start,n-1);smp.ls=c(smp.ls,smp.start,smp.end);smp.le=c(smp.le,smp.ls,smp.end);}
function smpSnap(){return{f:smp.f.slice(),start:smp.start,end:smp.end,ls:smp.ls,le:smp.le,rate:smp.rate,cuts:(smp.cuts||[]).slice(),loop:smp.loop,root:smp.root,name:smp.name};}
function smpPush(){smp.edited=true;smp.redo=[];smp.undo.push(smpSnap());if(smp.undo.length>30)smp.undo.shift();}
function smpZero(i,lo,hi){const f=smp.f;for(let r=0;r<4000;r++)for(const j of[i-r,i+r])if(j>lo&&j<=hi&&f[j-1]<0&&f[j]>=0)return j;return i;}
function smpRoot(){  // pitch (YIN) on up to 8192 words after the attack -> MIDI note, or null
 const f=smp.f,rate=FZ_RATES[smp.rate],a=Math.min(smp.end,smp.start+Math.round(rate*0.03)),N=Math.min(8192,smp.end-a);if(N<256)return null;
 const x=f.subarray(a,a+N),lo=Math.max(2,Math.floor(rate/2000)),hi=Math.min(Math.floor(N/2),Math.floor(rate/30)),W=N-hi;if(hi<=lo||W<64)return null;
 const d=new Float32Array(hi+1);for(let t=1;t<=hi;t++){let s=0;for(let i=0;i<W;i++){const v=x[i]-x[i+t];s+=v*v;}d[t]=s;}
 let run=0,best=-1;for(let t=1;t<=hi;t++){run+=d[t];const c=d[t]*t/(run||1);d[t]=c;}
 for(let t=lo;t<=hi;t++)if(d[t]<0.15){while(t+1<=hi&&d[t+1]<d[t])t++;best=t;break;}
 if(best<0)return null;let tau=best;if(best>lo&&best<hi){const a1=d[best-1],b1=d[best],c1=d[best+1],den=a1-2*b1+c1;if(den)tau=best+0.5*(a1-c1)/den;}
 const f0=rate/tau,m=69+12*Math.log2(f0/440);return m>=0&&m<=127?{note:Math.round(m),hz:f0,cents:Math.round((m-Math.round(m))*100)}:null;}
function smpView(){const n=smp.f.length;if(smp.va===undefined||smp.vb>n||smp.vb-smp.va<16){smp.va=0;smp.vb=n;}}
function smpDraw(){
 const cv=$('smpWave');if(!cv||!smp.f)return;smpView();const dpr=window.devicePixelRatio||1,w=cv.clientWidth,h=cv.clientHeight;if(!w)return;
 cv.width=Math.round(w*dpr);cv.height=Math.round(h*dpr);const g=cv.getContext('2d');g.setTransform(dpr,0,0,dpr,0,0);
 g.fillStyle='#0e1014';g.fillRect(0,0,w,h);const f=smp.f,va=smp.va,vb=smp.vb,X=i=>(i-va)/(vb-va)*w;
 if(smp.loop){g.fillStyle='rgba(120,200,255,.10)';g.fillRect(X(smp.ls),0,X(smp.le+1)-X(smp.ls),h);}
 g.strokeStyle='#262b35';g.beginPath();g.moveTo(0,h/2);g.lineTo(w,h/2);g.stroke();
 const step=(vb-va)/w;for(let x=0;x<w;x++){let mn=1,mx=-1;const a=Math.floor(va+x*step),b=Math.max(a+1,Math.floor(va+(x+1)*step));for(let i=a;i<b&&i<f.length;i++){const v=f[i];if(v<mn)mn=v;if(v>mx)mx=v;}if(mx<mn)continue;const inside=a>=smp.start&&a<=smp.end;g.fillStyle=inside?'#f2b544':'#4a4f5c';g.fillRect(x,(1-Math.min(1,mx))*h/2,1,Math.max(1,(Math.min(1,mx)-Math.max(-1,mn))*h/2));}
 g.fillStyle='rgba(0,0,0,.45)';g.fillRect(0,0,Math.max(0,X(smp.start)),h);g.fillRect(X(smp.end+1),0,w,h);
 const mk=[[smp.start,'S','#fff',0],[smp.end+1,'E','#fff',1]];if(smp.loop)mk.push([smp.ls,'L','#7cc8ff',0],[smp.le+1,'L','#7cc8ff',1]);
 for(const [i,lab,col,right] of mk){const x=X(i);if(x<-2||x>w+2)continue;g.fillStyle=col;g.fillRect(x-1,0,2,h);g.fillRect(right?x-14:x,lab==='L'?h-14:0,14,14);g.fillStyle='#111';g.font='bold 10px sans-serif';g.textAlign='center';g.fillText(lab,right?x-7:x+7,lab==='L'?h-3:11);}
 g.fillStyle='#ff6b8b';for(const c of smp.cuts||[]){const x=X(c);if(x<0||x>w)continue;for(let y=0;y<h;y+=6)g.fillRect(x,y,1,3);}
 if(smp.playAt!==undefined){const x=X(smp.playAt);g.fillStyle='#5f5';g.fillRect(x,0,1,h);}
}
function smpInfo(){
 if(!smp.f)return;const rate=FZ_RATES[smp.rate],t=i=>(i/rate).toFixed(3)+' s';
 for(const [id,v] of [['smpStart',smp.start],['smpEnd',smp.end],['smpLs',smp.ls],['smpLe',smp.le]])$(id).value=String(v);
 $('smpLs').disabled=$('smpLe').disabled=!smp.loop;
 $('smpFacts').textContent=`${smp.f.length} words · ${(smp.f.length/rate).toFixed(2)} s at ${rate/1000} kHz · plays ${t(smp.end-smp.start+1)}${smp.loop?` · loop ${t(smp.le-smp.ls+1)}`:''} · ${smp.rec?'a voice: its own settings kept':'a sound file: whole keyboard, the rest from a voice on the FZ'}`;
 $('smpRate').value=String(smp.rate);$('smpLoop').value=smp.loop?'loop':'one';$('smpName').value=smp.name;$('smpRoot').value=String(smp.root);
 $('smpUndo').disabled=!smp.undo.length;$('smpRedo').disabled=!(smp.redo||[]).length;smpRefresh();const nc=(smp.cuts||[]).length;$('smpCutInfo').textContent=nc?`${nc+1} slices, on the keys from ${noteName(batchKeys(0,nc+1,Number($('smpChopLay').value)).k[1])} (keys 1-0 play slices 1-10, - / + the next ten)`:'no cuts (Alt-click adds one)';smpDraw();}
function smpOpen(o){  // o: {f (floats at FZ rate), rate (code), name, start, end, ls, le, loop, root, rec|null, origin}
 smpStop();Object.assign(smp,{fzSlot:0,on:true,undo:[],redo:[],va:undefined,vb:undefined,edited:false,dirty:true},o);smpClamp();
 const dlg=$('sampleView');if(!dlg.open)dlg.show();$('smpTitle').textContent=`SAMPLE · ${o.origin}`;
 requestAnimationFrame(()=>{smpInfo();smpSendAsFill();icons();});}
async function sampleOpenFile(file){
 try{
  const head=new Uint8Array(await file.slice(0,8).arrayBuffer());
  if(String.fromCharCode(...head)==='FZEDVOX1'){const b=new DataView(await file.arrayBuffer());const rec=Array.from(new Uint8Array(b.buffer,8,0xc0));const n=b.getUint32(8+0xc0,true);const words=new Int16Array(n);for(let i=0;i<n;i++)words[i]=b.getInt16(12+0xc0+i*2,true);sampleOpenVoice(rec,words,file.name);return;}
  dumpShow(`Reading ${file.name}…`);
  const buf=await file.arrayBuffer(),src=await new OfflineAudioContext(1,1,44100).decodeAudioData(buf.slice(0));
  const mono=new Float32Array(src.length);for(let c=0;c<src.numberOfChannels;c++){const d=src.getChannelData(c);for(let i=0;i<src.length;i++)mono[i]+=d[i]/src.numberOfChannels;}
  smp.src={f:mono,rate:src.sampleRate};const rate=1,f=await smpResample(mono,src.sampleRate,FZ_RATES[rate]);
  $('dumpInfo').hidden=true;
  smpOpen({f,rate,name:fzName(file).trim()||'SOUND',start:0,end:f.length-1,ls:0,le:f.length-1,loop:true,root:60,rec:null,origin:file.name});
  smpFindRoot();
 }catch(e){status('Could not open: '+e.message);dumpShow('Could not open that file: '+e.message);}
}
async function smpResample(f,from,to){  // the browser's own resampler (band-limited)
 if(from===to)return f.slice();const n=Math.max(1,Math.round(f.length*to/from)),ctx=new OfflineAudioContext(1,n,to),b=ctx.createBuffer(1,f.length,from);b.copyToChannel(f,0);const s=ctx.createBufferSource();s.buffer=b;s.connect(ctx.destination);s.start();return(await ctx.startRendering()).getChannelData(0).slice();}
function sampleOpenVoice(rec,words,origin,slot=0){
 rec=Array.from(rec);const n=words.length,a0=fzDword(rec,0),off=o=>Math.max(0,Math.min(n-1,fzDword(rec,o)-a0));
 const li=rec[0x12]<8?rec[0x12]:0,f=new Float32Array(n);for(let i=0;i<n;i++)f[i]=words[i]/32768;
 delete smp.src;
  let ls=off(0x14+4*li),le=off(0x34+4*li);if(le-ls<16){ls=off(8);le=off(12);}  // RH38e: no loop on the FZ: L markers on the whole sound
 smpOpen({fzSlot:slot,f,rate:rec[0xb1]&3,name:fzVoiceInfo(rec,n).name,start:off(8),end:off(12),ls,le,loop:rec[0x12]!==8,root:rec[0xb0]&127,rec,origin});
}
function smpFindRoot(push){if(push)smpPush();const r=smpRoot();if(r){smp.root=r.note;$('smpRootInfo').textContent=`found ${noteName(r.note)} (${r.hz.toFixed(1)} Hz, ${r.cents>=0?'+':''}${r.cents} cents)`;}else{smp.root=60;$('smpRootInfo').textContent='no clear pitch (drums?): C4 used';}smpInfo();}
function smpWords(){const f=smp.f,w=new Int16Array(f.length);for(let i=0;i<f.length;i++)w[i]=Math.max(-32768,Math.min(32767,Math.round(f[i]*32768)));return w;}
function smpRecord(){  // the record to send: a voice's own (points etc. updated), or the editor's playing settings for a sound file
 const n=smp.f.length,put32=(r,o,v,keepFlags)=>{const hi=keepFlags?((r[o+2]|r[o+3]<<8)&0xffe0):0;const x=(v&0x1fffff)|hi<<16;r[o]=x&255;r[o+1]=x>>8&255;r[o+2]=x>>16&255;r[o+3]=x>>>24&255;};
 const name=(smp.name.toUpperCase().replace(/[^A-Z0-9 \-+.]/g,' ')+' '.repeat(12)).slice(0,12);
 const r=smp.rec?smp.rec.slice():new Array(0xc0).fill(0),keep=!!smp.rec;
 put32(r,0,0,keep);put32(r,4,n,keep);put32(r,8,smp.start,keep);put32(r,12,smp.end,keep);
 for(let k=0;k<8;k++){put32(r,0x14+4*k,smp.loop?smp.ls:smp.start,keep);put32(r,0x34+4*k,smp.loop?smp.le:smp.end,keep);}
 if(!keep){r[0x10]=0xd7;r[0x11]=0x01;r[0xae]=0x7f;r[0xaf]=0;}
 if(smp.loop){if(!keep||r[0x12]===8){r[0x12]=0;r[0x13]=0;}}else{r[0x12]=8;r[0x13]=8;}
 r[0xb0]=smp.root;r[0xb1]=smp.rate;for(let i=0;i<12;i++)r[0xb2+i]=name.charCodeAt(i);
 return{rec:r,flags:keep?1:2,name:name.trim()||'SOUND'};}
// RH39: playback voices: the Play button, the editor's keyboard (on screen or a MIDI keyboard on the input) while the
// sample view is open, each pitched from the root key. Any edit re-starts what is playing from where it was, so
// normalise, a rate change, moved markers ... are heard at once.
let smpCtx=null,smpSrc=null,smpRaf=0,smpBufKey=null,smpBuf=null,smpRefreshT=0;
const smpVoices=new Map();
function smpBuffer(){const rate=FZ_RATES[smp.rate];if(smpBuf&&smpBufKey===smp.f&&smpBuf.sampleRate===rate&&smpBuf.length===smp.f.length&&!smp.dirty)return smpBuf;smpBuf=smpCtx.createBuffer(1,smp.f.length,rate);smpBuf.copyToChannel(smp.f,0);smpBufKey=smp.f;smp.dirty=false;return smpBuf;}
function smpPos(v){const rate=FZ_RATES[smp.rate];let p=v.pos0+(smpCtx.currentTime-v.t0)*v.srate*v.pr;if(v.loop&&p>v.le+1){const L=v.le+1-v.ls;p=v.ls+((p-v.ls)%L);}return p*rate/v.srate;}
function smpSlices(){const b=[smp.start,...(smp.cuts||[]),smp.end+1],out=[];for(let j=0;j+1<b.length;j++)out.push([b[j],b[j+1]-1]);return out;}
function smpKeyMap(note){  // RH39: with cuts, the slice a key plays (layout as CHOP's / Batch's): {a,b,loop,orig} or null
 const sl=smpSlices(),n=sl.length,lay=Number($('smpChopLay')?.value||0);for(let i=0;i<n&&i<64;i++){const {k,loop}=batchKeys(i,n,lay);if(note<=k[0]&&note>=k[1])return{a:sl[i][0],b:sl[i][1],loop,orig:k[2],i};}return null;}
function smpVoice(id,note,vel=100,from=null,whole=false,force=false){  // RH38e: force = loop the L markers whatever PLAY says (Loop play)
 smpCtx=smpCtx||new AudioContext();if(smpCtx.state==='suspended')smpCtx.resume();const old=smpVoices.get(id);if(old){try{old.src.stop();}catch{}smpVoices.delete(id);}
 if(!smp.f||smp.end-smp.start<1)return;
 let a=smp.start,e=smp.end,loop=smp.loop||force,ls=smp.ls,le=smp.le,root=smp.root;if(le-ls<16){ls=a;le=e;}
 if(!whole&&(smp.cuts||[]).length){const m=smpKeyMap(note);if(!m)return;a=m.a;e=m.b;loop=m.loop;ls=m.a;le=m.b;root=m.orig;}
 const rate=FZ_RATES[smp.rate],b=smpBuffer(),s=smpCtx.createBufferSource(),g=smpCtx.createGain();s.buffer=b;
 const pr=Math.pow(2,(note-root)/12);s.playbackRate.value=pr;g.gain.value=Math.max(0.05,vel/127);
 let pos=from===null?a:Math.max(a,from);
 if(loop){if(pos>le)pos=ls;s.loop=true;s.loopStart=ls/rate;s.loopEnd=(le+1)/rate;s.start(0,pos/rate);}
 else{if(pos>e)return;s.start(0,pos/rate,(e+1-pos)/rate);}
 s.connect(g);g.connect(smpCtx.destination);const v={src:s,gain:g,note,vel,whole,force,t0:smpCtx.currentTime,pos0:pos,pr,srate:rate,loop,ls,le};smpVoices.set(id,v);
 s.onended=()=>{if(smpVoices.get(id)===v){smpVoices.delete(id);if(!smpVoices.size)smpTickStop();}};smpTick();}
function smpVoiceOff(id){const v=smpVoices.get(id);if(!v)return false;smpVoices.delete(id);try{v.gain.gain.setTargetAtTime(0,smpCtx.currentTime,0.015);v.src.stop(smpCtx.currentTime+0.08);}catch{}if(!smpVoices.size)smpTickStop();return true;}
function smpTick(){cancelAnimationFrame(smpRaf);const t=()=>{const v=[...smpVoices.values()][0];if(!v){smpTickStop();return;}smp.playAt=smpPos(v);smpDraw();smpRaf=requestAnimationFrame(t);};t();}
function smpTickStop(){cancelAnimationFrame(smpRaf);delete smp.playAt;smpDraw();}
function smpStop(){for(const id of[...smpVoices.keys()]){const v=smpVoices.get(id);try{v.src.stop();}catch{}}smpVoices.clear();try{smpSrc?.stop();}catch{}smpSrc=null;smpTickStop();}
function smpSendAsFill(){const sel=$('smpSendAs');if(!sel)return;sel.replaceChildren(node('option',{value:'new'},'New voice'));
 if(smp.fzSlot)sel.append(node('option',{value:String(smp.fzSlot)},`Replace V${String(smp.fzSlot).padStart(2,'0')}`));sel.value=smp.fzSlot?String(smp.fzSlot):'new';}
async function smpSend(){  // RH40: a new voice, or the new voice then takes the place of the one it came from (16h t n; FZED RH40)
 smpStop();const {rec,flags,name}=smpRecord(),as=$('smpSendAs')?.value||'new';$('sampleView').close();
 let v;try{v=await putSendVoice({words:smpWords(),rec,flags,name});}catch(e){return;}
 if(as==='new')return;const t=Number(as),vv=x=>'V'+String(x).padStart(2,'0');
 try{const [s,q]=await bankMsg(fzMsg(0x16,[t,v]));
  if(s===4){smp.fzSlot=t;dumpShow(`${name} replaced ${vv(t)} on the FZ (sent as ${vv(v)}, moved into ${vv(t)}; ${vv(v)} is empty again)`);status(`Voice replaced: ${vv(t)}`);}
  else{dumpShow(`${name} is ${vv(v)}: the FZ could not replace ${vv(t)} (status ${s}${s===3?': recording':''})`);status(`Sent as ${vv(v)}; not replaced`);}}
 catch(e){dumpShow(`${name} is ${vv(v)}; replacing ${vv(t)} needs FZED RH40 or later (no answer)`);status(`Sent as ${vv(v)}; not replaced`);}}
function smpPlayLoop(){  // RH38e: round the loop at the PLAY AT key, starting a second before its end so the join comes at once
 smpStop();if(!smp.f)return;const rate=FZ_RATES[smp.rate];let ls=smp.ls,le=smp.le;if(le-ls<16){ls=smp.start;le=smp.end;}
 smpVoice('loop',Number($('smpPlayKey').value),100,Math.max(ls,le-rate),true,true);}
function smpPlay(){smpVoice('btn',Number($('smpPlayKey').value),100,null,true);}
function smpRefresh(){  // after an edit: each playing voice again, from where it was, with the new sound and points
 clearTimeout(smpRefreshT);smpRefreshT=setTimeout(()=>{if(!smpVoices.size||!smp.f)return;smp.dirty=true;for(const [id,v] of [...smpVoices]){const p=smpPos(v);try{v.src.stop();}catch{}smpVoices.delete(id);smpVoice(id,v.note,v.vel,p,v.whole,v.force);}},25);}
function smpPlayRange(a,b){smpStop();const rate=FZ_RATES[smp.rate];smpCtx=smpCtx||new AudioContext();const buf=smpCtx.createBuffer(1,b-a+1,rate);buf.copyToChannel(smp.f.subarray(a,b+1),0);const s=smpCtx.createBufferSource();s.buffer=buf;s.connect(smpCtx.destination);s.start();smpSrc=s;s.onended=()=>{if(smpSrc===s)smpStop();};}
function smpChop(){  // cuts by transients (energy rising sharply; sensitivity 1-100) or an even grid (N slices), on rising zero crossings
 smpPush();const f=smp.f,a=smp.start,b=smp.end,rate=FZ_RATES[smp.rate],n=Math.max(1,Number($('smpChopN').value)||1),cuts=[];
 if($('smpChopMode').value==='grid'){const L=(b-a+1)/n;for(let k=1;k<n;k++)cuts.push(smpZero(Math.round(a+k*L),a,b));}
 else{const hop=Math.max(8,Math.round(rate*0.005)),gap=Math.round(rate*0.06),ratio=1.2+(100-Math.min(100,n))/100*4,e=[];for(let i=a;i+hop<=b;i+=hop){let s2=0;for(let j=i;j<i+hop;j++)s2+=f[j]*f[j];e.push(Math.sqrt(s2/hop));}
  const peak=Math.max(1e-6,...e),floor=peak*0.02;let avg=e[0]||0,last=-gap;
  for(let k=1;k<e.length;k++){const pos=a+k*hop;if(e[k]>floor&&e[k]>avg*ratio&&pos-last>=gap&&pos-a>gap/2){cuts.push(smpZero(pos-Math.round(hop/2),a,b));last=pos;}avg=avg*0.7+e[k]*0.3;}}
 smp.cuts=[...new Set(cuts)];smpClamp();smpInfo();}
function smpSlicesToBatch(){
 const bnd=[smp.start,...(smp.cuts||[]),smp.end+1],full=(smp.name.trim()||'SLICE').toUpperCase(),base=full.length<=9?full+' ':full.slice(0,10);
 const items=[];for(let j=0;j+1<bnd.length;j++){const g=smp.f.slice(bnd[j],bnd[j+1]);items.push({name:`${base}${String(j+1).padStart(2,'0')}`,src:{f:g,rate:FZ_RATES[smp.rate]}});}
 smpStop();$('sampleView').close();batchAdd(items,{rate:smp.rate,bank:full});$('batLay').value=$('smpChopLay').value;batchShow();}
// ---- RH38 BATCH: several files (picked, dropped, a folder) or a chop's slices, sent to the FZ one after another as new
// voices, then laid out as a bank as CHOP does (FZ 14h / 15h): one key each, spread, spread with loops, or last wide.
const batch={items:[],busy:false};
const bankWait={fn:null,t:0};
function batchKeys(i,n,lay){  // [high, low, original] as CHKEY (fzed.asm); and whether this one loops
 if(lay===3&&i===n-1){const o=i+48;return{k:[o+12,o-12,o],loop:true};}
 if(lay===1||lay===2){const w=Math.min(25,Math.floor(61/n)),lo=36+i*w;return{k:[lo+w-1,lo,lo+(w>>1)],loop:lay===2};}
 return{k:[36+i,36+i,36+i],loop:false};}
async function batchFiles(files){const items=[];for(const file of files){if(!/\.(wav|aif|aiff|mp3|flac|ogg|m4a|fzedv)$/i.test(file.name))continue;try{
  const head=new Uint8Array(await file.slice(0,8).arrayBuffer());
  if(String.fromCharCode(...head)==='FZEDVOX1'){const b=new DataView(await file.arrayBuffer()),rec=Array.from(new Uint8Array(b.buffer,8,0xc0)),n=b.getUint32(8+0xc0,true),f=new Float32Array(n);for(let i=0;i<n;i++)f[i]=b.getInt16(12+0xc0+i*2,true)/32768;items.push({name:fzVoiceInfo(rec,n).name,src:{f,rate:FZ_RATES[rec[0xb1]&3]}});continue;}
  const src=await new OfflineAudioContext(1,1,44100).decodeAudioData(await file.arrayBuffer()),mono=new Float32Array(src.length);for(let c=0;c<src.numberOfChannels;c++){const d=src.getChannelData(c);for(let i=0;i<src.length;i++)mono[i]+=d[i]/src.numberOfChannels;}
  items.push({name:fzName(file).trim()||'SOUND',src:{f:mono,rate:src.sampleRate}});}catch(e){status(`Could not open ${file.name}: ${e.message}`);}}
 return items.sort((a,b)=>a.name.localeCompare(b.name,undefined,{numeric:true}));}
async function batchEntries(entries){  // dropped files and folders (recursively)
 const files=[];const walk=async en=>{if(!en)return;if(en.isFile){files.push(await new Promise((r,j)=>en.file(r,j)));return;}if(en.isDirectory){const rd=en.createReader();for(;;){const list=await new Promise((r,j)=>rd.readEntries(r,j));if(!list.length)break;for(const x of list)await walk(x);}}};
 for(const en of entries)await walk(en);return files;}
function batchInit(){
 const dlg=node('dialog',{id:'batchView',class:'sample-view'});
 const row=node('div',{class:'smp-row'});
 const sel=(id,label,opts,val)=>{const l=node('label',{},label);const s=node('select',{id});for(const [v,t] of opts)s.append(node('option',{value:String(v)},t));s.value=String(val);s.onchange=batchShow;l.append(s);return l;};
 const nm=node('label',{},'BANK NAME');nm.append(node('input',{id:'batBank',maxlength:'12',value:'BATCH'}));
 const chk=(id,label,on)=>{const l=node('label',{class:'smp-check'});const c=node('input',{id,type:'checkbox'});c.checked=on;c.onchange=batchShow;l.append(c,document.createTextNode(' '+label));return l;};
 row.append(sel('batRate','RATE',[[0,'36 kHz'],[1,'18 kHz'],[2,'9 kHz'],[3,'4.5 kHz']],1),sel('batLay','LAYOUT',[[0,'One key each'],[1,'Spread'],[2,'Spread, looped'],[3,'Last wide, looped']],0),nm,chk('batMake','Make a bank',true),chk('batNorm','Normalise each',false),chk('batStrip','Strip silence',false));
 const list=node('div',{id:'batList',class:'bat-list'});const facts=node('p',{id:'batFacts',class:'smp-facts'});
 const pickF=node('input',{type:'file',multiple:'',accept:'.fzedv,audio/*,.wav,.aif,.aiff,.mp3,.flac,.ogg'});pickF.onchange=async()=>{batchAdd(await batchFiles([...pickF.files]));pickF.value='';};
 const pickD=node('input',{type:'file',webkitdirectory:'',multiple:''});pickD.onchange=async()=>{batchAdd(await batchFiles([...pickD.files]));pickD.value='';};
 const acts=node('div',{class:'dialog-actions'});
 acts.append(button('Add files','file-plus',()=>pickF.click()),button('Add folder','folder-plus',()=>pickD.click()),button('Clear','trash-2',()=>{batch.items=[];batchShow();}),button('Send all to FZ','send',()=>batchSend()),button('Close','x',()=>dlg.close()));
 dlg.append(node('h2',{},'BATCH · TO THE FZ AS A BANK'),row,facts,list,acts);document.body.append(dlg);
 // drop anywhere: files or folders go to the batch
 window.addEventListener('dragover',e=>{if([...(e.dataTransfer?.types||[])].includes('Files')){e.preventDefault();}});
 window.addEventListener('drop',async e=>{if(!e.dataTransfer?.files?.length)return;e.preventDefault();const en=[...e.dataTransfer.items||[]].map(x=>x.webkitGetAsEntry?.()).filter(Boolean);const files=en.length?await batchEntries(en):[...e.dataTransfer.files];batchAdd(await batchFiles(files));});
}
function batchAdd(items,opt={}){if(!items.length&&!batch.items.length){status('No sound files there');return;}batch.items.push(...items);const dlg=$('batchView');if(opt.rate!==undefined)$('batRate').value=String(opt.rate);if(opt.bank)$('batBank').value=opt.bank.toUpperCase().slice(0,12);if(!dlg.open)dlg.showModal();batchShow();}
function batchShow(){
 const rate=FZ_RATES[Number($('batRate').value)],lay=Number($('batLay').value),n=batch.items.length;let words=0;
 const list=$('batList');list.replaceChildren();
 batch.items.forEach((it,i)=>{const w=Math.round(it.src.f.length*rate/it.src.rate);words+=w;const k=batchKeys(i,n,lay);const row=node('div',{class:'bat-row'});
  row.append(node('span',{class:'bat-n'},String(i+1).padStart(2,'0')),node('span',{class:'bat-name'},it.name),node('span',{},`${(w/rate).toFixed(2)} s`),node('span',{},`${noteName(k.k[1])}-${noteName(k.k[0])}${k.loop?' · loop':''}`),node('span',{class:'bat-state'},it.state||''),
   button('','play',async()=>{smpCtx=smpCtx||new AudioContext();const b=smpCtx.createBuffer(1,it.src.f.length,it.src.rate);b.copyToChannel(it.src.f,0);const s=smpCtx.createBufferSource();s.buffer=b;s.connect(smpCtx.destination);s.start();}),
   button('','x',()=>{batch.items.splice(i,1);batchShow();}));list.append(row);});
 $('batFacts').textContent=n?`${n} sound(s) · ${(words*2/1024).toFixed(0)} KB at ${rate/1000} kHz${words*2>1024*1024?' · more than the FZ-1\'s 1 MB: some may not fit':''} · ${n>64?'a bank holds 64: only the first 64 go in it · ':''}about ${Math.ceil(words*2/2300)} s to send`:'Add files or a folder, drop them here, or send a chop\'s slices from the sample view.';icons();}
async function batchPrepare(it,i,n,rate,lay){
 let f=await smpResample(it.src.f,it.src.rate,FZ_RATES[rate]);
 if($('batStrip').checked){const t=Math.pow(10,-48/20);let a=0,b=f.length-1;while(a<b&&Math.abs(f[a])<t)a++;while(b>a&&Math.abs(f[b])<t)b--;f=f.slice(Math.max(0,a-8),Math.min(f.length,b+Math.round(FZ_RATES[rate]*0.02)));}
 if($('batNorm').checked){let p=0;for(const v of f)p=Math.max(p,Math.abs(v));if(p)for(let j=0;j<f.length;j++)f[j]*=0.98/p;}
 const w=new Int16Array(f.length);for(let j=0;j<f.length;j++)w[j]=Math.max(-32768,Math.min(32767,Math.round(f[j]*32768)));
 const {k,loop}=batchKeys(i,Math.min(64,n),lay),r=new Array(0xc0).fill(0),p32=(o,v)=>{r[o]=v&255;r[o+1]=v>>8&255;r[o+2]=v>>16&255;r[o+3]=0;};
 const last=w.length-1;p32(4,w.length);p32(8,0);p32(12,last);for(let j=0;j<8;j++){p32(0x14+4*j,loop?0:last);p32(0x34+4*j,last);}
 r[0x10]=0xd7;r[0x11]=1;r[0x12]=r[0x13]=loop?0:8;r[0xae]=k[0];r[0xaf]=k[1];r[0xb0]=k[2];r[0xb1]=rate;
 const name=(it.name.toUpperCase().replace(/[^A-Z0-9 \-+.]/g,' ')+' '.repeat(12)).slice(0,12);for(let j=0;j<12;j++)r[0xb2+j]=name.charCodeAt(j);
 return{words:w,rec:r,flags:2,name:name.trim(),k};}
function putSendVoice(data){return new Promise((ok,fail)=>{put.ok=ok;put.fail=fail;putStart(data);});}
function bankMsg(bytes,ms=6000){return new Promise((ok,fail)=>{bankWait.fn=(s,q)=>ok([s,q]);bankWait.t=setTimeout(()=>{bankWait.fn=null;fail(Error('no answer from the FZ'));},ms);putSend(bytes);});}
async function batchSend(){
 if(batch.busy||!batch.items.length)return;if(!await sysexReady('the editor sends to the FZ'))return;
 batch.busy=true;const rate=Number($('batRate').value),lay=Number($('batLay').value),n=batch.items.length,made=[],t0=performance.now();
 $('batchView').close();
 try{
  for(let i=0;i<n;i++){const it=batch.items[i];it.state='sending';const d=await batchPrepare(it,i,n,rate,lay);
   const v=await putSendVoice(d);it.state=`V${String(v).padStart(2,'0')}`;made.push({v,k:d.k});status(`Sent ${i+1} of ${n}: ${d.name} is V${String(v).padStart(2,'0')}`);}
  let bankTxt='';
  if($('batMake').checked&&made.length){const nm=($('batBank').value.toUpperCase().replace(/[^A-Z0-9 \-+.]/g,' ')+' '.repeat(12)).slice(0,12),use=made.slice(0,64);
   const [s,q]=await bankMsg(fzMsg(0x14,[use.length,...[...nm].map(c=>c.charCodeAt(0))]));if(s!==0)throw Error(s===2?'no empty bank on the FZ: the voices are there, but not laid out':'the FZ did not start the bank');
   for(let i0=0;i0<use.length;i0+=16){const part=use.slice(i0,i0+16),body=[i0,part.length];for(const x of part)body.push(x.v,...x.k);const [s2]=await bankMsg(fzMsg(0x15,body));if(s2!==0)throw Error('the FZ did not take the bank places');}
   bankTxt=` · bank ${q} ${nm.trim()}`;}
  const t=`${made.length} voice(s) sent in ${((performance.now()-t0)/1000).toFixed(0)} s${bankTxt}`;dumpShow(t);status(t);batch.items=[];
 }catch(e){const t=`Batch stopped: ${e.message} (${made.length} of ${n} sent; the rest stay in the batch)`;batch.items=batch.items.filter(x=>!/^V\d/.test(x.state||''));dumpShow(t);status(t);}
 finally{batch.busy=false;}}
function smpUndo(){const u=smp.undo.pop();if(!u)return;(smp.redo=smp.redo||[]).push(smpSnap());Object.assign(smp,u);smp.va=undefined;smp.dirty=true;smpClamp();smpInfo();}
function smpRedo(){const r=(smp.redo||[]).pop();if(!r)return;smp.undo.push(smpSnap());Object.assign(smp,r);smp.va=undefined;smp.dirty=true;smpClamp();smpInfo();}
function smpFx(kind){
 const f=smp.f,n=f.length,rate=FZ_RATES[smp.rate],ms=v=>Math.max(1,Math.round(v/1000*rate));smpPush();
 if(kind==='normalise'){let pk=0;for(let i=smp.start;i<=smp.end;i++)pk=Math.max(pk,Math.abs(f[i]));if(pk)for(let i=0;i<n;i++)f[i]=Math.max(-1,Math.min(1,f[i]*0.98/pk));}
 if(kind==='gain'){const g=Math.pow(10,(Number($('smpGain').value)||0)/20);for(let i=0;i<n;i++)f[i]=Math.max(-1,Math.min(1,f[i]*g));}
 if(kind==='reverse'){f.reverse();const s0=smp.start,e0=smp.end,l0=smp.ls,l1=smp.le;smp.start=n-1-e0;smp.end=n-1-s0;smp.ls=n-1-l1;smp.le=n-1-l0;}
 if(kind==='fadein'){const L=Math.min(smp.end-smp.start+1,ms(Number($('smpFade').value)||10));for(let i=0;i<L;i++)f[smp.start+i]*=i/L;}
 if(kind==='fadeout'){const L=Math.min(smp.end-smp.start+1,ms(Number($('smpFade').value)||10));for(let i=0;i<L;i++)f[smp.end-i]*=i/L;}
 if(kind==='xfade'&&smp.loop){const L=Math.min(ms(Number($('smpFade').value)||10),smp.le-smp.ls-1,smp.ls);if(L>=8)for(let i=0;i<L;i++){const t=(i+1)/L,j=smp.le-L+1+i,k=smp.ls-L+1+i;f[j]=f[j]*Math.cos(t*Math.PI/2)+f[k]*Math.sin(t*Math.PI/2);}}
 if(kind==='crop'){const a=smp.start,b=smp.end;smp.f=f.slice(a,b+1);smp.start=0;smp.end=b-a;smp.ls-=a;smp.le-=a;smp.va=undefined;}
 if(kind==='strip'){const t=Math.pow(10,(Number($('smpThresh').value)||-48)/20);let a=0,b=n-1;while(a<n&&Math.abs(f[a])<t)a++;while(b>a&&Math.abs(f[b])<t)b--;if(a<n){a=Math.max(0,a-Math.round(0.002*rate));b=Math.min(n-1,b+Math.round(0.02*rate));const L=Math.min(Math.round(0.003*rate),b-a);for(let i=0;i<L;i++)f[b-i]*=i/L;smp.f=f.slice(a,b+1);smp.ls=Math.max(0,smp.ls-a);smp.le=Math.min(b-a,smp.le-a);smp.start=0;smp.end=b-a;smp.va=undefined;}}
 if(kind==='snap'){const m=smp.f.length-1;smp.start=smpZero(smp.start,0,m);smp.end=smpZero(smp.end+1,1,m)-1;if(smp.loop){smp.ls=smpZero(smp.ls,0,m);smp.le=smpZero(smp.le+1,1,m)-1;}}
 smp.dirty=true;smpClamp();smpInfo();}
async function smpSetRate(code){
 if(code===smp.rate)return;const fresh=smp.src&&!smp.rec&&!smp.edited;smpPush();const from=FZ_RATES[smp.rate],to=FZ_RATES[code],k=to/from;
 if(fresh){smp.f=await smpResample(smp.src.f,smp.src.rate,to);}else smp.f=await smpResample(smp.f,from,to);
 for(const key of['start','end','ls','le'])smp[key]=Math.round(smp[key]*k);smp.rate=code;smp.va=undefined;smpClamp();smpInfo();}
function sampleViewInit(){
 const dlg=node('dialog',{id:'sampleView',class:'sample-view'});
 const num=(id,label)=>{const l=node('label',{},label);const i=node('input',{id,type:'number',min:'0',step:'1'});i.onchange=()=>{smpPush();const map={smpStart:'start',smpEnd:'end',smpLs:'ls',smpLe:'le'};smp[map[id]]=Number(i.value)||0;smpClamp();smpInfo();};l.append(i);return l;};
 const sel=(id,label,opts,on)=>{const l=node('label',{},label);const s=node('select',{id});for(const [v,t] of opts)s.append(node('option',{value:String(v)},t));s.onchange=()=>on(s.value);l.append(s);return l;};
 const head=node('h2',{id:'smpTitle'},'SAMPLE');
 const cv=node('canvas',{id:'smpWave',class:'smp-wave'});
 const facts=node('p',{id:'smpFacts',class:'smp-facts'});
 const row1=node('div',{class:'smp-row'});
 const name=node('label',{},'NAME');const ni=node('input',{id:'smpName',maxlength:'12'});ni.oninput=()=>{smp.name=ni.value.toUpperCase();};name.append(ni);
 row1.append(name,sel('smpRate','RATE',[[0,'36 kHz'],[1,'18 kHz'],[2,'9 kHz'],[3,'4.5 kHz']],v=>smpSetRate(Number(v))),sel('smpLoop','PLAY',[['loop','Loop'],['one','One-shot']],v=>{smpPush();smp.loop=v==='loop';smpInfo();}));
 const rootL=node('label',{},'ROOT KEY');const rs=node('select',{id:'smpRoot'});for(let k=0;k<128;k++)rs.append(node('option',{value:String(k)},`${noteName(k)} (${k})`));rs.onchange=()=>{smpPush();smp.root=Number(rs.value);smpInfo();};rootL.append(rs);
 row1.append(rootL,button('Find','search',()=>smpFindRoot(true)),node('span',{id:'smpRootInfo',class:'smp-note'},''));
 const row2=node('div',{class:'smp-row'});row2.append(num('smpStart','START'),num('smpEnd','END'),num('smpLs','LOOP START'),num('smpLe','LOOP END'),button('Snap to zero','magnet',()=>smpFx('snap')),button('Fit','maximize',()=>{smp.va=undefined;smpDraw();}));
 const row3=node('div',{class:'smp-row'});
 const pk=node('label',{},'PLAY AT');const pks=node('select',{id:'smpPlayKey'});for(let k=24;k<=108;k++)pks.append(node('option',{value:String(k)},noteName(k)));pks.value='60';pk.append(pks);
 row3.append(button('Play','play',smpPlay),button('Loop play','repeat',smpPlayLoop),button('Stop','square',smpStop),pk,node('span',{class:'smp-note'},'(plays as the FZ would at that key)'));
 const row5=node('div',{class:'smp-row'});
 const cm=node('label',{},'CHOP');const cms=node('select',{id:'smpChopMode'});for(const [v,t] of [['tr','Transients'],['grid','Even grid']])cms.append(node('option',{value:v},t));cm.append(cms);
 const cn=node('label',{},'SENSITIVITY / SLICES');cn.append(node('input',{id:'smpChopN',type:'number',value:'50',min:'1',max:'100'}));
 cms.onchange=()=>{$('smpChopN').value=cms.value==='grid'?'8':'50';};
 const ck=node('label',{},'SLICES ON KEYS');const cks=node('select',{id:'smpChopLay'});for(const [v,t] of [[0,'One key each (C2 up)'],[1,'Spread'],[2,'Spread, looped'],[3,'Last wide, looped']])cks.append(node('option',{value:String(v)},t));cks.onchange=()=>smpInfo();ck.append(cks);
 row5.append(cm,cn,ck,button('Find cuts','scissors',()=>smpChop()),button('Clear cuts','x',()=>{smpPush();smp.cuts=[];smpInfo();}),node('span',{id:'smpCutInfo',class:'smp-note'},''),button('Slices to batch','layers',()=>smpSlicesToBatch()));
 const row4=node('div',{class:'smp-row'});
 const gl=node('label',{},'GAIN dB');gl.append(node('input',{id:'smpGain',type:'number',value:'3',step:'1'}));
 const fl=node('label',{},'FADE / XFADE ms');fl.append(node('input',{id:'smpFade',type:'number',value:'10',min:'1'}));
 const tl=node('label',{},'SILENCE dB');tl.append(node('input',{id:'smpThresh',type:'number',value:'-48',max:'0'}));
 row4.append(button('Normalise','volume-2',()=>smpFx('normalise')),gl,button('Gain','plus',()=>smpFx('gain')),button('Reverse','undo-2',()=>smpFx('reverse')),fl,button('Fade in','trending-up',()=>smpFx('fadein')),button('Fade out','trending-down',()=>smpFx('fadeout')),button('Loop crossfade','repeat',()=>smpFx('xfade')),button('Crop to start-end','crop',()=>smpFx('crop')),tl,button('Strip silence','scissors',()=>smpFx('strip')));
 const und=button('Undo','undo',smpUndo);und.id='smpUndo';const red=button('Redo','redo',smpRedo);red.id='smpRedo';
 dlg.addEventListener('keydown',e=>{if(!(e.metaKey||e.ctrlKey)||e.key.toLowerCase()!=='z'||/^(INPUT|SELECT)$/.test(e.target.tagName)&&e.target.type!=='number'&&e.target.tagName!=='SELECT')return;e.preventDefault();e.shiftKey?smpRedo():smpUndo();});
 const acts=node('div',{class:'dialog-actions'});
 acts.append(und,red,button('Save WAV','download',()=>{const w=smpWords();fzSave(fzWav(w.slice(smp.start,smp.end+1),FZ_RATES[smp.rate]),(smp.name.trim()||'SOUND').replace(/[^A-Za-z0-9_-]+/g,'_')+'.wav');}),
  button('Save FZED voice','save',()=>{const {rec}=smpRecord();fzSave(fzVoiceFile(rec,smpWords()),(smp.name.trim()||'SOUND').replace(/[^A-Za-z0-9_-]+/g,'_')+'.fzedv');}),
  (()=>{const l=node('label',{},'SEND AS');l.append(node('select',{id:'smpSendAs'}));return l;})(),button('Send to FZ','send',smpSend),
  button('Close','x',()=>{smpStop();dlg.close();}));
 const x=button('','x',()=>{smpStop();dlg.close();});x.className='smp-x';x.title='Close';x.setAttribute('aria-label','Close');  // RH44c: always in sight
 const body=node('div',{class:'smp-body'});body.append(cv,facts,row1,row2,row3,row4,row5);  // RH44c: the rows scroll; the title and the actions (Send to FZ, Close) stay
 dlg.append(x,head,body,acts);document.body.append(dlg);
 // markers: drag the nearest (S, E; L ones when looping); wheel zooms, shift-wheel scrolls; snaps to a rising zero crossing unless Shift
 let drag=null;const idx=e=>{const r=cv.getBoundingClientRect();return smp.va+(e.clientX-r.left)/r.width*(smp.vb-smp.va);};
 cv.oncontextmenu=e=>{if(!smp.f||!(smp.cuts||[]).length)return;e.preventDefault();const i=idx(e),px=(smp.vb-smp.va)/cv.clientWidth;let k=-1,bd=1e9;smp.cuts.forEach((c,j)=>{const d=Math.abs(c-i)/px;if(d<bd){bd=d;k=j;}});if(bd<=12){smpPush();smp.cuts.splice(k,1);smpInfo();}};
 cv.ondblclick=e=>{if(!smp.f)return;const i=idx(e),b=[smp.start,...(smp.cuts||[]),smp.end+1];for(let j=0;j+1<b.length;j++)if(i>=b[j]&&i<b[j+1]){smpPlayRange(b[j],b[j+1]-1);return;}};
 cv.onpointerdown=e=>{if(!smp.f)return;const i=idx(e),px=(smp.vb-smp.va)/cv.clientWidth;
  if(e.altKey){smpPush();smp.cuts=[...(smp.cuts||[]),smpZero(Math.round(i),0,smp.f.length-1)];smpClamp();smpInfo();return;}
  for(let j=0;j<(smp.cuts||[]).length;j++)if(Math.abs(smp.cuts[j]-i)/px<=6){smpPush();drag='cut'+j;cv.setPointerCapture(e.pointerId);return;}
  const c=[['start',smp.start],['end',smp.end+1]];if(smp.loop)c.push(['ls',smp.ls],['le',smp.le+1]);let best=null,bd=1e9;for(const [k,v] of c){const d=Math.abs(v-i)/px;if(d<bd){bd=d;best=k;}}if(bd>12)return;smpPush();drag=best;cv.setPointerCapture(e.pointerId);};
 cv.onpointermove=e=>{if(!drag)return;let i=Math.round(idx(e));if(!e.shiftKey)i=smpZero(i,0,smp.f.length-1);if(drag.startsWith('cut')){smp.cuts[Number(drag.slice(3))]=i;smpDraw();return;}smp[drag]=drag==='end'||drag==='le'?i-1:i;smpClamp();smpInfo();};
 cv.onpointerup=()=>{if(drag&&drag.startsWith('cut')){smpClamp();smpInfo();}drag=null;};
 cv.onwheel=e=>{if(!smp.f)return;e.preventDefault();smpView();const n=smp.f.length,span=smp.vb-smp.va;if(e.shiftKey){const d=Math.round(span*0.1*Math.sign(e.deltaY||e.deltaX));smp.va=Math.max(0,Math.min(n-span,smp.va+d));smp.vb=smp.va+span;}else{const c=idx(e),k=e.deltaY<0?0.8:1.25,ns=Math.max(32,Math.min(n,span*k));smp.va=Math.max(0,Math.min(n-ns,c-(c-smp.va)*ns/span));smp.vb=smp.va+ns;}smpDraw();};
 window.addEventListener('resize',()=>{if(dlg.open)smpDraw();});
 dlg.addEventListener('close',smpStop);
}
// ---- RH37 FZ VOICES: FZED 46 sends all 64 voice records (type 5: the voice number, its area's words, the record); shown
// as a table, to see what the FZ holds (and what FZED counts as a voice: mode word +10h not 0).
const vtab={on:false,rows:[]};
async function fzVoices(){
 try{if(!await sysexReady('the editor asks the FZ for its voices'))return;
  Object.assign(vtab,{on:true,rows:[]});dumpShow('Asking the FZ for its voice table (FZED 46)…',0);
  enqueue([...mux(46,0),...mux(46,127)],'VOICE TABLE');
  clearTimeout(vtab.timer);vtab.timer=setTimeout(()=>{if(vtab.on){vtab.on=false;dumpShow('No voice table from the FZ: FZED RH37 or later, both MIDI cables');}},8000);
 }catch(e){status(e.message);dumpShow(e.message);}}
function vtabIn(m){
 if(!vtab.on)return;clearTimeout(vtab.timer);vtab.timer=setTimeout(()=>{if(vtab.on){vtab.on=false;dumpShow(`Voice table stopped after ${vtab.rows.length} of 64`);}},4000);
 if(m[4]===5){const r=fzDumpParse([...m.slice(0,4),1,...m.slice(5)]);if(r.error){vtab.rows.push({v:m[5],error:r.error});}else vtab.rows.push({v:m[5],words:r.words,rec:r.rec});dumpShow(`Voice table: ${vtab.rows.length} of 64`,vtab.rows.length/64);return;}
 vtab.on=false;clearTimeout(vtab.timer);$('dumpInfo').hidden=true;vtabShow();}
function vtabRow(x){
 if(x.error)return{v:x.v+1,state:'damaged: '+x.error};const r=x.rec,d=o=>fzDword(r,o),mode=r[0x10]|r[0x11]<<8,a0=d(0);
 const name=String.fromCharCode(...r.slice(0xb2,0xbe)).replace(/[^\x20-\x7e]/g,'·');
 const state=mode===0?'empty':x.words>0?'sound':'counted, no memory';
 return{v:x.v+1,name,mode:mode.toString(16).padStart(4,'0'),loops:`${r[0x12]}/${r[0x13]}`,area:`${a0.toString(16)}-${d(4).toString(16)}`,words:x.words,play:`${d(8)-a0}..${d(12)-a0}`,keys:`${r[0xaf]}-${r[0xae]} c${r[0xb0]}`,rate:['36k','18k','9k','4.5k'][r[0xb1]&3],state};}
function vtabText(){const rows=vtab.rows.map(vtabRow);return['FZED voice table · '+new Date().toISOString(),'V  name          mode  s/e  area            words    play          keys        rate  state',...rows.map(r=>r.name===undefined?`${String(r.v).padStart(2)} ${r.state}`:`${String(r.v).padStart(2)} ${r.name.padEnd(12)}  ${r.mode}  ${r.loops.padEnd(4)} ${r.area.padEnd(15)} ${String(r.words).padStart(7)}  ${r.play.padEnd(13)} ${r.keys.padEnd(11)} ${r.rate.padEnd(5)} ${r.state}`)].join('\n');}
function vtabShow(){
 let dlg=$('voiceTable');if(!dlg){dlg=node('dialog',{id:'voiceTable',class:'sample-view'});document.body.append(dlg);}
 const rows=vtab.rows.map(vtabRow),used=rows.filter(r=>r.state==='sound').length,ghost=rows.filter(r=>r.state==='counted, no memory').length;
 const pre=node('pre',{class:'vtab'});pre.textContent=vtabText();
 // RH40: the voices that hold a sound, to tick and get (FZED 47 SEND WHICH: FZED RH40 or later)
 const list=node('div',{class:'vt-list'}),boxes=[];
 vtab.rows.forEach(x=>{const r=vtabRow(x);if(r.state!=='sound')return;const rate=FZ_RATES[x.rec[0xb1]&3];
  const cb=node('input',{type:'checkbox','data-v':String(r.v)});boxes.push(cb);const row=node('label',{class:'vt-row'});
  row.append(cb,node('span',{class:'vt-v'},'V'+String(r.v).padStart(2,'0')),node('span',{class:'vt-name'},r.name.trim()||'—'),node('span',{},`${(x.words/rate).toFixed(2)} s · ${rate/1000} kHz`));list.append(row);});
 const picked=()=>boxes.filter(b=>b.checked).map(b=>Number(b.dataset.v));
 const all=button('Select all','check-square',()=>{const on=!boxes.every(b=>b.checked);boxes.forEach(b=>b.checked=on);});
 const acts=node('div',{class:'dialog-actions'});
 acts.append(all,button('Open in sample view','audio-waveform',()=>{const v=picked();if(v.length)vtabGet(v.slice(0,1),'view');}),
  button('Save selected','download',()=>{const v=picked();if(v.length)vtabGet(v,'save');}),button('Selected to Batch','layers',()=>{const v=picked();if(v.length)vtabGet(v,'batch');}),
  button('Save as text','file-text',()=>fzSave(new Blob([vtabText()],{type:'text/plain'}),'FZED_voice_table.txt')),button('Close','x',()=>dlg.close()));
 const det=node('details',{});det.append(node('summary',{},'Full table (every slot)'),pre);
 dlg.replaceChildren(node('h2',{},'FZ VOICES'),node('p',{},`${used} voice(s) with a sound, ${ghost} counted as voices but holding no memory, ${rows.length-used-ghost} empty or damaged. Tick voices to get them (FZED RH40 or later).`),list,det,acts);
 if(!dlg.open)dlg.showModal();icons();}
async function vtabGet(list,how){  // RH40: each voice in turn over MIDI SEND; then open (one), save (a zip of .fzedv + .wav), or to Batch
 const dlg=$('voiceTable');if(dlg?.open)dlg.close();const got=[],failed=[];
 for(let i=0;i<list.length;i++){const v=list[i],vv='V'+String(v).padStart(2,'0');status(`Getting ${vv} (${i+1} of ${list.length})…`);
  try{const r=await getVoiceP(v);if(r.slot&&r.slot!==v)throw Error(`the FZ sent V${String(r.slot).padStart(2,'0')}: FZED RH40 or later is needed`);got.push({v,...r});}
  catch(e){failed.push(`${vv}: ${e.message}`);if(/RH40/.test(e.message))break;}}
 const note=failed.length?` · not got: ${failed.join('; ')}`:'';
 if(!got.length){dumpShow('Nothing received'+note);status('Nothing received');return;}
 if(how==='view'){const g=got[0];sampleOpenVoice(g.rec,g.words,`V${String(g.v).padStart(2,'0')} from the FZ`,g.v);dumpShow(`V${String(g.v).padStart(2,'0')} ${g.info.name} opened in the sample view${note}`);return;}
 if(how==='batch'){batchAdd(got.map(g=>{const t=g.words.slice(g.info.start,g.info.end+1),f=new Float32Array(t.length);for(let k=0;k<t.length;k++)f[k]=t[k]/32768;return{name:g.info.name.slice(0,12),src:{f,rate:g.info.rate}};}),{rate:got[0].rec[0xb1]&3});dumpShow(`${got.length} voice(s) in the Batch list${note}`);return;}
 const files=[];for(const g of got){const base=`V${String(g.v).padStart(2,'0')}_`+(g.info.name.replace(/[^A-Za-z0-9_-]+/g,'_')||'VOICE');
  files.push({name:base+'.fzedv',data:new Uint8Array(await fzVoiceFile(g.rec,g.words).arrayBuffer())},{name:base+'.wav',data:new Uint8Array(await fzWav(g.words.slice(g.info.start,g.info.end+1),g.info.rate).arrayBuffer())});}
 fzSave(zipStore(files),'FZED_voices.zip');dumpShow(`${got.length} voice(s) saved in FZED_voices.zip (.fzedv and .wav each)${note}`);status(`Saved ${got.length} voice(s)`);}
function zipStore(files){  // RH40: a plain (stored, uncompressed) zip
 const crcT=zipStore.t||(zipStore.t=Array.from({length:256},(_,n)=>{let c=n;for(let k=0;k<8;k++)c=c&1?0xedb88320^(c>>>1):c>>>1;return c>>>0;}));
 const crc=d=>{let c=0xffffffff;for(let i=0;i<d.length;i++)c=crcT[(c^d[i])&255]^(c>>>8);return(c^0xffffffff)>>>0;};
 const parts=[],cen=[];let off=0;const enc=new TextEncoder();
 for(const f of files){const nm=enc.encode(f.name),c=crc(f.data),h=new DataView(new ArrayBuffer(30));
  h.setUint32(0,0x04034b50,true);h.setUint16(4,20,true);h.setUint32(14,c,true);h.setUint32(18,f.data.length,true);h.setUint32(22,f.data.length,true);h.setUint16(26,nm.length,true);
  parts.push(new Uint8Array(h.buffer),nm,f.data);
  const e=new DataView(new ArrayBuffer(46));e.setUint32(0,0x02014b50,true);e.setUint16(4,20,true);e.setUint16(6,20,true);e.setUint32(16,c,true);e.setUint32(20,f.data.length,true);e.setUint32(24,f.data.length,true);e.setUint16(28,nm.length,true);e.setUint32(42,off,true);
  cen.push(new Uint8Array(e.buffer),nm);off+=30+nm.length+f.data.length;}
 const csz=cen.reduce((a,b)=>a+b.length,0),z=new DataView(new ArrayBuffer(22));z.setUint32(0,0x06054b50,true);z.setUint16(8,files.length,true);z.setUint16(10,files.length,true);z.setUint32(12,csz,true);z.setUint32(16,off,true);
 return new Blob([...parts,...cen,new Uint8Array(z.buffer)],{type:'application/zip'});}
const midiSeen=new Set();  // RH38d: every MIDI input ever given a handler, so a new connection can take the old ones off
function useAccess(a){  // RH38d: one live MIDI connection; a second one left listening doubled every incoming message
 for(const i of midiSeen)i.onmidimessage=null;midiSeen.clear();if(access&&access!==a)access.onstatechange=null;
 access=a;fillPorts();access.onstatechange=e=>{const p=e&&e.port,sel=$('outputPort').value;fillPorts();  // RH44c: a port opening (the editor's own first send, the SysEx connection) no longer locks the output; only the chosen output going does
  if(armed&&(!output()||p&&p.type==='output'&&p.id===sel&&p.state==='disconnected')){setArmed(false);status('MIDI output disconnected · output locked');}};}
async function connect(){try{if(!navigator.requestMIDIAccess)throw Error('Web MIDI requires a supported browser on localhost or HTTPS');if(access){fillPorts();status('MIDI already connected · ports refreshed');return;}useAccess(await navigator.requestMIDIAccess({sysex:false}));status('MIDI connected · select ports, then enable output');}catch(e){status(e.message);}}
// ---- Novation ReMOTE SL with the FZED templates: every CC from the SL input port, any channel. ----
// CC n = a PERF CC with its FZED value. NRPN (CC99 / CC98, value on CC6): 0 / p = PERF parameter p (CC10 / CC11),
// 1 / k = PERF control k (parameter 88 / 89), 2 / f = FZED function, 3 = selected envelope step, 4 = selected
// controller source, 5 = selected matrix route, 6 = FX parameter of the current effect, 7 / n = PERF CC n (CC98 / CC99).
const slNr={msb:null,lsb:null};let slRoute=0;
function slMode(){return $('inputValues')?.value==='sl';}
function slForward(){return $('followMode').value==='forward';}
function slIsCommandCc(cc){return cc===9||profile.controls.some(d=>d.code===cc&&isAction(d));}
function slSend(packets,label,id=null,pace=8){if(slForward())enqueue(packets,label,id,pace);else for(const [cc,v] of packets)fzEcho(cc,v);}
function slTarget(ds,v,fallback=null){
 ds=ds.filter(Boolean);
 if(!ds.length){if(fallback)slSend(fallback,'Remote SL');return null;}
 const act=ds.find(d=>isAction(d)&&d.code!==108);
 if(act){const raw=descriptorRaw(act,v);slSend(encode(act,raw),`${act.label} · ${v}`);return act;}
 const shown=applyFollowDescriptors(ds,v);
 const d=ds.find(x=>descriptorPage(x)===state.group)??ds[0],raw=descriptorRaw(d,v);
 if(raw>=0)slSend(encode(d,raw),`${d.label} · ${human(d,raw)}`,key(d));
 return shown;
}
function slDirect(cc,v){
 const ds=resolvePlainCc(cc,v);if(ds.length)applyFollowDescriptors(ds,v);
 slSend([[cc,v]],ds[0]?`${ds[0].label} · ${v}`:`CC${cc} · ${v}`,slIsCommandCc(cc)?null:`sl:cc:${cc}`);
}
function slGo(group){state.group=group;render();}
function slFunction(f,v){
 const find=code=>profile.controls.find(d=>d.code===code);
 if(f===0){const i=groups.findIndex(g=>g[0]===state.group);slGo(groups[(i+(v>=64?1:groups.length-1))%groups.length][0]);return;}
 if(f===1){state.variants.envelope=Math.min(8,v+1);slGo('envelope');return;}
 if(f===2){state.variants.controllers=Math.min(2,v);slGo('controllers');return;}
 if(f===3){slRoute=Math.min(9,v);slGo('matrix');status(`Remote SL · matrix route ${slRoute+1}`);return;}
 if(f===4){const d=find(1549),raw=Math.min(3,v);if(d)slSend(commandPackets(d,raw),actionOptions(d).find(x=>x[0]===raw)?.[1]??d.label);return;}
 if(f===5){const d=find(1548);if(d&&v>=64)slSend(commandPackets(d,127),d.label);return;}
 if(f===6){slTarget([find(1024)],v);return;}
 if(f===8){const d=profile.controls.find(x=>x.group==='capture'&&x.code===108);if(!d)return;const raw=v>=64?127:0;change(d,raw,false);followPage(d);slSend(commandPackets(d,raw),raw?'CAPTURE ON':'CAPTURE OFF');return;}
 if(f===9){slTarget([find(1282)],v);return;}
}
function slNrpn(msb,lsb,v){
 const P=profile.controls;
 if(msb===0){slTarget(P.filter(d=>d.sequence.length===2&&d.sequence[0][0]===10&&d.sequence[0][1]===lsb&&d.sequence[1][0]===11&&d.sequence[1][1]===null),v,[[10,lsb],[11,v]]);return;}
 if(msb===1){slTarget(P.filter(d=>d.sequence.length===4&&d.sequence[0][1]===88&&d.sequence[1][1]===lsb),v,mux(lsb,v));return;}
 if(msb===2){slFunction(lsb,v);return;}
 if(msb===3){const slot=[0,1,5,6][lsb];slTarget([P.find(d=>d.group==='envelope'&&d.variant===state.variants.envelope&&d.slot===slot)],v);return;}
 if(msb===4){const slot=[0,1,2,3,6,7,8][lsb];slTarget([P.find(d=>d.group==='controllers'&&d.variant===state.variants.controllers&&d.slot===slot)],v);return;}
 if(msb===5&&lsb<=2){slTarget([P.find(d=>d.group==='matrix'&&d.variant===lsb&&d.slot===slRoute)],v);return;}
 if(msb===6){const variant=fxVariant(state.values['cc:112']??0);if(!fxUsedSlots[variant]?.includes(lsb)){status(`Remote SL · this effect has no P${lsb+1}`);return;}slTarget([P.find(d=>d.group==='fx'&&d.variant===variant&&d.slot===lsb)],v);return;}
 if(msb===7){if(lsb===98){const d=P.find(x=>x.group==='chop'&&x.code===98);if(d)sendCommand(d,v,actionOptions(d).find(x=>x[0]===v)?.[1]??d.label,slSend);return;}slDirect(lsb,v);return;}
}
function slCc(cc,v){
 if($('followMode').value==='off')return;
 // the SL sends CC99, CC98, then the value as CC6 (7-bit); CC38 and RPN select / null (CC100 / CC101) are dropped
 if(cc===99){slNr.msb=v;return;}if(cc===98){slNr.lsb=v;return;}if(cc===38||cc===100||cc===101)return;
 if(cc===6){if(slNr.msb!==null&&slNr.lsb!==null)slNrpn(slNr.msb,slNr.lsb,v);return;}
 slDirect(cc,v);
}
const monitorLines=[];
function monitorLog(data,dir='IN '){
 const box=$('monitorBox');if(!box||!box.open)return;
 const hex=Array.from(data).map(b=>b.toString(16).padStart(2,'0').toUpperCase()).join(' ');
 const type=data[0]&0xf0,ch=(data[0]&15)+1;let text='';
 if(type===0xb0)text=`ch${ch} CC${data[1]} = ${data[2]}`;else if(type===0x90)text=`ch${ch} note ${data[1]} vel ${data[2]}`;else if(type===0x80)text=`ch${ch} note off ${data[1]}`;else if(type===0xe0)text=`ch${ch} bend`;else if(data[0]===0xf0)text='SysEx';
 monitorLines.push(`${dir} ${hex.padEnd(9)}  ${text}`);while(monitorLines.length>40)monitorLines.shift();
 $('monitor').textContent=monitorLines.join('\n');
}
function listening(input){const v=$('inputPort').value;if(v!=='*')return input.id===v;const out=access?.outputs?.get?.($('outputPort').value);return !(out&&out.name&&out.name===input.name);}  // All inputs: every port but the FZ interface's own
const lastFz={d:null,t:0,dups:0};  // RH38d: an FZED message repeated within 20 ms is the same one heard twice
function incoming(input,data){if(!listening(input)||data.length<1)return;if(dump.on&&dump.diag)dumpDiagIn(data);if(data[0]===0xf0&&data[1]===0x7d&&data[2]===0x46&&data[3]===0x5a){const t=performance.now();if(lastFz.d&&t-lastFz.t<20&&lastFz.d.length===data.length&&lastFz.d.every((b,i)=>b===data[i])){lastFz.dups++;return;}lastFz.d=Uint8Array.from(data);lastFz.t=t;fzDump(data);return;}monitorLog(data);const type=data[0]&0xf0,ch=data[0]&15;if($('sampleView')?.open&&smp.f&&(type===0x90||type===0x80)&&data.length>=3){if(type===0x90&&data[2]>0)smpVoice('in:'+data[1],data[1],data[2]);else smpVoiceOff('in:'+data[1]);return;}
 if(type===0xb0&&data.length>=3){
  if(slMode()){if(!learning)slCc(data[1],data[2]);return;}
  if($('followMode').value!=='off')fzObserve(data);  // Remote SL: every CC from the SL, on whatever channel it sends
  const cc=data[1],value=data[2],mode=$('followMode').value;
  if(learning&&cc<120&&!plainInput()&&(cc===10||cc===11)){learning=null;document.querySelectorAll('.learning').forEach(x=>x.classList.remove('learning'));status('Learn cancelled: that control sends a CC10/CC11 parameter pair, which Follow tracks without Learn. Learn needs a single CC, or set INPUT VALUES to Plain 0-127');}
  if(learning&&cc<120){const visible=current();if(state.group==='fx'){const variant=fxVariant(state.values['cc:112']??0);visible.push(...profile.controls.filter(d=>d.group==='fx'&&d.variant===variant&&[100,101].includes(d.code)));}const active=new Set(visible.flatMap(d=>isAction(d)?actionOptions(d).map(([raw])=>mapKey(d,raw)):[mapKey(d)]));for(const [k,m]of Object.entries(state.mappings))if(active.has(k)&&m.input===input.id&&m.channel===ch&&m.cc===cc)delete state.mappings[k];state.mappings[learning]={input:input.id,channel:ch,cc};actionEdges.delete(`${input.id}:${ch}:${cc}`);save();render();status('MIDI Learn assigned');return;}
  const learned=plainInput()||(cc!==10&&cc!==11)?learnedDescriptor(input,ch,cc):null;
  if(learned){if(isAction(learned)){if(mode==='forward')triggerLearnedAction(learned,input,ch,cc,value);}else{const raw=incomingRaw(learned,value,cc);if(raw>=0)change(learned,raw,mode!=='display');}return;}
  if(mode!=='off'){
   const observed=profile.controls.find(d=>isAction(d)&&d.code===cc&&d.group==='fx'&&d.variant===fxVariant(state.values['cc:112']??0));if(observed)status(`Observed command · ${observed.label}${value>=64?'':' · re-armed'}`);
   const followed=ch===state.channel?followCc(input,ch,cc,value):null;
   if(mode==='forward'&&ch===state.channel){
    if(!plainInput())forwardIncoming(input,data);  // FZED values: pass the message through unchanged
    else if(followed&&!isAction(followed))enqueue(encode(followed,value),`${followed.label} · ${human(followed,value)}`,key(followed));  // plain 0-127: send the scaled FZED message
   }
   return;
  }
  if($('thru').checked&&[1,2,4,7,64,120,123].includes(cc)&&armed){rememberEndpoint(output(),state.channel);sendNow(output(),state.channel,[[0xb0,cc,value]]);}return;
 }
 if($('clock').checked&&armed&&[0xf8,0xfa,0xfb,0xfc].includes(data[0])){try{output()?.send([data[0]]);}catch{setArmed(false);}return;}
 if(!$('thru').checked||!armed)return;
 if((type===0x90||type===0x80)&&data.length>=3){const id=`in:${input.id}:${ch}:${data[1]}`;if(type===0x80||data[2]===0)noteOff(id,data[2]);else noteOn(id,data[1],data[2]);}
 else if(type===0xe0&&data.length>=3)sendNow(output(),state.channel,[[0xe0,data[1],data[2]]]);
 else if(type===0xd0&&data.length>=2)sendNow(output(),state.channel,[[0xd0,data[1]]]);
 else if(type===0xa0&&data.length>=3)sendNow(output(),state.channel,[[0xa0,data[1],data[2]]]);
}
function noteOn(id,note,velocity){if($('sampleView')?.open&&smp.f){smpVoice(id,note,velocity);return;}if(!armed||!output())return;noteOff(id);const port=output(),channel=state.channel;const shared=[...held.values()].some(x=>x.port===port&&x.channel===channel&&x.note===note);if(shared||sendNow(port,channel,[[0x90,note,Math.max(1,Math.min(127,velocity))]])){held.set(id,{port,channel,note});rememberEndpoint(port,channel);}}
function noteOff(id,velocity=0){if(smpVoiceOff(id))return;const h=held.get(id);if(!h)return;held.delete(id);if(![...held.values()].some(x=>x.port===h.port&&x.channel===h.channel&&x.note===h.note))sendNow(h.port,h.channel,[[0x80,h.note,velocity]]);}
function keyboard(){releaseNotes();$('keys').replaceChildren();$('octaveLabel').textContent=`C${octave}`;const whites=[];for(let i=0;i<48;i++)if(![1,3,6,8,10].includes(i%12))whites.push(i);for(let i=0;i<48;i++){const black=[1,3,6,8,10].includes(i%12),note=12*(octave+1)+i;if(note>127)continue;const before=whites.filter(w=>w<i).length;const b=node('button',{class:'key '+(black?'black':'white'),'aria-label':`Note ${note}`,type:'button'});b.style.width=(black?65/whites.length:100/whites.length)+'%';b.style.left=((black?before-.325:before)*100/whites.length)+'%';if(i%12===0)b.append(node('span',{},`C${octave+Math.floor(i/12)}`));b.onpointerdown=e=>{e.preventDefault();b.setPointerCapture(e.pointerId);noteOn('ptr:'+e.pointerId,note,Math.max(1,Math.min(127,Number($('velocity').value)||90)));if(armed)b.classList.add('held');};const off=e=>{noteOff('ptr:'+e.pointerId);b.classList.remove('held');};b.onpointerup=off;b.onpointercancel=off;b.onlostpointercapture=off;b.onkeydown=e=>{if((e.key===' '||e.key==='Enter')&&!e.repeat){e.preventDefault();noteOn('key:'+note,note,Number($('velocity').value)||90);b.classList.add('held');}};b.onkeyup=e=>{if(e.key===' '||e.key==='Enter'){noteOff('key:'+note);b.classList.remove('held');}};b.onblur=()=>{noteOff('key:'+note);b.classList.remove('held');};$('keys').append(b);}}
for(const [i,[group,label]]of groups.entries()){const b=button('',null,()=>{state.group=group;render();},label);b.dataset.group=group;b.append(node('span',{class:'num'},String(i+1).padStart(2,'0')),document.createTextNode(label));$('navigation').append(b);}
for(let i=0;i<16;i++)$('channel').append(node('option',{value:i},i+1));
$('connect').onclick=connect;$('outputPort').onchange=endpointChange;$('inputPort').onchange=()=>{learning=null;endpointChange();};$('channel').onchange=()=>{endpointChange();state.channel=Number($('channel').value);};
$('midiActions').onclick=async()=>{if(midiActionsEnabled){midiActionsEnabled=false;$('midiActions').setAttribute('aria-pressed','false');$('midiActions').replaceChildren(node('i',{'data-lucide':'shield-alert'}),document.createTextNode('MIDI actions off'));icons();status('Learned MIDI commands disabled');return;}if(await confirmAction('Enable MIDI action triggers?','Learned commands can start recording or change sample data. A CC high edge triggers its assigned command. Output must also be enabled.')){midiActionsEnabled=true;$('midiActions').setAttribute('aria-pressed','true');$('midiActions').replaceChildren(node('i',{'data-lucide':'shield-check'}),document.createTextNode('MIDI actions on'));icons();status('Learned MIDI command triggers enabled');}};
const showSl=(()=>{try{return /[?&#]remotesl\b/.test(String(globalThis.location?.search||'')+String(globalThis.location?.hash||''))||localStorage.getItem('fzed-input-values')==='sl';}catch{return false;}})();  // FZED.html?remotesl offers the Remote SL choice; once chosen it stays offered
if(!showSl)$('inputValuesSl')?.remove?.();
$('inputValues').value='plain';try{const v=localStorage.getItem('fzed-input-values');if(v==='plain'||v==='fzed'||(v==='sl'&&showSl))$('inputValues').value=v;}catch{}
$('inputValues').onchange=()=>{try{localStorage.setItem('fzed-input-values',$('inputValues').value);}catch{}followPairs.clear();status({plain:'Input values: plain 0-127 (scaled for the FZ)',sl:'Input values: Remote SL FZED templates (set FOLLOW to Follow and forward)'}[$('inputValues').value]??'Input values: FZED messages (passed through)');};
$('followPages').onchange=()=>{if(!$('followPages').checked&&pageFollowTimer!==null){clearTimeout(pageFollowTimer);pageFollowTimer=null;pendingFollowDescriptor=null;}};
$('monitorCopy').onclick=async()=>{try{await navigator.clipboard.writeText($('monitor').textContent);status('Monitor copied');}catch{status('Copy failed: select the text instead');}};
drawFz();
$('manual').onclick=()=>window.open('FZED_MANUAL.html','_blank','noopener');
$('arm').onclick=()=>{if(armed){setArmed(false);status('Output locked');return;}if(!output()){status('Select a MIDI output first');return;}if($('inputPort').value&&$('inputPort').value===$('outputPort').value){status('Input and output are identical · feedback risk');return;}setArmed(true);status('Output enabled · CH'+(state.channel+1));};$('panic').onclick=panic;
$('thru').onchange=releaseNotes;
$('clearLearn').onclick=()=>{learning=null;const visible=current();if(state.group==='fx')visible.push(...profile.controls.filter(d=>d.group==='fx'&&[100,101].includes(d.code)));for(const descriptor of visible){if(isAction(descriptor))for(const [raw]of actionOptions(descriptor))delete state.mappings[mapKey(descriptor,raw)];else delete state.mappings[mapKey(descriptor)];}save();render();};
$('sendPage').onclick=async()=>{const list=current().filter(d=>!isAction(d)&&d.code!==111&&state.values[key(d)]!==undefined);if(!armed||!output()){status('Enable output first');return;}if(!list.length){status('No stored values on this view');return;}if(await confirmAction('Send '+list.length+' values?', 'Only this view is sent. No recording, render, initialise or replacement commands are included.'))for(const d of list)enqueue(encode(d,state.values[key(d)]),d.label,key(d));};
sampleViewInit();
batchInit();
$('batchOpen').onclick=()=>{const d=$('batchView');if(!d.open)d.showModal();batchShow();};
$('getVoice').onclick=()=>getVoice(0);
$('fzVoices').onclick=fzVoices;
$('rateConv').onclick=()=>{const r=Number($('rateTo').value);if(enqueue([...mux(49,0),...mux(49,64+16*r+8)],'RATE CONVERT'))status(`RATE CONVERT to ${['36K','18K','9K','4.5K'][r]}: the new voice's number shows on the FZ`);};   // RH43
$('autoRoot').onclick=()=>{if(enqueue([...mux(50,0),...mux(50,127)],'AUTO ROOT'))status('AUTO ROOT: the FZ shows the note it found');};   // RH43
// RH44: SEQUENCER (FZED 52-72): the FZ plays ARP / EUCLID / TURING / WOLFRAM / STEP (RH46) itself; each control sends its setting.
// The values start as the FZ's own at start-up (the FZ is not read back).
const SEQ={v:[0,32,60,64,0,127,0,8,0,15,0,0,0,0,0,0,0,0,64,127,64,0]};  // RH46e: 70 STEP TYPE, 71 POSITION, 72 DELETE start in the middle / END  // RH46c: + FZED 73 CLOCK  // RH44d: + FZED 64 HUMAN VEL, 65 HUMAN TIME; RH45c: 66-68 SEQ MOD A / B, SEQ OUT; RH46: 69-72 STEP REC, REST, TIE, BACK
const SEQ_RATES=['1/32T','1/32','1/16T','1/16','1/8T','1/8','1/4T','1/4','1/2T','1/2','1 bar','2 bars','4 bars'];
const SEQ_SCALES=['Chromatic','Major','Minor','Dorian','Phrygian','Lydian','Mixolydian','Harmonic minor','Pentatonic major','Pentatonic minor','Blues','Whole tone','Octaves','Fifths','Major triad','Minor triad'];
const SEQ_RULES=[30,45,57,60,73,86,89,90,101,105,110,124,135,150,165,225];
const SEQ_ORDERS=['Up','Down','Up-down','Down-up','Up + down (ends twice)','Random','As played'];
function seqSend(i,v){v=Math.max(0,Math.min(127,Math.round(v)));SEQ.v[i]=v;enqueue(mux(52+i,v),'SEQ '+(52+i));}
function seqPulse(i,to,label){if(enqueue([...mux(52+i,to),...mux(52+i,64)],label))status(label+': the FZ shows what it did');}  // RH46e: STEP TYPE (REST 0 / TIE 127) and DELETE (0) act as their value gets there, then back to the middle
function seqClear(){if(!enqueue(mux(72,127),'CLEAR'))return;status('Clearing: the FZ counts 1, 2, 3 (DELETE held at CLEAR)');setTimeout(()=>enqueue(mux(72,64),'CLEAR done'),3600);}
function seqShow(){
 let dlg=$('seqView');if(!dlg){dlg=node('dialog',{id:'seqView',class:'sample-view seq-view'});document.body.append(dlg);}
 const v=SEQ.v,mode=(v[0]>>4)===5?5:Math.min(4,v[0]>>4),n=(v[5]>>3)+1,rows=[];  // RH46: 5 STEP (80-95)
 const row=(label,el,note)=>{const r=node('div',{class:'seq-row'});r.append(node('span',{},label),el);if(note)r.append(node('small',{},note));return r;};
 const sel=(opts,cur,fn)=>{const s=node('select',{'aria-label':'value'});for(const [t,val] of opts){const o=node('option',{value:String(val)},t);if(val===cur)o.selected=true;s.append(o);}s.onchange=()=>fn(Number(s.value));return s;};
 const rng=(min,max,cur,fn,fmt)=>{const w=node('span',{class:'seq-rng'}),r=node('input',{type:'range',min:String(min),max:String(max),value:String(cur)}),o=node('output',{},fmt(cur));r.oninput=()=>{o.textContent=fmt(Number(r.value));};r.onchange=()=>fn(Number(r.value));w.append(r,o);return w;};
 const chk=(label,on,fn)=>{const l=node('label',{class:'check'}),b=node('input',{type:'checkbox'});b.checked=on;b.onchange=()=>fn(b.checked);l.append(b,' '+label);return l;};
 rows.push(row('Mode',sel([['Off',0],['ARP',16],['EUCLID',32],['TURING',48],['WOLFRAM',64],['STEP',80]],mode*16,x=>{seqSend(0,x);seqShow();})));
 rows.push(row('Rate',sel(SEQ_RATES.map((t,i)=>[t,Math.ceil(i*128/13)]),Math.ceil(((v[1]*13)>>7)*128/13),x=>seqSend(1,x))));
 rows.push(row('Tempo',rng(60,187,v[2]?v[2]+60:60,x=>seqSend(2,x<61?0:x-60),x=>x<61?'MIDI clock only':x+' BPM'),'MIDI clock takes over once one comes; moving Tempo goes back to it'));
 rows.push(row('Clock',sel([['Auto',0],['Auto + fallback',40],['Internal',72],['MIDI clock only',104]],(v[21]>>5)*32+(v[21]>>5===0?0:8),x=>{seqSend(21,x);seqShow();}),['Its tempo until a MIDI clock comes, then the clock; when the clock stops it waits','As Auto, but 0.4 s after the clock stops it plays on at its own tempo','MIDI clock and Start ignored: always its own tempo','Waits for a MIDI clock'][v[21]>>5]+' (FZED RH46c or later)'));  // RH46c: FZED 73
 rows.push(row('Gate',rng(0,127,v[3],x=>seqSend(3,x),x=>x>=127?'Tie':Math.round((x+1)*100/128)+'%')));
 if(mode===5){  // RH46: STEP: record from SEQ IN; RH46e: at POSITION, REST / TIE, DELETE, CLEAR
  const rw=node('span',{class:'seq-rng'}),rec=v[17]>=64,bs=[button('Rest','pause',()=>seqPulse(18,0,'REST')),button('Tie','link',()=>seqPulse(18,127,'TIE')),button('Delete','delete',()=>seqPulse(20,0,'DELETE')),button('Clear all','trash-2',()=>seqClear())];
  for(const b of bs)b.disabled=!rec;
  rw.append(chk('Record',rec,b=>{seqSend(17,b?127:0);seqShow();}),...bs);
  rows.push(row('Steps',rw,rec?'Play a note or chord on SEQ IN: a step when its last key is let go (Latch off), at Position (then on to the next) or after the last (END). Rest, Tie (carries the step before on), Delete (the step at Position, or the last), Clear all':'Record / edit: up to 128 steps of up to 4 notes, kept in a voice named SEQ STEPS (saved with the bank). Playing: a key held on SEQ IN transposes it. FZED RH46e or later'));
  if(rec)rows.push(row('Position',rng(0,127,v[19],x=>seqSend(19,x),x=>x===127?'END':'Step '+(x+1)),'The FZ shows the step; a chord, Rest or Tie played there replaces it'));
 }
 if(mode===1)rows.push(row('Order',sel(SEQ_ORDERS.map((t,i)=>[t,i*16]),Math.min(6,v[4]>>4)*16,x=>seqSend(4,x))));
 if(mode===2)rows.push(row('Hits',rng(0,n,(v[4]*(n+1))>>7,x=>seqSend(4,Math.ceil(x*128/(n+1))),x=>x+' of '+n)));
 if(mode===3)rows.push(row('Change',rng(0,127,v[4],x=>seqSend(4,x),x=>x?Math.round(x*100/128)+'%':'Locked')));
 if(mode===4)rows.push(row('Rule',sel(SEQ_RULES.map((r,i)=>['Rule '+r,i*8]),(v[4]>>3)*8,x=>seqSend(4,x))));
 if(mode>=2&&mode<5)rows.push(row(mode===4?'Cells':'Steps',rng(mode===4?3:1,16,Math.max(n,mode===4?3:1),x=>{seqSend(5,(x-1)*8);seqShow();},String)));
 if(mode===2)rows.push(row('Rotate',rng(0,15,v[6]>>3,x=>seqSend(6,x*8),String)));
 if(mode===3)rows.push(row('Density',rng(0,127,v[6],x=>seqSend(6,x),x=>x?'Rests below '+x:'Every step')));
 if(mode===4)rows.push(row('Seed',rng(0,127,v[6],x=>seqSend(6,x),x=>x<8?'One cell':'Pattern '+x)));
 if(mode!==5)rows.push(row('Scale',sel(SEQ_SCALES.map((t,i)=>[t,i*8]),(v[7]>>3)*8,x=>seqSend(7,x)),mode===1?'One note held: ARP runs up the scale from it':'With no notes held, from the voice\'s original key'));
 if(mode===1)rows.push(row('Octaves',rng(1,4,(v[8]>>5)+1,x=>seqSend(8,(x-1)*32),String)));
 else if(mode!==5)rows.push(row('Range',rng(1,16,(v[8]>>3)+1,x=>seqSend(8,(x-1)*8),x=>x+(x>1?' notes':' note'))));
 const inw=node('span',{class:'seq-rng'});inw.append(sel([...Array(16)].map((_,i)=>['Ch '+(i+1),i]),v[9]&15,x=>seqSend(9,x|(SEQ.v[9]&96))),chk('Latch',!!(v[9]&64),b=>seqSend(9,(SEQ.v[9]&47)|(b?64:0))),chk('Start/Stop',!!(v[9]&32),b=>seqSend(9,(SEQ.v[9]&79)|(b?32:0))));
 rows.push(row('SEQ IN',inw,'MIDI notes on a channel the FZ itself does not play. Start/Stop: plays only from a MIDI Start or Continue to the next Stop'));
 const ow=node('span',{class:'seq-rng'});ow.append(sel([['Notes',0],['Cue: places in the sample',32]],v[10]&32,x=>seqSend(10,x|(SEQ.v[10]&64))),chk('Reverse steps',!!(v[10]&64),b=>seqSend(10,(SEQ.v[10]&32)|(b?64:0))));
 if(mode!==5)rows.push(row('Output',ow));
 rows.push(row('Velocity',rng(0,127,v[11],x=>seqSend(11,x),x=>x?String(x):mode===5?'As recorded':'As played')));
 rows.push(row('Humanise velocity',rng(0,127,v[12],x=>seqSend(12,x),x=>x?'± '+x:'Off'),'Each note\'s velocity moved at random by up to this'));  // RH44d: FZED 64
 rows.push(row('Humanise timing',rng(0,127,v[13],x=>seqSend(13,x),x=>x?'up to '+Math.round(x*0.31)+' ms late':'Off'),'Each note played late at random by up to this (it never comes early)'));  // RH44d: FZED 65
 const MODT=[['Off',0],['Rate',1],['Tempo',2],['Gate',3],['Shape',4],['Length',5],['Rotate',6],['Scale',7],['Range',8],['Output',10],['Velocity',11],['Humanise velocity',12],['Humanise timing',13]].map(([t,k])=>[t,k*8+4]);  // RH45c
 rows.push(row('Matrix A',sel(MODT,MODT.find(o=>o[1]>>3===v[14]>>3)?.[1]??4,x=>seqSend(14,x)),'This setting follows FX Mix (CC117): its knob, and matrix routes or LFO 2 Dest 2 to FX Mix, while the sequencer plays'));
 rows.push(row('Matrix B',sel(MODT,MODT.find(o=>o[1]>>3===v[15]>>3)?.[1]??4,x=>seqSend(15,x)),'This setting follows FX Parameter (CC94) and the matrix routes to it'));
 rows.push(row('Step out',chk('To the Pattern sources',!!(v[16]&64),b=>seqSend(16,b?127:0)),'The matrix\'s Pattern sources carry each step\'s place in its range'));  // RH45c: FZED 68
 const acts=node('div',{class:'dialog-actions'});acts.append(button('Stop','square',()=>{seqSend(0,0);seqShow();}),button('Close','x',()=>dlg.close()));
 dlg.replaceChildren(node('h2',{},'SEQUENCER'),node('p',{},'The FZ plays this itself (FZED RH44 or later). Live FX and capture stop it.'),...rows,acts);
 if(!dlg.open)dlg.showModal();icons();}
$('seqOpen').onclick=seqShow;
$('loopXf').onclick=()=>{if(enqueue([...mux(51,0),...mux(51,Number($('xfAmt').value))],'LOOP XFADE'))status('LOOP XFADE: the FZ shows the words blended (A/B undoes it)');};   // RH43
$('loopTime').onclick=()=>{if(enqueue([...mux(48,0),...mux(48,127)],'LOOP TIME'))status('LOOP TIME: see the FZ\'s display');};   // RH42: output only
$('sampleOpen').onclick=()=>{if(smp.f){const d=$('sampleView');if(!d.open)d.show();requestAnimationFrame(smpInfo);}else sendVoice();};
$('sendVoice').onclick=sendVoice;
$('export').onclick=()=>{const blob=new Blob([JSON.stringify({format:STORAGE,layout:110,target:profile.target,sourceCore:profile.sourceCore,values:state.values,mappings:state.mappings},null,2)],{type:'application/json'});const url=URL.createObjectURL(blob),a=node('a',{href:url,download:'FZED_settings.json'});a.click();setTimeout(()=>URL.revokeObjectURL(url),1000);};
$('import').onclick=()=>$('file').click();$('file').onchange=async()=>{const file=$('file').files[0];if(!file)return;try{if(file.size>1024*1024)throw Error('Settings file too large');const data=validate(JSON.parse(await file.text()));state.values=data.values;state.mappings=data.mappings;const fx=state.values['cc:112'];state.variants.fx=fx===undefined?-1:fxVariant(fx);save();render();status('Settings opened in the editor only · no MIDI sent');}catch(e){status('Import refused: '+e.message);}finally{$('file').value='';}};
// RH39: the computer's number keys play: 1-8 the white keys C to C of the keyboard's octave, 9 and 0 D and E above; - and
// + (=) move the octave. With cuts in the sample view: 1-0 play slices 1-10 (each on its own key), - and + the ten before /
// after. Not while typing in a field.
const NUMKEYS=['1','2','3','4','5','6','7','8','9','0'],WHITE=[0,2,4,5,7,9,11,12,14,16];let slicePage=0;const numHeld=new Map();
function numKeyNote(d){const cut=$('sampleView')?.open&&(smp.cuts||[]).length;if(cut){const i=slicePage*10+d,sl=smpSlices();if(i>=sl.length)return null;return batchKeys(i,sl.length,Number($('smpChopLay').value)).k[2];}return 12*(octave+1)+WHITE[d];}
window.addEventListener('keydown',e=>{if(e.metaKey||e.ctrlKey||e.altKey||/^(INPUT|SELECT|TEXTAREA)$/.test(e.target?.tagName||'')&&e.target.type!=='checkbox')return;
 const cut=$('sampleView')?.open&&(smp.cuts||[]).length;
 if(e.key==='-'||e.key==='_'||e.key==='+'||e.key==='='){e.preventDefault();const up=e.key==='+'||e.key==='=';if(cut){const pages=Math.ceil(smpSlices().length/10);slicePage=Math.max(0,Math.min(pages-1,slicePage+(up?1:-1)));status(`Keys 1-0: slices ${slicePage*10+1}-${Math.min(smpSlices().length,slicePage*10+10)}`);}else{octave=Math.max(0,Math.min(5,octave+(up?1:-1)));keyboard();status(`Keys 1-0: octave C${octave}`);}return;}
 const d=NUMKEYS.indexOf(e.key);if(d<0||e.repeat)return;const note=numKeyNote(d);if(note===null)return;e.preventDefault();numHeld.set(e.key,'num:'+e.key);noteOn('num:'+e.key,note,Math.max(1,Math.min(127,Number($('velocity').value)||90)));});
window.addEventListener('keyup',e=>{const id=numHeld.get(e.key);if(id){numHeld.delete(e.key);noteOff(id);}});
$('octaveDown').onclick=()=>{octave=Math.max(0,octave-1);keyboard();};$('octaveUp').onclick=()=>{octave=Math.min(5,octave+1);keyboard();};$('keysToggle').onclick=()=>{releaseNotes();$('keys').hidden=!$('keys').hidden;};
window.addEventListener('blur',()=>{cancelQueue();releaseNotes();});window.addEventListener('pagehide',()=>{cancelQueue();releaseNotes();});document.addEventListener('visibilitychange',()=>{if(document.hidden){cancelQueue();releaseNotes();}});window.addEventListener('keydown',e=>{if(e.key==='Escape'&&!$('confirmation').open&&$('sampleView')?.open&&!learning){smpStop();$('sampleView').close();return;}  // RH44c: Escape closes the sample view
 if(e.key==='Escape'&&!$('confirmation').open){learning=null;releaseNotes();document.querySelectorAll('.learning').forEach(x=>x.classList.remove('learning'));}});
window.FZ_EDITOR=Object.freeze({encode,validate,profile,key,parseUserBank,bankEntries,presetSlotBytes,presetIndex,fzEcho,fzLines,fzSt,get userBank(){return userBank;},get sample(){return smp;},get sampleVoices(){return smpVoices;},get octave(){return octave;}});
try{const stored=localStorage.getItem(BANK_STORE);userBank=parseUserBank(stored?Uint8Array.from(atob(stored),ch=>ch.charCodeAt(0)):bundledBank());}catch(e){try{userBank=parseUserBank(bundledBank());}catch{userBank=null;}status('Stored bank refused: '+e.message);}
const initialFx=state.values['cc:112'];if(initialFx!==undefined)state.variants.fx=fxVariant(initialFx);render();keyboard();icons();
})();
