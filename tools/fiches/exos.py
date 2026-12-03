from fig import *

TALL = (-30, 8, 300, 212.5)   # cadrage plus large pour les exercices suspendus
EX = {}


def ex(fn):
    EX[fn.__name__] = fn
    return fn


def wrist(p, ang, ghost=False, side=None):
    """Petite main prolongeant l'avant-bras, pour les curls poignets."""
    tip = add(p.ha, ang, 9)
    return seg(p.ha, tip, GHOST if ghost else INK, 6), tip


# ================= SÉANCE A =================
@ex
def pull_up():
    s = pullbar(31, 60, 180)
    a = Pose((120, 128), front=True, hand=(96, 31), hand2=(144, 31), foot=(114, 203), foot2=(126, 203))
    b = Pose((120, 90), front=True, hand=(96, 31), hand2=(144, 31), foot=(114, 165), foot2=(126, 165), eb=-1, eb2=1)
    return svg(s + body(a, True) + body(b, hi=('torso', 'ua')) + arrow((172, 150), (172, 112)), TALL)


@ex
def lat_pulldown(wide=False):
    s = floor() + tower(96, 2, 18) + bench(66, 122, 124) + f'<rect x="132" y="106" width="16" height="7" rx="3" fill="{EQ}"/>'
    a = Pose((100, 120), torso=-100, hand=(96, 17), foot=(136, 155), kb=-1)
    b = Pose((100, 120), torso=-100, hand=(110, 76), foot=(136, 155), kb=-1, eb=1)
    bar = (lambda h: seg((h[0] - (26 if wide else 14), h[1]), (h[0] + (26 if wide else 14), h[1]), EQ, 4))
    return svg(s + body(a, True) + cable((96, 6), b.ha) + body(b, hi=('torso', 'ua')) + bar(b.ha) + arrow((128, 26), (128, 66)), (0, -6, 240, 170))


@ex
def seated_cable_row():
    s = floor() + bench(40, 112, 132) + f'<rect x="166" y="112" width="7" height="44" rx="2" fill="{EQ}"/>'
    a = Pose((78, 128), torso=-70, hand=(150, 104), foot=(165, 140), kb=-1)
    b = Pose((78, 128), torso=-92, hand=(100, 106), foot=(165, 140), kb=-1, eb=-1)
    return svg(s + body(a, True) + cable((214, 140), b.ha) + body(b, hi=('torso', 'ua')) + arrow((150, 84), (112, 84)))


@ex
def straight_arm_pulldown():
    s = floor() + tower(214, 6, 160)
    a = Pose((110, 88), torso=-78, hand=(166, 16), foot=(108, 159), foot2=(126, 159), kb=-1)
    b = Pose((110, 88), torso=-78, hand=(128, 98), foot=(108, 159), foot2=(126, 159), kb=-1)
    return svg(s + body(a, True) + cable((210, 12), b.ha) + body(b, hi=('torso', 'ua')) + seg((b.ha[0] - 2, b.ha[1] - 6), (b.ha[0] + 6, b.ha[1] + 6), EQ, 4)
               + arrow((176, 30), (150, 100), 22))


@ex
def rear_delt_cross():
    s = floor() + tower(18, 30, 160) + tower(222, 30, 160)
    a = Pose((120, 86), front=True, hand=(130, 66), hand2=(110, 66), foot=(112, 159), foot2=(128, 159), eb=-1, eb2=1)
    b = Pose((120, 86), front=True, hand=(66, 46), hand2=(174, 46), foot=(112, 159), foot2=(128, 159), eb=-1, eb2=1)
    cab = cable((22, 46), b.ha2, True) + cable((218, 46), b.ha, True)
    return svg(s + body(a, True) + cab + body(b, hi=('ua',)) + arrow((104, 58), (72, 36), -12) + arrow((136, 58), (168, 36), 12))


@ex
def preacher_curl():
    s = floor() + bench(46, 104, 124) + seg((100, 124), (100, 92), EQ, 5) + pad((100, 96), (138, 124), 9)
    a = Pose((78, 120), torso=-82, ua=40, fa=55, foot=(128, 158))
    b = Pose((78, 120), torso=-82, ua=40, fa=-78, foot=(128, 158))
    return svg(s + body(a, True) + plate_side(a.ha, 7).replace(EQ, GHOST) + body(b, hi=('ua',)) + plate_side(b.ha, 7) + arrow((160, 132), (132, 60), -28))


@ex
def reverse_wrist_curl():
    s = floor() + bench(92, 176, 110) + bench(30, 76, 130)
    a = Pose((62, 126), torso=-62, ua=72, fa=-4, foot=(98, 158))
    w0, t0 = wrist(a, 62, True)
    w1, t1 = wrist(a, -42)
    g = body(a, True)
    return svg(s + body(a, hi=('fa',)) + w0.replace(INK, GHOST) + f'<circle cx="{t0[0]:.1f}" cy="{t0[1]:.1f}" r="5" fill="{EQ2}"/>' + w1
               + f'<circle cx="{t1[0]:.1f}" cy="{t1[1]:.1f}" r="5" fill="{EQ}"/>' + arrow((t0[0] + 16, t0[1] + 4), (t1[0] + 14, t1[1] - 6), -10))


@ex
def hanging_knee_raise():
    s = pullbar(22, 70, 170)
    a = Pose((120, 120), torso=-90, hand=(124, 22), foot=(121, 196), kb=1)
    b = Pose((120, 120), torso=-90, th=-22, sn=88, hand=(124, 22))
    return svg(s + body(a, True) + body(b, hi=('torso',)) + arrow((142, 188), (178, 116), 22), TALL)


@ex
def woodchop():
    s = floor() + tower(222, 10, 160)
    a = Pose((120, 86), front=True, hand=(166, 30), hand2=(170, 34), foot=(106, 159), foot2=(134, 159))
    b = Pose((120, 86), front=True, hand=(84, 104), hand2=(88, 108), foot=(106, 159), foot2=(134, 159), eb=-1, eb2=-1)
    return svg(s + body(a, True) + cable((218, 18), b.ha2) + body(b, hi=('torso',)) + arrow((176, 52), (92, 124), -30))


# ================= SÉANCE B =================
def lying(hip=(150, 112), foot=(192, 158)):
    return dict(torso=180, foot=foot, kb=-1)


@ex
def bench_press(db=False):
    s = floor() + bench(40, 172, 119)
    a = Pose((150, 112), hand=(104, 58), **lying())
    b = Pose((150, 112), hand=(110, 98), eb=1, **lying())
    eqa = (db_side(a.ha) if db else plate_side(a.ha)).replace(EQ, EQ2)
    eqb = db_side(b.ha) if db else plate_side(b.ha)
    return svg(s + body(a, True) + eqa + body(b, hi=('torso',)) + eqb + arrow((136, 62), (136, 94), 0, True), (0, -14, 240, 170))


@ex
def incline_press(smith=True, db=False):
    s = floor() + bench(84, 132, 126) + pad((96, 124), (62, 72), 9) + seg((110, 133), (110, 160), EQ, 4)
    if smith:
        s += seg((92, -8), (92, 160), EQ2, 3)
    a = Pose((110, 120), torso=-125, hand=(92, 32), foot=(152, 158), kb=-1)
    b = Pose((110, 120), torso=-125, hand=(94, 74), foot=(152, 158), kb=-1, eb=1)
    mk = db_side if db else (lambda h: plate_side(h, 12))
    return svg(s + body(a, True) + mk(a.ha).replace(EQ, EQ2) + body(b, hi=('torso',)) + mk(b.ha) + arrow((122, 36), (122, 70), 0, True), (0, -14, 240, 170))


@ex
def low_cable_fly():
    s = floor() + tower(18, 40, 160) + tower(222, 40, 160)
    a = Pose((120, 86), front=True, hand=(64, 118), hand2=(176, 118), foot=(108, 159), foot2=(132, 159), eb=-1, eb2=1)
    b = Pose((120, 86), front=True, hand=(114, 52), hand2=(126, 52), foot=(108, 159), foot2=(132, 159), eb=1, eb2=-1)
    cab = cable((22, 150), b.ha) + cable((218, 150), b.ha2)
    return svg(s + body(a, True) + cab + body(b, hi=('torso',)) + arrow((70, 102), (100, 54), 14) + arrow((170, 102), (140, 54), -14))


@ex
def db_shoulder_press():
    s = floor() + f'<rect x="96" y="104" width="48" height="8" rx="3" fill="{EQ}"/>'
    a = Pose((120, 104), front=True, hand=(88, 52), hand2=(152, 52), foot=(94, 158), foot2=(146, 158), eb=1, eb2=-1)
    b = Pose((120, 104), front=True, hand=(106, 8), hand2=(134, 8), foot=(94, 158), foot2=(146, 158), eb=1, eb2=-1)
    return svg(s + body(a, True) + db_front(a.ha).replace(EQ, EQ2) + db_front(a.ha2).replace(EQ, EQ2) + body(b, hi=('ua',))
               + db_front(b.ha) + db_front(b.ha2) + arrow((62, 50), (80, 12)) + arrow((178, 50), (160, 12)), (0, -16, 240, 176))


@ex
def machine_one_arm_row():
    s = floor() + bench(62, 118, 126) + pad((106, 70), (106, 104), 9) + f'<rect x="168" y="30" width="10" height="130" rx="3" fill="{EQ2}"/>'
    a = Pose((90, 122), torso=-92, hand=(140, 84), foot=(126, 158), kb=-1)
    b = Pose((90, 122), torso=-92, hand=(100, 92), foot=(126, 158), kb=-1, eb=-1)
    lever = lambda h, c: seg((172, 150), h, c, 4)
    return svg(s + body(a, True) + lever(a.ha, EQ2) + body(b, hi=('torso', 'ua')) + lever(b.ha, EQ) + arrow((150, 64), (112, 70), -8))


@ex
def triceps_pushdown():
    s = floor() + tower(170, 4, 160)
    a = Pose((110, 88), torso=-84, ua=96, fa=-35, foot=(104, 159), foot2=(122, 159), kb=-1)
    b = Pose((110, 88), torso=-84, ua=96, fa=86, foot=(104, 159), foot2=(122, 159), kb=-1)
    return svg(s + body(a, True) + cable((166, 8), b.ha) + body(b, hi=('ua',)) + seg(b.ha, (b.ha[0] - 6, b.ha[1] + 9), EQ, 4) + seg(b.ha, (b.ha[0] + 6, b.ha[1] + 9), EQ, 4)
               + arrow((150, 62), (136, 112), -16))


@ex
def dips():
    s = floor() + seg((92, 72), (156, 72), EQ, 6) + seg((150, 72), (150, 160), EQ, 5)
    a = Pose((106, 66), torso=-75, hand=(124, 72), th=100, sn=200)
    b = Pose((104, 98), torso=-75, hand=(124, 72), th=100, sn=200, eb=-1)
    return svg(s + body(a, True) + body(b, hi=('torso', 'ua')) + arrow((176, 30), (176, 66), 0, True), (0, -14, 240, 170))


@ex
def plank():
    s = floor()
    sh, hip = (80, 131), (126, 133)
    ang = math.degrees(math.atan2(sh[1] - hip[1], sh[0] - hip[0]))
    a = Pose(hip, torso=ang, ua=90, fa=0, foot=(200, 156))
    return svg(s + guide((70, 120), (206, 146)) + body(a, hi=('torso',)))


@ex
def russian_twist():
    s = floor()
    a = Pose((108, 148), torso=-118, hand=(128, 104), foot=(168, 132), kb=-1, eb=1)
    rot = '<ellipse cx="96" cy="104" rx="44" ry="10" fill="none" stroke="#7C4DFF" stroke-width="2.4" stroke-dasharray="5 4"/>'
    return svg(s + rot + body(a, hi=('torso',)) + plate_side(a.ha, 8) + arrow((54, 110), (138, 112), 16, True))


# ================= SÉANCE C =================
@ex
def bent_over_row():
    s = floor()
    a = Pose((100, 88), torso=-24, hand=(146, 122), foot=(102, 159), kb=-1)
    b = Pose((100, 88), torso=-24, hand=(126, 98), foot=(102, 159), kb=-1, eb=-1)
    return svg(s + body(a, True) + plate_side(a.ha).replace(EQ, EQ2) + body(b, hi=('torso', 'ua')) + plate_side(b.ha) + arrow((174, 124), (166, 94)))


@ex
def wide_lat_pulldown():
    return lat_pulldown(wide=True)


@ex
def one_arm_db_row():
    s = floor() + bench(56, 162, 121)
    a = Pose((86, 88), torso=-6, hand=(136, 136), hand2=(142, 120), foot=(74, 159), foot2=(62, 121), kb=-1, kb2=1, eb2=-1)
    b = Pose((86, 88), torso=-6, hand=(118, 100), hand2=(142, 120), foot=(74, 159), foot2=(62, 121), kb=-1, kb2=1, eb=-1, eb2=-1)
    return svg(s + body(a, True) + db_side(a.ha).replace(EQ, EQ2) + body(b, hi=('torso', 'ua')) + db_side(b.ha) + arrow((172, 136), (166, 100)))


@ex
def face_pull():
    s = floor() + tower(214, 20, 160)
    a = Pose((106, 90), torso=-90, hand=(160, 46), foot=(98, 159), foot2=(118, 159), kb=-1)
    b = Pose((106, 90), torso=-90, hand=(124, 34), foot=(98, 159), foot2=(118, 159), kb=-1, eb=-1)
    return svg(s + body(a, True) + cable((210, 44), b.ha) + body(b, hi=('ua',)) + arrow((170, 24), (134, 20)))


@ex
def lateral_raise():
    s = floor()
    a = Pose((120, 86), front=True, hand=(100, 94), hand2=(140, 94), foot=(110, 159), foot2=(130, 159), eb=-1, eb2=1)
    b = Pose((120, 86), front=True, hand=(64, 40), hand2=(176, 40), foot=(110, 159), foot2=(130, 159), eb=1, eb2=-1)
    return svg(s + body(a, True) + body(b, hi=('ua',)) + db_front(b.ha) + db_front(b.ha2) + arrow((86, 96), (58, 58), -10) + arrow((154, 96), (182, 58), 10))


@ex
def shrug():
    s = floor()
    a = Pose((120, 86), front=True, lt=40, hand=(102, 104), hand2=(138, 104), foot=(110, 159), foot2=(130, 159))
    b = Pose((120, 86), front=True, hand=(102, 98), hand2=(138, 98), foot=(110, 159), foot2=(130, 159))
    return svg(s + body(a, True) + body(b, hi=('torso',)) + db_front(b.ha, True) + db_front(b.ha2, True) + arrow((86, 42), (86, 26)) + arrow((154, 42), (154, 26)))


@ex
def hammer_curl():
    s = floor()
    a = Pose((112, 88), torso=-90, ua=92, fa=90, foot=(106, 159), foot2=(122, 159), kb=-1)
    b = Pose((112, 88), torso=-90, ua=92, fa=-62, foot=(106, 159), foot2=(122, 159), kb=-1)
    return svg(s + body(a, True) + db_front(a.ha, True).replace(EQ, EQ2) + body(b, hi=('ua',)) + db_front(b.ha, True) + arrow((136, 104), (138, 52), -22))


@ex
def ez_curl_21():
    s = floor()
    a = Pose((112, 88), torso=-90, ua=92, fa=90, foot=(106, 159), foot2=(122, 159), kb=-1)
    m = Pose((112, 88), torso=-90, ua=92, fa=8, foot=(106, 159), foot2=(122, 159), kb=-1)
    b = Pose((112, 88), torso=-90, ua=92, fa=-62, foot=(106, 159), foot2=(122, 159), kb=-1)
    bar = lambda h, c: f'<circle cx="{h[0]:.1f}" cy="{h[1]:.1f}" r="7" fill="none" stroke="{c}" stroke-width="4"/>'
    return svg(s + body(a, True) + bar(a.ha, EQ2) + body(m, True) + bar(m.ha, EQ2) + body(b, hi=('ua',)) + bar(b.ha, EQ)
               + arrow((140, 134), (150, 100), -14) + arrow((154, 92), (138, 52), -14))


@ex
def side_plank():
    s = floor()
    sh, hip = (70, 128), (115, 138)
    ang = math.degrees(math.atan2(sh[1] - hip[1], sh[0] - hip[0]))
    a = Pose(hip, torso=ang, ua=90, fa=0, ua2=-95, fa2=-95, foot=(188, 156))
    return svg(s + guide((60, 118), (198, 152)) + body(a, hi=('torso',)) + arrow((115, 166), (115, 146)), (0, 0, 240, 178))


# ================= SÉANCE D =================
@ex
def db_bench_press():
    return bench_press(db=True)


@ex
def incline_db_press():
    return incline_press(smith=False, db=True)


@ex
def push_up():
    s = floor()
    def pose(sh, eb=1):
        foot = (194, 157)
        ang = math.atan2(foot[1] - sh[1], foot[0] - sh[0])
        hip = (sh[0] + 46 * math.cos(ang), sh[1] + 46 * math.sin(ang))
        t = math.degrees(math.atan2(sh[1] - hip[1], sh[0] - hip[0]))
        return Pose(hip, torso=t, hand=(80, 157), foot=foot, eb=eb)
    a, b = pose((80, 106)), pose((96, 138), -1)
    return svg(s + body(a, True) + body(b, hi=('torso', 'ua')) + arrow((60, 104), (60, 140), 0, True))


@ex
def arnold_press():
    s = floor() + f'<rect x="96" y="104" width="48" height="8" rx="3" fill="{EQ}"/>'
    a = Pose((120, 104), front=True, hand=(110, 40), hand2=(130, 40), foot=(94, 158), foot2=(146, 158), eb=-1, eb2=1)
    b = Pose((120, 104), front=True, hand=(106, 8), hand2=(134, 8), foot=(94, 158), foot2=(146, 158), eb=1, eb2=-1)
    return svg(s + body(a, True) + db_front(a.ha, True).replace(EQ, EQ2) + db_front(a.ha2, True).replace(EQ, EQ2) + body(b, hi=('ua',))
               + db_front(b.ha) + db_front(b.ha2) + arrow((80, 56), (94, 12), 18) + arrow((160, 56), (146, 12), -18), (0, -16, 240, 176))


@ex
def chin_up():
    s = pullbar(31, 70, 170)
    a = Pose((120, 128), front=True, hand=(108, 31), hand2=(132, 31), foot=(114, 203), foot2=(126, 203))
    b = Pose((120, 90), front=True, hand=(108, 31), hand2=(132, 31), foot=(114, 165), foot2=(126, 165), eb=-1, eb2=1)
    return svg(s + body(a, True) + body(b, hi=('ua', 'torso')) + arrow((172, 150), (172, 112)), TALL)


@ex
def skull_crusher():
    s = floor() + bench(40, 172, 119)
    a = Pose((150, 112), ua=-100, fa=-96, **lying())
    b = Pose((150, 112), ua=-100, fa=168, **lying())
    return svg(s + body(a, True) + plate_side(a.ha, 7).replace(EQ, EQ2) + body(b, hi=('ua',)) + plate_side(b.ha, 7) + arrow((122, 56), (84, 84), -18), (0, -14, 240, 170))


@ex
def db_curl():
    s = floor()
    a = Pose((112, 88), torso=-90, ua=92, fa=90, foot=(106, 159), foot2=(122, 159), kb=-1)
    b = Pose((112, 88), torso=-90, ua=92, fa=-62, foot=(106, 159), foot2=(122, 159), kb=-1)
    return svg(s + body(a, True) + db_side(a.ha).replace(EQ, EQ2) + body(b, hi=('ua',)) + db_side(b.ha) + arrow((136, 104), (138, 52), -22))


@ex
def crunch():
    s = floor()
    a = Pose((124, 152), torso=180, foot=(172, 157), kb=-1, eb=-1)
    a = Pose((124, 152), torso=180, foot=(172, 157), kb=-1, hand=a.head, eb=1)
    b0 = Pose((124, 152), torso=208, foot=(172, 157), kb=-1)
    b = Pose((124, 152), torso=208, foot=(172, 157), kb=-1, hand=b0.head, eb=1)
    return svg(s + body(a, True) + body(b, hi=('torso',)) + arrow((54, 150), (66, 112), -12))


@ex
def bicycle_crunch():
    s = floor()
    b0 = Pose((124, 150), torso=205, th=-75, sn=10)
    b = Pose((124, 150), torso=205, th=-70, sn=12, th2=-12, sn2=-8, hand=b0.head, eb=1)
    return svg(s + body(b, hi=('torso',)) + arrow((150, 92), (196, 116), -18, True))


@ex
def reverse_curl_standing():
    s = floor()
    a = Pose((112, 88), torso=-90, ua=92, fa=90, foot=(106, 159), foot2=(122, 159), kb=-1)
    b = Pose((112, 88), torso=-90, ua=92, fa=-62, foot=(106, 159), foot2=(122, 159), kb=-1)
    bar = lambda h, c: f'<circle cx="{h[0]:.1f}" cy="{h[1]:.1f}" r="7" fill="none" stroke="{c}" stroke-width="4"/>'
    return svg(s + body(a, True) + bar(a.ha, EQ2) + body(b, hi=('fa',)) + bar(b.ha, EQ) + arrow((136, 104), (138, 52), -22))


@ex
def roman_chair_knee_raise():
    s = floor() + f'<rect x="100" y="28" width="9" height="84" rx="3" fill="{EQ}"/>' + pad((112, 70), (154, 70), 8) \
        + seg((150, 74), (150, 160), EQ, 4) + seg((104, 112), (104, 160), EQ, 4)
    a = Pose((118, 86), torso=-90, ua=90, fa=0, foot=(119, 159), kb=1)
    b = Pose((118, 86), torso=-90, ua=90, fa=0, th=-18, sn=88)
    return svg(s + body(a, True) + body(b, hi=('torso',)) + arrow((136, 150), (176, 96), 22))


@ex
def smith_shoulder_press():
    s = floor() + bench(78, 126, 126) + pad((84, 124), (80, 66), 9) + seg((120, -12), (120, 160), EQ2, 3)
    a = Pose((100, 120), torso=-92, hand=(120, 66), foot=(142, 158), kb=-1, eb=1)
    b = Pose((100, 120), torso=-92, hand=(120, 20), foot=(142, 158), kb=-1, eb=1)
    return svg(s + body(a, True) + plate_side(a.ha, 12).replace(EQ, EQ2) + body(b, hi=('ua',)) + plate_side(b.ha, 12) + arrow((150, 64), (150, 24), 0, True), (0, -16, 240, 176))


def decline_bench():
    top = lambda x: 138 - 0.243 * (x - 40)
    s = floor() + seg((40, top(40) + 4), (176, top(176) + 4), EQ, 8) + seg((60, top(60) + 6), (60, 160), EQ, 4) + seg((166, top(166) + 6), (166, 160), EQ, 4)
    s += f'<circle cx="188" cy="118" r="6" fill="{EQ}"/><circle cx="178" cy="92" r="6" fill="{EQ}"/>' + seg((180, 106), (196, 160), EQ, 4)
    return s


def decline_pose(t):
    h = Pose((142, 106), torso=t, foot=(190, 110), kb=-1)
    return Pose((142, 106), torso=t, foot=(190, 110), kb=-1, hand=h.head, eb=1)


@ex
def decline_crunch():
    a, b = decline_pose(166), decline_pose(212)
    return svg(decline_bench() + body(a, True) + body(b, hi=('torso',)) + arrow((70, 132), (80, 84), -14))


@ex
def decline_twist_crunch():
    b = decline_pose(212)
    rot = '<ellipse cx="104" cy="82" rx="34" ry="9" fill="none" stroke="#7C4DFF" stroke-width="2.2" stroke-dasharray="5 4"/>'
    return svg(decline_bench() + rot + body(b, hi=('torso',)) + arrow((66, 92), (142, 90), 14, True) + arrow((60, 134), (72, 98), -12))


@ex
def machine_rear_delt_fly():
    s = floor() + f'<rect x="114" y="18" width="12" height="142" rx="3" fill="{EQ2}"/>' + seg((92, 112), (148, 112), EQ, 7) + seg((120, 112), (120, 160), EQ, 4)
    a = Pose((120, 106), front=True, hand=(112, 62), hand2=(128, 62), foot=(102, 158), foot2=(138, 158))
    b = Pose((120, 106), front=True, hand=(62, 60), hand2=(178, 60), foot=(102, 158), foot2=(138, 158))
    handle = lambda h, c: seg((h[0], h[1] - 9), (h[0], h[1] + 9), c, 5)
    return svg(s + body(a, True) + handle(a.ha, EQ2) + handle(a.ha2, EQ2) + body(b, hi=('ua',)) + handle(b.ha, EQ) + handle(b.ha2, EQ)
               + arrow((102, 48), (68, 44), -10) + arrow((138, 48), (172, 44), 10))


def kettlebell(p, col=None):
    c = col or EQ
    x, y = p
    return (f'<path d="M{x - 5:.1f},{y + 2:.1f} Q{x - 5:.1f},{y - 6:.1f} {x:.1f},{y - 6:.1f} Q{x + 5:.1f},{y - 6:.1f} {x + 5:.1f},{y + 2:.1f}" fill="none" stroke="{c}" stroke-width="3"/>'
            f'<circle cx="{x:.1f}" cy="{y + 8:.1f}" r="8" fill="{c}"/>')


@ex
def side_bend_hyperext():
    s = floor() + pad((128, 116), (162, 142), 10) + seg((150, 136), (150, 160), EQ, 4) + f'<circle cx="203" cy="152" r="6" fill="{EQ}"/>' + seg((162, 142), (203, 152), EQ, 4) + seg((203, 152), (210, 160), EQ, 4)
    a = Pose((140, 104), torso=168, ua=95, fa=95, foot=(198, 150))
    b = Pose((140, 104), torso=219, ua=110, fa=60, foot=(198, 150))
    return svg(s + body(a, True) + kettlebell(a.ha, EQ2) + body(b, hi=('torso',)) + kettlebell(b.ha) + arrow((60, 118), (80, 52), -24))


@ex
def pec_deck():
    # pec fly à la machine, vue de face : bras ouverts -> mains qui se rejoignent devant la poitrine
    s = floor() + f'<rect x="114" y="18" width="12" height="142" rx="3" fill="{EQ2}"/>' + seg((92, 112), (148, 112), EQ, 7) + seg((120, 112), (120, 160), EQ, 4)
    a = Pose((120, 106), front=True, hand=(58, 72), hand2=(182, 72), foot=(102, 158), foot2=(138, 158))
    b = Pose((120, 106), front=True, hand=(111, 84), hand2=(129, 84), foot=(102, 158), foot2=(138, 158))
    pad_ = lambda h, c: seg((h[0], h[1] - 10), (h[0], h[1] + 10), c, 6)
    return svg(s + body(a, True) + pad_(a.ha, EQ2) + pad_(a.ha2, EQ2) + body(b, hi=('torso', 'ua')) + pad_(b.ha, EQ) + pad_(b.ha2, EQ)
               + arrow((64, 52), (100, 64), 10) + arrow((176, 52), (140, 64), -10))


@ex
def iso_chest_press():
    # développé assis à la machine convergente chargée de disques, vue de côté
    s = (floor() + bench(64, 120, 126) + pad((80, 120), (70, 66), 9) + seg((92, 133), (92, 160), EQ, 4)
         + seg((40, 40), (40, 160), EQ2, 5))
    a = Pose((92, 120), torso=-100, hand=(118, 84), foot=(140, 158), kb=-1)
    b = Pose((92, 120), torso=-100, hand=(160, 82), foot=(140, 158), kb=-1)
    # levier qui pivote en haut à l'arrière, disques accrochés près du pivot
    lever = lambda h, c: seg((40, 40), h, c, 5) + f'<circle cx="40" cy="40" r="15" fill="none" stroke="{c}" stroke-width="5"/><circle cx="40" cy="40" r="4" fill="{c}"/>'
    return svg(s + lever(a.ha, EQ2) + body(a, True) + lever(b.ha, EQ) + body(b, hi=('torso', 'ua')) + arrow((126, 66), (162, 64), -6))


@ex
def inverted_row():
    # rowing inversé sous la barre de la Smith, corps gainé, talons au sol
    s = floor() + seg((100, -8), (100, 160), EQ2, 3) + f'<circle cx="138" cy="62" r="6" fill="{EQ}"/>'
    a = Pose((168, 124), torso=-165, hand=(138, 66), foot=(228, 158), kb=1, eb=1)
    b = Pose((165, 108), torso=-155, hand=(138, 64), foot=(228, 158), kb=1, eb=-1)
    return svg(s + body(a, True) + body(b, hi=('torso', 'ua')) + arrow((152, 132), (152, 104), 0, True))


@ex
def pike_push_up():
    # pompe piquée (ici pieds sur un banc) : bassin haut, la tête descend vers le sol devant les mains
    s = floor() + bench(192, 234, 124)
    a = Pose((150, 70), torso=112, hand=(112, 158), foot=(212, 122), kb=-1)
    b = Pose((146, 82), torso=118, hand=(112, 158), foot=(212, 122), kb=-1, eb=1)
    return svg(s + body(a, True) + body(b, hi=('ua',)) + arrow((84, 112), (84, 146), 0, True))
