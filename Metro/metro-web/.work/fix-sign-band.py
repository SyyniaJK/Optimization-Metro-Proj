from pathlib import Path
p=Path('dist/app.js');s=p.read_text(encoding='utf8');s=s.replace("${branch?76:64}","${branch?80:40}").replace("count===1?(branch?38:12):12+i*38","count===1?(branch?20:0):i*42").replace("const center=branch?38:12","const center=branch?20:0")
s=s.replace("const side=(el,items,left)=>{el.replaceChildren();", "const side=(el,items,left)=>{el.replaceChildren();el.classList.toggle('single',items.length<=1);")
p.write_text(s,encoding='utf8')
p=Path('dist/style.css');s=p.read_text(encoding='utf8').replace('min-height:68px','min-height:40px').replace('min-height:64px','min-height:40px').replace('.sign-route.branch .sign-neighbors{min-height:76px}.sign-route.branch .sign-transfers{top:28px}', '.sign-route.branch .sign-neighbors{min-height:80px}.sign-route.branch .sign-neighbors>div{justify-content:flex-start;gap:5px}.sign-route.branch .sign-neighbors>div.single{padding-top:20px}.sign-route.branch .sign-transfers{top:21px}')
p.write_text(s,encoding='utf8')
p=Path('scripts/verify.cjs');p.write_text("require('./verify-interactions.cjs');\n",encoding='utf8')
