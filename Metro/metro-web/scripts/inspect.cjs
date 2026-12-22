const fs = require('fs');
const { chromium } = require('C:/Users/MechBook Pro/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
(async()=>{
const browser=await chromium.launch({headless:true,executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe'});
const page=await browser.newPage();
await page.setContent(fs.readFileSync('../Shanghai_Metro_Linemap.svg','utf8'));
const data=await page.evaluate(()=>[...document.querySelectorAll('svg > g')].map(layer=>({id:layer.id,elements:[...layer.querySelectorAll('path,circle,rect,polygon,polyline')].map((e,i)=>{const b=e.getBBox(),s=getComputedStyle(e);return {i,tag:e.tagName,cls:e.getAttribute('class'),fill:s.fill,stroke:s.stroke,box:[b.x,b.y,b.width,b.height],d:e.getAttribute('d'),cx:e.getAttribute('cx'),cy:e.getAttribute('cy'),r:e.getAttribute('r')};})})));
fs.writeFileSync('.work/geometry.json',JSON.stringify(data));
for(const l of data) console.log(l.id,l.elements.length,'small',l.elements.filter(e=>e.box[2]<15&&e.box[3]<15).length);
await browser.close();
})();
