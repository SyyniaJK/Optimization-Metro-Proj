import json,sys,time
from rapidocr_onnxruntime import RapidOCR
sys.stdout.reconfigure(encoding='utf8')
names=json.load(open('.work/names.json',encoding='utf8'))
engine=RapidOCR(intra_op_num_threads=4,inter_op_num_threads=4)
for i,n in enumerate(names):
 r,t=engine(f'.work/names/{i}.png',use_det=False,use_cls=False)
 n['name']=r[0][0] if r else ''
 n['confidence']=float(r[0][1]) if r else 0
 if i%50==0:print(i,n['name'],flush=True)
json.dump(names,open('.work/names-read.json','w',encoding='utf8'),ensure_ascii=False,indent=2)
print('Read',len(names),'labels',flush=True)
