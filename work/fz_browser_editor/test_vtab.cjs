// RH37: FZ voices: the editor asks for FZED 46 and shows the 64 records the emulator sent (tests/vtab37.py VTAB_OUT).
//   node test_vtab.cjs VTAB.json
const {chromium}=require('playwright');const fs=require('fs'),path=require('path'),http=require('http');
const APP=path.resolve(__dirname,'../../outputs/FZED');const V=JSON.parse(fs.readFileSync(process.argv[2],'utf8'));
const types={'.html':'text/html','.js':'text/javascript','.css':'text/css'};
const server=http.createServer((q,r)=>{const u=decodeURIComponent(q.url.split('?')[0]);const f=path.join(APP,u==='/'?'index.html':u);fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);r.end();return;}r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'});r.end(b);});});
const mock=()=>{const sent=[];const out={id:'out',name:'FZ out',state:'connected',send:b=>sent.push([...b])};const input={id:'in',name:'FZ in',state:'connected',onmidimessage:null};
 const midi={sysexEnabled:false,inputs:new Map([['in',input]]),outputs:new Map([['out',out]])};Object.defineProperty(navigator,'requestMIDIAccess',{value:async o=>{midi.sysexEnabled=!!(o&&o.sysex);return midi;}});
 window.__midi={sent,receive:b=>input.onmidimessage?.({data:new Uint8Array(b)})};};
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const b=await chromium.launch();const ctx=await b.newContext();await ctx.addInitScript(mock);const page=await ctx.newPage();const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto(`http://127.0.0.1:${server.address().port}/`);await page.waitForFunction(()=>window.FZ_EDITOR);
 let ok=true;const check=(c,m)=>{console.log((c?'PASS ':'FAIL ')+m);ok=ok&&c;};
 await page.locator('#connect').click();await page.waitForTimeout(100);await page.selectOption('#inputPort','in');await page.selectOption('#outputPort','out');await page.locator('#arm').click();
 await page.locator('#fzVoices').click();await page.waitForTimeout(300);
 const ccs=(await page.evaluate(()=>window.__midi.sent)).filter(m=>(m[0]&0xf0)===0xb0).map(m=>[m[1],m[2]]);
 check(JSON.stringify(ccs.slice(-8))===JSON.stringify([[10,88],[11,46],[10,89],[11,0],[10,88],[11,46],[10,89],[11,127]]),'FZ voices sends FZED 46 = 0 then 127');
 for(const m of V.messages)await page.evaluate(x=>window.__midi.receive(x),m);await page.waitForTimeout(200);
 const txt=(await page.locator('#voiceTable').innerText().catch(()=>''))+'\n'+(await page.locator('#voiceTable pre').textContent().catch(()=>''));  // RH40: the full table is folded away (details)
 check(/64/.test(txt)||/voice\(s\) with a sound/.test(txt),'the table opens: '+txt.split('\n').slice(0,4).join(' | '));
 check((txt.match(/^\s*\d+ /gm)||[]).length>=64,'64 rows');
 check(errors.length===0,'no page errors '+JSON.stringify(errors));
 await b.close();server.close();console.log(ok?'ALL PASS':'SOME FAIL');process.exit(ok?0:1);})();
