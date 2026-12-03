K = '#252A31'


def _s(inner):
    return f'<svg viewBox="0 0 44 26" xmlns="http://www.w3.org/2000/svg" fill="none" stroke="{K}" stroke-linecap="round" stroke-linejoin="round">{inner}</svg>'


def r(x, y, w, h, rx=1.5):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{K}" stroke="none"/>'


ICONS = {
    'halteres': ('Haltères', _s('<line x1="12" y1="13" x2="32" y2="13" stroke-width="3"/>' + r(6, 6, 5, 14) + r(33, 6, 5, 14) + r(3, 8.5, 3, 9) + r(38, 8.5, 3, 9))),
    'barre': ('Barre', _s('<line x1="2" y1="13" x2="42" y2="13" stroke-width="2.4"/>' + r(6, 3, 4, 20) + r(11, 6, 3, 14) + r(34, 3, 4, 20) + r(30, 6, 3, 14))),
    'ez': ('Barre EZ', _s('<polyline points="2,13 10,13 14,9 18,17 22,9 26,17 30,9 34,13 42,13" stroke-width="2.4"/>' + r(4, 5, 3, 16) + r(37, 5, 3, 16))),
    'smith': ('Smith', _s('<line x1="9" y1="1" x2="9" y2="25" stroke-width="2"/><line x1="35" y1="1" x2="35" y2="25" stroke-width="2"/><line x1="2" y1="13" x2="42" y2="13" stroke-width="2.6"/>' + r(3, 7, 3, 12) + r(38, 7, 3, 12))),
    'corde': ('Corde', _s('<circle cx="22" cy="3.5" r="2.5" stroke-width="2"/><path d="M22 6 L13 21 M22 6 L31 21" stroke-width="3"/>' + r(10, 19, 6, 5, 2.5) + r(28, 19, 6, 5, 2.5))),
    'triangle': ('Poignée triangle', _s('<circle cx="22" cy="3.5" r="2.5" stroke-width="2"/><path d="M22 6 L12 21 L32 21 Z" stroke-width="2.6"/><line x1="15" y1="21" x2="29" y2="21" stroke-width="4.5"/>')),
    'poignee': ('Poignée', _s('<circle cx="22" cy="3.5" r="2.5" stroke-width="2"/><path d="M22 6 L13 15 L13 21 L31 21 L31 15 Z" stroke-width="2.4"/><line x1="15" y1="21" x2="29" y2="21" stroke-width="4.5"/>')),
    'barre_tirage': ('Barre de tirage', _s('<line x1="22" y1="1" x2="22" y2="12" stroke-width="1.6"/><path d="M2 20 L7 14 L37 14 L42 20" stroke-width="2.8"/>')),
    'barre_poulie': ('Barre courte', _s('<line x1="22" y1="1" x2="22" y2="13" stroke-width="1.6"/><line x1="9" y1="15" x2="35" y2="15" stroke-width="3.2"/>' + r(8, 13, 4, 6) + r(32, 13, 4, 6))),
    'machine': ('Machine', _s(r(14, 1, 16, 24, 2).replace(f'fill="{K}"', 'fill="none" stroke="#252A31" stroke-width="2"') + ''.join(f'<line x1="16" y1="{y}" x2="28" y2="{y}" stroke-width="1.6"/>' for y in (6, 10, 14, 18, 22)))),
    'pdc': ('Poids du corps', _s('<circle cx="22" cy="4" r="3" fill="#252A31" stroke="none"/><path d="M22 8 L22 16 M22 16 L17 24 M22 16 L27 24 M14 10 L30 10" stroke-width="2.6"/>')),
}

# matériel par exercice (clé = fonction de dessin)
EQUIP = {
    'pull_up': 'pdc', 'lat_pulldown': 'barre_tirage', 'seated_cable_row': 'triangle', 'straight_arm_pulldown': 'barre_poulie',
    'rear_delt_cross': 'poignee', 'preacher_curl': 'ez', 'reverse_curl_standing': 'barre', 'roman_chair_knee_raise': 'pdc', 'woodchop': 'poignee',
    'bench_press': 'barre', 'incline_press': 'smith', 'low_cable_fly': 'poignee', 'smith_shoulder_press': 'smith', 'machine_one_arm_row': 'machine',
    'triceps_pushdown': 'barre_poulie', 'dips': 'pdc', 'plank': 'pdc', 'russian_twist': 'pdc',
    'wide_lat_pulldown': 'barre_tirage', 'one_arm_db_row': 'halteres', 'machine_rear_delt_fly': 'machine', 'pec_deck': 'machine', 'inverted_row': 'smith', 'pike_push_up': 'pdc', 'iso_chest_press': 'disques', 'face_pull': 'corde',
    'lateral_raise': 'halteres', 'shrug': 'barre', 'ez_curl_21': 'ez', 'hammer_curl': 'halteres', 'side_plank': 'pdc',
    'db_bench_press': 'halteres', 'incline_db_press': 'halteres', 'push_up': 'pdc', 'arnold_press': 'halteres', 'chin_up': 'pdc',
    'skull_crusher': 'ez', 'db_curl': 'halteres', 'decline_crunch': 'pdc', 'decline_twist_crunch': 'pdc',
}

ICONS['crochet'] = ('Crochet seul', _s('<line x1="22" y1="1" x2="22" y2="9" stroke-width="1.6"/><path d="M22 9 L22 15 A5 5 0 1 1 17 20" stroke-width="2.8"/>'))
EQUIP.update({'lat_pulldown': 'triangle', 'straight_arm_pulldown': 'barre_tirage', 'rear_delt_cross': 'crochet',
              'triceps_pushdown': 'corde', 'shrug': 'halteres'})
# wide_lat_pulldown réutilise le dessin du tirage vertical : il garde la barre de tirage
EQUIP['wide_lat_pulldown'] = 'barre_tirage'

# ---------- carte des muscles (devant / derrière) ----------
P1, P2, N = '#FF6B4A', '#FFC4B5', '#DDE1E6'
FRONT = {
    'delt_f': '<ellipse cx="{x}" cy="14" rx="4.3" ry="4"/>',
    'pecs': '<rect x="{x}" y="12.5" width="6.6" height="7.5" rx="2.6"/>',
    'biceps': '<ellipse cx="{x}" cy="23" rx="2.6" ry="5"/>',
    'forearms': '<ellipse cx="{x}" cy="34" rx="2.2" ry="5.2"/>',
    'obliques': '<rect x="{x}" y="22" width="3.6" height="11" rx="1.6"/>',
}
BACK = {
    'delt_r': '<ellipse cx="{x}" cy="14" rx="4.3" ry="4"/>',
    'lats': '<path d="M{a} 18 L{b} 18 L{c} 31 Z"/>',
    'triceps': '<ellipse cx="{x}" cy="23" rx="2.6" ry="5"/>',
    'forearms': '<ellipse cx="{x}" cy="34" rx="2.2" ry="5.2"/>',
}


def bust():
    return ('<circle cx="20" cy="4.6" r="3.9"/><rect x="18" y="7.5" width="4" height="4"/>'
            '<path d="M8 11 Q20 8 32 11 L30 22 L28 39 L12 39 L10 22 Z"/>'
            '<path d="M8 11 Q4 13 3.6 20 L2.2 40 L6.2 40 L8.4 24 L10 15 Z"/><path d="M32 11 Q36 13 36.4 20 L37.8 40 L33.8 40 L31.6 24 L30 15 Z"/>')


def muscle_map(prim, sec=()):
    col = lambda k: P1 if k in prim else P2 if k in sec else N
    f = [f'<g fill="#EEF0F3">{bust()}</g>']
    for k, t in FRONT.items():
        c = col(k)
        if k == 'pecs':
            f.append(f'<g fill="{c}">' + t.format(x=13.2) + t.format(x=20.2) + '</g>')
        elif k == 'obliques':
            f.append(f'<g fill="{c}">' + t.format(x=11.6) + t.format(x=24.8) + '</g>')
        else:
            xs = {'delt_f': (9.6, 30.4), 'biceps': (6.3, 33.7), 'forearms': (4.4, 35.6)}[k]
            f.append(f'<g fill="{c}">' + t.format(x=xs[0]) + t.format(x=xs[1]) + '</g>')
    f.append(f'<rect x="16.2" y="21.5" width="7.6" height="15" rx="2.2" fill="{col("abs")}"/>')
    f.append('<line x1="16.6" y1="26.5" x2="23.4" y2="26.5" stroke="#fff" stroke-width=".8"/><line x1="16.6" y1="31.5" x2="23.4" y2="31.5" stroke="#fff" stroke-width=".8"/><line x1="20" y1="22" x2="20" y2="36" stroke="#fff" stroke-width=".8"/>')
    b = [f'<g fill="#EEF0F3">{bust()}</g>', f'<path d="M14 10.5 Q20 8.5 26 10.5 L22.5 22 L17.5 22 Z" fill="{col("traps")}"/>']
    for k, t in BACK.items():
        c = col(k)
        if k == 'lats':
            b.append(f'<g fill="{c}">' + '<path d="M11.2 16.5 L18.8 22.5 L18.6 31 L13 29 Z"/><path d="M28.8 16.5 L21.2 22.5 L21.4 31 L27 29 Z"/>' + '</g>')
        else:
            xs = {'delt_r': (9.6, 30.4), 'triceps': (6.3, 33.7), 'forearms': (4.4, 35.6)}[k]
            b.append(f'<g fill="{c}">' + t.format(x=xs[0]) + t.format(x=xs[1]) + '</g>')
    b.append(f'<rect x="16.3" y="31.5" width="7.4" height="6" rx="2" fill="{col("lowback")}"/>')
    return ('<svg viewBox="0 0 84 42" xmlns="http://www.w3.org/2000/svg">'
            f'<g>{"".join(f)}</g><g transform="translate(44 0)">{"".join(b)}</g></svg>')


MUSCLES = {
    'pull_up': (['lats', 'biceps'], ['traps', 'delt_r', 'forearms']),
    'lat_pulldown': (['lats'], ['biceps', 'delt_r']),
    'seated_cable_row': (['lats', 'traps'], ['biceps', 'delt_r']),
    'straight_arm_pulldown': (['lats'], ['triceps', 'abs']),
    'rear_delt_cross': (['delt_r'], ['traps']),
    'preacher_curl': (['biceps'], ['forearms']),
    'reverse_curl_standing': (['forearms'], ['biceps']),
    'roman_chair_knee_raise': (['abs'], ['obliques']),
    'woodchop': (['obliques'], ['abs', 'delt_f']),
    'bench_press': (['pecs'], ['delt_f', 'triceps']),
    'incline_press': (['pecs', 'delt_f'], ['triceps']),
    'low_cable_fly': (['pecs'], ['delt_f']),
    'smith_shoulder_press': (['delt_f'], ['triceps', 'traps']),
    'machine_one_arm_row': (['lats'], ['biceps', 'delt_r', 'traps']),
    'triceps_pushdown': (['triceps'], []),
    'dips': (['pecs', 'triceps'], ['delt_f']),
    'plank': (['abs'], ['obliques', 'lowback']),
    'russian_twist': (['obliques'], ['abs']),
    'wide_lat_pulldown': (['lats'], ['biceps', 'delt_r']),
    'one_arm_db_row': (['lats'], ['biceps', 'delt_r', 'traps']),
    'machine_rear_delt_fly': (['delt_r'], ['traps']),
    'pec_deck': (['pecs'], ['delt_f']),
    'inverted_row': (['lats', 'traps'], ['biceps', 'delt_r']),
    'pike_push_up': (['delt_f'], ['triceps', 'traps']),
    'iso_chest_press': (['pecs'], ['triceps', 'delt_f']),
    'face_pull': (['delt_r', 'traps'], []),
    'lateral_raise': (['delt_f', 'delt_r'], ['traps']),
    'shrug': (['traps'], ['forearms']),
    'ez_curl_21': (['biceps'], ['forearms']),
    'hammer_curl': (['biceps', 'forearms'], []),
    'side_plank': (['obliques'], ['abs']),
    'db_bench_press': (['pecs'], ['delt_f', 'triceps']),
    'incline_db_press': (['pecs', 'delt_f'], ['triceps']),
    'push_up': (['pecs'], ['triceps', 'delt_f', 'abs']),
    'arnold_press': (['delt_f'], ['triceps', 'delt_r']),
    'chin_up': (['lats', 'biceps'], ['forearms']),
    'skull_crusher': (['triceps'], []),
    'db_curl': (['biceps'], ['forearms']),
    'decline_crunch': (['abs'], []),
    'decline_twist_crunch': (['obliques', 'abs'], []),
}

ICONS['disques'] = ('Machine à disques', _s('<circle cx="22" cy="13" r="10" stroke-width="2.6"/><circle cx="22" cy="13" r="3" fill="#252A31" stroke="none"/><line x1="4" y1="24" x2="40" y2="24" stroke-width="2.4"/>'))
ICONS['kettlebell'] = ('Kettlebell', _s('<path d="M15 12 Q15 3 22 3 Q29 3 29 12" stroke-width="2.8"/><circle cx="22" cy="17" r="8" fill="#252A31" stroke="none"/>'))
EQUIP['side_bend_hyperext'] = 'kettlebell'
MUSCLES['side_bend_hyperext'] = (['obliques'], ['lowback'])
