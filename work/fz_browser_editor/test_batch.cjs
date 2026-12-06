// RH38: batch and chop to the FZ as a bank, against a model of FZED's answers. Drops three WAVs (Spread layout), then
// chops a WAV of four hits by transients and sends the slices (One key). The messages go to OUT.json for
// tests/bank38e.py (the emulator takes them).   node test_batch.cjs OUT.json
const {chromium}=require('playwright');const fs=require('fs'),path=require('path'),http=require('http');
const APP=path.resolve(__dirname,'../../outputs/FZED');const types={'.html':'text/html','.js':'text/javascript','.css':'text/css'};
const server=http.createServer((q,r)=>{const u=decodeURIComponent(q.url.split('?')[0]);const f=path.join(APP,u==='/'?'index.html':u);fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);r.end();return;}r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'});r.end(b);});});
const mock=()=>{const log=[];let expect=0,voice=4;const input={id:'in',name:'FZ in',state:'connected',onmidimessage:null};
 const reply=(s,q)=>setTimeout(()=>input.onmidimessage?.({data:new Uint8Array([0xf0,0x7d,0x46,0x5a,0x21,s,q&0x7f,q>>7,0xf7])}),3);
 const fz=b=>{if(b[0]!==0xf0||b[1]!==0x7d)return;log.push([...b]);const t=b[4],body=b.slice(5,b.length-2),ok=(body.reduce((a,x)=>a+x,0)&0x7f)===b[b.length-2];
  if(t===0x11){expect=0;reply(ok?0:5,0);}else if(t===0x12){const q=body[0]|body[1]<<7;if(ok&&q===expect)expect++;reply(ok&&q===expect-1?0:1,expect);}
  else if(t===0x13)reply(4,++voice);else if(t===0x14)reply(ok?0:5,2);else if(t===0x15)reply(ok?0:5,body[0]+body[1]);};
 const out={id:'out',name:'FZ out',state:'connected',send:b=>fz(b)};const midi={sysexEnabled:false,inputs:new Map([['in',input]]),outputs:new Map([['out',out]])};
 Object.defineProperty(navigator,'requestMIDIAccess',{value:async o=>{midi.sysexEnabled=!!(o&&o.sysex);return midi;}});window.__fz={log};};
function wav(samples,rate=44100){const N=samples.length,b=Buffer.alloc(44+N*2);b.write('RIFF',0);b.writeUInt32LE(36+N*2,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(rate,24);b.writeUInt32LE(rate*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(N*2,40);samples.forEach((v,i)=>b.writeInt16LE(Math.round(v),44+i*2));return b;}
const r32=(r,o)=>r[o]|r[o+1]<<8|r[o+2]<<16;
function unpack(d){const o=[];for(let k=0;k<d.length;k+=8){const t=d[k];for(let i=1;i<8;i++)o.push(d[k+i]|((t>>(i-1))&1)<<7);}return o;}
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const b=await chromium.launch();const ctx=await b.newContext();await ctx.addInitScript(mock);const page=await ctx.newPage();const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto(`http://127.0.0.1:${server.address().port}/`);await page.waitForFunction(()=>window.FZ_EDITOR);
 let ok=true;const check=(c,m)=>{console.log((c?'PASS ':'FAIL ')+m);ok=ok&&c;};
 await page.locator('#connect').click();await page.waitForTimeout(100);await page.selectOption('#inputPort','in');await page.selectOption('#outputPort','out');await page.locator('#arm').click();
 // 1. three WAVs dropped
 const files=[1,2,3].map(k=>({name:`drum ${k}.wav`,data:[...wav(Array.from({length:4410*k},(_,i)=>12000*Math.sin(i*0.05*k)*Math.exp(-i/3000)))]}));
 await page.evaluate(fs_=>{const dt=new DataTransfer();for(const f of fs_)dt.items.add(new File([new Uint8Array(f.data)],f.name,{type:'audio/wav'}));window.dispatchEvent(new DragEvent('drop',{dataTransfer:dt,bubbles:true,cancelable:true}));},files);
 await page.waitForSelector('#batchView[open]');await page.waitForTimeout(500);
 check((await page.locator('#batList .bat-row').count())===3,'three dropped files in the batch: '+(await page.locator('#batFacts').innerText()));
 await page.selectOption('#batLay','1');await page.fill('#batBank','MY DRUMS');
 await page.locator('#batchView button',{hasText:'Send all to FZ'}).click();
 await page.waitForFunction(()=>/voice\(s\) sent/.test(document.getElementById('dumpInfo').innerText),null,{timeout:30000}).catch(()=>{});
 let info=await page.locator('#dumpInfo').innerText();let log=await page.evaluate(()=>window.__fz.log);
 const heads=log.filter(m=>m[4]===0x11).map(m=>unpack(m.slice(10,m.length-2)).slice(0,0xc0));
 const keys=heads.map(r=>[r[0xae],r[0xaf],r[0xb0]]);
 check(/3 voice\(s\) sent.*bank 2 MY DRUMS/.test(info),'sent: '+info);
 check(JSON.stringify(keys)===JSON.stringify([[55,36,46],[75,56,66],[95,76,86]])&&heads.every(r=>r[0x12]===8),'Spread keys 36-55 / 56-75 / 76-95 (as CHKEY: 20 keys each), one-shot: '+JSON.stringify(keys));
 const bk=log.filter(m=>m[4]===0x14),pl=log.filter(m=>m[4]===0x15);
 check(bk.length===1&&bk[0][5]===3&&String.fromCharCode(...bk[0].slice(6,18))==='MY DRUMS    '&&pl.length===1&&JSON.stringify(pl[0].slice(5,7+12))===JSON.stringify([0,3,5,55,36,46,6,75,56,66,7,95,76,86]),'bank: 3 places, voices 5-7 with their keys');
 fs.writeFileSync(process.argv[2],JSON.stringify({messages:log}));
 // 2. a chop: four hits, found by transients, sent as One key
 await page.evaluate(()=>window.__fz.log.length=0);
 const hits=[];for(let h=0;h<4;h++)for(let i=0;i<8820;i++)hits.push(i<8000?14000*Math.sin(i*0.07*(h+1))*Math.exp(-i/1500):0);
 fs.writeFileSync('/tmp/claude-0/hits.wav',wav(hits));
 const [fc]=await Promise.all([page.waitForEvent('filechooser'),page.locator('#sendVoice').click()]);await fc.setFiles('/tmp/claude-0/hits.wav');
 await page.waitForSelector('#sampleView[open]');await page.waitForTimeout(300);
 await page.locator('#sampleView button',{hasText:'Find cuts'}).click();
 const cuts=await page.evaluate(()=>window.FZ_EDITOR.sample.cuts.slice());
 check(cuts.length===3,'transients: 3 cuts, 4 slices '+JSON.stringify(cuts));
 await page.locator('#sampleView button',{hasText:'Slices to batch'}).click();await page.waitForSelector('#batchView[open]');
 const names=await page.locator('#batList .bat-name').allInnerTexts();
 check(names.length===4&&names[0]==='HITS 01'&&names[3]==='HITS 04','four slices in the batch: '+names.join(', '));
 await page.selectOption('#batLay','0');await page.locator('#batchView button',{hasText:'Send all to FZ'}).click();
 await page.waitForFunction(()=>/4 voice\(s\) sent/.test(document.getElementById('dumpInfo').innerText),null,{timeout:30000}).catch(()=>{});
 log=await page.evaluate(()=>window.__fz.log);const k2=log.filter(m=>m[4]===0x11).map(m=>{const r=unpack(m.slice(10,m.length-2));return r[0xb0];});
 check(JSON.stringify(k2)===JSON.stringify([36,37,38,39])&&log.filter(m=>m[4]===0x14).length===1,'One key: C2, C#2, D2, D#2, as a bank HITS');
 check(errors.length===0,'no page errors '+JSON.stringify(errors));
 await b.close();server.close();console.log(ok?'ALL PASS':'SOME FAIL');process.exit(ok?0:1);})();
