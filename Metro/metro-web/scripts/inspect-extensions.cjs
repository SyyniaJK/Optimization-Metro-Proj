const fs=require('fs');
const {chromium}=require('C:/Users/MechBook Pro/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
const sharp=require('C:/Users/MechBook Pro/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/sharp');
(async()=>{
const browser=await chromium.launch({headless:true,executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe'}),page=await browser.newPage();
for(const [name,file]of [['suzhou','../Suzhou_Metro_Planning.svg'],['tram','../Songjiang_Tram_Network_Map_(Dec_2018).svg'],['source','dist/map.svg']]){
 const source=fs.readFileSync(file,'utf8');await page.setContent(source);
 const data=await page.evaluate(name=>[...document.querySelectorAll(name==='source'?'svg > g':'svg')].map(layer=>({id:layer.id,elements:[...layer.querySelectorAll('path,circle,ellipse,rect,line,polyline,text')].map((e,i)=>{const b=e.getBBox(),s=getComputedStyle(e);return {i,tag:e.tagName,id:e.id,cls:e.getAttribute('class'),fill:s.fill,stroke:s.stroke,strokeWidth:s.strokeWidth,box:[b.x,b.y,b.width,b.height],d:e.getAttribute('d'),cx:e.getAttribute('cx'),cy:e.getAttribute('cy'),r:e.getAttribute('r'),text:e.tagName==='text'?e.textContent:null,html:e.outerHTML};})})),name);
 fs.writeFileSync(`.work/${name}-geometry.json`,JSON.stringify(data));
 console.log(name,data.map(g=>[g.id,g.elements.length]));
 if(name!=='source')await sharp(Buffer.from(source)).flatten({background:'#fff'}).resize({width:name==='suzhou'?2200:1606}).png().toFile(`.work/${name}-reference.png`);
}
await browser.close();
})();
