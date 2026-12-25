import re, xml.etree.ElementTree as ET
import latex2mathml.converter as L2M, mathml2omml
MML='http://www.w3.org/1998/Math/MathML'
ET.register_namespace('',MML)
EXP={'msup':2,'msub':2,'msubsup':3,'mfrac':2,'mover':2,'munder':2,'munderover':3,'mroot':2}
def fix(el):
    for ch in list(el): fix(ch)
    tag=el.tag.split('}')[-1]
    if tag in EXP and len(el)>EXP[tag]:
        k=len(el)-EXP[tag]+1; kids=list(el)
        row=ET.Element('{%s}mrow'%MML)
        for c in kids[:k]: el.remove(c); row.append(c)
        el.insert(0,row)
def tex2omml(tex):
    tex=tex.replace(r'\!','').replace(r'\tfrac',r'\frac').replace(r'\textbf',r'\mathbf')
    m=L2M.convert(tex)
    root=ET.fromstring(m); fix(root)
    return mathml2omml.convert(ET.tostring(root,encoding='unicode'))
if __name__=='__main__':
    import sys
    for t in [r'\begin{bmatrix}B_{11}&B_{12}\\B_{21}&B_{22}\end{bmatrix}=\begin{bmatrix}\Phi-I&\Gamma\\H_x&H_u\end{bmatrix}^{-1}', r'\hat x_k', r'Q=\mathrm{diag}\!\left(\tfrac{1}{\theta_{max}^2},\tfrac{1}{\omega_{max}^2}\right)', r'\begin{bmatrix}\dot{\tilde x}\\\dot\xi\end{bmatrix}', r'\textbf{LQR:}\;u_k=15.50\,r', r'\int']:
        o=tex2omml(t); print(o[:700]); print('====')

SP={r'\qquad':'\u2003\u2003',r'\quad':'\u2003',r'\;':'\u2005',r'\,':'\u2009',r'\ ':' '}
ACC={'^':'\u0302','~':'\u0303','˙':'\u0307','\u02d9':'\u0307','¯':'\u0305'}
M='http://schemas.openxmlformats.org/officeDocument/2006/math'
def prep(tex):
    for k,v in SP.items(): tex=tex.replace(k,r'\text{%s}'%v)
    return tex
def tex2omml_ppt(tex, sz, bold=False):
    o=tex2omml(prep(tex))
    root=ET.fromstring(o.replace('<m:oMath>','<m:oMath xmlns:m="%s">'%M,1))
    q=lambda t:'{%s}%s'%(M,t)
    # limUpp accents -> acc
    for par in root.iter():
        for i,ch in enumerate(list(par)):
            if ch.tag==q('limUpp'):
                lim=ch.find(q('lim')); ts=[t.text for t in lim.iter(q('t'))]
                if len(ts)==1 and ts[0] in ACC:
                    acc=ET.Element(q('acc')); pr=ET.SubElement(acc,q('accPr')); c=ET.SubElement(pr,q('chr')); c.set(q('val'),ACC[ts[0]])
                    acc.append(ch.find(q('e'))); par.remove(ch); par.insert(i,acc)
    for par in root.iter():
        for i,ch in enumerate(list(par)):
            if ch.tag==q('sSub'):
                e=ch.find(q('e')); ts=''.join(t.text or '' for t in e.iter(q('t')))
                if ts=='lim':
                    ll=ET.Element(q('limLow')); ll.append(e); lm=ET.SubElement(ll,q('lim'))
                    for c in list(ch.find(q('sub'))): lm.append(c)
                    par.remove(ch); par.insert(i,ll)
    return ET.tostring(root,encoding='unicode'), root
