"""Génère fiches.js (dessins animés + consignes) pour l'appli Cockpit."""
import json, re, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fig, exos
from data import SEANCES
from icons import ICONS, EQUIP, MUSCLES, muscle_map
import anatomy

fig.MUS = fig.INK
_orig = fig.body


def anim_body(p, ghost=False, hi=()):
    return f'<g class="{"pa" if ghost else "pb"}">{_orig(p, False, ())}</g>'


exos.body = anim_body
E_OF = {
    'A': ['Pull Up', 'Lat Pulldown', 'Seated Cable Row', 'Straight Arm Pulldown', 'Cable Rear Delt Reverse Fly', 'Ez Bar Preacher Curl', 'Reverse Wrist Curl', 'Hanging Knee Raise', 'Cable Woodchop'],
    'B': ['Bench Press', 'Smith Machine Incline Bench Press', 'Machine Isolateral Chest Press', 'Flye', 'Smith Machine Overhead Press', 'Machine Single Arm Seated Row', 'Triceps Pressdown', 'Chest Dip', 'Plank', 'Russian Twist'],
    'C': ['Wide Grip Lat Pulldown', 'One Arm Dumbbell Row', 'Machine Reverse Fly', 'Face Pull', 'Pike Push Up', 'Lateral Raise', 'Dumbbell Shrug', '21s Bicep Curl', 'Hammer Curl', 'Side Plank'],
    'D': ['Dumbbell Bench Press', 'Incline Dumbbell Bench Press', 'Machine Chest Fly', 'Push Up', 'Arnold Press', 'Chin Up', 'Skull Crusher', 'Dumbbell Biceps Curl', 'Crunch', 'Side Hyperextension'],
}
out = {}
for S in SEANCES:
    assert len(S['exos']) == len(E_OF[S['id']]), S['id']
    for e, name in zip(S['exos'], E_OF[S['id']]):
        svg = re.sub(r'(\d+\.\d)\d+', r'\1', exos.EX[e['f']]())
        eqk = EQUIP[e['f']]
        out[f"{S['id']}:{name}"] = dict(svg=svg, eq=ICONS[eqk][1], eqn=ICONS[eqk][0], mm=muscle_map(*MUSCLES[e['f']]),
                                         nom=e['nom'], mus=e['mus'], pts=e['pts'], err=e['err'],
                                         mp=MUSCLES[e['f']][0], ms=MUSCLES[e['f']][1])
dest = sys.argv[1] if len(sys.argv) > 1 else 'fiches.js'
open(dest, 'w').write('// Généré par tools/fiches/gen_js.py — ne pas modifier à la main.\nwindow.FICHES = ' + json.dumps(out, ensure_ascii=False, separators=(',', ':')) + ';\n'
                 # silhouettes avant / dos pour l'image des muscles de la séance (onglet Muscu)
                 + 'window.ANATOMY = ' + json.dumps(dict(body=anatomy.BODY, head=anatomy.HEAD, front=anatomy.FRONT, back=anatomy.BACK, abs=anatomy.ABS), separators=(',', ':')) + ';\n')
print(dest, len(out), os.path.getsize(dest))
