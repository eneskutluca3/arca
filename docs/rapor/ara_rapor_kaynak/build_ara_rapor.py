# -*- coding: utf-8 -*-
"""Ek-2 Ara Rapor Değerlendirme Formu'nu (bölümün kendi .docx biçimiyle) doldurur ve ayrıntılı ilerleme eki ekler."""
import copy
import re
import shutil
from xml.sax.saxutils import escape

from lxml import etree
from PIL import Image

W = 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'
ns = {'w': W}
SRC = 'kur'
OUT = 'ara'
shutil.rmtree(OUT, ignore_errors=True)
shutil.copytree(SRC, OUT)

doc_path = f'{OUT}/word/document.xml'
tree = etree.parse(doc_path)
root = tree.getroot()
body = root.find('w:body', ns)
kids = list(body)

NSDECL = ' '.join(f'xmlns:{k}="{v}"' for k, v in root.nsmap.items() if k)


def X(fragment: str):
    """XML parçasını, belgenin ad alanlarıyla öğeye çevirir."""
    return etree.fromstring(f'<root {NSDECL}>{fragment}</root>')[0]


# ---------- Yardımcılar ----------

def run(text, bold=False, italic=False, size=None, color=None):
    rpr = ''
    if bold:
        rpr += '<w:b/><w:bCs/>'
    if italic:
        rpr += '<w:i/><w:iCs/>'
    if color:
        rpr += f'<w:color w:val="{color}"/>'
    if size:
        rpr += f'<w:sz w:val="{size}"/><w:szCs w:val="{size}"/>'
    rpr = f'<w:rPr>{rpr}</w:rPr>' if rpr else ''
    return f'<w:r>{rpr}<w:t xml:space="preserve">{escape(text)}</w:t></w:r>'


def rich(text, size=None, base_bold=False):
    """**kalın** işaretli metni çalışmalara böler."""
    out = []
    for i, part in enumerate(re.split(r'\*\*', text)):
        if part:
            out.append(run(part, bold=(i % 2 == 1) or base_bold, size=size))
    return ''.join(out)


def para(text='', *, bullet=False, align='both', after=60, line=276, size=None, bold=False,
         italic=False, keep_next=False, style=None, center=False, before=0):
    ppr = ''
    if style:
        ppr += f'<w:pStyle w:val="{style}"/>'
    if keep_next:
        ppr += '<w:keepNext/>'
    if bullet:
        ppr += '<w:numPr><w:ilvl w:val="0"/><w:numId w:val="2"/></w:numPr>'
    ppr += f'<w:spacing w:before="{before}" w:after="{after}" w:line="{line}" w:lineRule="auto"/>'
    if bullet:
        ppr += '<w:ind w:left="360" w:hanging="240"/>'
    ppr += f'<w:jc w:val="{"center" if center else align}"/>'
    content = run(text, bold=bold, italic=italic, size=size) if italic else rich(text, size=size, base_bold=bold)
    return f'<w:p><w:pPr>{ppr}</w:pPr>{content}</w:p>'


def fill_box(tbl, paragraphs_xml):
    """Tek hücreli form kutusunu verilen paragraflarla doldurur."""
    tc = tbl.find('.//w:tc', ns)
    for p in tc.findall('w:p', ns):
        tc.remove(p)
    for px in paragraphs_xml:
        tc.append(X(px))


def set_cell(tbl, row, col, paragraphs_xml):
    tr = tbl.findall('w:tr', ns)[row]
    tc = tr.findall('w:tc', ns)[col]
    for p in tc.findall('w:p', ns):
        tc.remove(p)
    for px in paragraphs_xml:
        tc.append(X(px))


BORDERS = ('<w:tblBorders>' + ''.join(
    f'<w:{s} w:val="single" w:sz="4" w:space="0" w:color="auto"/>'
    for s in ('top', 'left', 'bottom', 'right', 'insideH', 'insideV')) + '</w:tblBorders>')


def table(headers, rows, widths, size=18, first_col_bold=False):
    total = sum(widths)
    grid = ''.join(f'<w:gridCol w:w="{w}"/>' for w in widths)

    def cell(text, w, header=False, bold=False):
        shade = '<w:shd w:val="clear" w:color="auto" w:fill="F3E6DF"/>' if header else ''
        mar = ('<w:tcMar><w:top w:w="50" w:type="dxa"/><w:left w:w="90" w:type="dxa"/>'
               '<w:bottom w:w="50" w:type="dxa"/><w:right w:w="90" w:type="dxa"/></w:tcMar>')
        p = (f'<w:p><w:pPr><w:spacing w:before="0" w:after="0" w:line="240" w:lineRule="auto"/>'
             f'<w:jc w:val="left"/></w:pPr>{rich(text, size=size, base_bold=header or bold)}</w:p>')
        return f'<w:tc><w:tcPr><w:tcW w:w="{w}" w:type="dxa"/>{shade}{mar}</w:tcPr>{p}</w:tc>'

    head = ('<w:tr><w:trPr><w:tblHeader/><w:cantSplit/></w:trPr>'
            + ''.join(cell(h, w, header=True) for h, w in zip(headers, widths)) + '</w:tr>')
    body_rows = ''.join(
        '<w:tr><w:trPr><w:cantSplit/></w:trPr>'
        + ''.join(cell(str(c), w, bold=(first_col_bold and j == 0)) for j, (c, w) in enumerate(zip(r, widths)))
        + '</w:tr>' for r in rows)
    return (f'<w:tbl><w:tblPr><w:tblW w:w="{total}" w:type="dxa"/>{BORDERS}'
            f'<w:tblLayout w:type="fixed"/>'
            f'<w:tblCellMar><w:left w:w="10" w:type="dxa"/><w:right w:w="10" w:type="dxa"/></w:tblCellMar>'
            f'<w:tblLook w:val="04A0" w:firstRow="1" w:lastRow="0" w:firstColumn="1" w:lastColumn="0" '
            f'w:noHBand="0" w:noVBand="1"/></w:tblPr><w:tblGrid>{grid}</w:tblGrid>{head}{body_rows}</w:tbl>')


# ---------- Görseller ----------
images = {}


def add_image(filename, rid, width_cm, name):
    shutil.copy(filename, f'{OUT}/word/media/{filename}') if False else None
    import os
    os.makedirs(f'{OUT}/word/media', exist_ok=True)
    shutil.copy(filename, f'{OUT}/word/media/{filename}')
    w, h = Image.open(filename).size
    cx = int(width_cm * 360000)
    cy = int(cx * h / w)
    images[rid] = filename
    pid = len(images)
    return (f'<w:p><w:pPr><w:keepNext/><w:spacing w:before="120" w:after="60"/><w:jc w:val="center"/></w:pPr><w:r><w:drawing>'
            f'<wp:inline distT="0" distB="0" distL="0" distR="0"><wp:extent cx="{cx}" cy="{cy}"/>'
            f'<wp:docPr id="{100 + pid}" name="{escape(name)}"/>'
            f'<a:graphic xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main">'
            f'<a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
            f'<pic:pic xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">'
            f'<pic:nvPicPr><pic:cNvPr id="{100 + pid}" name="{escape(filename)}"/><pic:cNvPicPr/></pic:nvPicPr>'
            f'<pic:blipFill><a:blip r:embed="{rid}"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
            f'<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="{cx}" cy="{cy}"/></a:xfrm>'
            f'<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic>'
            f'</a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>')


def caption(text):
    return para(text, center=True, size=18, italic=True, after=160)


def heading_like(src_el, text):
    """Belgedeki bir başlık paragrafının biçimini koruyarak metnini değiştirir."""
    el = copy.deepcopy(src_el)
    runs = el.findall('w:r', ns)
    for r in runs[1:]:
        el.remove(r)
    runs[0].find('w:t', ns).text = text
    return el


def sub(text):
    return para(f'**{text}**', after=60, before=120, keep_next=True)


# ---------- Formu doldur ----------
ek2_head, t_info, gap1, h_done, t_done, gap2, h_prob, t_prob, gap3, h_plan, t_plan, gap4, t_eval = kids[112:125]

set_cell(t_info, 0, 1, [
    para('Muhammed Enes KUTLUCA – 0414230029 (bireysel proje)', after=20, line=260, align='left'),
    para('**Proje:** Arca: Artırılmış Gerçeklik ile Eşya Ölçümü ve 3B Yerleştirme Optimizasyonu '
         'Tabanlı Araç Bagajı Yükleme Asistanı', after=0, line=260, align='left', size=20),
])
set_cell(t_info, 1, 1, [para('Prof. Dr. Sevinç GÜLSEÇEN', after=0, line=260, align='left')])
set_cell(t_info, 2, 1, [para('19.11.2026 (2026–2027 Güz, vize haftası ara raporu)', after=0, line=260, align='left')])

S = 21  # kutu içi yazı boyutu (10,5 pt)
done = [
    para('Vize hedefi (Ek-1 takvimi: “ölçüm ve otomatik yerleştirme yapan çalışan prototip”) karşılanmıştır. '
         'Ayrıntılı sonuçlar, şekiller ve tablolar ekte (Ek A) verilmiştir.', size=S, after=80),
    para('**iOS uygulaması (Swift, SwiftUI, ARKit):** Eşyanın 3 alt + 1 üst köşesi ekran ortasındaki nişangah ve '
         'ışın izleme (raycast) ile işaretlenerek en, boy ve yükseklik hesaplanıyor. Eşya listesi, elle ölçü girişi '
         '(yedek yöntem), ağırlık / kırılgan / dik durma / “mutlaka bagaja” bilgileri ve H1 verisinin CSV olarak dışa '
         'aktarımı tamamlandı.', bullet=True, size=S),
    para('**Yerleştirme algoritması (Python, FastAPI servisi):** Uç nokta tabanlı sezgisel yöntem (Crainic vd., 2008); '
         'bagaja özgü kısıtlar: tabanın en az %70’i desteklenmeli, kırılgan eşyanın üstüne eşya konmaz, ağır eşya '
         'hafifin üstüne konmaz, her eşya bagaj ağzından itilerek yüklenebilmeli (yükleme sırası), dik durma ve '
         'tekerlek davlumbazı gibi engel kutuları. Plan, benzetimli tavlama (eşya sırası + yön + puan kuralı) ile '
         'iyileştiriliyor; aynı hacimdeki planlar arasından en doğal/sağlam olanı seçiliyor.', bullet=True, size=S),
    para('**Kesin çözüm ve deneyler:** OR-Tools CP-SAT modeli kuruldu. **H3:** 60 örnekte (n = 4–8) kesin çözüme '
         'ortalama fark 1,33 yüzde puan (hedef < 10). **H2:** 15 eşyaya kadar en kötü süre 1,00 s (hedef < 3 s).',
         bullet=True, size=S),
    para('**H6 – 3B gösterim ve öneriler:** Plan SceneKit ile 3B ve adım adım gösteriliyor; eşyalar bagaj ağzından '
         'kayarak giriyor. Sığmayan eşyalar için kabin içi yer (hafif eşyalar) ve “şu eşya çıkarılırsa geri kalanların '
         'hepsi sığar” seçenekleri üretiliyor.', bullet=True, size=S),
    para('**Uçtan uca prototip:** Uygulama → servis → 3B plan akışı simülatörde çalışıyor (8 örnek eşya: 7’si '
         'yerleşti, hacim kullanımı %69, sığmayan kırılgan eşya için öneriler; hesaplama 1,00 s, ağ dahil toplam 2,38 s).',
         bullet=True, size=S),
    para('**H1 ve H5 hazırlığı:** AR ölçüm pilotu yapıldı (MacBook Air genişliği: gerçek 30,41 cm, ölçülen 30,5 cm). '
         'H1 deney protokolü ve veri tablosu hazır. Bagaj iç ölçüsü veri kaynakları araştırıldı.', bullet=True, size=S),
    para('**Süreç:** Git/GitHub (26 kayıt), haftalık sprint planı, 47 otomatik birim testi (33 Python, 14 iOS), '
         'karar kaydı ve yapay zekâ kullanım günlüğü tutuluyor.', bullet=True, size=S, after=40),
]
fill_box(t_done, done)

probs = [
    para('**Geç başlangıç:** Geliştirmeye Kasım başında başlanabildi; Ek-1’deki Ekim hedefinin gerisinde kalınan süre '
         'yoğun haftalık sprintlerle telafi edildi ve vize hedefi tamamlandı. Takvimdeki 3. haftanın işleri '
         '(kısıtlar, iyileştirme, kesin çözüm karşılaştırması) öne çekildi.', bullet=True, size=S),
    para('**LiDAR’sız cihazda yüzey tanıma:** iPhone 13’te desensiz yüzeylerde “yüzey bulunamadı” hatası alındı. '
         'Çözüm: yönlendirme ekranı, yüzey bulunduğunda yeşile dönen nişangah, önce tanınmış gerçek yüzeye ışın '
         'gönderme. H1 deneyinde ışık ve yüzey koşulları kaydedilecek; elle giriş yedek olarak hazır.', bullet=True, size=S),
    para('**Yerel aramanın yerel optimuma takılması:** Süreyi 1 s’den 2,5 s’ye çıkarmak sonucu değiştirmedi. Çözüm: '
         'arama uzayı yön ve puan kuralını da kapsayacak biçimde genişletildi, benzetimli tavlamaya geçildi; '
         'sıkışık örneklerde fark 6,42’den 2,66 puana indi.', bullet=True, size=S),
    para('**Kesin modelin kısıtları içermemesi:** CP-SAT modeli yalnızca geometrik kuralları içeriyor. Bu nedenle '
         'bulduğu değer kısıtlı problem için üst sınır olarak yorumlanıyor; ayrıca sezgisel yöntem aynı kurallarla '
         '(yalnızca geometri) birebir karşılaştırılıyor.', bullet=True, size=S),
    para('**Plan kalitesi:** İlk planlarda eşyalar doğal olmayan biçimde (dikine) duruyor, kırılgan eşya dışarıda '
         'kalıyordu. Çözüm: doğallık ölçütü (yatıklık + alçak ağırlık merkezi), kullanıcı önceliği ve öneri motoru.',
         bullet=True, size=S),
    para('**Bagaj verisi ve modeli:** Üreticiler bagajı çoğunlukla yalnızca litre olarak veriyor. Çözüm: her kayıtta '
         'kaynak türü tutulacak, davlumbaz arası genişlik bilinmiyorsa en dar ölçü kullanılacak; kullanıcı kendi '
         'bagajını ölçebilecek. Gerçek bagajın dikdörtgen prizma olmaması (eğik koltuk sırtlığı) sınırlılık olarak '
         'raporlanacak.', bullet=True, size=S),
    para('**Araç erişimi yok:** H4 testleri, veritabanındaki bir aracın ölçülerine göre kurulacak gerçek boyutlu test '
         'düzeneğinde yapılacak (Ek-1’de öngörüldüğü gibi).', bullet=True, size=S, after=40),
]
fill_box(t_prob, probs)

plan = [
    para('Kalan dönem için iş planı (haftalık sprintler; ayrıntı depoda docs/PLAN.md):', size=S, after=80),
    para('**20–26 Kasım:** H1 ölçüm deneyi (en uzun kenarı 20–80 cm olan 10 eşya × 3 boyut × 3 tekrar, şerit metre '
         'ile karşılaştırma); gerçek iPhone’da uçtan uca deneme; H5 araç veritabanı (SQLite, en az 20 model) ve '
         'kullanıcının kendi bagajını kamerayla ölçmesi.', bullet=True, size=S),
    para('**27 Kasım – 6 Aralık:** A4 referanslı fotoğrafla ölçüm (homografi); H4 test düzeneğinin kurulumu ve '
         'pilot senaryo; dizilim iyileştirmeleri; 6 Aralık’ta özellik dondurma.', bullet=True, size=S),
    para('**7–13 Aralık:** H4 için en az 5 senaryoda algoritma planı ile manuel yerleştirmenin karşılaştırılması '
         '(yerleştirme başarısı, deneme sayısı, sığdırılan eşya sayısı); sonuç analizi; final raporunun bölüm '
         'şablonuna göre yazımı; sunum ve masa üstü demo provası.', bullet=True, size=S),
    para('**14–18 Aralık:** Jüri sunumu (20 dk) ve final raporunun sunum sonrası 3 iş günü içinde teslimi.',
         bullet=True, size=S),
    para('**Riskler ve yedek planlar:** H1 için LiDAR’sız cihazda ±3 cm sınırı (yedek: ortalama alma, elle giriş); '
         'H5 için iç ölçü verisi (yedek: izinli araçlarda kendi ölçümümüz, kaynak sütunu); H4 için test düzeneği.',
         bullet=True, size=S, after=40),
]
fill_box(t_plan, plan)

# ---------- Ek A: ayrıntılar ----------
appendix = []
pb = '<w:p><w:r><w:br w:type="page"/></w:r></w:p>'
appendix.append(X(pb))
appendix.append(heading_like(ek2_head, 'Ek A  Ara Rapor – İlerlemenin Ayrıntıları'))
appendix.append(X(para('Bu ek, Ek-2 formundaki maddelerin kanıtlarını özetler. Tüm kodlar, deney betikleri, ham sonuçlar '
                       've karar kaydı proje deposunda (GitHub, özel depo) bulunmaktadır; danışmana erişim verilebilir.',
                       size=S, after=120)))

appendix.append(X(sub('A.1 Sistem mimarisi')))
appendix.append(X(add_image('sistem_semasi.png', 'rIdArca1', 16.0, 'Sistem şeması')))
appendix.append(X(caption('Şekil A.1. Arca sistem mimarisi: iOS uygulaması, yerleştirme servisi ve değerlendirme bileşenleri.')))

appendix.append(X(sub('A.2 Ölçülebilir hedeflerin durumu')))
appendix.append(X(para('Tablo A.1. Ek-1’deki ölçülebilir hedeflerin durumu', size=18, italic=True, after=40, keep_next=True)))
appendix.append(X(table(
    ['Hedef', 'Ölçüt (Ek-1)', 'Durum (19.11.2026)'],
    [['H1', 'AR ölçümünde ortalama hata < ±3 cm (20–80 cm eşyalar)', 'Ölçüm ekranı ve deney protokolü hazır; pilot ölçüm hatası 0,09 cm. Tam deney: 20–26 Kasım.'],
     ['H2', '≤ 15 eşya için plan < 3 s', '**Sağlandı:** en kötü 1,00 s (120 örnek). Ağ dahil uçtan uca: 2,38 s.'],
     ['H3', 'Kesin çözüme göre hacim kullanımı farkı < %10', '**Sağlandı:** ortalama 1,33 puan (geometri), 4,13 puan (kısıtlı, üst sınıra göre); 60 örnek.'],
     ['H4', '≥ 5 senaryoda plan ile manuel yerleştirme karşılaştırması', 'Planlandı (7–13 Aralık); test düzeneğinde.'],
     ['H5', '≥ 20 araç modelli veritabanı; kendi bagajını ölçme', 'Veri kaynakları araştırıldı; bagaj seçimi ve özel ölçü girişi uygulamada. Veritabanı: 20–26 Kasım.'],
     ['H6', '3B adım adım plan; sığmayanlar için öneri', '**Büyük ölçüde tamam:** 3B animasyonlu plan, kabin yeri ve çıkarma önerileri çalışıyor.'],
     ['Ek', 'A4 referanslı fotoğrafla ölçüm (homografi)', 'Planlandı (27 Kasım – 6 Aralık).']],
    [900, 3300, 4826], first_col_bold=True)))
appendix.append(X(para('', after=60)))

appendix.append(X(sub('A.3 H2 – Plan üretme süresi')))
appendix.append(X(para('Tablo A.2. H2 deneyi: süre ve hacim kullanımı (tohum 2027, 120 örnek)', size=18, italic=True, after=40, keep_next=True)))
appendix.append(X(table(
    ['Örnek seti', 'Eşya sayısı', 'Tek geçiş EP, ort. (ms)', 'Toplam süre, en kötü (s)', 'Hacim kullanımı EP (%)', 'EP + tavlama (%)'],
    [['Geniş bagaj (100×90×50)', '5 / 10 / 15', '0,4 / 1,3 / 2,6', '1,00', '32,1 / 41,9 / 45,6', '37,4 / 61,7 / 64,1'],
     ['Küçük bagaj (80×60×45)', '5 / 10 / 15', '0,4 / 1,0 / 1,7', '1,00', '39,3 / 45,2 / 47,2', '54,7 / 63,4 / 63,4']],
    [1900, 1100, 1500, 1400, 1550, 1576])))
appendix.append(X(para('Her hücre 20 rastgele örneğin ortalamasıdır; tüm kısıtlar açıktır. Tavlama 1 s süre bütçesiyle '
                       'çalışır; tek geçişli uç nokta yöntemi milisaniyeler içinde sonuç verir. Hacim kullanımı = '
                       'yerleşen hacim / kullanılabilir bagaj hacmi.', size=18, italic=False, after=120)))

appendix.append(X(sub('A.4 H3 – Kesin çözüme (CP-SAT) uzaklık')))
appendix.append(X(para('Tablo A.3. H3 deneyi: CP-SAT kesin çözümüne göre fark (tohum 2026, 60 örnek)', size=18, italic=True, after=40, keep_next=True)))
appendix.append(X(table(
    ['Örnek seti', 'Ort. doluluk oranı', 'Kanıtlanmış optimum', 'U kesin (%)', 'U sezgisel, geometri (%)', 'U sezgisel, kısıtlı (%)', 'Fark: geo / kısıtlı (puan)'],
    [['Kolay (geniş bagaj)', '0,47', '30/30', '46,8', '46,8', '46,1', '0,00 / 0,63'],
     ['Sıkışık (küçük bagaj)', '0,98', '30/30', '61,2', '58,5', '53,5', '2,66 / 7,62'],
     ['**Tümü (60 örnek)**', '–', '60/60', '–', '–', '–', '**1,33 / 4,13**']],
    [1750, 1050, 1150, 1050, 1350, 1300, 1376])))
appendix.append(X(para('Her set n = 4, 5, 6, 7, 8 için 6’şar örnek içerir. Doluluk oranı = toplam eşya hacmi / bagaj hacmi '
                       '(> 1 ise eşyaların hepsi sığamaz). Kesin model destek, kırılganlık, ağırlık ve yükleme sırası '
                       'kurallarını içermediği için kısıtlı sezgisel yöntemle olan fark üst sınıra göredir; gerçek fark '
                       'daha küçüktür. Kolay sette sezgisel yöntem 30 örneğin 30’unda optimumu bulmuştur.',
                       size=18, after=120)))

appendix.append(X(sub('A.5 Uçtan uca çalışan prototip')))
appendix.append(X(add_image('app_plan.jpg', 'rIdArca2', 5.0, 'Uygulama ekranı')))
appendix.append(X(caption('Şekil A.2. 8 örnek eşya ile oluşturulan plan (iOS simülatörü, 19.11.2026): yükleme '
                          'animasyonunun 7. adımı, doluluk %69, sığmayan kırılgan eşya için öneriler.')))

appendix.append(X(sub('A.6 Yapay zekâ kullanım beyanı (Kurallar 2.5 ve 9.3)')))
for txt in [
    'Projede üretken yapay zekâ aracı olarak **Claude (Anthropic)** kullanılmaktadır. Kullanım alanları: haftalık plan '
    've risk analizi; iOS (Swift) ve Python kodunun büyük bölümünün yazılması; birim testleri ve deney betikleri; hata '
    'ayıklama; veri kaynağı araştırması; bu ara raporun taslağı.',
    'Öğrencinin rolü: kapsam ve gereksinim kararları, tasarım tercihlerinin onayı ya da yönlendirilmesi (ör. kullanıcı '
    'önceliği özelliği, plan kalitesine ilişkin geri bildirimler), kodun cihazda çalıştırılması ve test edilmesi, '
    'ölçümler, sonuçların doğrulanması. Matematiksel yöntemler (uç nokta sezgiseli, benzetimli tavlama, CP-SAT modeli) '
    'öğrenci tarafından çalışılmaktadır ve sunumda savunulacaktır.',
    'Her kullanım tarih, bölüm ve öğrencinin katkısıyla birlikte depodaki **docs/YZ_GUNLUGU.md** dosyasında kayıt '
    'altına alınmaktadır.']:
    appendix.append(X(para(txt, size=S, after=80)))

appendix.append(X(sub('Kaynaklar')))
for ref in [
    'Crainic, T. G., Perboli, G., & Tadei, R. (2008). Extreme point-based heuristics for three-dimensional bin packing. '
    'INFORMS Journal on Computing, 20(3), 368–384. https://doi.org/10.1287/ijoc.1070.0250',
    'Google. (t.y.). OR-Tools [Yazılım]. https://developers.google.com/optimization',
    'Kirkpatrick, S., Gelatt, C. D., & Vecchi, M. P. (1983). Optimization by simulated annealing. Science, 220(4598), '
    '671–680. https://doi.org/10.1126/science.220.4598.671',
    'Martello, S., Pisinger, D., & Vigo, D. (2000). The three-dimensional bin packing problem. Operations Research, '
    '48(2), 256–267. https://doi.org/10.1287/opre.48.2.256.12386']:
    appendix.append(X(f'<w:p><w:pPr><w:spacing w:before="0" w:after="60" w:line="264" w:lineRule="auto"/>'
                      f'<w:ind w:left="480" w:hanging="480"/><w:jc w:val="left"/></w:pPr>{run(ref, size=19)}</w:p>'))

# ---------- Gövdeyi yeniden kur ----------
sect = kids[-1]
header_lines = [kids[0], kids[2]]
for k in list(body):
    body.remove(k)
for el in header_lines + [ek2_head, t_info, gap1, h_done, t_done, gap2, h_prob, t_prob, gap3, h_plan, t_plan, gap4, t_eval]:
    body.append(el)
for el in appendix:
    body.append(el)
body.append(sect)
tree.write(doc_path, xml_declaration=True, encoding='UTF-8', standalone=True)

# ilişkiler ve içerik türleri
rels_path = f'{OUT}/word/_rels/document.xml.rels'
rels = open(rels_path, encoding='utf-8').read()
add = ''.join(f'<Relationship Id="{rid}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" '
              f'Target="media/{fn}"/>' for rid, fn in images.items())
rels = rels.replace('</Relationships>', add + '</Relationships>')
open(rels_path, 'w', encoding='utf-8').write(rels)

ct_path = f'{OUT}/[Content_Types].xml'
ct = open(ct_path, encoding='utf-8').read()
for ext, mime in (('png', 'image/png'), ('jpg', 'image/jpeg')):
    if f'Extension="{ext}"' not in ct:
        ct = ct.replace('<Default Extension="xml"', f'<Default Extension="{ext}" ContentType="{mime}"/><Default Extension="xml"')
open(ct_path, 'w', encoding='utf-8').write(ct)

# başlık: belge özellikleri
core = f'{OUT}/docProps/core.xml'
import os
if os.path.exists(core):
    c = open(core, encoding='utf-8').read()
    c = re.sub(r'<dc:title>.*?</dc:title>', '<dc:title>Arca – Ara Rapor (Ek-2)</dc:title>', c)
    open(core, 'w', encoding='utf-8').write(c)
fp=f'{OUT}/word/footer1.xml'
f=open(fp,encoding='utf-8').read().replace('Bitirme Projesi ve Bitirme Tezi Kuralları · ','Arca – Ara Rapor (Ek-2) · M. E. Kutluca · ')
open(fp,'w',encoding='utf-8').write(f)
print('ok', images)
