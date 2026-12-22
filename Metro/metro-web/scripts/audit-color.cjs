const fs=require('fs'),assert=require('node:assert/strict');
const {chromium}=require('C:/Users/MechBook Pro/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
const sharp=require('C:/Users/MechBook Pro/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/sharp');
(async()=>{
 const browser=await chromium.launch({headless:true,executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe'});
 const page=await browser.newPage({viewport:{width:1500,height:1000}});
 await page.goto('file:///'+process.cwd().replace(/\\/g,'/')+'/dist/index.html');
 await page.waitForFunction(()=>!document.getElementById('map-loading'));
 const counts=await page.locator('[data-color-line]').evaluateAll(es=>es.map(e=>[e.dataset.colorLine,e.children.length]));console.log('renderer counts',counts);
 console.log('computed fills',JSON.stringify(await page.locator('[data-color-line]').evaluateAll(es=>es.map(e=>({id:e.dataset.colorLine,children:[...e.children].map(p=>[p.getAttribute('fill'),p.getAttribute('style'),getComputedStyle(p).fill])}))),null,2));
 await page.locator('[data-line="9"]').click();await page.locator('#mark-line').click();await page.locator('#focus-line').click();
 console.log('clip9',await page.locator('[id="visited-9"]').evaluate(e=>({children:e.children.length,first:e.firstElementChild.outerHTML.slice(0,400),style:getComputedStyle(e.firstElementChild).fill,parent:e.parentNode.tagName})));
 fs.writeFileSync('.work/svg9-before.svg',await page.locator('#map-artwork svg').evaluate(e=>new XMLSerializer().serializeToString(e)));
 await page.screenshot({path:'.work/line9-before.png'});
 const samples=await page.evaluate(()=>{const svg=document.querySelector('#map-artwork svg'),m=svg.getScreenCTM();return window.RAIL_NETWORK.lines[8].edges.map(e=>{const q=e.points[Math.floor(e.points.length/2)],p=new DOMPoint(...q).matrixTransform(m);return {edge:e.id,x:p.x,y:p.y};});});
 const shot=await sharp('.work/line9-before.png').raw().toBuffer({resolveWithObject:true});
 console.log('9 pixel samples',samples.map(p=>{const x=Math.round(p.x),y=Math.round(p.y),i=(y*shot.info.width+x)*shot.info.channels;return [p.edge,Array.from(shot.data.subarray(i,i+3))];}));
 const {data}=await page.evaluate(()=>({data:[...document.querySelectorAll('[data-color-line]')].map(g=>({id:g.dataset.colorLine,html:g.outerHTML,clip:document.getElementById('visited-'+g.dataset.colorLine).outerHTML}))}));
 const results=[];
 for(const line of data){
  const net=await page.evaluate(id=>window.RAIL_NETWORK.lines.find(l=>l.id===id),line.id);
  const clip=`<clipPath id="visited-${line.id}">${net.edges.map(e=>`<polygon points="${e.mask}"/>`).join('')}</clipPath>`;
  const art=`<svg xmlns="http://www.w3.org/2000/svg" width="4601" height="2844" viewBox="0 0 4600.74 2843.75"><defs>${clip}</defs>${line.html}</svg>`;
  const masked=await sharp(Buffer.from(art)).ensureAlpha().raw().toBuffer({resolveWithObject:true});
  const original=`<svg xmlns="http://www.w3.org/2000/svg" width="4601" height="2844" viewBox="0 0 4600.74 2843.75">${line.html.replace(/clip-path="[^"]*"/,'')}</svg>`;
  const full=await sharp(Buffer.from(original)).ensureAlpha().raw().toBuffer();
  let a=0,b=0;for(let i=3;i<full.length;i+=4){a+=full[i];b+=masked.data[i];}
  results.push({line:line.id,coverage:a?+(b/a).toFixed(4):0});
 }
 console.log('full line coverage',results);fs.writeFileSync('.work/coverage-before.json',JSON.stringify(results));await browser.close();
})();
