// Séance en cours : guidage série par série, saisie des répétitions et de la charge, chrono de repos,
// enregistrement de l'activité Garmin « Cockpit X » (musculation).
import Toybox.Activity;
import Toybox.ActivityRecording;
import Toybox.Application;
import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Timer;
import Toybox.WatchUi;

// Étapes d'une série
const PH_SET = 0;    // série en cours
const PH_REPS = 1;   // saisie des répétitions (ou des secondes)
const PH_KG = 2;     // saisie de la charge : kilos entiers (pas de 1)
const PH_REST = 3;   // repos
const PH_KGD = 4;    // saisie de la charge : demi-kilo (,0 ou ,5)

class WorkoutView extends WatchUi.View {

    var S;                 // séance (Dictionary du plan)
    var home;              // écran d'accueil, pour le message de fin
    var exos = [];
    var ei = 0;            // exercice en cours
    var si = 0;            // série en cours (0 = première)
    var phase = PH_SET;
    var reps = 0;
    var kg = 0.0;
    var setStart = 0;      // System.getTimer() au début de la série
    var restEnd = 0;       // System.getTimer() de fin du repos
    var restBuzzed = false; // vibration de fin de repos déjà faite
    var restOn = false;    // le repos tourne (il démarre dès la fin de la série)
    var results = [];      // [ [nom Strava, kg, reps], ... ] une ligne par série
    var lastKg = {};       // dernière charge saisie par exercice
    var session = null;
    var timer;
    var dbg = "";          // diagnostic des boutons (temporaire)
    var startHM = "";      // heure de début (pour retrouver l'activité sur Strava)

    function initialize(seance, homeView) {
        View.initialize();
        S = seance;
        home = homeView;
        exos = S["x"] as Array;
        timer = new Timer.Timer();
        startSet();
        session = ActivityRecording.createSession({
            :name => "Cockpit " + S["id"].toString(),
            :sport => Activity.SPORT_TRAINING,
            :subSport => Activity.SUB_SPORT_STRENGTH_TRAINING
        });
        session.start();
        var t0 = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        startHM = t0.hour.format("%02d") + ":" + t0.min.format("%02d");
    }

    function onShow() as Void {
        timer.start(method(:onTick), 1000, true);
    }

    function onHide() as Void {
        timer.stop();
    }

    function onTick() as Void {
        if (restOn && !restBuzzed && System.getTimer() >= restEnd) {
            restBuzzed = true;
            buzz();
        }
        WatchUi.requestUpdate();
    }

    function ex() as Dictionary {
        return exos[ei] as Dictionary;
    }

    function startSet() as Void {
        phase = PH_SET;
        restOn = false;
        setStart = System.getTimer();
    }

    // START pendant la série : la série est finie, on passe à la saisie
    function finishSet() as Void {
        var e = ex();
        if (e["t"] == 1) {
            reps = (System.getTimer() - setStart) / 1000;   // gainage : la durée tenue
        } else if (si > 0 && results.size() > 0 && (results[results.size() - 1] as Array)[0].equals(e["e"])) {
            reps = (results[results.size() - 1] as Array)[2];  // comme la série d'avant
        } else {
            reps = e["hi"];
        }
        var k = lastKg[e["e"]];
        kg = k != null ? k : (e["kg"] == null ? 0.0 : e["kg"].toFloat());
        phase = PH_REPS;
        // le repos démarre tout de suite, pendant la saisie des répétitions et de la charge
        restOn = true;
        restBuzzed = false;
        restEnd = System.getTimer() + (e["rp"] as Number) * 1000;
    }

    function adjust(d as Number) as Void {
        var e = ex();
        if (phase == PH_REPS) {
            var stepR = e["t"] == 1 ? 5 : 1;
            reps += d * stepR;
            if (reps < 0) {
                reps = 0;
            }
        } else if (phase == PH_KG) {
            kg += d;                       // kilos entiers, la décimale est gardée
            if (kg < 0) {
                kg = 0.0;
            }
        } else if (phase == PH_KGD) {
            var whole = kg.toNumber();     // ,0 <-> ,5 sans toucher aux kilos
            var half = kg - whole >= 0.25;
            kg = half ? whole.toFloat() : whole + 0.5;
        }
        // pendant le repos, glisser ne change rien : le temps de repos est celui du programme
        WatchUi.requestUpdate();
    }

    function confirm() as Void {
        tick();
        var e = ex();
        if (phase == PH_SET) {
            finishSet();
        } else if (phase == PH_REPS) {
            // poids du corps ou gainage : pas de charge à saisir
            if (e["kg"] == null && lastKg[e["e"]] == null && kg == 0) {
                saveSet();
            } else {
                phase = PH_KG;
            }
        } else if (phase == PH_KG) {
            phase = PH_KGD;
        } else if (phase == PH_KGD) {
            saveSet();
        } else if (phase == PH_REST) {
            nextSet();
        }
        WatchUi.requestUpdate();
    }

    function saveSet() as Void {
        var e = ex();
        results.add([e["e"], kg > 0 ? kg : null, reps]);
        if (kg > 0) {
            lastKg[e["e"]] = kg;
        }
        var last = ei == exos.size() - 1 && si == (e["s"] as Number) - 1;
        if (last) {
            finish(true);
            return;
        }
        phase = PH_REST;   // le repos tourne déjà depuis la fin de la série
    }

    function nextSet() as Void {
        var e = ex();
        if (si < (e["s"] as Number) - 1) {
            si += 1;
        } else if (ei < exos.size() - 1) {
            ei += 1;
            si = 0;
        }
        startSet();
    }

    function gotoExercise(d as Number) as Void {
        var n = ei + d;
        if (n >= 0 && n < exos.size()) {
            ei = n;
            si = 0;
            startSet();
        }
        WatchUi.requestUpdate();
    }

    // retour court quand on valide avec BACK
    function tick() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(60, 80)]);
        }
    }

    function buzz() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(80, 400), new Attention.VibeProfile(0, 200), new Attention.VibeProfile(80, 400)]);
        }
    }

    // Fin de séance : enregistre (save = true) ou abandonne l'activité
    function finish(save as Boolean) as Void {
        timer.stop();
        if (session != null) {
            if (session.isRecording()) {
                session.stop();
            }
            if (save) {
                session.save();
            } else {
                session.discard();
            }
            session = null;
        }
        if (save) {
            var t = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
            var day = t.year.toString() + "-" + (t.month as Number).format("%02d") + "-" + t.day.format("%02d");
            // envoyée au script Cockpit, qui la rattache à l'activité Strava du même moment
            queueSeance({ "s" => S["id"], "d" => day, "h" => startHM, "x" => results });
            uploader().send();
            home.status = "Séance " + S["id"].toString() + " enregistrée";
        } else {
            home.status = "Séance abandonnée";
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function openMenu() as Void {
        var m = new WatchUi.Menu2({ :title => "Séance " + S["id"].toString() });
        m.addItem(new WatchUi.MenuItem("Reprendre", null, :resume, {}));
        m.addItem(new WatchUi.MenuItem("Exercice suivant", null, :next, {}));
        m.addItem(new WatchUi.MenuItem("Exercice précédent", null, :prev, {}));
        m.addItem(new WatchUi.MenuItem("Terminer et enregistrer", null, :save, {}));
        m.addItem(new WatchUi.MenuItem("Abandonner", "rien n'est enregistré", :discard, {}));
        WatchUi.pushView(m, new WorkoutMenuDelegate(self), WatchUi.SLIDE_UP);
    }

    function onMenuChoice(id) as Void {
        if (id == :next) {
            gotoExercise(1);
        } else if (id == :prev) {
            gotoExercise(-1);
        } else if (id == :save) {
            finish(true);
        } else if (id == :discard) {
            finish(false);
        }
    }

    // ---------- affichage ----------
    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var c = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var e = ex();
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (phase == PH_REPS || phase == PH_KG || phase == PH_KGD) {
            drawEdit(dc, e);
            return;
        }

        // en-tête : séance, exercice n / N, fréquence cardiaque
        var info = Activity.getActivityInfo();
        var hr = info != null && info.currentHeartRate != null ? "  FC " + info.currentHeartRate.toString() : "";
        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.12, Graphics.FONT_XTINY, S["id"].toString() + " · " + (ei + 1).toString() + "/" + exos.size().toString() + hr, c);


        if (phase == PH_REST) {
            var ms = restEnd - System.getTimer();
            var over = ms < 0;
            var secs = over ? (-ms) / 1000 : (ms + 999) / 1000;
            dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.27, Graphics.FONT_SMALL, "Repos", c);
            var t = fmtTime(secs);
            dc.setColor(over ? Graphics.COLOR_RED : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.47, Graphics.FONT_NUMBER_HOT, t, c);
            if (over) {
                // le signe « - » devant le chrono, dans une police qui l'a sûrement
                var tw = dc.getTextWidthInPixels(t, Graphics.FONT_NUMBER_HOT);
                dc.drawText(w / 2 - tw / 2 - 14, h * 0.47, Graphics.FONT_LARGE, "-", c);
            }
            // ce qui vient ensuite
            var nx = e;
            var ns = si + 1;
            if (si >= (e["s"] as Number) - 1) {
                nx = exos[ei + 1] as Dictionary;
                ns = 0;
            }
            dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.67, Graphics.FONT_XTINY, "Ensuite", c);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.75, Graphics.FONT_TINY, nx["n"].toString() + " " + (ns + 1).toString() + "/" + nx["s"].toString(), c);
            return;
        }

        // nom de l'exercice et série
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.27, Graphics.FONT_SMALL, e["n"].toString(), c);
        dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.38, Graphics.FONT_TINY, "Série " + (si + 1).toString() + " / " + e["s"].toString(), c);

        if (phase == PH_SET) {
            // charge et objectif sur la même ligne : « 61,5 kg x 8-10 »
            var target = fmtKg(e["kg"]);
            var k = lastKg[e["e"]];
            if (k != null) {
                target = fmtKg(k);
            }
            var line = (target.equals("PDC") ? "PDC" : target + " kg") + "  x " + fmtRange(e);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.56, Graphics.FONT_MEDIUM, line, c);
            if (e["t"] == 1) {
                // gainage : la durée tenue reste utile
                var el = (System.getTimer() - setStart) / 1000;
                dc.drawText(w / 2, h * 0.72, Graphics.FONT_NUMBER_MILD, fmtTime(el), c);
            }
        }
    }

    // grand chiffre ; la partie « ,5 » est écrite à part (les polices de chiffres n'ont pas toujours la virgule)
    function drawBig(dc as Graphics.Dc, x, y, txt as String) as Void {
        var c = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var i = txt.find(",");
        if (i == null) {
            dc.drawText(x, y, Graphics.FONT_NUMBER_THAI_HOT, txt, c);
            return;
        }
        var a = txt.substring(0, i);
        var b = txt.substring(i, txt.length());
        var wa = dc.getTextWidthInPixels(a, Graphics.FONT_NUMBER_THAI_HOT);
        var wb = dc.getTextWidthInPixels(b, Graphics.FONT_LARGE);
        var x0 = x - (wa + wb) / 2;
        var l = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.drawText(x0, y, Graphics.FONT_NUMBER_THAI_HOT, a, l);
        dc.drawText(x0 + wa, y + 14, Graphics.FONT_LARGE, b, l);
    }

    // chrono de repos (déjà lancé), en petit en haut des écrans de saisie
    function restText() as String {
        var ms = restEnd - System.getTimer();
        return ms < 0 ? "-" + fmtTime((-ms) / 1000) : fmtTime((ms + 999) / 1000);
    }

    // écrans de saisie (répétitions, kilos, demi-kilo) : toute la hauteur sert à glisser
    function drawEdit(dc as Graphics.Dc, e as Dictionary) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var c = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var over = restEnd - System.getTimer() < 0;
        dc.setColor(over ? Graphics.COLOR_RED : ACCENT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.13, Graphics.FONT_TINY, "Repos " + restText(), c);

        var isReps = phase == PH_REPS;
        var label = isReps ? (e["t"] == 1 ? "Durée tenue (s)" : "Répétitions") : (phase == PH_KG ? "Charge (kg)" : "Demi-kilo");
        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.25, Graphics.FONT_XTINY, label, c);

        var cur;
        var up;
        var dn;
        if (isReps) {
            var st = e["t"] == 1 ? 5 : 1;
            cur = reps.toString();
            up = (reps + st).toString();
            dn = reps - st >= 0 ? (reps - st).toString() : "";
        } else if (phase == PH_KG) {
            cur = fmtKg(kg);
            up = fmtKg(kg + 1);
            dn = kg - 1 >= 0 ? fmtKg(kg - 1) : "";
        } else {
            // demi-kilo : les kilos restent fixes, seule la décimale tourne
            var whole = kg.toNumber();
            var half = kg - whole >= 0.25;
            var a = whole.toString();
            var b = half ? ",5" : ",0";
            var o = half ? ",0" : ",5";
            var wa = dc.getTextWidthInPixels(a, Graphics.FONT_NUMBER_THAI_HOT);
            var wb = dc.getTextWidthInPixels(b, Graphics.FONT_LARGE);
            var x0 = w / 2 - (wa + wb) / 2;
            var l = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x0, h * 0.56, Graphics.FONT_NUMBER_THAI_HOT, a, l);
            dc.setColor(0x4A5058, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x0 + wa, h * 0.56 + 14 - 70, Graphics.FONT_LARGE, o, l);
            dc.drawText(x0 + wa, h * 0.56 + 14 + 70, Graphics.FONT_LARGE, o, l);
            dc.setColor(GOOD, Graphics.COLOR_TRANSPARENT);
            dc.drawText(x0 + wa, h * 0.56 + 14, Graphics.FONT_LARGE, b, l);
            return;
        }
        // roulette : valeur suivante en haut, valeur précédente en bas, en gris
        dc.setColor(0x4A5058, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.36, Graphics.FONT_MEDIUM, up.equals("PDC") ? "" : up, c);
        dc.drawText(w / 2, h * 0.76, Graphics.FONT_MEDIUM, dn.equals("PDC") ? "" : dn, c);
        dc.setColor(GOOD, Graphics.COLOR_TRANSPARENT);
        drawBig(dc, w / 2, h * 0.56, cur.equals("PDC") ? "0" : cur);
        if (isReps) {
            dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.88, Graphics.FONT_XTINY, "objectif " + fmtRange(e), c);
        }
    }
}

// Commandes comme l'activité Musculation native :
//   BACK : étape suivante      glisser haut / bas : + / -      START : menu      toucher : rien
// InputDelegate (et pas BehaviorDelegate) : on reçoit les boutons et les touchers bruts,
// sans que la montre transforme un toucher en START.
class WorkoutDelegate extends WatchUi.InputDelegate {

    var view;

    function initialize(v) {
        InputDelegate.initialize();
        view = v;
    }

    function trace(t as String) as Void {
        view.dbg = t;
        WatchUi.requestUpdate();
    }

    function onKey(evt as WatchUi.KeyEvent) as Boolean {
        var k = evt.getKey();
        trace("key " + k.toString());
        if (k == WatchUi.KEY_ESC || k == WatchUi.KEY_LAP) {
            view.confirm();
            return true;
        }
        if (k == WatchUi.KEY_ENTER || k == WatchUi.KEY_START) {
            view.openMenu();
            return true;
        }
        if (k == WatchUi.KEY_UP) {
            view.adjust(1);
            return true;
        }
        if (k == WatchUi.KEY_DOWN) {
            view.adjust(-1);
            return true;
        }
        if (k == WatchUi.KEY_MENU) {
            view.openMenu();
            return true;
        }
        return false;
    }

    var dragY = 0;
    var dragMoved = false;
    var lastDrag = -10000;

    function onDrag(evt as WatchUi.DragEvent) as Boolean {
        var y = evt.getCoordinates()[1];
        var t = evt.getType();
        if (t == WatchUi.DRAG_TYPE_START) {
            dragY = y;
            dragMoved = false;
        } else {
            var dy = dragY - y;    // doigt qui monte = valeur qui augmente
            while (dy >= 30) {
                view.adjust(1);
                dragY -= 30;
                dy -= 30;
                dragMoved = true;
            }
            while (dy <= -30) {
                view.adjust(-1);
                dragY += 30;
                dy += 30;
                dragMoved = true;
            }
            if (dragMoved) {
                lastDrag = System.getTimer();
            }
        }
        return true;
    }

    function onSwipe(evt as WatchUi.SwipeEvent) as Boolean {
        var d = evt.getDirection();
        trace("swipe " + d.toString());
        if (System.getTimer() - lastDrag < 600) {
            return true;   // déjà compté pendant le glissement
        }
        // testé sur la fr165 : doigt vers le haut = SWIPE_DOWN (2), doigt vers le bas = SWIPE_UP (0)
        if (d == WatchUi.SWIPE_DOWN) {
            view.adjust(1);
        } else if (d == WatchUi.SWIPE_UP) {
            view.adjust(-1);
        }
        return true;    // aucun glissement ne change d'écran
    }

    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        trace("tap");
        return true;    // toucher l'écran ne fait rien
    }

    function onHold(evt as WatchUi.ClickEvent) as Boolean {
        trace("hold");
        return true;
    }
}

class WorkoutMenuDelegate extends WatchUi.Menu2InputDelegate {

    var view;

    function initialize(v) {
        Menu2InputDelegate.initialize();
        view = v;
    }

    function onSelect(item as WatchUi.MenuItem) as Void {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
        view.onMenuChoice(item.getId());
    }

    function onBack() as Void {
        WatchUi.popView(WatchUi.SLIDE_DOWN);
    }
}
