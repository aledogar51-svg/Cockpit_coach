import sys, html
sys.path.insert(0, '/home/claude/fiches')
from exos import EX
from data import SEANCES
import fig
fig.MUS = fig.INK
from icons import ICONS, EQUIP, MUSCLES, muscle_map
from playwright.sync_api import sync_playwright

CSS = '''
@page { size: A4; margin: 12mm 11mm 12mm; }
* { box-sizing: border-box; }
body { font-family: Inter, 'Noto Sans', sans-serif; color: #1E2228; margin: 0; font-size: 9.2pt; }
.head { display: flex; gap: 14px; align-items: center; border-bottom: 2px solid #1E2228; padding-bottom: 10px; margin-bottom: 10px; }
.big { width: 62px; height: 62px; border-radius: 14px; background: #7C4DFF; color: #fff; font-size: 38px; font-weight: 800; display: flex; align-items: center; justify-content: center; }
.head h1 { margin: 0; font-size: 21pt; letter-spacing: -0.02em; }
.head .sub { color: #5A6270; margin-top: 3px; }
.leg { display: flex; gap: 14px; font-size: 8pt; color: #5A6270; margin: 0 0 10px; flex-wrap: wrap; }
.leg i { display: inline-block; width: 18px; height: 6px; border-radius: 3px; vertical-align: middle; margin-right: 5px; }
.grid { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; }
.card { border: 1px solid #DCE0E6; border-radius: 12px; padding: 8px 10px 8px; break-inside: avoid; position: relative; }
.card svg { width: 100%; height: 98px; display: block; background: #F6F7F9; border-radius: 8px; }
.n { position: absolute; top: 14px; left: 16px; width: 22px; height: 22px; border-radius: 50%; background: #1E2228; color: #fff; font-weight: 700; font-size: 10pt; display: flex; align-items: center; justify-content: center; }
.side { position: absolute; top: 12px; right: 14px; display: flex; flex-direction: column; gap: 3px; align-items: flex-end; }
.mm { background: #fff; border: 1px solid #DCE0E6; border-radius: 8px; padding: 2px 4px; }
.mm svg { width: 76px; height: 38px; background: none; border-radius: 0; display: block; }
.eq { background: #fff; border: 1px solid #DCE0E6; border-radius: 8px; padding: 3px 6px 2px; text-align: center; }
.eq svg { width: 34px; height: 20px; background: none; border-radius: 0; display: block; margin: 0 auto; }
.eq span { display: block; font-size: 6.4pt; font-weight: 700; color: #252A31; line-height: 1.1; margin-top: 1px; white-space: nowrap; }
.new { position: absolute; top: 15px; left: 44px; background: #FF6B4A; color: #fff; font-weight: 700; font-size: 7.5pt; padding: 2px 7px; border-radius: 8px; }
.t { display: flex; justify-content: space-between; align-items: baseline; gap: 8px; margin-top: 7px; }
.t b { font-size: 11pt; line-height: 1.2; }
.sr { white-space: nowrap; font-weight: 800; color: #7C4DFF; font-size: 10.5pt; }
.rep { margin-top: 3px; font-size: 8.6pt; color: #1E2228; background: #F0EBFF; border-radius: 6px; padding: 3px 7px; display: inline-block; }
.mus { color: #5A6270; font-size: 8.4pt; margin-top: 4px; }
ul { margin: 5px 0 0; padding-left: 15px; } li { margin: 1px 0; line-height: 1.25; }
.err { margin-top: 4px; font-size: 8.6pt; color: #B3261E; } .err:before { content: '✕ '; font-weight: 700; }
.g { margin-top: 5px; font-size: 7.8pt; color: #5A6270; border-top: 1px dashed #DCE0E6; padding-top: 4px; }
.foot { margin-top: 10px; font-size: 7.8pt; color: #8A929E; }
'''


def page(S):
    total = 0
    for e in S['exos']:
        try:
            total += int(e['sr'].split('×')[0])
        except ValueError:
            pass
    cards = ''.join(f'''<div class="card"><div class="n">{i + 1}</div><div class="side"><div class="eq">{ICONS[EQUIP[e['f']]][1]}<span>{ICONS[EQUIP[e['f']]][0]}</span></div><div class="mm">{muscle_map(*MUSCLES[e['f']])}</div></div>{EX[e['f']]()}
  <div class="t"><b>{html.escape(e['nom'])}</b><span class="sr">{html.escape(e['sr'])}</span></div>
  <div class="mus">Muscles : {html.escape(e['mus'])}</div>
  <ul>{''.join(f'<li>{html.escape(p)}</li>' for p in e['pts'])}</ul>
  <div class="err">{html.escape(e['err'])}</div></div>''' for i, e in enumerate(S['exos']))
    return f'''<!DOCTYPE html><html lang="fr"><head><meta charset="utf-8"><style>{CSS}</style></head><body>
<div class="head"><div class="big">{S['id']}</div><div><h1>Séance {S['id']} · {html.escape(S['titre'])}</h1>
<div class="sub">Entraînement Garmin « {S['garmin']} » · {len(S['exos'])} exercices · {total} séries · environ 70–80 min</div></div></div>
<div class="leg"><span><i style="background:#C9CED6"></i>position de départ</span><span><i style="background:#252A31"></i>position d'arrivée</span><span><i style="background:#FF6B4A"></i>muscle principal</span><span><i style="background:#FFC4B5"></i>muscle secondaire</span><span><i style="background:#7C4DFF"></i>mouvement</span></div>
<div class="grid">{cards}</div>
<div class="foot">Repos : 1 min 30 à 2 min sur les gros exercices, environ 1 min sur les autres.</div>
</body></html>'''


with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
    pg = b.new_page()
    for S in SEANCES:
        f = f'/home/claude/fiches/Fiche_Cockpit_{S["id"]}.pdf'
        open(f'/home/claude/fiches/fiche_{S["id"]}.html', 'w').write(page(S))
        pg.goto(f'file:///home/claude/fiches/fiche_{S["id"]}.html'); pg.wait_for_timeout(300)
        pg.pdf(path=f, format='A4', print_background=True, prefer_css_page_size=True)
        print(f)
    b.close()
