// RH33: the editor's Get voice from FZ, fed the bytes FZED's MIDI SEND gave in the emulator (tests/mdump33.py with
// MDUMP_OUT=file). The WAV it saves must hold the voice's start .. end words exactly, at the voice's rate; the FZED voice
// file the record and every word. Also: a damaged message is reported, not saved.
//   node test_mdump.cjs DUMP.json   (serves outputs/FZED itself)
const {chromium}=require('playwright');
const assert=require('node:assert/strict');
const fs=require('node:fs'),path=require('node:path'),http=require('node:http');
const APP=path.resolve(__dirname,'../../outputs/FZED');
const D=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
const types={'.html':'text/html','.js':'text/javascript','.css':'text/css','.json':'application/json'};
const server=http.createServer((q,r)=>{const f=path.join(APP,decodeURIComponent(q.url.split('?')[0])==='/'?'index.html':decodeURIComponent(q.url.split('?')[0]));fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);r.end();return;}r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'});r.end(b);});});
const mock=()=>{
 const sent=[];const out={id:'out',name:'FZ out',state:'connected',send:b=>sent.push([...b])};
 const input={id:'in',name:'FZ in',state:'connected',onmidimessage:null};
 const midi={sysexEnabled:false,inputs:new Map([['in',input]]),outputs:new Map([['out',out]])};
 Object.defineProperty(navigator,'requestMIDIAccess',{value:async o=>{window.__asked=o;midi.sysexEnabled=!!(o&&o.sysex);return midi;}});
 window.__midi={sent,receive:b=>input.onmidimessage?.({data:new Uint8Array(b)})};
};
function split(bs){const m=[];let cur=null;for(const b of bs){if(b===0xf0)cur=[b];else if(cur){cur.push(b);if(b===0xf7){m.push(cur);cur=null;}}}return m;}
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));const url=`http://127.0.0.1:${server.address().port}/`;
 const browser=await chromium.launch();const ctx=await browser.newContext({acceptDownloads:true});await ctx.addInitScript(mock);
 const page=await ctx.newPage();const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto(url);await page.waitForFunction(()=>window.FZ_EDITOR);
 let ok=true;const check=(c,msg)=>{console.log((c?'PASS ':'FAIL ')+msg);ok=ok&&c;};
 await page.locator('#connect').click();await page.waitForTimeout(100);
 await page.selectOption('#inputPort','in');await page.selectOption('#outputPort','out');
 await page.locator('#arm').click();
 await page.locator('#getVoice').click();await page.waitForTimeout(300);
 const sent=await page.evaluate(()=>window.__midi.sent);
 const ccs=sent.filter(m=>(m[0]&0xf0)===0xb0).map(m=>[m[1],m[2]]);
 check(JSON.stringify(ccs.slice(-8))===JSON.stringify([[10,88],[11,45],[10,89],[11,0],[10,88],[11,45],[10,89],[11,127]]),'Get voice sends FZED 45 = 0 then 127 ('+JSON.stringify(ccs.slice(-8))+')');
 check((await page.evaluate(()=>window.__asked))?.sysex===true,'asks for System Exclusive access');
 const msgs=split(D.bytes);
 for(const m of msgs)await page.evaluate(b=>window.__midi.receive(b),m);
 await page.waitForTimeout(200);
 const info=await page.locator('#dumpInfo').innerText();
 check(/received in/.test(info),'the voice received: '+info.replace(/\n/g,' | '));
 check(await page.locator('#sampleView[open]').count()===1,'the received voice opens in the sample view');
 await page.evaluate(()=>document.getElementById('sampleView').close());
 const [dl]=await Promise.all([page.waitForEvent('download'),page.locator('#dumpInfo button',{hasText:'Save WAV'}).click()]);
 const wav=fs.readFileSync(await dl.path());
 const n=(wav.readUInt32LE(40))/2,rate=wav.readUInt32LE(24);
 const want=D.words.slice(D.start,D.end+1);let same=n===want.length&&rate===D.rate;
 for(let i=0;same&&i<n;i++)if(wav.readInt16LE(44+i*2)!==want[i])same=false;
 check(same,`WAV: ${n} words at ${rate} Hz, word for word (${dl.suggestedFilename()})`);
 const [dl2]=await Promise.all([page.waitForEvent('download'),page.locator('#dumpInfo button',{hasText:'Save FZED voice'}).click()]);
 const fv=fs.readFileSync(await dl2.path());
 let same2=fv.slice(0,8).toString()==='FZEDVOX1'&&fv.readUInt32LE(8+0xc0)===D.words.length;
 for(let i=0;same2&&i<D.words.length;i++)if(fv.readInt16LE(12+0xc0+i*2)!==D.words[i])same2=false;
 check(same2,`FZED voice file: the record and all ${D.words.length} words (${dl2.suggestedFilename()})`);
 // a damaged message: one byte changed
 await page.locator('#getVoice').click();await page.waitForTimeout(200);
 const bad=msgs.map(m=>m.slice());bad[3][20]^=1;
 for(const m of bad)await page.evaluate(b=>window.__midi.receive(b),m);
 await page.waitForTimeout(200);
 const info2=await page.locator('#dumpInfo').innerText();
 check(/missing or damaged/.test(info2)&&!/Save WAV\s*Save FZED/i.test(info2)&&/Save diagnostic/i.test(info2),'a damaged message: reported; a gapped WAV and the diagnostic offered ('+info2.replace(/\n/g,' | ')+')');
 const [dl3]=await Promise.all([page.waitForEvent('download'),page.locator('#dumpInfo button',{hasText:'Save diagnostic'}).click()]);
 const diag=fs.readFileSync(await dl3.path(),'utf8');
 check(/1 × checksum \(type 2, 121 bytes\)/.test(diag)&&/damaged messages/.test(diag),'the diagnostic names the damaged message:\n'+diag.split('\n').slice(0,14).join('\n'));
 check(errors.length===0,'no page errors '+JSON.stringify(errors));
 await browser.close();server.close();console.log(ok?'ALL PASS':'SOME FAIL');process.exit(ok?0:1);
})();
