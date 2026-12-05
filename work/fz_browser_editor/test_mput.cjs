// RH34: the editor's Send voice to FZ, against a model of FZED's answers (as fx/ov22.asm: 21 s q). Sends an FZED voice
// file (made from the RH33 dump test's words) and a 44.1 kHz WAV at 18 kHz; a message the model damages is sent again.
// The editor's messages for the voice file are written to OUT.json for tests/mrecv34e.py (the emulator takes them).
//   node test_mput.cjs DUMP.json OUT.json
const {chromium}=require('playwright');
const fs=require('node:fs'),path=require('node:path'),http=require('node:http'),os=require('node:os');
const APP=path.resolve(__dirname,'../../outputs/FZED');
const D=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
const types={'.html':'text/html','.js':'text/javascript','.css':'text/css'};
const server=http.createServer((q,r)=>{const u=decodeURIComponent(q.url.split('?')[0]);const f=path.join(APP,u==='/'?'index.html':u);fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);r.end();return;}r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'});r.end(b);});});
const mock=()=>{
 const log=[];let expect=0,damageOnce=new Set([3]);const input={id:'in',name:'FZ in',state:'connected',onmidimessage:null};
 const reply=(s,q)=>setTimeout(()=>input.onmidimessage?.({data:new Uint8Array([0xf0,0x7d,0x46,0x5a,0x21,s,q&0x7f,q>>7,0xf7])}),5);
 const fz=b=>{if(b[0]!==0xf0||b[1]!==0x7d)return;log.push([...b]);const t=b[4],body=b.slice(5,b.length-2),ok=(body.reduce((a,x)=>a+x,0)&0x7f)===b[b.length-2];
  if(t===0x11){expect=0;reply(ok?0:5,0);}
  else if(t===0x12){const q=body[0]|body[1]<<7;if(damageOnce.has(q)){damageOnce.delete(q);reply(1,expect);return;}if(ok&&q===expect)expect++;reply(ok&&q===expect-1?0:1,expect);}
  else if(t===0x13)reply(4,7);};
 const out={id:'out',name:'FZ out',state:'connected',send:b=>fz(b)};
 const midi={sysexEnabled:false,inputs:new Map([['in',input]]),outputs:new Map([['out',out]])};
 Object.defineProperty(navigator,'requestMIDIAccess',{value:async o=>{midi.sysexEnabled=!!(o&&o.sysex);return midi;}});
 window.__fz={log};
};
function unpack(d){const o=[];for(let k=0;k<d.length;k+=8){const t=d[k];for(let i=1;i<8;i++)o.push(d[k+i]|((t>>(i-1))&1)<<7);}return o;}
function decode(log){let n=0,rec=null,given=0;const words=[];const seen=new Set();for(const m of log){const t=m[4],b=m.slice(5,m.length-2);
 if(t===0x11){given=b[1];n=b[2]|b[3]<<7|b[4]<<14;rec=unpack(b.slice(5)).slice(0,0xc0);}
 if(t===0x12){const q=b[0]|b[1]<<7;if(seen.has(q))continue;seen.add(q);const u=unpack(b.slice(2));for(let i=0;i<35;i++){let w=u[2*i]|u[2*i+1]<<8;if(w>32767)w-=65536;words[q*35+i]=w;}}}
 return{n,rec,given,words:words.slice(0,n)};}
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));const url=`http://127.0.0.1:${server.address().port}/`;
 const tmp=fs.mkdtempSync(path.join(os.tmpdir(),'mput'));
 // an FZED voice file: a record (area at 40000h, start 10, end n-1) and the dump test's words
 const n=D.words.length,rec=Buffer.alloc(0xc0);const w32=(o,v)=>rec.writeUInt32LE(v,o);w32(0,0x40000);w32(4,0x40000+n);w32(8,0x40000+10);w32(12,0x40000+n-1);rec.writeUInt16LE(0x1d7,0x10);rec[0xb1]=3;rec.write('ROUND TRIP  ',0xb2,'latin1');
 const fv=Buffer.alloc(12+0xc0+n*2);fv.write('FZEDVOX1',0,'latin1');rec.copy(fv,8);fv.writeUInt32LE(n,8+0xc0);D.words.forEach((w,i)=>fv.writeInt16LE(w,12+0xc0+i*2));
 const fvp=path.join(tmp,'ROUND.fzedv');fs.writeFileSync(fvp,fv);
 // a WAV: 0.5 s of 441 Hz at 44.1 kHz, 16-bit mono
 const N=22050,wav=Buffer.alloc(44+N*2);wav.write('RIFF',0);wav.writeUInt32LE(36+N*2,4);wav.write('WAVEfmt ',8);wav.writeUInt32LE(16,16);wav.writeUInt16LE(1,20);wav.writeUInt16LE(1,22);wav.writeUInt32LE(44100,24);wav.writeUInt32LE(88200,28);wav.writeUInt16LE(2,32);wav.writeUInt16LE(16,34);wav.write('data',36);wav.writeUInt32LE(N*2,40);
 for(let i=0;i<N;i++)wav.writeInt16LE(Math.round(16000*Math.sin(2*Math.PI*441*i/44100)),44+i*2);
 const wp=path.join(tmp,'my sine.wav');fs.writeFileSync(wp,wav);
 const browser=await chromium.launch();const ctx=await browser.newContext();await ctx.addInitScript(mock);
 const page=await ctx.newPage();const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto(url);await page.waitForFunction(()=>window.FZ_EDITOR);
 let ok=true;const check=(c,msg)=>{console.log((c?'PASS ':'FAIL ')+msg);ok=ok&&c;};
 await page.locator('#connect').click();await page.waitForTimeout(100);
 await page.selectOption('#inputPort','in');await page.selectOption('#outputPort','out');await page.locator('#arm').click();
 // 1. the voice file
 let [fc]=await Promise.all([page.waitForEvent('filechooser'),page.locator('#sendVoice').click()]);await fc.setFiles(fvp);
 await page.waitForFunction(()=>/is V07/.test(document.getElementById('dumpInfo').innerText),null,{timeout:20000}).catch(()=>{});
 let info=await page.locator('#dumpInfo').innerText();let log=await page.evaluate(()=>window.__fz.log);
 let d=decode(log);
 check(/ROUND TRIP is V07/.test(info),'voice file: '+info.replace(/\n/g,' | '));
 check(d.given===1&&d.n===n&&JSON.stringify(d.words)===JSON.stringify(D.words)&&Buffer.from(d.rec).equals(rec),`its record and ${n} words in the messages, as in the file`);
 check(log.filter(m=>m[4]===0x12&&((m[5]|m[6]<<7)===3)).length>=2,'the damaged message (3) sent again');
 fs.writeFileSync(process.argv[3],JSON.stringify({messages:log,words:D.words,rec:[...rec]}));
 // 2. a WAV at 18 kHz
 await page.evaluate(()=>window.__fz.log.length=0);
 [fc]=await Promise.all([page.waitForEvent('filechooser'),page.locator('#sendVoice').click()]);await fc.setFiles(wp);
 await page.waitForTimeout(200);await page.selectOption('#dumpInfo select','1');
 await page.locator('#dumpInfo button',{hasText:'Send to FZ'}).click();
 await page.waitForFunction(()=>/is V07/.test(document.getElementById('dumpInfo').innerText),null,{timeout:20000}).catch(()=>{});
 info=await page.locator('#dumpInfo').innerText();log=await page.evaluate(()=>window.__fz.log);d=decode(log);
 const want=Math.round(N*18000/44100);const name=String.fromCharCode(...d.rec.slice(0xb2,0xbe));
 const peak=Math.max(...d.words.map(Math.abs));
 // 441 Hz at 18 kHz: ~40.8 words a cycle; count rising zero crossings
 let zc=0;for(let i=1;i<d.words.length;i++)if(d.words[i-1]<0&&d.words[i]>=0)zc++;
 check(/MY SINE is V07/.test(info),'WAV: '+info.replace(/\n/g,' | '));
 check(d.given===0&&d.rec[0xb1]===1&&name==='MY SINE     '&&Math.abs(d.n-want)<=2,`resampled to 18 kHz: ${d.n} words (about ${want}), rate code ${d.rec[0xb1]}, name '${name}', no record (the FZ's edit voice is the template)`);
 check(peak>15000&&peak<16600&&Math.abs(zc-220)<=2,`the sound kept: peak ${peak} (16000 sent), ${zc} cycles (220)`);
 check(errors.length===0,'no page errors '+JSON.stringify(errors));
 await browser.close();server.close();console.log(ok?'ALL PASS':'SOME FAIL');process.exit(ok?0:1);
})();
