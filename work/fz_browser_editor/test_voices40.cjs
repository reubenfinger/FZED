// RH40: FZ VOICES: tick voices and get them (FZED 47 SEND WHICH, then MIDI SEND), save them as a zip, open one in the
// sample view (SEND AS: Replace Vnn), send it back as a replacement (16h t n), and put several in the Batch list.
// A model FZ answers in the browser: the voice table, MIDI SEND of the voice asked for, MIDI RECEIVE, replace.
//   node test_voices40.cjs
const {chromium}=require('playwright');
const fs=require('node:fs'),path=require('node:path'),http=require('node:http');
const APP=path.resolve(__dirname,'../../outputs/FZED');
const types={'.html':'text/html','.js':'text/javascript','.css':'text/css','.json':'application/json'};
const server=http.createServer((q,r)=>{const u=decodeURIComponent(q.url.split('?')[0]);const f=path.join(APP,u==='/'?'index.html':u);fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);r.end();return;}r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'});r.end(b);});});
const mock=()=>{
 const sent=[],input={id:'in',name:'FZ in',state:'connected',onmidimessage:null},log=[];
 const pack=bs=>{bs=[...bs];while(bs.length%7)bs.push(0);const o=[];for(let k=0;k<bs.length;k+=7){const g=bs.slice(k,k+7);o.push(g.reduce((t,b,i)=>t|((b>>7)&1)<<i,0));for(const b of g)o.push(b&0x7f);}return o;};
 const msg=(t,body,ck=true)=>[0xf0,0x7d,0x46,0x5a,t,...body,...(ck?[body.reduce((a,b)=>a+b,0)&0x7f]:[]),0xf7];
 const voices={};  // slot (1-64) -> {rec, words}
 const mkv=(slot,n,name,rate,seed)=>{const r=new Array(0xc0).fill(0),p32=(o,v)=>{r[o]=v&255;r[o+1]=v>>8&255;r[o+2]=v>>16&255;r[o+3]=v>>24&255;};
  p32(0,0);p32(4,n);p32(8,0);p32(12,n-1);r[0x10]=0xd7;r[0x11]=1;r[0x12]=0;r[0x13]=0;for(let k=0;k<8;k++){p32(0x14+4*k,5);p32(0x34+4*k,n-5);}
  r[0xae]=0x7f;r[0xaf]=0;r[0xb0]=60;r[0xb1]=rate;for(let i=0;i<12;i++)r[0xb2+i]=(name.padEnd(12)).charCodeAt(i);
  const w=[];for(let k=0;k<n;k++)w.push(((k*seed)>>5)&0xffff);voices[slot]={rec:r,words:w};};
 mkv(2,700,'KICK',3,40503);mkv(5,1200,'PAD LOOP',2,2654435761);mkv(9,500,'SNARE',3,97);
 const rx=b=>setTimeout(()=>input.onmidimessage?.({data:new Uint8Array(b)}),0);
 const n3=n=>[n&0x7f,n>>7&0x7f,n>>14&0x7f];
 const sendVoice=(slot,type,ver)=>{const v=voices[slot];rx(msg(type,[ver,...n3(v.words.length),...pack(v.rec).concat(new Array(224).fill(0)).slice(0,224)]));
  if(type===5)return;const nq=Math.ceil(v.words.length/49);for(let q=0;q<nq;q++){const b=[];for(let i=0;i<49;i++){const x=v.words[q*49+i]||0;b.push(x&255,x>>8);}rx(msg(2,[q&0x7f,q>>7,...pack(b).slice(0,112)]));}
  rx([0xf0,0x7d,0x46,0x5a,3,nq&0x7f,nq>>7,0,0xf7]);};
 let cc10=0,par=0,which=0;const put={};
 const fz=b=>{
  if(b[0]===0xb0){if(b[1]===10)cc10=b[2];else if(b[1]===11){if(cc10===88)par=b[2];else if(cc10===89){const v=b[2];log.push(['fzed',par,v]);
   if(par===47)which=v;
   if(par===45&&v===127){const s=which||1;which=0;sendVoice(s,1,0x40+s-1);}
   if(par===46&&v===127){for(let s=1;s<=64;s++){if(voices[s])sendVoice(s,5,s-1);else rx(msg(5,[s-1,0,0,0,...new Array(224).fill(0)]));}rx([0xf0,0x7d,0x46,0x5a,3,0,0,2,0xf7]);}}}return;}
  if(b[0]!==0xf0||b[4]===undefined)return;const t=b[4],r=(s,q)=>rx([0xf0,0x7d,0x46,0x5a,0x21,s,q&0x7f,q>>7,0xf7]);
  if(t===0x11){put.n=b[8]|b[9]<<7|b[10]<<14;put.q=0;log.push(['put-header',put.n]);r(0,0);}
  else if(t===0x12){put.q=(b[5]|b[6]<<7)+1;r(0,put.q);}
  else if(t===0x13){let s=1;while(voices[s])s++;voices[s]={rec:voices[2].rec.slice(),words:new Array(put.n).fill(0)};log.push(['put-done',s]);r(4,s);}
  else if(t===0x16){const tt=b[5],nn=b[6];log.push(['replace',tt,nn]);if(voices[nn]&&tt!==nn){voices[tt]=voices[nn];delete voices[nn];r(4,tt);}else r(8,0);}
 };
 const out={id:'out',name:'FZ out',state:'connected',send:b=>{sent.push([...b]);fz([...b]);}};
 const midi={sysexEnabled:false,inputs:new Map([['in',input]]),outputs:new Map([['out',out]])};
 Object.defineProperty(navigator,'requestMIDIAccess',{value:async o=>{midi.sysexEnabled=!!(o&&o.sysex);return midi;}});
 window.__fz={log,voices,midi};
};
function unzip(buf){const files={};let o=0;while(buf.readUInt32LE(o)===0x04034b50){const n=buf.readUInt32LE(o+18),nl=buf.readUInt16LE(o+26);const name=buf.slice(o+30,o+30+nl).toString();files[name]=buf.slice(o+30+nl,o+30+nl+n);o+=30+nl+n;}return files;}
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));const url=`http://127.0.0.1:${server.address().port}/`;
 const browser=await chromium.launch();const ctx=await browser.newContext({acceptDownloads:true});await ctx.addInitScript(mock);
 const page=await ctx.newPage();const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto(url);await page.waitForFunction(()=>window.FZ_EDITOR);
 let ok=true;const check=(c,msg)=>{console.log((c?'PASS ':'FAIL ')+msg);ok=ok&&c;};
 await page.locator('#connect').click();await page.waitForTimeout(60);
 await page.selectOption('#inputPort','in');await page.selectOption('#outputPort','out');await page.locator('#arm').click();
 await page.locator('#fzVoices').click();await page.waitForSelector('#voiceTable[open]',{timeout:5000});
 const rows=await page.locator('#voiceTable .vt-row').allInnerTexts();
 check(rows.length===3&&/V02/.test(rows[0])&&/PAD LOOP/.test(rows[1])&&/V09/.test(rows[2]),'FZ VOICES lists the 3 voices with a sound: '+rows.map(r=>r.replace(/\s+/g,' ')).join(' | '));
 await page.locator('#voiceTable input[data-v="5"]').check();await page.locator('#voiceTable input[data-v="9"]').check();
 const [dl]=await Promise.all([page.waitForEvent('download',{timeout:15000}),page.locator('#voiceTable button',{hasText:'Save selected'}).click()]);
 const z=unzip(fs.readFileSync(await dl.path())),names=Object.keys(z);
 const want=await page.evaluate(()=>window.__fz.voices[5].words);const fv=z['V05_PAD_LOOP.fzedv'];
 let same=!!fv&&fv.readUInt32LE(8+0xc0)===want.length;for(let i=0;same&&i<want.length;i++)if((fv.readInt16LE(12+0xc0+i*2)&0xffff)!==want[i])same=false;
 check(dl.suggestedFilename()==='FZED_voices.zip'&&names.length===4&&names.includes('V09_SNARE.wav')&&same,'Save selected: one zip, .fzedv + .wav each, V05 word for word ('+names.join(', ')+')');
 const asked=await page.evaluate(()=>window.__fz.log.filter(x=>x[0]==='fzed'&&x[1]===47).map(x=>x[2]));
 check(JSON.stringify(asked)==='[5,9]','SEND WHICH 5, then 9 ('+JSON.stringify(asked)+')');
 // open one in the sample view, send it back as a replacement
 await page.locator('#fzVoices').click();await page.waitForSelector('#voiceTable[open]');
 await page.locator('#voiceTable input[data-v="5"]').check();await page.locator('#voiceTable button',{hasText:'Open in sample view'}).click();
 await page.waitForSelector('#sampleView[open]',{timeout:8000});await page.waitForTimeout(200);
 const sa=await page.evaluate(()=>({slot:window.FZ_EDITOR.sample.fzSlot,val:document.getElementById('smpSendAs').value,opts:[...document.getElementById('smpSendAs').options].map(o=>o.text)}));
 check(sa.slot===5&&sa.val==='5'&&sa.opts.join()==='New voice,Replace V05','sample view knows V05; SEND AS offers Replace V05, chosen '+JSON.stringify(sa));
 // RH44c: Send to FZ and Close in sight without scrolling (they were below the dialog's scroll on a laptop screen)
 for(const h of [720,600]){await page.setViewportSize({width:1280,height:h});await page.waitForTimeout(150);
  const vis=await page.evaluate(()=>{const d=document.getElementById('sampleView').getBoundingClientRect();return [...document.querySelectorAll('#sampleView button')].filter(b=>/^(Send to FZ|Close)$/.test(b.textContent.trim())||b.classList.contains('smp-x')).map(b=>{const r=b.getBoundingClientRect();return r.height>0&&r.top>=d.top-1&&r.bottom<=d.bottom+1&&r.bottom<=innerHeight;});});
  check(vis.length===3&&vis.every(Boolean),`sample view at 1280 x ${h}: Send to FZ, Close and the corner close button in sight without scrolling (${vis})`);}
 await page.setViewportSize({width:1280,height:720});
 await page.locator('#sampleView button',{hasText:'Send to FZ'}).click();
 await page.waitForFunction(()=>window.__fz.log.some(x=>x[0]==='replace'),null,{timeout:15000}).catch(()=>{});await page.waitForTimeout(300);
 const lg=await page.evaluate(()=>window.__fz.log.filter(x=>x[0]==='put-done'||x[0]==='replace'));
 const info=await page.locator('#dumpInfo').innerText();
 check(JSON.stringify(lg)==='[["put-done",1],["replace",5,1]]'&&/replaced V05/.test(info),'Send to FZ: sent as V01, then V01 replaces V05 ('+JSON.stringify(lg)+'; '+info.replace(/\n/g,' ')+')');
 // New voice: no replace
 await page.locator('#sampleOpen').click();await page.waitForSelector('#sampleView[open]');await page.selectOption('#smpSendAs','new');
 await page.locator('#sampleView button',{hasText:'Send to FZ'}).click();await page.waitForTimeout(1500);
 const lg2=await page.evaluate(()=>window.__fz.log.filter(x=>x[0]==='replace').length);
 check(lg2===1,'SEND AS New voice: no replace asked');
 await page.locator('#sampleOpen').click();await page.waitForSelector('#sampleView[open]');await page.keyboard.press('Escape');await page.waitForTimeout(150);
 check(!(await page.evaluate(()=>document.getElementById('sampleView').open)),'Escape closes the sample view');
 const armT=await page.evaluate(()=>{const m=window.__fz.midi,arm=()=>document.getElementById('arm').getAttribute('aria-pressed');const a=arm();
  m.onstatechange?.({port:{id:'out',type:'output',state:'connected',connection:'open'}});m.onstatechange?.({port:{id:'in',type:'input',state:'connected',connection:'open'}});const b=arm();return [a,b];});
 check(JSON.stringify(armT)==='["true","true"]','a MIDI port opening (statechange) leaves the output enabled ('+JSON.stringify(armT)+')');
 // to Batch
 await page.locator('#fzVoices').click();await page.waitForSelector('#voiceTable[open]');
 await page.locator('#voiceTable button',{hasText:'Select all'}).click();await page.locator('#voiceTable button',{hasText:'Selected to Batch'}).click();
 await page.waitForSelector('#batchView[open]',{timeout:15000});
 const bn=await page.locator('#batList .bat-name').allInnerTexts();
 check(bn.length>=3&&bn.includes('KICK')&&bn.includes('SNARE'),'Selected to Batch: '+bn.join(', '));
 // RH42: Loop time sends FZED 48 (0, then 127)
 await page.locator('#batchView').evaluate(d=>d.close()).catch(()=>{});
 await page.locator('#loopTime').click();await page.waitForTimeout(400);
 const lt=await page.evaluate(()=>window.__fz.log.filter(x=>x[0]==='fzed'&&x[1]===48).map(x=>x[2]));
 check(JSON.stringify(lt)==='[0,127]','Loop time sends FZED 48 0, 127 ('+JSON.stringify(lt)+')');
 // RH43: Rate convert sends FZED 49 0, then the rate's zone (9K: 64 + 32 + 8)
 await page.selectOption('#rateTo','2');await page.locator('#rateConv').click();await page.waitForTimeout(400);
 const rc=await page.evaluate(()=>window.__fz.log.filter(x=>x[0]==='fzed'&&x[1]===49).map(x=>x[2]));
 check(JSON.stringify(rc)==='[0,104]','Rate convert sends FZED 49 0, 104 ('+JSON.stringify(rc)+')');
 await page.locator('#autoRoot').click();await page.selectOption('#xfAmt','95');await page.locator('#loopXf').click();await page.waitForTimeout(500);
 const ar=await page.evaluate(()=>[50,51].map(k=>window.__fz.log.filter(x=>x[0]==='fzed'&&x[1]===k).map(x=>x[2])));
 check(JSON.stringify(ar)==='[[0,127],[0,95]]','Auto root sends FZED 50 0, 127; Loop crossfade FZED 51 0, 95 ('+JSON.stringify(ar)+')');
 // RH44: the Sequencer panel sends FZED 52-63 as it is set
 await page.locator('#seqOpen').click();await page.waitForSelector('#seqView[open]',{timeout:5000});
 const srow=t=>page.locator('#seqView .seq-row').filter({has:page.locator(':scope > span:first-child',{hasText:new RegExp('^'+t+'$')})});  // RH45c: the row's own label
 const setRange=async(t,v)=>{await srow(t).locator('input[type=range]').evaluate((e,v)=>{e.value=String(v);e.dispatchEvent(new Event('input'));e.dispatchEvent(new Event('change'));},v);await page.waitForTimeout(250);};
 await srow('Mode').locator('select').selectOption('32');await page.waitForTimeout(250);
 check(await srow('Hits').count()===1&&await srow('Order').count()===0,'EUCLID shows Hits, not Order');
 await setRange('Steps',8);await setRange('Hits',3);
 await srow('Rate').locator('select').selectOption({label:'1/8T'});
 await srow('Output').locator('select').selectOption('32');await srow('Output').locator('input[type=checkbox]').check();
 await srow('SEQ IN').locator('input[type=checkbox]').first().check();await page.waitForTimeout(250);await srow('SEQ IN').locator('input[type=checkbox]').nth(1).check();await setRange('Tempo',60);
 await page.waitForTimeout(600);
 const sq=await page.evaluate(()=>[52,53,54,56,57,61,62].map(k=>window.__fz.log.filter(x=>x[0]==='fzed'&&x[1]===k).map(x=>x[2])));
 check(JSON.stringify(sq)==='[[32],[40],[0],[43],[56],[79,111],[32,96]]','Sequencer: EUCLID, 1/8T, MIDI clock only, 3 hits of 8 steps, SEQ IN 16 + LATCH, + START/STOP (RH44b), CUE + REVERSE ('+JSON.stringify(sq)+')');
 await setRange('Humanise velocity',30);await setRange('Humanise timing',64);await page.waitForTimeout(400);
 const hu=await page.evaluate(()=>[64,65].map(k=>window.__fz.log.filter(x=>x[0]==='fzed'&&x[1]===k).map(x=>x[2])));
 check(JSON.stringify(hu)==='[[30],[64]]','Humanise velocity / timing send FZED 64 30, FZED 65 64 (RH44d) ('+JSON.stringify(hu)+')');
 await srow('Matrix A').locator('select').selectOption({label:'Rate'});await page.waitForTimeout(250);await srow('Step out').locator('input[type=checkbox]').check();await page.waitForTimeout(400);
 const mo=await page.evaluate(()=>[66,68].map(k=>window.__fz.log.filter(x=>x[0]==='fzed'&&x[1]===k).map(x=>x[2])));
 check(JSON.stringify(mo)==='[[12],[127]]','Matrix A Rate sends FZED 66 12; Step out FZED 68 127 (RH45c) ('+JSON.stringify(mo)+')');
 // RH46c: CLOCK (FZED 73); matrix destinations with Sample Start, Loop Start, Loop End last
 await srow('Clock').locator('select').selectOption('72');await page.waitForTimeout(300);
 const ck=await page.evaluate(()=>window.__fz.log.filter(x=>x[0]==='fzed'&&x[1]===73).map(x=>x[2]));
 check(JSON.stringify(ck)==='[72]','Clock Internal sends FZED 73 72 ('+JSON.stringify(ck)+')');
 // RH46: STEP: Record, then REST / TIE / BACK each a rise past 64 and back
 await srow('Mode').locator('select').selectOption('80');await page.waitForTimeout(300);
 check(await srow('Steps').count()===1&&await srow('Scale').count()===0&&await srow('Output').count()===0&&await srow('Range').count()===0,'STEP shows Steps, not Scale / Range / Output (RH46)');
 check(await srow('Steps').locator('button',{hasText:'Rest'}).isDisabled(),'STEP: Rest waits for Record');
 await srow('Steps').locator('input[type=checkbox]').check();await page.waitForTimeout(300);
 for(const t of ['Rest','Tie','Delete']){await srow('Steps').locator('button',{hasText:t}).click();await page.waitForTimeout(150);}
 await page.waitForTimeout(500);
 const sp=await page.evaluate(()=>[52,69,70,71,72].map(k=>window.__fz.log.filter(x=>x[0]==='fzed'&&x[1]===k).map(x=>x[2])));
 check(JSON.stringify(sp)==='[[32,80],[127],[0,64,127,64],[],[0,64]]','STEP sends FZED 52 80; Record FZED 69 127; Rest / Tie FZED 70 0 / 127 then 64; Delete FZED 72 0 then 64 ('+JSON.stringify(sp)+')');
 check(await srow('Position').count()===1,'STEP recording: Position shown (RH46e)');
 await page.locator('#seqView button',{hasText:'Stop'}).click();await page.waitForTimeout(300);
 const st=await page.evaluate(()=>window.__fz.log.filter(x=>x[0]==='fzed'&&x[1]===52).map(x=>x[2]));
 check(JSON.stringify(st)==='[32,80,0]','Stop sends FZED 52 0');
 await page.keyboard.press('Escape');await page.waitForTimeout(200);  // RH46c: matrix destinations, Sample Start / Loop Start / Loop End last
 await page.locator('#navigation [data-group="matrix"]').click();await page.waitForTimeout(200);
 await page.locator('#subviews button',{hasText:'Destination'}).click();await page.waitForTimeout(300);
 const kn=page.locator('#controls [data-slot="0"] .knob');await kn.focus();const dor=[];
 for(let k=0;k<16;k++){await page.keyboard.press(k?'ArrowRight':'Home');await page.waitForTimeout(40);dor.push(await page.locator('#controls [data-slot="0"] output').textContent());}
 check(dor.slice(-3).join('|')==='SAMPLE START|LOOP ST/CAP LEN|LOOP END/CAP RATE'&&dor[8]==='LOOP WINDOW','destinations: Loop Window after LFO1, Sample Start / Loop Start / Loop End last ('+dor.join(', ')+')');
 const armD=await page.evaluate(()=>{const m=window.__fz.midi,o=m.outputs.get('out');o.state='disconnected';m.onstatechange?.({port:{id:'out',type:'output',state:'disconnected'}});const r=document.getElementById('arm').getAttribute('aria-pressed');o.state='connected';return r;});
 check(armD==='false','the chosen output disconnected: output locked');
 check(errors.length===0,'no page errors '+JSON.stringify(errors));
 await browser.close();server.close();console.log(ok?'ALL PASS':'SOME FAIL');process.exit(ok?0:1);
})();
