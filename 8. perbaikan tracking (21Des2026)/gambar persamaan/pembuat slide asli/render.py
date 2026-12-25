import sys, re, html, copy, itertools
sys.path.insert(0,'/tmp/nat')
from omml import tex2omml_ppt, M as MNS
from lxml import etree
from pptx.util import Pt, Emu
from pptx.dml.color import RGBColor
from pptx.enum.shapes import MSO_SHAPE
from pptx.enum.text import PP_ALIGN, MSO_ANCHOR
from pptx.oxml.ns import qn
A='http://schemas.openxmlformats.org/drawingml/2006/main'
MC='http://schemas.openxmlformats.org/markup-compatibility/2006'
A14='http://schemas.microsoft.com/office/drawing/2010/main'
FONT_K=1.1
cid=itertools.count(10)
class Page:
    def __init__(s,name): s.name=name; s.items=[]; s.geo={}
    def _add(s,kind,x,y,w,h,**kw):
        i=next(cid); s.geo[i]=(x,y,w,h); s.items.append(dict(kind=kind,id=i,x=x,y=y,w=w,h=h,**kw)); return i
    def text(s,x,y,w,h,v,size=15,bold=False,align="left",color="#000000",valign="middle"):
        return s._add('text',x,y,w,h,v=v,size=size,bold=bold,align=align,color=color,valign=valign)
    def box(s,x,y,w,h,v="",fill="#ffffff",stroke="#333333",size=15,rounded=1,dashed=0,shape=""):
        return s._add('box',x,y,w,h,v=v,fill=fill,stroke=stroke,size=size,rounded=rounded,dashed=dashed,ell='ellipse' in shape)
    def sum(s,x,y,r=26): return s.box(x,y,r,r,"","#ffffff","#333333",12,0,0,"ellipse;")
    def edge(s,a,b,label="",pts=None,exit=None,entry=None,size=13,dashed=0):
        s.items.append(dict(kind='edge',a=a,b=b,label=label,pts=pts or [],exit=exit,entry=entry,size=size,dashed=dashed))
    def seg(s,pts,label="",lpos=None,size=13,dashed=0):
        s.items.append(dict(kind='seg',pts=pts,label=label,lpos=lpos,size=size,dashed=dashed))

def rgb(h): return RGBColor.from_string(h.lstrip('#'))
TOK=re.compile(r'(<br>|<sub>|</sub>|<b>|</b>)')
def rich(tf, v, size, bold, color, align):
    tf.clear() if False else None
    paras=[[]]; sub=False; b=bold
    for t in TOK.split(v):
        if t=='<br>': paras.append([])
        elif t=='<sub>': sub=True
        elif t=='</sub>': sub=False
        elif t=='<b>': b=True
        elif t=='</b>': b=bold
        elif t: paras[-1].append((html.unescape(t),sub,b))
    first=True
    for runs in paras:
        p=tf.paragraphs[0] if first else tf.add_paragraph(); first=False
        p.alignment={'left':PP_ALIGN.LEFT,'center':PP_ALIGN.CENTER,'right':PP_ALIGN.RIGHT}[align]
        if not runs: runs=[(' ',False,bold)]
        for txt0,sb,bb in runs:
          for txt,cm in split_comb(txt0):
            r=p.add_run(); r.text=txt; f=r.font; f.size=Pt(size); f.bold=bb; f.color.rgb=rgb(color)
            if cm: f.name='Cambria Math'
            if sb: r._r.get_or_add_rPr().set('baseline','-25000')
def setup_tf(sh,valign,m=1.5):
    tf=sh.text_frame; tf.word_wrap=True
    tf.margin_left=tf.margin_right=Pt(m); tf.margin_top=tf.margin_bottom=Pt(m)
    tf.vertical_anchor={'top':MSO_ANCHOR.TOP,'middle':MSO_ANCHOR.MIDDLE,'bottom':MSO_ANCHOR.BOTTOM}[valign]
    bp=tf._txBody.find(qn('a:bodyPr'))
    for c in list(bp): bp.remove(c)
    etree.SubElement(bp,qn('a:noAutofit'))
    return tf
GREEK={r'\Phi':'Φ',r'\Gamma':'Γ',r'\theta':'θ',r'\omega':'ω',r'\xi':'ξ',r'\infty':'∞',r'\to':'→',r'\pm':'±',r'\Rightarrow':'⇒',r'\int':'∫',r'\sum':'Σ',r'\pi':'π',r'\approx':'≈',r'\Delta':'Δ'}
def linear(tex):
    t=tex
    for k,v in GREEK.items(): t=t.replace(k,v)
    t=re.sub(r'\\(hat|tilde|dot)\{?\s*(\\?\w)\}?',lambda m:m.group(2)+{'hat':'̂','tilde':'̃','dot':'̇'}[m.group(1)],t)
    t=re.sub(r'\\begin\{bmatrix\}(.*?)\\end\{bmatrix\}',lambda m:'['+m.group(1).replace('&',' ').replace(r'\\','; ')+']',t)
    t=re.sub(r'\\(mathrm|textbf|mathbf|text)\{([^}]*)\}',r'\2',t)
    t=re.sub(r'\\t?frac\{([^}]*)\}\{([^}]*)\}',r'(\1)/(\2)',t)
    t=t.replace(r'\left','').replace(r'\right','').replace(r'\qquad','   ').replace(r'\quad','  ').replace(r'\;',' ').replace(r'\,',' ').replace(r'\!','').replace(r'\lim','lim')
    t=t.replace('{','').replace('}','').replace('\\','')
    return t
def add_eq(slide, x,y,w,h, tex, size, align, color='#000000'):
    sh=slide.shapes.add_textbox(Emu(x),Emu(y),Emu(w),Emu(h)); tf=setup_tf(sh,'middle')
    p=tf.paragraphs[0]; p.alignment={'left':PP_ALIGN.LEFT,'center':PP_ALIGN.CENTER,'right':PP_ALIGN.RIGHT}[align]
    fb=copy.deepcopy(sh._element)
    # choice: math
    s,root0=tex2omml_ppt(tex,size)
    import xml.etree.ElementTree as ET2
    om=etree.fromstring(ET2.tostring(root0))
    sz=str(int(round(size*100)))
    for r in om.iter('{%s}r'%MNS):
        t=r.find('{%s}t'%MNS); rp=etree.Element('{%s}rPr'%A); rp.set('lang','en-US'); rp.set('sz',sz)
        sty=r.find('{%s}rPr/{%s}sty'%(MNS,MNS))
        if sty is not None and sty.get('{%s}val'%MNS)=='i': rp.set('i','1')
        if sty is not None and sty.get('{%s}val'%MNS)=='b': rp.set('b','1')
        sf=etree.SubElement(rp,'{%s}solidFill'%A); c=etree.SubElement(sf,'{%s}srgbClr'%A); c.set('val',color.lstrip('#'))
        lt=etree.SubElement(rp,'{%s}latin'%A); lt.set('typeface','Cambria Math'); lt.set('panose','02040503050406030204')
        t.addprevious(rp)
    para=etree.Element('{%s}oMathPara'%MNS,nsmap={'m':MNS})
    pp=etree.SubElement(para,'{%s}oMathParaPr'%MNS); jc=etree.SubElement(pp,'{%s}jc'%MNS); jc.set('{%s}val'%MNS,{'left':'left','center':'centerGroup','right':'right'}[align])
    para.append(om)
    m=etree.Element('{%s}m'%A14,nsmap={'a14':A14}); m.append(para)
    p._p.insert(len(p._p.findall(qn('a:pPr'))),m)
    # fallback: linear text
    fp=fb.find('.//'+qn('a:p'))
    for txt,bl in fallback_runs(tex):
        r=etree.SubElement(fp,qn('a:r')); rp=etree.SubElement(r,qn('a:rPr')); rp.set('lang','en-US'); rp.set('sz',sz)
        if bl: rp.set('baseline',str(bl))
        sf=etree.SubElement(rp,qn('a:solidFill')); c=etree.SubElement(sf,qn('a:srgbClr')); c.set('val',color.lstrip('#'))
        lt=etree.SubElement(rp,qn('a:latin')); lt.set('typeface','Cambria Math')
        tt=etree.SubElement(r,qn('a:t')); tt.text=txt
    el=sh._element; parent=el.getparent(); idx=parent.index(el)
    ac=etree.Element('{%s}AlternateContent'%MC,nsmap={'mc':MC})
    ch=etree.SubElement(ac,'{%s}Choice'%MC,nsmap={'a14':A14}); ch.set('Requires','a14')
    parent.remove(el); ch.append(el)
    f=etree.SubElement(ac,'{%s}Fallback'%MC); f.append(fb)
    parent.insert(idx,ac)
def render(slide, page, X0, Y0, s):
    E=lambda v: int(round(v*s*12700))
    X=lambda x: int(round((X0+x*s)*12700)); Y=lambda y: int(round((Y0+y*s)*12700))
    fs=lambda px: max(9.0, round(px*s*FONT_K*2)/2)
    for it in page.items:
        k=it['kind']
        if k=='box':
            shp=slide.shapes.add_shape(MSO_SHAPE.OVAL if it['ell'] else (MSO_SHAPE.ROUNDED_RECTANGLE if it['rounded'] else MSO_SHAPE.RECTANGLE),X(it['x']),Y(it['y']),E(it['w']),E(it['h']))
            if it['rounded'] and not it['ell']: shp.adjustments[0]=min(0.5,18/min(it['w'],it['h']))
            shp.fill.solid(); shp.fill.fore_color.rgb=rgb(it['fill'])
            shp.line.color.rgb=rgb(it['stroke']); shp.line.width=Pt(1)
            if it['dashed']: shp.line.dash_style=7
            shp.shadow.inherit=False
            tf=setup_tf(shp,'middle')
            v=it['v']
            if v.startswith('$$'): v=linear(v.strip('$'))
            rich(tf,v,fs(it['size']),False,'#000000','center')
        elif k=='text':
            v=it['v']
            if v.startswith('$$') and v.endswith('$$'):
                add_eq(slide,X(it['x']),Y(it['y']),E(it['w']),E(it['h']),v[2:-2],fs(it['size']),it['align'],it['color'])
            else:
                shp=slide.shapes.add_textbox(X(it['x']),Y(it['y']),E(it['w']),E(it['h']))
                tf=setup_tf(shp,it['valign'])
                rich(tf,v,fs(it['size']),it['bold'],it['color'],it['align'])
        elif k in ('edge','seg'):
            if k=='edge': pts=route(page,it)
            else: pts=it['pts']
            fb=slide.shapes.build_freeform(X(pts[0][0]),Y(pts[0][1]),scale=1.0)
            fb.add_line_segments([(X(px),Y(py)) for px,py in pts[1:]],close=False)
            shp=fb.convert_to_shape()
            shp.fill.background(); shp.line.color.rgb=rgb('#333333'); shp.line.width=Pt(1.25)
            if it['dashed']: shp.line.dash_style=7
            ln=shp.line._get_or_add_ln(); te=etree.SubElement(ln,qn('a:tailEnd')); te.set('type','triangle'); te.set('w','med'); te.set('len','med')
            shp.shadow.inherit=False
            if it['label']:
                lx,ly=it.get('lpos') or midpoint(pts)
                lab=it['label']; w=max(14,len(lab)*it['size']*0.62+6); h=it['size']*1.5
                t=slide.shapes.add_textbox(X(lx-w/2),Y(ly-h/2),E(w),E(h)); tf=setup_tf(t,'middle',0.5)
                t.fill.solid(); t.fill.fore_color.rgb=rgb('#ffffff') if it.get('bg',True) else None
                rich(tf,lab,fs(it['size']),False,'#000000','center')
def side_pt(g,fx,fy): x,y,w,h=g; return (x+w*fx,y+h*fy)
def route(page,it):
    ga,gb=page.geo[it['a']],page.geo[it['b']]
    ca=(ga[0]+ga[2]/2,ga[1]+ga[3]/2); cb=(gb[0]+gb[2]/2,gb[1]+gb[3]/2)
    def auto(g,c,o):
        dx,dy=o[0]-c[0],o[1]-c[1]
        if abs(dx)>=abs(dy): return (1,.5) if dx>0 else (0,.5)
        return (.5,1) if dy>0 else (.5,0)
    tgt0=it['pts'][0] if it['pts'] else cb; src1=it['pts'][-1] if it['pts'] else ca
    ex=tuple(map(float,it['exit'])) if it['exit'] else auto(ga,ca,tgt0)
    en=tuple(map(float,it['entry'])) if it['entry'] else auto(gb,cb,src1)
    p0=side_pt(ga,*ex); p1=side_pt(gb,*en)
    hs=ex[1]==.5 and ex[0] in (0,1); he=en[1]==.5 and en[0] in (0,1)
    raw=[p0]+[tuple(p) for p in it['pts']]+[p1]
    out=[raw[0]]
    for i in range(1,len(raw)):
        p,q=out[-1],raw[i]
        if abs(p[0]-q[0])>0.5 and abs(p[1]-q[1])>0.5:
            first=(i==1); last=(i==len(raw)-1)
            if first and last:
                if hs and he: mx=(p[0]+q[0])/2; out+= [(mx,p[1]),(mx,q[1])]
                elif not hs and not he: my=(p[1]+q[1])/2; out+=[(p[0],my),(q[0],my)]
                elif hs: out.append((q[0],p[1]))
                else: out.append((p[0],q[1]))
            elif first: out.append((q[0],p[1]) if hs else (p[0],q[1]))
            elif last: out.append((p[0],q[1]) if he else (q[0],p[1]))
            else: out.append((q[0],p[1]))
        out.append(q)
    return out
def midpoint(pts):
    L=[((pts[i+1][0]-pts[i][0])**2+(pts[i+1][1]-pts[i][1])**2)**.5 for i in range(len(pts)-1)]
    half=sum(L)/2
    for i,l in enumerate(L):
        if half<=l and l>0:
            t=half/l; return (pts[i][0]+t*(pts[i+1][0]-pts[i][0]),pts[i][1]+t*(pts[i+1][1]-pts[i][1]))
        half-=l
    return pts[-1]

def fallback_runs(tex):
    t=tex
    for k,v in GREEK.items(): t=t.replace(k,v)
    t=re.sub(r'\\(hat|tilde|dot)\{?\s*(\\?\w)\}?',lambda m:m.group(2)+{'hat':'\u0302','tilde':'\u0303','dot':'\u0307'}[m.group(1)],t)
    t=re.sub(r'\\begin\{bmatrix\}(.*?)\\end\{bmatrix\}',lambda m:'['+m.group(1).replace('&','  ').replace('\\\\','; ')+']',t)
    t=re.sub(r'\\(mathrm|textbf|mathbf|text)\{([^}]*)\}',r'\2',t)
    t=re.sub(r'\\t?frac\{([^}]*)\}\{([^}]*)\}',r'\1/\2',t)
    for a,b in [(r'\left',''),(r'\right',''),(r'\qquad','    '),(r'\quad','  '),(r'\;',' '),(r'\,','\u2009'),(r'\!',''),(r'\lim','lim'),('-','\u2212')]: t=t.replace(a,b)
    runs=[]; i=0; buf=''
    while i<len(t):
        ch=t[i]
        if ch in '_^':
            if buf: runs.append((buf,0)); buf=''
            j=i+1
            if j<len(t) and t[j]=='{':
                d=1; k=j+1
                while k<len(t) and d:
                    d+= (t[k]=='{')-(t[k]=='}'); k+=1
                seg=t[j+1:k-1]; i=k
            else: seg=t[j] if j<len(t) else ''; i=j+1
            seg=seg.replace('{','').replace('}','').replace('\\','')
            runs.append((seg,-25000 if ch=='_' else 30000)); continue
        if ch not in '{}\\': buf+=ch
        i+=1
    if buf: runs.append((buf,0))
    return runs

COMB='\u0302\u0303\u0307'
def split_comb(t):
    out=[]; i=0; buf=''
    while i<len(t):
        if i+1<len(t) and t[i+1] in COMB:
            if buf: out.append((buf,False)); buf=''
            out.append((t[i:i+2],True)); i+=2
        else: buf+=t[i]; i+=1
    if buf: out.append((buf,False))
    return out
