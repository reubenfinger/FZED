// RH41: outputs/FZED/lucide.min.js = only the icons the editor uses (about 45 of lucide's 1,600), with the same
// createIcons() behaviour (lucide's replaceElement: data-lucide, 'lucide lucide-<name>' classes, aria-hidden, the
// element's own attributes kept). Source: vendor/lucide-1.8.0.min.js (ISC, LUCIDE_LICENSE). Run after editing the
// editor:  node work/fz_browser_editor/build_icons.cjs
const fs=require('node:fs'),path=require('node:path'),vm=require('node:vm');
const here=__dirname,app=path.resolve(here,'../../outputs/FZED');
const full=fs.readFileSync(path.join(here,'vendor/lucide-1.8.0.min.js'),'utf8');
const ctx={};ctx.self=ctx;ctx.window=ctx;vm.createContext(ctx);vm.runInContext(full,ctx);
const icons=ctx.lucide.icons;
const pascal=n=>n.replace(/^([a-z])|[-_]+(\w)/g,(m,a,b)=>(a||b).toUpperCase());
const src=fs.readFileSync(path.join(app,'editor.js'),'utf8')+fs.readFileSync(path.join(app,'index.html'),'utf8');
const used=[...new Set([...src.matchAll(/['"]([a-z][a-z0-9-]*)['"]/g)].map(m=>m[1]))].filter(n=>icons[pascal(n)]).sort();
const data={};for(const n of used)data[n]=icons[pascal(n)];
const header=full.slice(0,full.indexOf('*/')+2);
const out=header+`
/* FZED subset (build_icons.cjs): ${used.length} icons: ${used.join(' ')} */
(function(){"use strict";
var I=${JSON.stringify(data)};
var D={xmlns:"http://www.w3.org/2000/svg",width:24,height:24,viewBox:"0 0 24 24",fill:"none",stroke:"currentColor","stroke-width":2,"stroke-linecap":"round","stroke-linejoin":"round"};
function mk(t,a,k){var e=document.createElementNS("http://www.w3.org/2000/svg",t);for(var n in a)e.setAttribute(n,String(a[n]));(k||[]).forEach(function(c){e.appendChild(mk(c[0],c[1],c[2]));});return e;}
function cls(v){return typeof v=="string"?v.split(" "):[];}
function rep(el){var name=el.getAttribute("data-lucide");if(name==null)return;var node=I[name];if(!node){console.warn(el.outerHTML+" icon name was not found in the provided icons object.");return;}
 var own={};Array.from(el.attributes).forEach(function(x){own[x.name]=x.value;});
 var aria=Object.keys(own).some(function(k){return k.indexOf("aria-")==0||k=="role"||k=="title";});
 var a=Object.assign({},D,{"data-lucide":name},aria?{}:{"aria-hidden":"true"},own);
 var c=["lucide","lucide-"+name].concat(cls(own.class)).filter(function(v,i,s){return v&&v.trim()!==""&&s.indexOf(v)===i;}).join(" ").trim();
 if(c)a.class=c;el.parentNode&&el.parentNode.replaceChild(mk("svg",a,node),el);}
window.lucide={icons:I,createIcons:function(o){var r=(o&&o.root)||document;Array.from(r.querySelectorAll("[data-lucide]")).forEach(rep);}};
})();
`;
fs.writeFileSync(path.join(app,'lucide.min.js'),out);
console.log(`lucide.min.js: ${used.length} icons, ${out.length} bytes (full set ${full.length})`);
