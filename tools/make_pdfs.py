"""Builds assets/pdfs/<course id>.pdf from assets/courses.json.
Run: pip install reportlab && python tools/make_pdfs.py"""
import json, html
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib import colors
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Preformatted, PageBreak

ss = getSampleStyleSheet()
H1 = ParagraphStyle('h1', parent=ss['Title'], textColor=colors.HexColor('#0B2A5B'))
H2 = ParagraphStyle('h2', parent=ss['Heading2'], textColor=colors.HexColor('#0E7C99'))
B = ParagraphStyle('b', parent=ss['BodyText'], fontSize=11, leading=16)
C = ParagraphStyle('c', fontName='Courier', fontSize=10, leading=13,
                   backColor=colors.HexColor('#EEF3FA'), borderPadding=8, leftIndent=6)

for n, c in enumerate(json.load(open('assets/courses.json')), 1):
    doc = SimpleDocTemplate(f"assets/pdfs/{c['id']}.pdf", pagesize=A4, title=c['title'],
                            author='ALGO/LAPCP', leftMargin=56, rightMargin=56)
    s = [Paragraph(f"Step {n}: {html.escape(c['title'])}", H1),
         Paragraph(html.escape(c['summary']), B), Spacer(1, 14)]
    for l in c['lessons']:
        s += [Paragraph(html.escape(l['title']), H2), Paragraph(html.escape(l['body']), B), Spacer(1, 6)]
        if l['code']:
            s += [Preformatted(l['code'], C), Spacer(1, 12)]
    s += [PageBreak(), Paragraph('Quick revision', H2)]
    for q in c['questions']:
        s += [Paragraph('- ' + html.escape(q['why']), B)]
    doc.build(s)
    print('built', c['id'])
