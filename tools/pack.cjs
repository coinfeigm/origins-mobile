'use strict';
// Build an offline, sequential pack from an already extracted, curated WotLK tree.
const fs=require('node:fs'),path=require('node:path'),crypto=require('node:crypto'),zlib=require('node:zlib');
const [base,index,out]=process.argv.slice(2);
if(!out)throw Error('Usage: node tools/pack.cjs extracted-wotlk compact-manifest.json output.origins');
const manifest=fs.readFileSync(index), m=JSON.parse(manifest);
if(m.expansion!=='wotlk'||Object.keys(m.entries).length!==m.fileCount)throw Error('Invalid WotLK manifest');
const list=Object.values(m.entries);
for(const name of ['dbghelp.dll','ijl15.dll','unicows.dll','WoW.exe']){
 const p='misc/'+name;
 list.push({p,s:fs.statSync(path.join(base,p)).size});
}
list.push({p:'manifest.json',s:manifest.length});
const file=fs.openSync(out+'.partial','wx'),hash=crypto.createHash('sha256');
function write(buf){hash.update(buf);let pos=0;while(pos<buf.length)pos+=fs.writeSync(file,buf,pos,buf.length-pos)}
const head=Buffer.alloc(20);head.write('ORIG335A');head.writeUInt32BE(list.length,8);
head.writeBigUInt64BE(BigInt(list.reduce((n,v)=>n+v.s,0)),12);write(head);
const seen=new Set();
for(const {p,s,h} of list){
 if(!/^[\x20-\x7e]+$/.test(p)||/[\\:]/.test(p)||p.split('/').some(x=>!x||x==='.'||x==='..')||seen.has(p))throw Error('Invalid path '+p);
 seen.add(p);
 const buf=p==='manifest.json'?manifest:fs.readFileSync(path.join(base,p));
 if(buf.length!==s||(h&&zlib.crc32(buf)!==parseInt(h,16)))throw Error('Bad source '+p);
 const row=Buffer.alloc(6);row.writeUInt16BE(p.length);row.writeUInt32BE(s,2);
 write(row);write(Buffer.from(p));write(buf);
 if(seen.size%30000===0)console.log(seen.size);
}
fs.closeSync(file);
if(fs.existsSync(out))throw Error('Destination already exists');
fs.renameSync(out+'.partial',out);
console.log(hash.digest('hex'),list.length,fs.statSync(out).size);
