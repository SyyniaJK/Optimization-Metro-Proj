"""Deliberate on-yomi readings, not conventional Chinese place-name readings.

Character candidates: EDRDG KANJIDIC2, CC BY-SA 4.0. See THIRD-PARTY.md.
Compound overrides choose Japanese on-readings and phonetic assimilation.
"""
import json,re
from pathlib import Path
ON=json.loads(Path(__file__).with_name('onyomi.json').read_text(encoding='utf8'))
CHOICE={'上':'ジョウ','下':'カ','大':'ダイ','小':'ショウ','中':'チュウ','長':'チョウ','重':'ジュウ','行':'コウ','西':'セイ','北':'ホク','南':'ナン','東':'トウ','山':'サン','川':'セン','新':'シン','松':'ショウ','江':'コウ','花':'カ','橋':'キョウ','家':'カ','匯':'カイ','場':'ジョウ','町':'チョウ','角':'カク','楽':'ラク','金':'キン','銀':'ギン','浦':'ホ','黄':'コウ','正':'セイ','城':'ジョウ','亭':'テイ','石':'セキ','里':'リ','号':'ゴウ','虹':'コウ','林':'リン','沢':'タク','尼':'ニ','站':'タン'}
WORDS={'上海':'ジョウカイ','大学':'ダイガク','学校':'ガッコウ','体育':'タイイク','人民':'ジンミン','広場':'コウジョウ','公園':'コウエン','世紀':'セイキ','科学':'カガク','技術':'ギジュツ','医療':'イリョウ','児童':'ジドウ','国際':'コクサイ','中心':'チュウシン','国家':'コッカ','一大':'イチダイ','第一':'ダイイチ','第二':'ダイニ','第三':'ダイサン','十一':'ジュウイチ','十八':'ジュウハチ','十三':'ジュウサン','十六':'ジュウロク','三林':'サンリン','森林':'シンリン','中山':'チュウザン','宝山':'ホウザン','金山':'キンザン','崑山':'コンザン','天山':'テンザン','佘山':'シャザン','観光':'カンコウ','休暇':'キュウカ','徐家匯':'ジョカカイ','南京':'ナンキョウ','北京':'ホクキョウ','東京':'トウキョウ','西蔵':'セイゾウ','中華':'チュウカ','中春':'チュウシュン','延安':'エンアン','新橋':'シンキョウ','新場':'シンジョウ','新江':'シンコウ','新城':'シンジョウ','新天地':'シンテンチ','新村':'シンソン','一二八':'イチニハチ'}
BASE={}
for kana,romaji in [('ア イ ウ エ オ','a i u e o'),('カ キ ク ケ コ','ka ki ku ke ko'),('サ シ ス セ ソ','sa shi su se so'),('タ チ ツ テ ト','ta chi tsu te to'),('ナ ニ ヌ ネ ノ','na ni nu ne no'),('ハ ヒ フ ヘ ホ','ha hi fu he ho'),('マ ミ ム メ モ','ma mi mu me mo'),('ヤ ユ ヨ','ya yu yo'),('ラ リ ル レ ロ','ra ri ru re ro'),('ワ ヰ ヱ ヲ ン','wa i e o n'),('ガ ギ グ ゲ ゴ','ga gi gu ge go'),('ザ ジ ズ ゼ ゾ','za ji zu ze zo'),('ダ ヂ ヅ デ ド','da ji zu de do'),('バ ビ ブ ベ ボ','ba bi bu be bo'),('パ ピ プ ペ ポ','pa pi pu pe po')]:BASE.update(zip(kana.split(),romaji.split()))
for k,v in list(BASE.items()):
 if v.endswith('i') and k!='イ':
  prefix={'shi':'sh','chi':'ch','ji':'j'}.get(v,v[:-1]+'y')
  for small,vowel in zip('ャュョ','auo'):BASE[k+small]=prefix+vowel
def romanize(kana):
 out='';i=0
 while i<len(kana):
  if kana[i]=='ッ':
   following=BASE.get(kana[i+1:i+3],BASE.get(kana[i+1],''));out+='t' if following.startswith('ch') else following[:1];i+=1;continue
  token=kana[i:i+2] if kana[i:i+2] in BASE else kana[i]
  if token not in BASE:raise ValueError('Unknown kana '+token)
  value=BASE[token]
  if out.endswith('n') and value[0] in 'aeiouy':out+="'"
  out+=value;i+=len(token)
 for a,b in [('ou','ō'),('oo','ō'),('uu','ū'),('aa','ā')]:out=out.replace(a,b)
 return out.capitalize()
def station_reading(name):
 chunks=[c for c in re.split('[・·（）()]',name) if c];result=[]
 for chunk in chunks:
  kana='';i=0
  while i<len(chunk):
   word=next((w for w in sorted(WORDS,key=len,reverse=True) if chunk.startswith(w,i)),None)
   if word:kana+=WORDS[word];i+=len(word);continue
   ch=chunk[i]
   if ch in CHOICE:kana+=CHOICE[ch]
   elif ch in ON:kana+=ON[ch][0].replace('-','')
   else:raise ValueError('Missing on-reading: '+ch+' in '+name)
   i+=1
  result.append(romanize(kana))
 return ' · '.join(result)
