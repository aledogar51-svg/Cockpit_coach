"""Génère les dessins des exercices pour la montre (fond noir) + drawables.xml + Images.mc."""
import sys, os, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fig
fig.MUS = '#FFFFFF'; fig.INK = '#FFFFFF'; fig.GHOST = '#5A616B'; fig.EQ = '#9AA3AB'; fig.EQ2 = '#3A4047'; fig.ACC = '#B58CFF'
import exos
from gen_js import E_OF
exos.body = fig.body   # gen_js remplace le dessin par sa version animée : on remet l'original
from data import SEANCES
from playwright.sync_api import sync_playwright
OUT = '/home/claude/cockpit_coach/garmin/CockpitMuscu'
pairs = []
for S in SEANCES:
    for e, name in zip(S['exos'], E_OF[S['id']]):
        pairs.append((name, e['f']))
fix = lambda s: (s.replace('#252A31', '#FFFFFF').replace('#C9CED6', '#5A616B').replace('#7D8794', '#9AA3AB')
                 .replace('#B7BEC8', '#3A4047').replace('#7C4DFF', '#B58CFF').replace('#FF6B4A', '#FFFFFF').replace('fill="#fff"', 'fill="#000"'))
with sync_playwright() as p:
    b = p.chromium.launch(executable_path='/usr/bin/google-chrome', args=['--no-sandbox'])
    pg = b.new_page(viewport={'width': 180, 'height': 127})
    for name, f in pairs:
        svg = fix(exos.EX[f]()).replace('<svg ', '<svg width="180" height="127" ')
        pg.set_content(f'<html><body style="margin:0;background:#000">{svg}</body></html>')
        pg.screenshot(path=f'{OUT}/resources/drawables/ex/{f}.png', clip={'x': 0, 'y': 0, 'width': 180, 'height': 127})
    b.close()
xml = ['<drawables>', '    <bitmap id="LauncherIcon" filename="launcher_icon.png"/>']
xml += [f'    <bitmap id="ex_{f}" filename="ex/{f}.png" dithering="none"/>' for f in sorted({f for _, f in pairs})]
xml.append('</drawables>')
open(f'{OUT}/resources/drawables/drawables.xml', 'w').write('\n'.join(xml) + '\n')
mc = ['// Généré par tools/fiches/gen_watch_img.py : dessin de chaque exercice du programme.', 'import Toybox.Lang;', 'import Toybox.WatchUi;', '',
      'function imageFor(e) {']
for name, f in pairs:
    mc.append(f'    if (e.equals("{name}")) {{ return Rez.Drawables.ex_{f}; }}')
mc += ['    return null;', '}', '']
open(f'{OUT}/source/Images.mc', 'w').write('\n'.join(mc))
print(len(pairs), 'images')
