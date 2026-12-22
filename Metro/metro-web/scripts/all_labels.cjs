const fs=require('fs');
const {chromium}=require('C:/Users/MechBook Pro/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/playwright');
(async()=>{
 const b=await chromium.launch({headless:true,executablePath:'C:/Program Files/Google/Chrome/Application/chrome.exe'});const p=await b.newPage();await p.setContent(fs.readFileSync('../Shanghai_Metro_Linemap.svg','utf8'));
 const items=await p.evaluate(()=>[...document.getElementById('_站名').children].map((e,i)=>{let b=e.getBBox();return {i,tag:e.tagName,box:[b.x,b.y,b.width,b.height],html:e.outerHTML};}));
 fs.writeFileSync('.work/label-elements.json',JSON.stringify(items));await b.close();
})();
