"""Silhouettes avant / dos du buste, muscles colorés (principal, secondaire), angles arrondis."""

# Demi-corps (côté droit de l'image, x >= 100) ; l'autre moitié est un miroir.
BODY = ('M100 44 L108 46 C109 51 110 55 112 58 C124 61 142 62 156 67 C171 72 179 86 178 104 '
        'C178 122 177 138 177 150 C182 168 185 192 182 214 C184 224 182 236 174 240 C167 241 165 234 167 224 '
        'C166 206 162 182 161 160 C159 138 155 118 148 104 C146 128 140 158 131 192 C133 208 137 224 136 240 L100 240 Z')
HEAD = '<ellipse cx="100" cy="26" rx="17" ry="21"/><path d="M91 40 L109 40 L110 58 L90 58 Z"/>'

FRONT = {
    'traps': 'M112 58 C124 61 137 63 148 66 C137 69 124 68 114 64 Z',
    'delt_f': 'M151 67 C167 70 177 84 176 103 C171 109 163 108 158 103 C152 92 148 80 146 70 Z',
    'pecs': 'M103 72 C121 68 138 69 147 74 C152 85 150 99 141 106 C130 114 114 115 103 111 Z',
    'biceps': 'M159 109 C168 113 174 125 173 142 C172 150 167 153 163 150 C159 140 157 125 159 109 Z',
    'forearms': 'M164 159 C173 158 180 171 181 191 C181 203 179 211 176 214 L170 214 C167 199 164 180 164 159 Z',
    'obliques': 'M124 120 C133 122 138 131 138 147 C137 164 134 178 129 190 C126 182 123 167 123 150 Z',
}
ABS = [(104, 119, 14, 18), (104, 141, 14, 18), (104, 163, 14, 19), (104, 186, 13, 24)]

BACK = {
    'lats': 'M118 99 C131 93 144 96 147 105 C145 126 139 151 130 174 C121 185 110 188 105 186 C107 165 110 140 113 121 Z',
    'traps': 'M101 49 C105 51 109 55 112 59 C125 62 139 64 149 68 C138 75 126 86 118 99 C112 112 106 126 101 137 Z',
    'delt_r': 'M151 67 C167 70 177 84 176 103 C171 108 163 107 158 101 C152 91 148 80 146 70 Z',
    'triceps': 'M158 107 C168 110 174 122 173 141 C172 150 167 153 163 150 C158 138 156 123 158 107 Z',
    'forearms': FRONT['forearms'],
    'lowback': 'M103 150 C108 151 110 160 110 177 C110 194 108 207 104 214 L103 214 Z',
}


def view(parts, col, body, line, extra=''):
    # liseré blanc autour de chaque muscle, puis le muscle avec un contour de sa couleur : angles arrondis
    half = ''.join(f'<path d="{d}" fill="{line}" stroke="{line}" stroke-width="7" stroke-linejoin="round"/>'
                   f'<path d="{d}" fill="{col(k)}" stroke="{col(k)}" stroke-width="3" stroke-linejoin="round"/>'
                   for k, d in parts.items()) + extra
    mir = 'transform="translate(200 0) scale(-1 1)"'
    return (f'<g fill="{body}">{HEAD}<path d="{BODY}"/><path d="{BODY}" {mir}/></g>'
            f'{half}<g {mir}>{half}</g>')


def anatomy(prim, sec, P1='#7C4DFF', P2='#B4A2E6', N='#D2D7DE', body='#E6E9ED', line='#FFFFFF'):
    col = lambda k: P1 if k in prim else P2 if k in sec else N
    abs_ = ''.join(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="7" fill="{col("abs")}" stroke="{line}" stroke-width="2"/>'
                   for x, y, w, h in ABS)
    front = view(FRONT, col, body, line, abs_)
    back = view(BACK, col, body, line, f'<rect x="99" y="60" width="2" height="160" rx="1" fill="{line}"/>')
    # le bas du buste s'efface en douceur
    fade = ('<defs><linearGradient id="fd" x1="0" y1="0" x2="0" y2="1"><stop offset=".78" stop-color="#fff"/>'
            '<stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient>'
            '<mask id="fm"><rect width="440" height="250" fill="url(#fd)"/></mask></defs>')
    return ('<svg viewBox="0 0 440 250" xmlns="http://www.w3.org/2000/svg">' + fade +
            f'<g mask="url(#fm)"><g transform="translate(10 4)">{front}</g><g transform="translate(230 4)">{back}</g></g></svg>')
