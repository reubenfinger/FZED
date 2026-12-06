// RH39: the sample view's playback follows edits; the editor's keyboard plays the sample (pitched from the root key)
// while the view is open; undo / redo (buttons and Ctrl-Z / Ctrl-Shift-Z) for edits and settings.   node test_smplive.cjs
const {chromium}=require('playwright');const fs=require('fs'),path=require('path'),http=require('http'),os=require('os');
const APP=path.resolve(__dirname,'../../outputs/FZED');const types={'.html':'text/html','.js':'text/javascript','.css':'text/css'};
const server=http.createServer((q,r)=>{const u=decodeURIComponent(q.url.split('?')[0]);const f=path.join(APP,u==='/'?'index.html':u);fs.readFile(f,(e,b)=>{if(e){r.writeHead(404);r.end();return;}r.writeHead(200,{'content-type':types[path.extname(f)]||'application/octet-stream'});r.end(b);});});
function wav(s,rate=44100){const N=s.length,b=Buffer.alloc(44+N*2);b.write('RIFF',0);b.writeUInt32LE(36+N*2,4);b.write('WAVEfmt ',8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22);b.writeUInt32LE(rate,24);b.writeUInt32LE(rate*2,28);b.writeUInt16LE(2,32);b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(N*2,40);s.forEach((v,i)=>b.writeInt16LE(Math.round(v),44+i*2));return b;}
(async()=>{await new Promise(r=>server.listen(0,'127.0.0.1',r));const b=await chromium.launch({args:['--autoplay-policy=no-user-gesture-required']});const page=await b.newPage();const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto(`http://127.0.0.1:${server.address().port}/`);await page.waitForFunction(()=>window.FZ_EDITOR);
 let ok=true;const check=(c,m)=>{console.log((c?'PASS ':'FAIL ')+m);ok=ok&&c;};
 const wp=path.join(fs.mkdtempSync(path.join(os.tmpdir(),'sl')),'tone.wav');fs.writeFileSync(wp,wav(Array.from({length:44100},(_,i)=>8000*Math.sin(2*Math.PI*220*i/44100))));
 const [fc]=await Promise.all([page.waitForEvent('filechooser'),page.locator('#sendVoice').click()]);await fc.setFiles(wp);await page.waitForSelector('#sampleView[open]');await page.waitForTimeout(300);
 const st=()=>page.evaluate(()=>{const v=[...window.FZ_EDITOR.sampleVoices.values()];return v.map(x=>{const d=x.src.buffer.getChannelData(0);let p=0;for(const y of d)p=Math.max(p,Math.abs(y));return{note:x.note,pr:+x.src.playbackRate.value.toFixed(4),peak:+p.toFixed(3),rate:x.src.buffer.sampleRate,loop:x.src.loop};});});
 await page.locator('#sampleView button',{hasText:/^Play$/i}).click();await page.waitForTimeout(100);
 let s1=await st();check(s1.length===1&&s1[0].loop,'Play: one voice, looping '+JSON.stringify(s1));
 await page.locator('#sampleView button',{hasText:'Normalise'}).click();await page.waitForTimeout(150);
 let s2=await st();check(s2.length===1&&Math.abs(s2[0].peak-0.98)<0.01&&s1[0].peak<0.3,`normalise while playing: the playing sound now peaks ${s2[0]?.peak} (was ${s1[0].peak})`);
 await page.selectOption('#smpRate','2');await page.waitForTimeout(500);
 let s3=await st();check(s3.length===1&&s3[0].rate===9000,'rate to 9 kHz while playing: the playing buffer is 9 kHz '+JSON.stringify(s3));
 await page.selectOption('#smpLoop','one');await page.waitForTimeout(150);let s4=await st();check(s4.every(x=>!x.loop),'One-shot while playing: no longer loops');
 await page.locator('#sampleView button',{hasText:/^Stop$/i}).click();
 // undo / redo
 await page.focus('#smpGain');await page.keyboard.press('Control+z');await page.waitForTimeout(100);
 check(await page.inputValue('#smpLoop')==='loop','Ctrl-Z: back to Loop');
 await page.keyboard.press('Control+z');await page.waitForTimeout(400);
 check(await page.inputValue('#smpRate')==='1','Ctrl-Z again: back to 18 kHz');
 await page.keyboard.press('Control+Shift+z');await page.waitForTimeout(400);
 check(await page.inputValue('#smpRate')==='2','Ctrl-Shift-Z: redo, 9 kHz again');
 // the editor's keyboard plays the sample, pitched from the root
 const root=Number(await page.inputValue('#smpRoot'));
 const key=page.locator('#keys .key').nth(12);const lab=await key.getAttribute('aria-label');const note=Number(lab.split(' ')[1]);
 const box=await key.boundingBox();await page.mouse.move(box.x+box.width/2,box.y+box.height-10);await page.mouse.down();await page.waitForTimeout(100);
 let s5=await st();check(s5.length===1&&s5[0].note===note&&Math.abs(s5[0].pr-Math.pow(2,(note-root)/12))<1e-3,`on-screen key ${note} plays it at ${s5[0]?.pr} (root ${root})`);
 await page.mouse.up();await page.waitForTimeout(200);let s6=await st();check(s6.length===0,'key up: it stops');
 check(errors.length===0,'no page errors '+JSON.stringify(errors));
 await b.close();server.close();console.log(ok?'ALL PASS':'SOME FAIL');process.exit(ok?0:1);})();
