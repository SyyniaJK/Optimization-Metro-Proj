from pathlib import Path
p=Path('scripts/verify-update.cjs');s=p.read_text(encoding='utf8')
s=s.replace("assert.equal(await page.locator('[data-color-line]').count(),20);assert.equal(await page.locator('#japanese-station-names text').count(),420);", "assert.equal(await page.locator('[data-color-line]').count(),25);assert.equal(await page.locator('[data-selection-line]').count(),25);assert.equal(await page.locator('#japanese-station-names text').count(),493);")
s=s.replace("const svg=document.querySelector('#map-artwork svg'),net=window.RAIL_NETWORK;", "const svg=document.querySelector('#map-artwork svg'),net=window.RAIL_NETWORK,bounds=net.viewBox,W=Math.ceil(bounds[2]),H=Math.ceil(bounds[3]);")
s=s.replace('width="4601" height="2844" viewBox="0 0 4600.74 2843.75"','width="${W}" height="${H}" viewBox="${bounds.join(\' \')}"')
s=s.replace('canvas.width=4601;canvas.height=2844','canvas.width=W;canvas.height=H').replace('c.getImageData(0,0,4601,2844)','c.getImageData(0,0,W,H)').replace('const x=Math.round(px),y=Math.round(py)','const x=Math.round((px-bounds[0])*W/bounds[2]),y=Math.round((py-bounds[1])*H/bounds[3])').replace('(y+dy)*4601+x+dx','(y+dy)*W+x+dx')
s=s.replace('viewBox="0 0 4600.74 2843.75"','viewBox="-220 0 4820.74 3220"').replace('meta.width,4601','meta.width,4821').replace('meta.height,2844','meta.height,3220').replace('all 511 edge pixels','all 599 edge pixels')
p.write_text(s,encoding='utf8')
