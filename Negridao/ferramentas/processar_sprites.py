"""Recortes sem reamostragem. Requer Pillow. Executar: python processar_sprites.py ZIP --out PASTA.
As poses geradas de Hana podem ser fornecidas com --hana-gerada PNG.
"""
import argparse, io, json, hashlib, zipfile
from pathlib import Path
from PIL import Image, ImageDraw

GROUPS = {
 'C': [('bunta','Bunta'),('kaito','Kaito'),('chie','Dona-Chie'),('isamu','Velho-Isamu'),('wanuki','Wanuki-Akira'),('saito','Sarin-Saito'),('ragnar','Ragnar')],
 'D': [('sho','Sho'),('ito','Sra-Ito'),('mori','Guarda-Mori'),('kuro','Irmao-Kuro'),('hana','Hana'),('taro','Taro'),('gen','Velho-Gen')]
}
POSES=['frente-parado','frente-andando-esquerdo','frente-andando-direito','costas-parado','costas-andando','direita-parado','direita-andando']

def split(im):
    alpha=im.getchannel('A'); runs=[]
    for x in range(im.width):
        if alpha.crop((x,0,x+1,im.height)).getbbox():
            if not runs or x != runs[-1][1]: runs.append([x,x+1])
            else: runs[-1][1]=x+1
    result=[]
    for x0,x1 in runs:
        b=alpha.crop((x0,0,x1,im.height)).getbbox()
        box=(x0,b[1],x1,b[3]); result.append((im.crop(box),box))
    return result

def main():
    ap=argparse.ArgumentParser();ap.add_argument('zip');ap.add_argument('--out',default='entrega');ap.add_argument('--hana-gerada');args=ap.parse_args()
    out=Path(args.out);out.mkdir(parents=True,exist_ok=True)
    z=zipfile.ZipFile(args.zip); records=[]; items=[]
    for group, names in GROUPS.items():
        for key,name in names:
            source=f'ProjetoRPG/sprites/_folhas/fig_{key}.png';raw=z.read(source)
            orig=out/'Originais'/Path(source).name;orig.parent.mkdir(exist_ok=True);orig.write_bytes(raw)
            im=Image.open(io.BytesIO(raw)).convert('RGBA');parts=split(im)
            assert len(parts)==(2 if key=='hana' else 7),(key,len(parts))
            assert sum(sum(p.getchannel('A').histogram()[1:]) for p,b in parts)==sum(im.getchannel('A').histogram()[1:])
            provenance=['original']*len(parts)
            if key=='hana' and args.hana_gerada:
                # A limpeza abaixo se aplica EXCLUSIVAMENTE ao resultado novo da IA.
                # O gerador devolveu ruido quase transparente fora dos personagens.
                import numpy as np
                from scipy import ndimage
                generated=Image.open(args.hana_gerada).convert('RGBA')
                arr=np.array(generated); labels,count=ndimage.label(arr[:,:,3]>=128)
                areas=np.bincount(labels.ravel()); ids=sorted(range(1,count+1),key=lambda k:areas[k],reverse=True)[:5]
                assert len(ids)==5 and min(areas[k] for k in ids)>1000
                arr[:,:,3]=np.where(np.isin(labels,ids),255,0).astype('uint8')
                new=split(Image.fromarray(arr))
                assert len(new)==5,('Hana gerada',len(new))
                # Somente as novas poses podem precisar de ajuste para a escala original.
                scaled=[]
                for p,b in new:
                    h=107;w=round(p.width*h/p.height)
                    scaled.append((p.resize((w,h),Image.Resampling.NEAREST),b))
                parts=[parts[0],*scaled,parts[1]]
                provenance=['original']+['gerada']*5+['original']
            items.append((group,key,name,parts,provenance,source,hashlib.sha256(raw).hexdigest()))
    cw=max(p.width for _,_,_,parts,_,_,_ in items for p,b in parts)+16
    ch=max(p.height for _,_,_,parts,_,_,_ in items for p,b in parts)+16
    previews={g:Image.new('RGB',(cw*7+160,(ch+30)*7),'#34383e') for g in GROUPS}
    for group,key,name,parts,provenance,source,sha in items:
        n=len(parts); sheet=Image.new('RGBA',(cw*n,ch)); rec={'nome':name,'grupo':group,'fonte':source,'sha256_original':sha,'poses':[]}
        folder=out/f'Figurantes-{group}';folder.mkdir(exist_ok=True)
        pp=out/'Poses'/name;pp.mkdir(parents=True,exist_ok=True)
        for i,((p,box),origin) in enumerate(zip(parts,provenance)):
            dx=(cw-p.width)//2;dy=(ch-p.height)//2
            assert min(dx,dy,cw-dx-p.width,ch-dy-p.height)>=8
            frame=Image.new('RGBA',(cw,ch));frame.paste(p,(dx,dy));sheet.paste(frame,(i*cw,0))
            assert frame.crop((dx,dy,dx+p.width,dy+p.height)).tobytes()==p.tobytes()
            frame.save(pp/f'{i+1:02d}.png')
            rec['poses'].append({'indice':i+1,'pose':POSES[i] if n==7 else ['frente-parado','direita-andando'][i], 'origem':origin,'bbox_xyxy':box,'offset':[dx,dy],'pixels_visiveis':sum(p.getchannel('A').histogram()[1:])})
        target=folder/(name+('' if n==7 else '-INCOMPLETA')+'.png');sheet.save(target)
        reopened=Image.open(target);assert reopened.size==(cw*n,ch) and reopened.tobytes()==sheet.tobytes()
        preview=Image.new('RGBA',sheet.size)
        d=ImageDraw.Draw(preview)
        for y in range(0,ch,8):
            for x in range(0,cw*n,8):d.rectangle((x,y,x+7,y+7),fill=('#858585' if (x//8+y//8)%2 else '#aaaaaa'))
        preview=Image.alpha_composite(preview,sheet).convert('RGB')
        pd=out/'Previas';pd.mkdir(exist_ok=True);preview.save(pd/f'{name}.png')
        row=[k for k,_ in GROUPS[group]].index(key);canvas=previews[group];canvas.paste(preview,(160,row*(ch+30)+22));d=ImageDraw.Draw(canvas);d.text((8,row*(ch+30)+30),name,fill='white')
        for i in range(n):d.text((160+i*cw+4,row*(ch+30)+5),f'{i+1}'+(' nova' if provenance[i]=='gerada' else ''),fill='white')
        rec.update({'arquivo':str(target.relative_to(out)),'quantidade':n,'validacao_rgba':True});records.append(rec)
    for g,p in previews.items():p.save(out/'Previas'/f'Folha-{g}.png')
    report={'celula':[cw,ch],'margem_minima':8,'filtro_originais':'nenhum','remocao_fundo':'nenhuma: alpha original preservado','validacoes':'contagem, conservacao de pixels visiveis, RGBA exato, margem, leitura PNG','personagens':records}
    (out/'validacao.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
    print(json.dumps({'spritesheets':len(records),'poses':sum(r['quantidade'] for r in records),'celula':[cw,ch],'validacao':'OK'}))

if __name__=='__main__':main()