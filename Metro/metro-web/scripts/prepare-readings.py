"""Extract the on-reading subset used by this map from EDRDG KANJIDIC2."""
import gzip,json,re,xml.etree.ElementTree as ET
from pathlib import Path
root=ET.fromstring(gzip.open('.work/kanjidic2.xml.gz','rb').read())
dictionary={c.findtext('literal'):[x.text for x in c.findall('.//reading') if x.get('r_type')=='ja_on'] for c in root.findall('character')}
net=json.loads(Path('dist/network.json').read_text(encoding='utf8'))
chars=set(''.join(s['jp'] for l in net['lines'] for s in l['stations'])+'静歩呉迪士尼航站楼第一二馬戯足球中心休暇区泰晤鎮')
subset={c:dictionary[c] for c in sorted(chars) if c in dictionary and dictionary[c]}
Path('scripts/onyomi.json').write_text(json.dumps(subset,ensure_ascii=False,indent=2),encoding='utf8')
print('On-reading subset:',len(subset))
print('Missing:', ''.join(sorted(c for c in chars if '\u3400'<=c<='\u9fff' and c not in subset)))
