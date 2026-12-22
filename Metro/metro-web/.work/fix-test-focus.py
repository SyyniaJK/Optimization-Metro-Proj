from pathlib import Path
p=Path('scripts/verify-interactions.cjs');s=p.read_text(encoding='utf8').replace("await page.locator('#zoom-label').dispatchEvent('change');await page.evaluate", "await page.locator('#zoom-label').dispatchEvent('change');await page.locator('#zoom-label').evaluate(e=>e.blur());await page.evaluate");p.write_text(s,encoding='utf8')
