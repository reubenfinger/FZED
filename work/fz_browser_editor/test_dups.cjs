// RH38d: Get voice from FZ with the MIDI connection opened several times (Connect MIDI clicked again), as on the
// hardware test of 7 Dec 2026, where every FZED message arrived three times and was counted as lost. Each
// requestMIDIAccess gives new input objects (as Chrome does), all on the same wire; then every message is also sent
// twice on purpose. The voice must come through word for word, with no "missing" report.
//   node test_dups.cjs DUMP.json
const {chromium}=require('playwright');
const fs=require('node:fs'),path=require('node:path'),http=require('node:http');
const APP=path.resolve(__dirname,'../../outputs/FZED');
const D=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
const types={'.html':'text/html','.js':'text/javascript','.css':'text/css','.json':'application/json'};
const server=http.createServer((q,r)=>{const u=decodeURIComponent(q.url.split('?')[0]);const f=path.join(APP,u==='/'?'index.html':u);fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);r.end();return;}r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'});r.end(b);});});
const mock=()=>{
 const sent=[],wire=[];
 Object.defineProperty(navigator,'requestMIDIAccess',{value:async o=>{
  const input={id:'in',name:'FZ in',state:'connected',onmidimessage:null};wire.push(input);
  const out={id:'out',name:'FZ out',state:'connected',send:b=>sent.push([...b])};
  return {sysexEnabled:!!(o&&o.sysex),inputs:new Map([['in',input]]),outputs:new Map([['out',out]]),onstatechange:null};}});
 window.__midi={sent,receive:b=>{for(const i of wire)i.onmidimessage?.({data:new Uint8Array(b)});},handlers:()=>wire.filter(i=>i.onmidimessage).length};
};
function split(bs){const m=[];let cur=null;for(const b of bs){if(b===0xf0)cur=[b];else if(cur){cur.push(b);if(b===0xf7){m.push(cur);cur=null;}}}return m;}
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));const url=`http://127.0.0.1:${server.address().port}/`;
 const browser=await chromium.launch();const ctx=await browser.newContext({acceptDownloads:true});await ctx.addInitScript(mock);
 const page=await ctx.newPage();const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto(url);await page.waitForFunction(()=>window.FZ_EDITOR);
 let ok=true;const check=(c,msg)=>{console.log((c?'PASS ':'FAIL ')+msg);ok=ok&&c;};
 for(let k=0;k<3;k++){await page.locator('#connect').click();await page.waitForTimeout(60);}
 await page.selectOption('#inputPort','in');await page.selectOption('#outputPort','out');
 await page.locator('#arm').click();
 await page.locator('#getVoice').click();await page.waitForTimeout(300);
 await page.locator('#connect').click();await page.waitForTimeout(60);
 check(await page.evaluate(()=>window.__midi.handlers())===1,'one input listening after Connect MIDI x4 and the System Exclusive upgrade ('+await page.evaluate(()=>window.__midi.handlers())+')');
 const msgs=split(D.bytes);
 for(const m of msgs){await page.evaluate(b=>{window.__midi.receive(b);window.__midi.receive(b);},m);}
 await page.waitForTimeout(200);
 const info=await page.locator('#dumpInfo').innerText();
 check(/received in/.test(info)&&!/missing/.test(info),'each message heard twice: the voice still received: '+info.replace(/\n/g,' | '));
 await page.evaluate(()=>document.getElementById('sampleView')?.close());
 const [dl]=await Promise.all([page.waitForEvent('download'),page.locator('#dumpInfo button',{hasText:'Save WAV'}).click()]);
 const wav=fs.readFileSync(await dl.path());const n=wav.readUInt32LE(40)/2;const want=D.words.slice(D.start,D.end+1);
 let same=n===want.length;for(let i=0;same&&i<n;i++)if(wav.readInt16LE(44+i*2)!==want[i])same=false;
 check(same,`WAV word for word (${n} words)`);
 const [dl2]=await Promise.all([page.waitForEvent('download'),page.locator('#dumpInfo button',{hasText:'Save diagnostic'}).click()]);
 const diag=fs.readFileSync(await dl2.path(),'utf8');
 check(/repeated copies ignored[^\n]*: [1-9]/.test(diag)&&/MIDI inputs listening: 1/.test(diag),'the diagnostic counts the repeats and the inputs:\n'+diag.split('\n').slice(0,8).join('\n'));
 check(errors.length===0,'no page errors '+JSON.stringify(errors));
 await browser.close();server.close();console.log(ok?'ALL PASS':'SOME FAIL');process.exit(ok?0:1);
})();
