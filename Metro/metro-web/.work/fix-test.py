from pathlib import Path
p=Path('scripts/verify-interactions.cjs');s=p.read_text(encoding='utf-8-sig')
s=s.replace("const center=async st=>{await page.evaluate(st=>document.querySelector('svg[role=\"img\"]').setAttribute('viewBox',`${st.x-300} ${st.y-200} 600 400`),st);};", "const center=async st=>{await page.locator('#zoom-label').fill(String(net.viewBox[2]/600*100));await page.locator('#zoom-label').dispatchEvent('change');await page.evaluate(st=>{const svg=document.querySelector('svg[role=\"img\"]'),v=svg.getAttribute('viewBox').split(' ').map(Number);svg.setAttribute('viewBox',`${st.x-v[2]/2} ${st.y-v[3]/2} ${v[2]} ${v[3]}`);},st);};")
s=s.replace("await page.keyboard.press('ArrowRight');const box", "const dimensions=(await page.locator('svg[role=\"img\"]').getAttribute('viewBox')).split(' ').map(Number);await page.keyboard.press('ArrowRight');const box")
s=s.replace('assert.equal(v[2],600);assert.equal(v[3],400);', 'assert.equal(v[2],dimensions[2]);assert.equal(v[3],dimensions[3]);')
p.write_text(s,encoding='utf8')
