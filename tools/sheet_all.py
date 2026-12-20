import json
from PIL import Image, ImageDraw
H=json.load(open('../app/assets/data/herbs.json',encoding='utf-8'))
items=[p['file'] for h in H for p in h['photos'][1:]]
out='candidates'
cols,rows,W=10,7,160
for n in range(0,len(items),70):
    S=Image.new('RGB',(cols*W,rows*(W+16)),(30,30,30)); d=ImageDraw.Draw(S)
    for i,f in enumerate(items[n:n+70]):
        x,y=(i%cols)*W,(i//cols)*(W+16)
        im=Image.open('../app/'+f).convert('RGB'); m=min(im.size)
        S.paste(im.crop(((im.width-m)//2,(im.height-m)//2,(im.width+m)//2,(im.height+m)//2)).resize((W-3,W-3)),(x,y+15))
        d.text((x+2,y+2),f.split('/')[-1][:-5],fill=(255,255,0))
    S.save(f'{out}/all_{n//70+1}.png')
print(len(items),'extra photos', (len(items)+69)//70,'sheets')
