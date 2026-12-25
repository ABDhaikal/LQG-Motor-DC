import sys; sys.path.insert(0,'/tmp/nat')
from pptx import Presentation
import render, pages
src,dst=sys.argv[1],sys.argv[2]
prs=Presentation(src)
def place(slide,page,bx,by,bw,bh):
    for sh in list(slide.shapes):
        if sh.shape_type==13: sh._element.getparent().remove(sh._element)
    L,T,W,H=36,90,888,438
    s=min(W/bw,H/bh); X0=L+(W-bw*s)/2-bx*s; Y0=T+(H-bh*s)/2-by*s
    render.render(slide,page,X0,Y0,s)
S=prs.slides
place(S[27],pages.p1,10,10,1260,560)
for k,pg in zip([30,31,32,33],[pages.a,pages.b,pages.c,pages.d]): place(S[k],pg,10,10,1260,640)
t=S[30].shapes.title.text_frame
r=t.paragraphs[0].runs
txt=''.join(x.text for x in r)
r[0].text=txt.replace('ide regulator set point tidak nol','ide set point tidak nol')
for x in r[1:]: x.text=''
print(S[30].shapes.title.text_frame.text)
prs.save(dst); print('saved')
