"""Builds everything the app needs from the sources in content/:
  assets/courses_en.json, assets/courses_ar.json  and  assets/pdfs/{en,ar}_<id>.pdf
Run: pip install reportlab arabic-reshaper python-bidi && python tools/build_content.py
(GitHub Actions runs this for you before every APK build.)"""
import json, os, html
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
os.makedirs('assets/pdfs', exist_ok=True)

base = json.load(open('content/base_en.json', encoding='utf-8'))
ar_over = json.load(open('content/ar_overrides.json', encoding='utf-8'))
toolkit = json.load(open('content/toolkit.json', encoding='utf-8'))
STAGE = {'en': ('Stage 2 · Data Analyst Track', 'Your Toolkit'),
         'ar': ('المرحلة 2 · مسار محلل البيانات', 'صندوق الأدوات')}

def res(x, l):
    if isinstance(x, dict) and 'en' in x: return x.get(l) or x['en']
    if isinstance(x, list): return [res(i, l) for i in x]
    if isinstance(x, dict): return {k: res(v, l) for k, v in x.items()}
    return x

def tool_course(c, l):
    d = res(c, l); d['stage'], d['module'] = STAGE[l]; return d

en = []
for c in base:
    if c['id'] == 'd1': en += [tool_course(t, 'en') for t in toolkit]
    en.append(c)
ar = [tool_course(t, 'ar') for t in toolkit] + ar_over
json.dump(en, open('assets/courses_en.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
json.dump(ar, open('assets/courses_ar.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)

# ---------------- PDFs
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib import colors
from reportlab.lib.enums import TA_RIGHT, TA_LEFT
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Preformatted, PageBreak

try:
    import arabic_reshaper
    from bidi.algorithm import get_display
    SHAPE = True
except Exception:
    SHAPE = False
    print('WARNING: arabic-reshaper / python-bidi missing: Arabic PDFs will not be shaped')

def find(*names):
    for d in ('/usr/share/fonts/truetype/noto', '/usr/share/fonts/truetype/dejavu'):
        for n in names:
            p = os.path.join(d, n)
            if os.path.exists(p): return p
AR_FONT = find('NotoNaskhArabic-Regular.ttf', 'DejaVuSans.ttf')
MONO = find('DejaVuSansMono.ttf')
if AR_FONT: pdfmetrics.registerFont(TTFont('ARF', AR_FONT))
if MONO: pdfmetrics.registerFont(TTFont('MONO', MONO))
CODE_FONT = 'MONO' if MONO else 'Courier'
W = A4[0] - 112

def reshape(t): return arabic_reshaper.reshape(t) if SHAPE else t
def disp(t): return get_display(reshape(t)) if SHAPE else t
esc = html.escape

def styles(lang):
    f = 'ARF' if lang == 'ar' and AR_FONT else 'Helvetica'
    fb = f if f == 'ARF' else 'Helvetica-Bold'
    al = TA_RIGHT if lang == 'ar' else TA_LEFT
    return (ParagraphStyle('h1', fontName=fb, fontSize=22, leading=28, alignment=al, textColor=colors.HexColor('#0B2A5B')),
            ParagraphStyle('h2', fontName=fb, fontSize=15, leading=20, alignment=al, textColor=colors.HexColor('#0E7C99'), spaceBefore=8),
            ParagraphStyle('b', fontName=f, fontSize=11, leading=17, alignment=al),
            ParagraphStyle('c', fontName=CODE_FONT, fontSize=9.5, leading=13, backColor=colors.HexColor('#EEF3FA'), borderPadding=8, leftIndent=6),
            f)

def text(t, style, lang, font, size):
    """English: normal paragraph. Arabic: wrap by hand, then reorder each line (bidi)."""
    if lang != 'ar': return [Paragraph(esc(t).replace('\n', '<br/>'), style)]
    out = []
    for raw in t.split('\n'):
        cur = ''
        for w in raw.split(' '):
            trial = (cur + ' ' + w).strip()
            if pdfmetrics.stringWidth(reshape(trial), font, size) <= W: cur = trial
            else:
                out.append(cur); cur = w
        out.append(cur)
    return [Paragraph(esc(disp(l)) or '&nbsp;', style) for l in out]

def build(lang, courses):
    H1, H2, B, C, font = styles(lang)
    for n, c in enumerate(courses, 1):
        doc = SimpleDocTemplate(f"assets/pdfs/{lang}_{c['id']}.pdf", pagesize=A4, title=c['title'],
                                author='ALGO/LAPCP', leftMargin=56, rightMargin=56)
        label = 'الخطوة' if lang == 'ar' else 'Step'
        s = text(f"{label} {n}: {c['title']}", H1, lang, font, 22)
        s += text(c['summary'], B, lang, font, 11) + [Spacer(1, 12)]
        for l in c['lessons']:
            s += text(l['title'], H2, lang, font, 15) + text(l['body'], B, lang, font, 11) + [Spacer(1, 6)]
            if l['code']: s += [Preformatted(l['code'], C), Spacer(1, 10)]
        s += [PageBreak()] + text('مراجعة سريعة' if lang == 'ar' else 'Quick revision', H2, lang, font, 15)
        for q in c['questions']: s += text('- ' + q['why'], B, lang, font, 11)
        doc.build(s)

build('en', en)
build('ar', ar)
print('built', len(en), 'English and', len(ar), 'Arabic courses')
