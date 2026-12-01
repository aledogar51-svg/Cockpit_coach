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
const PH_KG = 2;     // saisie de la charge
const PH_REST = 3;   // repos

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
    var results = [];      // [ [nom Strava, kg, reps], ... ] une ligne par série
    var lastKg = {};       // dernière charge saisie par exercice
    var session = null;
    var timer;
    var dbg = "";          // diagnostic des boutons (temporaire)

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
    }

    function onShow() as Void {
        timer.start(method(:onTick), 1000, true);
    }

    function onHide() as Void {
        timer.stop();
    }

    function onTick() as Void {
        if (phase == PH_REST && System.getTimer() >= restEnd) {
            buzz();
            nextSet();
        }
        WatchUi.requestUpdate();
    }

    function ex() as Dictionary {
        return exos[ei] as Dictionary;
    }

    function startSet() as Void {
        phase = PH_SET;
        setStart = System.getTimer();
    }

    // START pendant la série : la série est finie, on passe à la saisie
    function finishSet() as Void {
        var e = ex();
        if (session != null) {
            session.addLap();
        }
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
            kg += d * e["st"].toFloat();
            if (kg < 0) {
                kg = 0.0;
            }
        } else if (phase == PH_REST) {
            restEnd += d * 15000;   // +/- 15 s de repos
        }
        WatchUi.requestUpdate();
    }

    function confirm() as Void {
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
        phase = PH_REST;
        restEnd = System.getTimer() + (e["rp"] as Number) * 1000;
    }

    function nextSet() as Void {
        if (session != null) {
            session.addLap();
        }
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
            // gardé pour l'envoi vers Cockpit (prochaine étape)
            Application.Storage.setValue("lastResults", { "s" => S["id"], "d" => day, "x" => results });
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

        // en-tête : séance, exercice n / N, fréquence cardiaque
        var info = Activity.getActivityInfo();
        var hr = info != null && info.currentHeartRate != null ? "  FC " + info.currentHeartRate.toString() : "";
        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.12, Graphics.FONT_XTINY, S["id"].toString() + " · " + (ei + 1).toString() + "/" + exos.size().toString() + hr, c);
        if (!dbg.equals("")) {
            dc.setColor(0xFFB020, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.93, Graphics.FONT_XTINY, "v4 " + dbg, c);
        }

        if (phase == PH_REST) {
            var left = (restEnd - System.getTimer()) / 1000;
            dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.27, Graphics.FONT_SMALL, "Repos", c);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.47, Graphics.FONT_NUMBER_HOT, fmtTime(left), c);
            // ce qui vient ensuite
            var nx = e;
            var ns = si + 1;
            if (si >= (e["s"] as Number) - 1) {
                nx = exos[ei + 1] as Dictionary;
                ns = 0;
            }
            dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.66, Graphics.FONT_XTINY, "Ensuite", c);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.74, Graphics.FONT_TINY, nx["n"].toString() + " " + (ns + 1).toString() + "/" + nx["s"].toString(), c);
            dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.85, Graphics.FONT_XTINY, "Glisse : +/-15 s · BACK : go", c);
            return;
        }

        // nom de l'exercice et série
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.24, Graphics.FONT_SMALL, e["n"].toString(), c);
        dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.34, Graphics.FONT_TINY, "Série " + (si + 1).toString() + " / " + e["s"].toString(), c);

        if (phase == PH_SET) {
            // objectif de la série
            var target = fmtKg(e["kg"]);
            var k = lastKg[e["e"]];
            if (k != null) {
                target = fmtKg(k);
            }
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.5, Graphics.FONT_LARGE, target.equals("PDC") ? "PDC" : target + " kg", c);
            dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.61, Graphics.FONT_SMALL, "x " + fmtRange(e), c);
            var el = (System.getTimer() - setStart) / 1000;
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.74, Graphics.FONT_NUMBER_MILD, fmtTime(el), c);
            dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.85, Graphics.FONT_XTINY, "BACK : fini · START : menu", c);
        } else {
            var isReps = phase == PH_REPS;
            var label = isReps ? (e["t"] == 1 ? "Durée tenue (s)" : "Répétitions") : "Charge (kg)";
            var val = isReps ? reps.toString() : fmtKg(kg);
            dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.46, Graphics.FONT_XTINY, label, c);
            dc.setColor(GOOD, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.6, isReps ? Graphics.FONT_NUMBER_HOT : Graphics.FONT_LARGE, val, c);
            dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.76, Graphics.FONT_XTINY, isReps ? "objectif " + fmtRange(e) : "pas de " + fmtKg(e["st"]) + " kg", c);
            dc.drawText(w / 2, h * 0.85, Graphics.FONT_XTINY, "Glisse : ajuster · BACK : ok", c);
        }
    }
}

// Commandes comme l'activité Musculation native :
//   bouton BACK (tour) : étape suivante (série finie, valider, passer le repos)
//   glisser vers le haut / le bas (ou boutons HAUT / BAS) : ajuster la valeur
//   bouton START : menu (pause)
//   toucher l'écran ou glisser à droite : ne fait rien (pas d'action par erreur)
// Commandes comme l'activité Musculation native :
//   bouton BACK : étape suivante (série finie, valider, passer le repos)
//   glisser vers le haut / le bas (ou boutons HAUT / BAS) : ajuster la valeur
//   bouton START : menu (pause)
//   toucher l'écran ou glisser à droite : ne fait rien
// Commandes comme l'activité Musculation native.
// Ce que la Forerunner 165 envoie réellement (testé) : toucher l'écran -> onSelect, START -> onSelect,
// BACK -> onBack, glisser vers le haut -> onNextPage, glisser vers le bas -> onPreviousPage.
//   BACK : étape suivante      glisser haut / bas : + / -      START : menu      toucher : rien
class WorkoutDelegate extends WatchUi.BehaviorDelegate {

    var view;
    var lastTap = -10000;   // un toucher arrive aussi comme onSelect : on l'ignore
    var lastSwipe = -10000; // un glissement à droite arrive aussi comme onBack : on l'ignore

    function initialize(v) {
        BehaviorDelegate.initialize();
        view = v;
    }

    function trace(t as String) as Void {
        view.dbg = t;
        WatchUi.requestUpdate();
    }

    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        lastTap = System.getTimer();
        trace("tap");
        return true;
    }

    function onSwipe(evt as WatchUi.SwipeEvent) as Boolean {
        lastSwipe = System.getTimer();
        trace("swipe " + evt.getDirection().toString());
        return false;   // laisse la montre traduire en page suivante / précédente
    }

    function onKeyPressed(evt as WatchUi.KeyEvent) as Boolean {
        trace("press " + evt.getKey().toString());
        return false;
    }

    function onSelect() as Boolean {
        if (System.getTimer() - lastTap < 500) {
            trace("select (toucher, ignoré)");
            return true;
        }
        trace("select (START)");
        view.openMenu();
        return true;
    }

    function onBack() as Boolean {
        if (System.getTimer() - lastSwipe < 500) {
            trace("back (glisser, ignoré)");
            return true;
        }
        trace("back");
        view.confirm();
        return true;
    }

    function onNextPage() as Boolean {
        trace("next +");
        view.adjust(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        trace("prev -");
        view.adjust(-1);
        return true;
    }

    function onMenu() as Boolean {
        trace("menu");
        view.openMenu();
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
