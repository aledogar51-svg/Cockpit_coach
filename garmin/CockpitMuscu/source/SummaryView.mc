// Récap de fin de séance, sur fond clair pour trancher avec les écrans de séance :
//   écran 1 résumé · écran 2 bilan (objectif et volume) · écrans 3+ détail (2 exercices par page)
// Glisser (ou HAUT / BAS) : écran suivant · BACK : retour à l'accueil.
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

const SUM_BG = 0xF2F3F5;
const SUM_INK = 0x14171A;
const SUM_MUTED = 0x5A616B;
const SUM_VIOLET = 0x6A3FE0;
const SUM_GREEN = 0x1F8A4C;
const SUM_RED = 0xC8402A;
const SUM_ORANGE = 0xB26A00;

class SummaryView extends WatchUi.View {

    var S;            // séance du plan
    var results;      // [ [exercice, kg, reps], ... ]
    var dur;          // secondes
    var cal;
    var avgHr;
    var maxHr;
    var page = 0;
    var rows = [] as Array;    // une ligne par exercice fait : { n, st (0 sous, 1 fourchette, 2 atteint), sets, best, d (écart), unit }
    var reached = 0;  // exercices à l'objectif (fourchette ou mieux)
    var vol = 0.0;
    var volP = 0.0;   // volume des séries prévues (comparaison)

    function initialize(seance, res, duration, calories, avg, max) {
        View.initialize();
        S = seance;
        results = res;
        dur = duration;
        cal = calories;
        avgHr = avg;
        maxHr = max;
        build();
    }

    function pages() as Number {
        return 2 + (rows.size() + 1) / 2;
    }

    function turn(d as Number) as Void {
        var n = pages();
        page = (page + d + n) % n;
        WatchUi.requestUpdate();
    }

    // calcule objectif et volume de chaque exercice
    function build() as Void {
        var exos = S["x"] as Array;
        for (var i = 0; i < exos.size(); i++) {
            var e = exos[i] as Dictionary;
            if (e["e"].toString().find("Warmup ") == 0) {
                continue;   // échauffement : hors récap (ni volume, ni objectif)
            }
            var n = 0;
            var v = 0.0;
            var vp = 0.0;   // volume des séries prévues seulement (comparaison avec la dernière fois)
            var r = 0;
            var rp = 0;
            var tol = e["t"] == 1 ? 3 : 0;   // gainage : 3 s de marge (le temps d'appuyer sur la montre)
            var allHi = true;
            var allLo = true;
            var topKg = null;
            for (var j = 0; j < results.size(); j++) {
                var x = results[j] as Array;
                if (!x[0].equals(e["e"])) {
                    continue;
                }
                n += 1;
                var reps = x[2] as Number;
                r += reps;
                var planned = n <= (e["s"] as Number);
                if (planned) {
                    rp += reps;
                }
                if (x[1] != null) {
                    v += (x[1] as Float) * reps;
                    if (planned) {
                        vp += (x[1] as Float) * reps;
                    }
                    if (topKg == null || x[1] > topKg) {
                        topKg = x[1];
                    }
                }
                // l'objectif ne regarde que les séries prévues (les séries en plus comptent seulement dans le volume)
                if (planned && reps + tol < (e["hi"] as Number)) {
                    allHi = false;
                }
                if (planned && reps + tol < (e["lo"] as Number)) {
                    allLo = false;
                }
            }
            if (n == 0) {
                continue;   // exercice sauté : pas dans le détail
            }
            vol += v;
            volP += vp;
            var full = n >= (e["s"] as Number);
            var st = full && allHi ? 2 : (full && allLo ? 1 : 0);
            if (st > 0) {
                reached += 1;
            }
            // écart avec la dernière fois : volume, ou répétitions si poids du corps
            var d = null;
            var unit = " kg";
            if (topKg == null) {
                unit = e["t"] == 1 ? " s" : " reps";
                if (e["pvr"] != null) {
                    d = rp - (e["pvr"] as Number);
                }
            } else if (e["pvv"] != null) {
                d = Math.round(vp - (e["pvv"] as Number)).toNumber();
            }
            rows.add({ "n" => e["n"], "st" => st, "sets" => n, "d" => d, "unit" => unit });
        }
    }

    function signed(d) as String {
        return d > 0 ? "+" + d.toString() : d.toString();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(SUM_BG, SUM_BG);
        dc.clear();
        if (page == 0) {
            drawResume(dc, w, h);
        } else if (page == 1) {
            drawBilan(dc, w, h);
        } else {
            drawDetail(dc, w, h, page - 2);
        }
        drawDots(dc, w, h);
    }

    // texte centré réduit (puis sur deux lignes) pour tenir dans le cercle
    function line(dc as Graphics.Dc, y, txt as String, color, fonts as Array) as Void {
        var w = dc.getWidth();
        var r = w / 2;
        var dy = y - r;
        if (dy < 0) {
            dy = -dy;
        }
        var avail = ((dy < r ? 2 * Math.sqrt(r * r - dy * dy) : w * 0.5) * 0.84).toNumber();
        var area = new WatchUi.TextArea({
            :text => txt, :color => color, :font => fonts,
            :justification => Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER,
            :locX => r - avail / 2, :locY => (y - 24).toNumber(), :width => avail, :height => 48
        });
        area.draw(dc);
    }

    function pair(dc as Graphics.Dc, w, y, label as String, value as String) as Void {
        dc.setColor(SUM_MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w * 0.5 - 8, y, Graphics.FONT_XTINY, label, Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.setColor(SUM_INK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w * 0.5 + 8, y, Graphics.FONT_TINY, value, Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    function drawResume(dc as Graphics.Dc, w, h) as Void {
        var c = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        line(dc, h * 0.17, "Séance " + S["id"].toString() + " terminée", SUM_VIOLET, [Graphics.FONT_TINY, Graphics.FONT_XTINY]);
        var hh = dur / 3600;
        var mm = (dur % 3600) / 60;
        var ss = dur % 60;
        dc.setColor(SUM_INK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.31, Graphics.FONT_LARGE, hh.toString() + ":" + mm.format("%02d") + ":" + ss.format("%02d"), c);
        var total = 0;
        var exos = S["x"] as Array;
        for (var i = 0; i < exos.size(); i++) {
            total += (exos[i] as Dictionary)["s"] as Number;
        }
        pair(dc, w, h * 0.46, "Séries", results.size().toString() + " / " + total.toString());
        pair(dc, w, h * 0.54, "Volume", fmtKg(vol / 1000) + " t");
        pair(dc, w, h * 0.62, "Calories", cal == null ? "--" : cal.toString());
        pair(dc, w, h * 0.70, "FC moy/max", (avgHr == null ? "--" : avgHr.toString()) + " / " + (maxHr == null ? "--" : maxHr.toString()));
        var msg = $.gUploadStatus;
        if (msg != null) {
            var ok = msg.find("envoyée") != null;
            var short = ok ? "Envoyée à Cockpit" : (msg.find("Envoi de") != null ? "Envoi..." : "Envoi en attente");
            line(dc, h * 0.81, short, ok ? SUM_GREEN : SUM_ORANGE, [Graphics.FONT_XTINY]);
        }
    }

    function drawBilan(dc as Graphics.Dc, w, h) as Void {
        var c = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var pd = S["pd"];
        line(dc, h * 0.17, pd == null ? "Première " + S["id"].toString() : "vs " + S["id"].toString() + " du " + pd.toString(), SUM_MUTED, [Graphics.FONT_XTINY]);
        dc.setColor(SUM_INK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.27, Graphics.FONT_TINY, "Objectif rempli", c);
        var nb = (S["x"] as Array).size();
        dc.setColor(reached == nb ? SUM_GREEN : SUM_INK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.38, Graphics.FONT_LARGE, reached.toString() + " / " + nb.toString(), c);
        dc.setColor(SUM_MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.47, Graphics.FONT_XTINY, "exercices", c);
        dc.setColor(SUM_INK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.59, Graphics.FONT_TINY, "Volume", c);
        var pvt = S["pvt"];
        if (pvt == null || pvt == 0) {
            dc.drawText(w / 2, h * 0.70, Graphics.FONT_LARGE, fmtKg(vol / 1000) + " t", c);
            line(dc, h * 0.80, "rien à comparer", SUM_MUTED, [Graphics.FONT_XTINY]);
        } else {
            var d = volP - (pvt as Number);
            var pct = Math.round(d * 100 / (pvt as Number)).toNumber();
            dc.setColor(d >= 0 ? SUM_GREEN : SUM_RED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.70, Graphics.FONT_LARGE, (d >= 0 ? "+" : "-") + fmtKg((d >= 0 ? d : -d) / 1000) + " t", c);
            line(dc, h * 0.80, signed(pct) + " % (" + fmtKg((pvt as Number) / 1000.0) + " t)", SUM_MUTED, [Graphics.FONT_XTINY]);
        }
    }

    // 2 exercices par page : nom, objectif, écart avec la dernière fois
    function drawDetail(dc as Graphics.Dc, w, h, p as Number) as Void {
        var first = p * 2;
        var last = first + 2 < rows.size() ? first + 2 : rows.size();
        line(dc, h * 0.14, "Détail · " + (first + 1).toString() + (last > first + 1 ? "-" + last.toString() : "") + " / " + rows.size().toString(), SUM_MUTED, [Graphics.FONT_XTINY]);
        for (var i = first; i < last; i++) {
            var row = rows[i] as Dictionary;
            var y = h * (i == first ? 0.34 : 0.67);
            var st = row["st"] as Number;
            var col = st == 2 ? SUM_GREEN : (st == 1 ? SUM_ORANGE : SUM_RED);
            // pastille : ✓ atteint, ~ dans la fourchette, ✕ sous l'objectif (dessinée, pas de police)
            var cx = (w * 0.5).toNumber();
            var cy = (y - 44).toNumber();
            dc.setColor(col, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(cx, cy, 13);
            dc.setColor(SUM_BG, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(3);
            if (st == 2) {
                dc.drawLine(cx - 6, cy, cx - 2, cy + 5);
                dc.drawLine(cx - 2, cy + 5, cx + 6, cy - 5);
            } else if (st == 1) {
                dc.drawLine(cx - 6, cy, cx + 6, cy);
            } else {
                dc.drawLine(cx - 5, cy - 5, cx + 5, cy + 5);
                dc.drawLine(cx - 5, cy + 5, cx + 5, cy - 5);
            }
            dc.setPenWidth(1);
            line(dc, y - 10, row["n"].toString(), SUM_INK, [Graphics.FONT_TINY, Graphics.FONT_XTINY]);
            line(dc, y + 22, st == 2 ? "objectif atteint" : (st == 1 ? "dans la fourchette" : "sous l'objectif"), col, [Graphics.FONT_XTINY]);
            var d = row["d"];
            var pd = S["pd"];
            var dt = d == null ? "1re fois" : signed(d) + row["unit"].toString() + (pd == null ? "" : " vs " + pd.toString());
            line(dc, y + 50, dt, d == null ? SUM_MUTED : (d >= 0 ? SUM_GREEN : SUM_RED), [Graphics.FONT_XTINY]);
        }
    }

    function drawDots(dc as Graphics.Dc, w, h) as Void {
        var n = pages();
        var top = h / 2 - (n - 1) * 9;
        for (var i = 0; i < n; i++) {
            var y = top + i * 18;
            dc.setColor(i == page ? SUM_VIOLET : 0xC4C8CE, Graphics.COLOR_TRANSPARENT);
            if (i == page) {
                dc.fillRoundedRectangle(w - 16, y - 7, 7, 14, 3);
            } else {
                dc.fillCircle(w - 12, y, 3);
            }
        }
    }
}

class SummaryDelegate extends WatchUi.InputDelegate {

    var view;

    function initialize(v) {
        InputDelegate.initialize();
        view = v;
    }

    function onKey(evt as WatchUi.KeyEvent) as Boolean {
        var k = evt.getKey();
        if (k == WatchUi.KEY_ESC || k == WatchUi.KEY_LAP) {
            WatchUi.popView(WatchUi.SLIDE_RIGHT);   // retour à l'accueil
            return true;
        }
        if (k == WatchUi.KEY_DOWN) {
            view.turn(1);
            return true;
        }
        if (k == WatchUi.KEY_UP) {
            view.turn(-1);
            return true;
        }
        return true;   // START ne fait rien
    }

    function onSwipe(evt as WatchUi.SwipeEvent) as Boolean {
        var d = evt.getDirection();
        // fr165 : doigt vers le haut = SWIPE_DOWN
        if (d == WatchUi.SWIPE_DOWN) {
            view.turn(1);
        } else if (d == WatchUi.SWIPE_UP) {
            view.turn(-1);
        }
        return true;
    }

    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        return true;
    }
}
