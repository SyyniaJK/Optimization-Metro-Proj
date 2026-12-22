const fs=require('fs');
const {chromium}=require('C:/Users/MechBook Pro/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
const sharp=require('C:/Users/MechBook Pro/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/sharp');
const colors=['#e3002b','#82bf25','#fcd600','#461d84','#964d9a','#d40068','#ed6f00','#0094d8','#87caed','#c6afd4','#871c2b','#007a60','#e999c0','#626020','#bca886','#98d1c0','#bc796f','#c4984f','#b5b5b6'];
const source=fs.readFileSync('../Shanghai_Metro_Linemap.svg','utf8');
const geometry=JSON.parse(fs.readFileSync('.work/geometry.json'));
const wrap=(body,v='0 0 4600.74 2843.75',w=9202,h=5688)=>`<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="${v}">${body}</svg>`;
(async()=>{
fs.mkdirSync('.work/names',{recursive:true});
const browser=await chromium.launch({headless:true,executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe'});
const page=await browser.newPage();await page.setContent(source);
const parts=await page.evaluate(()=>{
 const names=[];
 for(const id of ['_站名','_城际铁路']) for(const [i,e] of [...document.getElementById(id).children].entries()){
   if(e.tagName!=='g'||e.id)continue;
   const b=e.getBBox();if(b.height<5||b.width>150)continue;
   names.push({id:`${id}-${i}`,box:[b.x,b.y,b.width,b.height],html:e.outerHTML});
 }
 return {names,stations:document.getElementById('_换乘').innerHTML,style:document.querySelector('style').textContent};
});
fs.writeFileSync('.work/names.json',JSON.stringify(parts.names));
for(let i=0;i<parts.names.length;i++){
 const n=parts.names[i],b=n.box,v=[b[0]-2,b[1]-2,b[2]+4,b[3]+4];
 await sharp(Buffer.from(wrap(`<rect x="${v[0]}" y="${v[1]}" width="${v[2]}" height="${v[3]}" fill="white"/>${n.html.replace(/class="[^"]*"/g,'')}`,v.join(' '),Math.ceil(v[2]*5),Math.ceil(v[3]*5)))).png().toFile(`.work/names/${i}.png`);
}
await sharp(Buffer.from(wrap(`<rect width="5000" height="4000" fill="black"/><g fill="white">${parts.stations.replace(/class="[^"]*"/g,'')}</g>`))).png().toFile('.work/stations.png');
const metro=geometry.find(l=>l.id==='_地铁').elements;
for(let i=0;i<colors.length;i++){
 const rgb='rgb('+colors[i].slice(1).match(/../g).map(x=>parseInt(x,16)).join(', ')+')';
 const body=metro.filter(e=>e.fill===rgb).map(e=>`<path d="${e.d}"/>`).join('');
 await sharp(Buffer.from(wrap(`<rect width="5000" height="4000" fill="black"/><g fill="white">${body}</g>`))).png().toFile(`.work/line-${i+1}.png`);
}
const airport=geometry.find(l=>l.id==='_城际铁路').elements[177];
await sharp(Buffer.from(wrap(`<rect width="5000" height="4000" fill="black"/><path fill="white" d="${airport.d}"/>`))).png().toFile('.work/line-20.png');
fs.writeFileSync('dist/map.svg',source);
await browser.close();console.log('Prepared',parts.names.length,'labels, 20 line masks and station mask');
})();
