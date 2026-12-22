const fs=require('fs'),sharp=require('C:/Users/MechBook Pro/.cache/codex-runtimes/codex-primary-runtime/dependencies/node/node_modules/sharp');
let s=fs.readFileSync('dist/map.svg','utf8');
(async()=>{for(const [name,view,w,h]of [['southwest','950 1850 1500 1000',1800,1200],['northwest','-200 160 1050 680',1890,1224]]){let art=s.replace(/viewBox="[^"]+"/,`viewBox="${view}"`).replace(/<svg\b[^>]*>/,m=>m.replace(/width="[^"]+"/,`width="${w}"`).replace(/height="[^"]+"/,`height="${h}"`));await sharp(Buffer.from(art)).png().toFile(`.work/${name}-source.png`);}})();
