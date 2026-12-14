"""PDF'ten başlıkların basılı sayfa numaralarını çıkarır → sayfalar.json"""
import json, re, subprocess, sys
pdf = sys.argv[1]
n = int(re.search(r'Pages:\s+(\d+)', subprocess.run(['pdfinfo', pdf], capture_output=True, text=True).stdout).group(1))
meta = json.load(open('basliklar.json', encoding='utf-8'))
pages = []
for i in range(1, n + 1):
    t = subprocess.run(['pdftotext', '-f', str(i), '-l', str(i), '-layout', pdf, '-'], capture_output=True, text=True).stdout
    lines = [l.strip() for l in t.splitlines() if l.strip()]
    num = lines[-1] if lines else ''
    pages.append((num, [re.sub(r'\s+', ' ', l) for l in lines]))
out = {}
def find(key, text, start=0, exact=False):
    for num, lines in pages[start:]:
        for l in lines:
            if l == text or (not exact and l.startswith(text) and '...' not in l):
                return num
    return ''
body_start = next(i for i, (num, ls) in enumerate(pages) if '1. GİRİŞ' in ls)
for lv, t in meta['heads']:
    out[t] = find(t, t, body_start)
for no, t in meta['figs']:
    out[f'Şekil {no}'] = find(None, f'Şekil {no}', body_start, True)
for no, t in meta['tabs']:
    out[f'Tablo {no}'] = find(None, f'Tablo {no}', body_start, True)
for t in ['ÖZET', 'ABSTRACT', 'ÖNSÖZ / TEŞEKKÜR', 'İÇİNDEKİLER', 'ŞEKİLLER LİSTESİ', 'TABLOLAR LİSTESİ', 'KISALTMALAR']:
    out['front:' + t] = find(None, t, 1, True)
json.dump(out, open('sayfalar.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
print(out)
