"""Mini moteur de dessin : bonhomme en vue de côté / de face + matériel de salle, en SVG."""
import math

LT, LU, LF, LTH, LSN, NECK, HR = 46, 27, 25, 38, 37, 15, 9
INK, GHOST, EQ, EQ2, ACC, MUS = '#252A31', '#C9CED6', '#7D8794', '#B7BEC8', '#7C4DFF', '#FF6B4A'


def d(a):
    r = math.radians(a)
    return math.cos(r), math.sin(r)


def add(p, a, l):
    c, s = d(a)
    return (p[0] + c * l, p[1] + s * l)


def ik(a, b, l1, l2, sign=1):
    """Articulation intermédiaire entre a et b (segments l1, l2) ; sign choisit le côté du pli."""
    dx, dy = b[0] - a[0], b[1] - a[1]
    D = math.hypot(dx, dy)
    D = min(max(D, 1e-6), l1 + l2 - 0.01)
    ca = (l1 * l1 + D * D - l2 * l2) / (2 * l1 * D)
    ang = math.atan2(dy, dx) + sign * math.acos(max(-1, min(1, ca)))
    j = (a[0] + l1 * math.cos(ang), a[1] + l1 * math.sin(ang))
    # si la cible est hors de portée, on place l'extrémité au bout du bras
    return j


class Pose:
    """hip : position de la hanche ; angles en degrés (0 = droite, 90 = bas, -90 = haut)."""

    def __init__(self, hip, torso=-90, ua=90, fa=90, th=90, sn=90, ua2=None, fa2=None, th2=None, sn2=None,
                 front=False, head=None, lt=LT, hand=None, hand2=None, foot=None, foot2=None,
                 eb=1, eb2=None, kb=-1, kb2=None):
        self.front = front
        self.hip = hip
        self.sh = add(hip, torso, lt)
        self.head = add(self.sh, torso if head is None else head, NECK)
        if front:
            # vue de face : épaules et hanches écartées, membre 1 = côté gauche de l'image
            self.shL, self.shR = (self.sh[0] - 13, self.sh[1]), (self.sh[0] + 13, self.sh[1])
            self.hpL, self.hpR = (hip[0] - 8, hip[1]), (hip[0] + 8, hip[1])
        else:
            self.shL = self.shR = self.sh
            self.hpL = self.hpR = hip
        ua2 = ua if ua2 is None else ua2
        fa2 = fa if fa2 is None else fa2
        th2 = th if th2 is None else th2
        sn2 = sn if sn2 is None else sn2
        eb2 = eb if eb2 is None else eb2
        kb2 = kb if kb2 is None else kb2
        def limb(root, a1, a2, l1, l2, tgt, sg):
            if tgt is None:
                j = add(root, a1, l1); return j, add(j, a2, l2)
            j = ik(root, tgt, l1, l2, sg)
            D = math.hypot(tgt[0] - root[0], tgt[1] - root[1])
            if D >= l1 + l2 - 0.02:
                ang = math.degrees(math.atan2(tgt[1] - j[1], tgt[0] - j[0]))
                return j, add(j, ang, l2)
            return j, tgt
        self.el, self.ha = limb(self.shL, ua, fa, LU, LF, hand, eb)
        self.el2, self.ha2 = limb(self.shR, ua2, fa2, LU, LF, hand2 if hand2 is not None else (None if front else hand), eb2)
        self.kn, self.ft = limb(self.hpL, th, sn, LTH, LSN, foot, kb)
        self.kn2, self.ft2 = limb(self.hpR, th2, sn2, LTH, LSN, foot2 if foot2 is not None else (None if front else foot), kb2)
        self.two_arms = front or hand2 is not None or (ua2, fa2) != (ua, fa) and hand is None
        self.two_legs = front or foot2 is not None or ((th2, sn2) != (th, sn) and foot is None)


def seg(a, b, col, w):
    return f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{col}" stroke-width="{w}" stroke-linecap="round"/>'


def poly(pts, col, w, fill='none'):
    s = ' '.join(f'{x:.1f},{y:.1f}' for x, y in pts)
    return f'<polyline points="{s}" fill="{fill}" stroke="{col}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'


def body(p: Pose, ghost=False, hi=()):
    """hi : segments à colorer (muscle travaillé) parmi 'ua','fa','torso','th','sn'."""
    col = GHOST if ghost else INK
    out = []
    W = 8

    def c(name):
        return col if ghost or name not in hi else MUS

    # membres « arrière » d'abord (vue de côté)
    if not p.front:
        if p.two_legs:
            out += [poly([p.hpR, p.kn2, p.ft2], GHOST if ghost else '#59616C', W)]
        if p.two_arms:
            out += [poly([p.shR, p.el2, p.ha2], GHOST if ghost else '#59616C', W - 1)]
    # tronc
    if p.front:
        out.append(f'<polygon points="{p.shL[0]:.1f},{p.shL[1]:.1f} {p.shR[0]:.1f},{p.shR[1]:.1f} {p.hpR[0]:.1f},{p.hpR[1]:.1f} {p.hpL[0]:.1f},{p.hpL[1]:.1f}" fill="{c("torso")}" stroke="{c("torso")}" stroke-width="6" stroke-linejoin="round"/>')
    else:
        out.append(seg(p.hip, p.sh, c('torso'), 13))
    # jambes
    out += [seg(p.hpL, p.kn, c('th'), W + 1), seg(p.kn, p.ft, c('sn'), W)]
    if p.front:
        out += [seg(p.hpR, p.kn2, c('th'), W + 1), seg(p.kn2, p.ft2, c('sn'), W)]
    # tête
    out.append(seg(p.sh, p.head, col, 5))
    out.append(f'<circle cx="{p.head[0]:.1f}" cy="{p.head[1]:.1f}" r="{HR}" fill="{col}"/>')
    # bras
    out += [seg(p.shL, p.el, c('ua'), W - 1), seg(p.el, p.ha, c('fa'), W - 2)]
    if p.front:
        out += [seg(p.shR, p.el2, c('ua'), W - 1), seg(p.el2, p.ha2, c('fa'), W - 2)]
    return ''.join(out)


# ---------- matériel ----------
def floor(y=160):
    return seg((8, y), (232, y), EQ2, 3)


def bench(x1, x2, y, legs=True):
    s = f'<rect x="{x1}" y="{y}" width="{x2 - x1}" height="7" rx="3" fill="{EQ}"/>'
    if legs:
        s += seg((x1 + 8, y + 7), (x1 + 8, 160), EQ, 4) + seg((x2 - 8, y + 7), (x2 - 8, 160), EQ, 4)
    return s


def pad(a, b, w=7):
    return seg(a, b, EQ, w)


def plate_side(p, r=13):
    return f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="{r}" fill="none" stroke="{EQ}" stroke-width="5"/><circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="2.5" fill="{EQ}"/>'


def bar_front(a, b, ext=22, plates=True):
    (x1, y1), (x2, y2) = a, b
    s = seg((x1 - ext, y1), (x2 + ext, y2), EQ, 4)
    if plates:
        for x in (x1 - ext + 4, x2 + ext - 4):
            s += f'<rect x="{x - 3:.1f}" y="{y1 - 14:.1f}" width="6" height="28" rx="2" fill="{EQ}"/>'
    return s


def db_side(p):
    return f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="7" fill="{EQ}"/>'


def db_front(p, vertical=False):
    x, y = p
    if vertical:
        return seg((x, y - 9), (x, y + 9), EQ, 4) + f'<rect x="{x - 6:.1f}" y="{y - 13:.1f}" width="12" height="6" rx="2" fill="{EQ}"/><rect x="{x - 6:.1f}" y="{y + 7:.1f}" width="12" height="6" rx="2" fill="{EQ}"/>'
    return seg((x - 9, y), (x + 9, y), EQ, 4) + f'<rect x="{x - 13:.1f}" y="{y - 6:.1f}" width="6" height="12" rx="2" fill="{EQ}"/><rect x="{x + 7:.1f}" y="{y - 6:.1f}" width="6" height="12" rx="2" fill="{EQ}"/>'


def pulley(p):
    return f'<circle cx="{p[0]:.1f}" cy="{p[1]:.1f}" r="5" fill="#fff" stroke="{EQ}" stroke-width="3"/>'


def cable(src, hand, dash=False):
    da = ' stroke-dasharray="3 3"' if dash else ''
    return f'<line x1="{src[0]:.1f}" y1="{src[1]:.1f}" x2="{hand[0]:.1f}" y2="{hand[1]:.1f}" stroke="{EQ}" stroke-width="1.8"{da}/>' + pulley(src)


def tower(x, y1=14, y2=160):
    return f'<rect x="{x - 4}" y="{y1}" width="8" height="{y2 - y1}" rx="2" fill="{EQ2}"/>'


def pullbar(y, x1=40, x2=200):
    return seg((x1, y), (x2, y), EQ, 5)


def arrow(a, b, bend=0, both=False):
    (x1, y1), (x2, y2) = a, b
    mx, my = (x1 + x2) / 2, (y1 + y2) / 2
    dx, dy = x2 - x1, y2 - y1
    L = math.hypot(dx, dy) or 1
    cx, cy = mx - dy / L * bend, my + dx / L * bend
    return (f'<path d="M{x1:.1f},{y1:.1f} Q{cx:.1f},{cy:.1f} {x2:.1f},{y2:.1f}" fill="none" stroke="{ACC}" stroke-width="2.6" '
            f'stroke-linecap="round" marker-end="url(#ah)"' + (' marker-start="url(#ah)"' if both else '') + '/>')


def svg(content, vb=(0, 0, 240, 170)):
    return (f'<svg viewBox="{vb[0]} {vb[1]} {vb[2]} {vb[3]}" xmlns="http://www.w3.org/2000/svg">'
            f'<defs><marker id="ah" viewBox="0 0 10 10" refX="6" refY="5" markerWidth="5" markerHeight="5" orient="auto-start-reverse">'
            f'<path d="M0,0 L10,5 L0,10 z" fill="{ACC}"/></marker></defs>{content}</svg>')


def guide(a, b):
    return f'<line x1="{a[0]:.1f}" y1="{a[1]:.1f}" x2="{b[0]:.1f}" y2="{b[1]:.1f}" stroke="{ACC}" stroke-width="2" stroke-dasharray="5 4"/>'
