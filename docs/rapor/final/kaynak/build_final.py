# -*- coding: utf-8 -*-
"""Bölümün Bitirme Projesi Rapor Şablonu'nu (docx) icerik.py ile doldurur.

Kullanım:  python3 build_final.py [sayfalar.json]
  sayfalar.json verilirse (ilk geçişte üretilen PDF'ten çıkarılmış başlık → sayfa), İçindekiler, Şekiller ve
  Tablolar listeleri sayfa numaralarıyla yazılır.
"""
import json
import re
import shutil
import sys
import zipfile
from copy import deepcopy
from pathlib import Path
from xml.sax.saxutils import escape

from lxml import etree
from PIL import Image

import icerik as C

W = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'
R = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships'
ns = {'w': W}
HERE = Path(__file__).parent
SRC = HERE / 'sablon'
OUT = HERE / 'cikti'
shutil.rmtree(OUT, ignore_errors=True)
shutil.copytree(SRC, OUT)

PAGES = json.loads(Path(sys.argv[1]).read_text(encoding='utf-8')) if len(sys.argv) > 1 else {}

doc_path = OUT / 'word/document.xml'
tree = etree.parse(str(doc_path))
root = tree.getroot()
body = root.find('w:body', ns)
NSDECL = ' '.join(f'xmlns:{k}="{v}"' for k, v in root.nsmap.items() if k)


def X(fragment):
    return etree.fromstring(f'<root {NSDECL}>{fragment}</root>')[0]


def XS(fragment):
    return list(etree.fromstring(f'<root {NSDECL}>{fragment}</root>'))


# ---------------------------------------------------------------- satır içi biçim
def runs(text, size=None, bold=False, italic=False):
    """**kalın**, *italik*, [[sarı vurgulu yer tutucu]] işaretlerini çalışmalara çevirir."""
    out = []
    for tok in re.split(r'(\[\[.*?\]\]|\*\*.*?\*\*|(?<!\*)\*[^*\s][^*]*?\*(?!\*))', text):
        if not tok:
            continue
        b, i, hl = bold, italic, False
        if tok.startswith('[[') and tok.endswith(']]'):
            tok, hl = tok[2:-2], True
        elif tok.startswith('**') and tok.endswith('**'):
            tok, b = tok[2:-2], True
        elif tok.startswith('*') and tok.endswith('*') and len(tok) > 2:
            tok, i = tok[1:-1], True
        rpr = ''
        if b:
            rpr += '<w:b/><w:bCs/>'
        if i:
            rpr += '<w:i/><w:iCs/>'
        if hl:
            rpr += '<w:highlight w:val="yellow"/>'
        if size:
            rpr += f'<w:sz w:val="{size}"/><w:szCs w:val="{size}"/>'
        rpr = f'<w:rPr>{rpr}</w:rPr>' if rpr else ''
        out.append(f'<w:r>{rpr}<w:t xml:space="preserve">{escape(tok)}</w:t></w:r>')
    return ''.join(out)


def para(text, *, style=None, jc='both', before=0, after=120, line=None, size=None, bold=False, italic=False,
         keep_next=False, page_break=False, ind=None, num=None, tabs=None):
    ppr = ''
    if style:
        ppr += f'<w:pStyle w:val="{style}"/>'
    if keep_next:
        ppr += '<w:keepNext/>'
    if page_break:
        ppr += '<w:pageBreakBefore/>'
    if num:
        ppr += f'<w:numPr><w:ilvl w:val="0"/><w:numId w:val="{num}"/></w:numPr>'
    if tabs:
        ppr += tabs
    sp = f'<w:spacing w:before="{before}" w:after="{after}"' + (f' w:line="{line}" w:lineRule="auto"' if line else '') + '/>'
    ppr += sp
    if ind:
        ppr += ind
    if jc:
        ppr += f'<w:jc w:val="{jc}"/>'
    return f'<w:p><w:pPr>{ppr}</w:pPr>{runs(text, size, bold, italic)}</w:p>'


# ---------------------------------------------------------------- numaralandırma
num_path = OUT / 'word/numbering.xml'
num_xml = num_path.read_text(encoding='utf-8')
DEC_ABS = 7
num_xml = num_xml.replace('<w:num w:numId="1">',
    f'<w:abstractNum w:abstractNumId="{DEC_ABS}"><w:multiLevelType w:val="hybridMultilevel"/>'
    '<w:lvl w:ilvl="0"><w:start w:val="1"/><w:numFmt w:val="decimal"/><w:lvlText w:val="%1."/>'
    '<w:lvlJc w:val="left"/><w:pPr><w:ind w:left="720" w:hanging="360"/></w:pPr></w:lvl></w:abstractNum>'
    '<w:num w:numId="1">', 1)
next_num = [10]
new_nums = []


def new_ordered():
    n = next_num[0]
    next_num[0] += 1
    new_nums.append(f'<w:num w:numId="{n}"><w:abstractNumId w:val="{DEC_ABS}"/>'
                    f'<w:lvlOverride w:ilvl="0"><w:startOverride w:val="1"/></w:lvlOverride></w:num>')
    return n


# ---------------------------------------------------------------- tablo / şekil
TW = 9072  # metin genişliği (twip)


def cm(v):
    return int(round(v * 567))


def table_xml(headers, rows, widths_cm, size=20):
    ws = [cm(w) for w in widths_cm]
    ws[-1] += TW - sum(ws)
    grid = ''.join(f'<w:gridCol w:w="{w}"/>' for w in ws)

    def cell(text, w, top, bottom, bold=False):
        b = f'<w:tcBorders><w:top w:val="{top[0]}" w:sz="{top[1]}" w:space="0" w:color="000000"/><w:left w:val="nil"/>' \
            f'<w:bottom w:val="{bottom[0]}" w:sz="{bottom[1]}" w:space="0" w:color="000000"/><w:right w:val="nil"/></w:tcBorders>'
        return (f'<w:tc><w:tcPr><w:tcW w:w="{w}" w:type="dxa"/>{b}'
                f'<w:tcMar><w:top w:w="40" w:type="dxa"/><w:left w:w="80" w:type="dxa"/><w:bottom w:w="40" w:type="dxa"/>'
                f'<w:right w:w="80" w:type="dxa"/></w:tcMar></w:tcPr>'
                f'<w:p><w:pPr><w:spacing w:before="0" w:after="0" w:line="240" w:lineRule="auto"/><w:jc w:val="left"/></w:pPr>'
                f'{runs(text, size, bold)}</w:p></w:tc>')
    nil = ('nil', 0)
    out = [f'<w:tbl><w:tblPr><w:tblW w:w="{TW}" w:type="dxa"/><w:tblLayout w:type="fixed"/>'
           '<w:tblCellMar><w:left w:w="80" w:type="dxa"/><w:right w:w="80" w:type="dxa"/></w:tblCellMar>'
           f'</w:tblPr><w:tblGrid>{grid}</w:tblGrid>']
    out.append('<w:tr><w:trPr><w:tblHeader/><w:cantSplit/></w:trPr>' +
               ''.join(cell(h, w, ('single', 8), ('single', 4), True) for h, w in zip(headers, ws)) + '</w:tr>')
    for k, r in enumerate(rows):
        last = k == len(rows) - 1
        out.append('<w:tr><w:trPr><w:cantSplit/></w:trPr>' +
                   ''.join(cell(str(v), w, nil, ('single', 8) if last else nil) for v, w in zip(r, ws)) + '</w:tr>')
    out.append('</w:tbl>')
    return ''.join(out)


rels_path = OUT / 'word/_rels/document.xml.rels'
rels = rels_path.read_text(encoding='utf-8')
img_counter = [100]


def image_xml(path, width_cm):
    img_counter[0] += 1
    k = img_counter[0]
    rid = f'rIdImg{k}'
    name = f'arca_{k}.png'
    shutil.copy(HERE / path, OUT / 'word/media' / name)
    global rels
    rels = rels.replace('</Relationships>',
                        f'<Relationship Id="{rid}" Type="{R}/image" Target="media/{name}"/></Relationships>')
    w, h = Image.open(HERE / path).size
    cx = int(width_cm * 360000)
    cy = int(cx * h / w)
    return (f'<w:p><w:pPr><w:keepNext/><w:spacing w:before="60" w:after="60" w:line="240" w:lineRule="auto"/><w:jc w:val="center"/></w:pPr>'
            f'<w:r><w:drawing><wp:inline distT="0" distB="0" distL="0" distR="0"><wp:extent cx="{cx}" cy="{cy}"/>'
            f'<wp:docPr id="{k}" name="Resim {k}"/><a:graphic xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main">'
            f'<a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
            f'<pic:pic xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture"><pic:nvPicPr><pic:cNvPr id="{k}" name="{name}"/>'
            f'<pic:cNvPicPr/></pic:nvPicPr><pic:blipFill><a:blip r:embed="{rid}"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
            f'<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="{cx}" cy="{cy}"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom>'
            f'</pic:spPr></pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>')


# ---------------------------------------------------------------- bloklar → XML
FIGS, TABS, HEADS = [], [], []


def render(blocks, first_h1_no_break=False):
    out = []
    first = True
    for b in blocks:
        kind = b[0]
        if kind == 'h1':
            pb = not (first and first_h1_no_break)
            first = False
            out.append(para(b[1], style='Heading1', jc=None, page_break=pb, after=360))
            HEADS.append((1, b[1]))
        elif kind == 'h2':
            out.append(para(b[1], style='Heading2', jc=None, before=240, after=120))
            HEADS.append((2, b[1]))
        elif kind == 'h3':
            out.append(para(b[1], style='Heading3', jc=None, before=180, after=120))
        elif kind == 'p':
            out.append(para(b[1]))
        elif kind == 'formul':
            out.append(para(b[1], jc='center', before=60, after=120, italic=True))
        elif kind in ('ul', 'ol'):
            n = 2 if kind == 'ul' else new_ordered()
            for it in b[1]:
                out.append(para(it, style='ListParagraph', num=n, after=60))
        elif kind == 'tablo':
            _, no, title, heads, rows, widths, note = b
            TABS.append((no, title))
            out.append(para(f'**Tablo {no}**', jc='left', before=200, after=0, keep_next=True))
            out.append(para(f'*{title}*', jc='left', after=80, keep_next=True))
            out.append(table_xml(heads, rows, widths))
            if note:
                out.append(para(f'*Not.* {note}', jc='both', before=60, after=160, size=20, line=240))
            else:
                out.append(para('', after=60, line=240))
        elif kind == 'sekil':
            _, no, title, path, width, note = b
            FIGS.append((no, title))
            out.append(para(f'**Şekil {no}**', jc='left', before=200, after=0, keep_next=True))
            out.append(para(f'*{title}*', jc='left', after=80, keep_next=True))
            out.append(image_xml(path, width))
            if note:
                out.append(para(f'*Not.* {note}', jc='both', before=60, after=160, size=20, line=240))
        else:
            raise ValueError(kind)
    return out


kids = list(body)


def set_text(p, text, keep_rpr=True, drop_rpr=False):
    rs = p.findall('.//w:r', ns)
    rpr = rs[0].find('w:rPr', ns) if rs else None
    for el in list(p):
        if etree.QName(el).localname in ('r', 'proofErr'):
            p.remove(el)
    p.append(X(f'<w:r>{"" if (rpr is None or drop_rpr) else etree.tostring(rpr).decode()}'
               f'<w:t xml:space="preserve">{escape(text)}</w:t></w:r>'))


def replace_with(el, xml_list):
    parent = el.getparent()
    i = parent.index(el)
    parent.remove(el)
    for k, frag in enumerate(xml_list):
        parent.insert(i + k, X(frag))


# ---------------------------------------------------------------- kapak
set_text(kids[6], 'BİTİRME PROJESİ RAPORU')
set_text(kids[7], C.BASLIK_TR)
set_text(kids[8], C.BASLIK_EN)
cov = kids[9]
trs = cov.findall('w:tr', ns)
set_text(trs[0].findall('w:tc', ns)[1].find('w:p', ns), 'Muhammed Enes KUTLUCA – 0414230029')
cov.remove(trs[1])
set_text(trs[2].findall('w:tc', ns)[1].find('w:p', ns), 'Prof. Dr. Sevinç GÜLSEÇEN')
set_text(trs[3].findall('w:tc', ns)[1].find('w:p', ns), '..12.2026')
set_text(trs[4].findall('w:tc', ns)[1].find('w:p', ns), '2026–2027 Güz Dönemi')
set_text(kids[15], 'İSTANBUL – 2026')
for el in kids[11:14]:
    body.remove(el)

# ---------------------------------------------------------------- özet, abstract, önsöz
set_text(kids[18], C.BASLIK_TR)
replace_with(kids[19], [para(C.OZET)])
replace_with(kids[20], [para(f'**Anahtar Kelimeler:** {C.ANAHTAR}', before=240)])
set_text(kids[22], C.BASLIK_EN.upper())
replace_with(kids[23], [para(C.ABSTRACT)])
replace_with(kids[24], [para(f'**Keywords:** {C.KEYWORDS}', before=240)])
replace_with(kids[26], [para(t) for t in C.ONSOZ])
set_text(kids[27], 'Muhammed Enes KUTLUCA')
set_text(kids[28], '..12.2026')

# ---------------------------------------------------------------- gövde (önce üret: listeler başlıkları bilsin)
FRONT_HEADS = [(1, 'ÖZET', 'i'), (1, 'ABSTRACT', 'ii'), (1, 'ÖNSÖZ / TEŞEKKÜR', 'iii'), (1, 'İÇİNDEKİLER', 'iv'),
               (1, 'ŞEKİLLER LİSTESİ', ''), (1, 'TABLOLAR LİSTESİ', ''), (1, 'KISALTMALAR', '')]
body_xml = render(C.GOVDE, first_h1_no_break=True)
body_xml += render([('h1', 'KAYNAKÇA')])
body_xml += [para(ref, jc='left', after=120, ind='<w:ind w:left="720" w:hanging="720"/>') for ref in C.KAYNAKCA]
body_xml += render([('h1', 'EKLER')] + C.EKLER)

sect = kids[-1]
for el in kids[40:-1]:
    body.remove(el)
for frag in body_xml:
    sect.addprevious(X(frag))


def pg(key):
    return str(PAGES.get(key, ''))


TAB = '<w:tabs><w:tab w:val="right" w:leader="dot" w:pos="9062"/></w:tabs>'


def toc_line(text, page, level):
    style = 'TOC1' if level == 1 else 'TOC2'
    return (f'<w:p><w:pPr><w:pStyle w:val="{style}"/>{TAB}<w:spacing w:before="0" w:after="40"/></w:pPr>'
            f'{runs(text)}<w:r><w:tab/></w:r><w:r><w:t>{escape(page)}</w:t></w:r></w:p>')


# ---------------------------------------------------------------- içindekiler (sdt içinde, statik)
sdt = kids[30]
content = sdt.find('w:sdtContent', ns)
for el in list(content):
    content.remove(el)
lines = [toc_line(t, PAGES.get('front:' + t, p), lv) for lv, t, p in FRONT_HEADS]
lines += [toc_line(t, pg(t), lv) for lv, t in HEADS]
for frag in lines:
    content.append(X(frag))
body.remove(kids[31])   # şablonun "alanı güncelleştir" notu

# şekiller ve tablolar listesi
replace_with(kids[33], [toc_line(f'Şekil {n}. {t}', pg(f'Şekil {n}'), 1) for n, t in FIGS])
body.remove(kids[34])
replace_with(kids[36], [toc_line(f'Tablo {n}. {t}', pg(f'Tablo {n}'), 1) for n, t in TABS])

# kısaltmalar tablosu
kt = kids[38]
rows = kt.findall('w:tr', ns)
proto = rows[0]
for r in rows:
    kt.remove(r)
for k, v in C.KISALTMALAR:
    r = deepcopy(proto)
    c = r.findall('w:tc', ns)
    set_text(c[0].find('w:p', ns), k)
    set_text(c[1].find('w:p', ns), v)
    kt.append(r)

# ---------------------------------------------------------------- yaz
num_xml = num_xml.replace('</w:numbering>', ''.join(new_nums) + '</w:numbering>')
num_path.write_text(num_xml, encoding='utf-8')
rels_path.write_text(rels, encoding='utf-8')
tree.write(str(doc_path), xml_declaration=True, encoding='UTF-8', standalone=True)

dst = HERE / 'Arca_Final_Rapor.docx'
if dst.exists():
    dst.unlink()
with zipfile.ZipFile(dst, 'w', zipfile.ZIP_DEFLATED) as z:
    ct = OUT / '[Content_Types].xml'
    z.write(ct, '[Content_Types].xml')
    for f in sorted(OUT.rglob('*')):
        if f.is_file() and f != ct:
            z.write(f, f.relative_to(OUT).as_posix())
Path(HERE / 'basliklar.json').write_text(json.dumps({'heads': HEADS, 'figs': FIGS, 'tabs': TABS},
                                                     ensure_ascii=False), encoding='utf-8')
print('ok', dst, len(HEADS), 'başlık', len(FIGS), 'şekil', len(TABS), 'tablo')
