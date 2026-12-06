// RH39: number keys 1-0 play an octave (- / + move it); in the sample view with cuts, the slices sit on keys as CHOP's
// bank would (One key each from C2) and 1-0 play slices 1-10 (- / + the next ten).   node test_keys.cjs
const {chromium}=require('playwright');const fs=require('fs'),path=require('path'),http=require('http'),os=require('os');
const APP=path.resolve(__dirname,'../../outputs/FZED');const types={'.html':'text/html','.js':'text/javascript','.css':'text/css'};
const server=http.createServer((q,r)=>{const u=decodeURIComponent(q.url.split('?')[0]);const f=path.join(APP,u==='/'?'index.html':u);fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);r.end();return;}r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'});r.end(b);});});
function wav(s,rate=44100){const N=s.length,b=Buffer.alloc(44+N*2);b.write('RIFF',0);b.writeUInt32LE(36+N*2,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(rate,24);b.writeUInt32LE(rate*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(N*2,40);s.forEach((v,i)=>b.writeInt16LE(Math.round(v),44+i*2));return b;}
const mock=()=>{const sent=[];const out={id:'out',name:'FZ out',state:'connected',send:b=>sent.push([...b])};const input={id:'in',name:'FZ in',state:'connected',onmidimessage:null};
 const midi={sysexEnabled:false,inputs:new Map([['in',input]]),outputs:new Map([['out',out]])};Object.defineProperty(navigator,'requestMIDIAccess',{value:async o=>{midi.sysexEnabled=!!(o&&o.sysex);return midi;}});window.__midi={sent};};
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const b=await chromium.launch({args:['--autoplay-policy=no-user-gesture-required']});const ctx=await b.newContext();await ctx.addInitScript(mock);const page=await ctx.newPage();const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto(`http://127.0.0.1:${server.address().port}/`);await page.waitForFunction(()=>window.FZ_EDITOR);
 let ok=true;const check=(c,m)=>{console.log((c?'PASS ':'FAIL ')+m);ok=ok&&c;};
 await page.locator('#connect').click();await page.waitForTimeout(100);await page.selectOption('#outputPort','out');await page.locator('#arm').click();
 // 1. view closed: 1 plays C of the keyboard's octave to the FZ; - moves the octave down
 const notesOn=async()=>(await page.evaluate(()=>window.__midi.sent)).filter(m=>(m[0]&0xf0)===0x90&&m[2]>0).map(m=>m[1]);
 await page.locator('body').click({position:{x:5,y:5}});
 const oct=await page.evaluate(()=>window.FZ_EDITOR.octave);
 await page.keyboard.press('1');await page.keyboard.press('3');await page.keyboard.press('-');await page.keyboard.press('1');await page.waitForTimeout(100);
 const on=await notesOn();
 check(JSON.stringify(on.slice(-3))===JSON.stringify([12*(oct+1),12*(oct+1)+4,12*oct]),`keys 1, 3, -, 1 play notes ${on.slice(-3)} (octave C${oct}, then C${oct-1})`);
 // 2. sample view with four slices
 const hits=[];for(let h=0;h<4;h++)for(let i=0;i<8820;i++)hits.push(i<8000?14000*Math.sin(i*0.07*(h+1))*Math.exp(-i/1500):0);
 const wp=path.join(fs.mkdtempSync(path.join(os.tmpdir(),'k')),'hits.wav');fs.writeFileSync(wp,wav(hits));
 const [fc]=await Promise.all([page.waitForEvent('filechooser'),page.locator('#sendVoice').click()]);await fc.setFiles(wp);await page.waitForSelector('#sampleView[open]');await page.waitForTimeout(300);
 await page.selectOption('#smpChopMode','grid');await page.fill('#smpChopN','4');await page.locator('#sampleView button',{hasText:'Find cuts'}).click();
 const sl=await page.evaluate(()=>{const s=window.FZ_EDITOR.sample;const b=[s.start,...s.cuts,s.end+1];return b.slice(0,-1).map((x,i)=>[x,b[i+1]-1]);});
 const voice=()=>page.evaluate(()=>[...window.FZ_EDITOR.sampleVoices.values()].map(v=>({note:v.note,ls:v.ls,le:v.le,pr:+v.src.playbackRate.value.toFixed(3)})));
 await page.locator('#smpName').click();await page.locator('#sampleView h2').click();
 await page.keyboard.down('3');await page.waitForTimeout(80);let v=await voice();await page.keyboard.up('3');
 check(v.length===1&&v[0].note===38&&v[0].ls===sl[2][0]&&v[0].le===sl[2][1]&&v[0].pr===1,`key 3: slice 3 on D2 (38), at its own pitch ${JSON.stringify(v)}`);
 const sent0=(await notesOn()).length;
 await page.keyboard.down('5');await page.waitForTimeout(80);v=await voice();await page.keyboard.up('5');
 check(v.length===0&&(await notesOn()).length===sent0,'key 5: no fifth slice, silent (and the FZ is not played)');
 // on-screen key C#2 (37) plays slice 2
 await page.evaluate(()=>{});const k=page.locator('#keys .key[aria-label="Note 37"]');
 if(await k.count()){const bx=await k.boundingBox();await page.mouse.move(bx.x+bx.width/2,bx.y+bx.height*0.4);await page.mouse.down();await page.waitForTimeout(80);v=await voice();await page.mouse.up();check(v.length===1&&v[0].ls===sl[1][0],'on-screen C#2: slice 2');}
 else{await page.locator('#octaveDown').click();await page.waitForTimeout(50);const k2=page.locator('#keys .key[aria-label="Note 37"]');const bx=await k2.boundingBox();await page.mouse.move(bx.x+bx.width/2,bx.y+bx.height*0.4);await page.mouse.down();await page.waitForTimeout(80);v=await voice();await page.mouse.up();check(v.length===1&&v[0].ls===sl[1][0],'on-screen C#2: slice 2');}
 // Spread: slice 1 spans 36-50 (61/4 = 15 keys), original 43
 await page.selectOption('#smpChopLay','1');await page.locator('#sampleView h2').click();
 await page.keyboard.down('1');await page.waitForTimeout(80);v=await voice();await page.keyboard.up('1');
 check(v.length===1&&v[0].note===43&&v[0].ls===sl[0][0],'Spread: key 1 plays slice 1 at its original key G2 (43) '+JSON.stringify(v));
 check(errors.length===0,'no page errors '+JSON.stringify(errors));
 await b.close();server.close();console.log(ok?'ALL PASS':'SOME FAIL');process.exit(ok?0:1);})();
