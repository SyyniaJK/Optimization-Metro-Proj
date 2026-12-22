from pathlib import Path
p=Path('dist/app.js');s=p.read_text(encoding='utf8').replace("event.preventDefault();closeMenus();pointers.set", "event.preventDefault();viewport.focus({preventScroll:true});closeMenus();pointers.set");p.write_text(s,encoding='utf8')
p=Path('dist/index.template.html');s=p.read_text(encoding='utf-8-sig').replace('id="map-viewport" class="map-viewport"','id="map-viewport" class="map-viewport" tabindex="-1"');p.write_text(s,encoding='utf8')
