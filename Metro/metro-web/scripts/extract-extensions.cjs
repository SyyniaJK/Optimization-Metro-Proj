const fs=require('fs');
const {chromium}=require('C:/Users/MechBook Pro/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
const sharp=require('C:/Users/MechBook Pro/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/sharp');
(async()=>{
 const browser=await chromium.launch({headless:true,executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe'}),page=await browser.newPage();
 const out={};
 for(const [name,file]of [['suzhou','../Suzhou_Metro_Planning.svg'],['tram','../Songjiang_Tram_Network_Map_(Dec_2018).svg'],['source','dist/map.svg']]){
  await page.setContent(fs.readFileSync(file,'utf8'));
  out[name]=await page.evaluate(name=>{
   const root=document.querySelector('svg');
   function info(e){const b=e.getBBox(),m=root.getCTM().inverse().multiply(e.getCTM()),p=new DOMPoint(b.x+b.width/2,b.y+b.height/2).matrixTransform(m),s=getComputedStyle(e);return {id:e.id,tag:e.tagName,cls:e.getAttribute('class'),fill:s.fill,stroke:s.stroke,width:parseFloat(s.strokeWidth),box:[b.x,b.y,b.width,b.height],x:p.x,y:p.y,html:e.outerHTML,text:e.tagName==='text'?e.textContent:null};}
   function sample(e){const length=e.getTotalLength(),m=root.getCTM().inverse().multiply(e.getCTM());return Array.from({length:Math.ceil(length*2)+1},(_,i)=>{const p=e.getPointAtLength(Math.min(length,i/2)),q=new DOMPoint(p.x,p.y).matrixTransform(m);return [q.x,q.y];});}
   if(name==='suzhou'){const track=root.querySelector('polyline.t');return {track:sample(track),stations:[...root.querySelectorAll('path.a')].map(info).filter(e=>e.box[2]<8&&e.box[2]>5&&e.box[3]<8&&e.x>1600&&e.y<830)};}
   if(name==='tram'){return {tracks:[...root.querySelectorAll('path.st1,path.st4')].filter(e=>e.getTotalLength()>100).map(e=>({...info(e),points:sample(e)})),stations:[...root.querySelectorAll('ellipse,path.st19,path.st20,path.st21,path.st22,path.st23,path.st24,path.st25,path.st28,path.st29')].map(info).filter(e=>e.fill==='rgb(255, 255, 255)'&&e.y<600&&e.x>550),labels:[...root.querySelectorAll('text')].map(info).filter(e=>/[\u4e00-\u9fff]/.test(e.text))};}
   return {suzhou:info(root.getElementById('_苏州地铁').querySelectorAll('path')[20]),jinshan:info(root.getElementById('_金山').querySelector('path')),maglev:[...root.getElementById('_磁浮').querySelectorAll('path')].map(e=>({...info(e),points:sample(e)}))};
  },name);
 }
 fs.writeFileSync('.work/extension-reference-data.json',JSON.stringify(out));
 console.log('Suzhou station candidates',out.suzhou.stations.length,'tram stations',out.tram.stations.length,'Jinshan bounds',out.source.jinshan.box);
 // Filled paths need their interior centerline, rather than their perimeter.
 for(const name of ['suzhou','jinshan']){const data=out.source[name],b=data.box,v=[Math.floor(b[0])-10,Math.floor(b[1])-10,Math.ceil(b[2])+20,Math.ceil(b[3])+20];const w=v[2]*3,h=v[3]*3;const body=data.html.replace(/class="[^"]*"/g,'');await sharp(Buffer.from(`<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="${v.join(' ')}"><rect x="${v[0]}" y="${v[1]}" width="${v[2]}" height="${v[3]}" fill="black"/><g fill="white">${body}</g></svg>`)).png().toFile(`.work/extension-${name}-mask.png`);fs.writeFileSync(`.work/extension-${name}-mask.json`,JSON.stringify({view:v,scale:3}));}
 await browser.close();
})();
