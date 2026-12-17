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
import Toybox.UserProfile;
import Toybox.WatchUi;

// Étapes d'une série
const PH_SET = 0;    // série en cours
const PH_REPS = 1;   // saisie des répétitions (ou des secondes)
const PH_KG = 2;     // saisie de la charge : kilos entiers (pas de 1)
const PH_REST = 3;   // repos
const PH_KGD = 4;    // saisie de la charge : demi-kilo (,0 ou ,5)
const SUM_ORANGE_W = 0xFFA040;   // exercice sauté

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
    var restPre = false;    // vibration 15 s avant la fin du repos déjà faite
    var restLen = 0;        // durée du repos en cours (s)
    var sideBuzz = 0;       // gainage par côté : 1 = vibration « change de côté » faite, 2 = fin d'objectif
    var extra = [];         // séries en plus par exercice
    var restOn = false;    // le repos tourne (il démarre dès la fin de la série)
    var results = [];      // [ [nom Strava, kg, reps], ... ] une ligne par série
    var resEi = [];        // exercice de chaque ligne de results
    var setsDone = [];     // séries faites par exercice (un exercice sauté garde ses séries restantes pour plus tard)
    var lastKg = {};       // dernière charge saisie par exercice
    var session = null;
    var timer;
    var dbg = "";          // diagnostic des boutons (temporaire)
    var startHM = "";      // heure de début (pour retrouver l'activité sur Strava)
    var page = 1;          // écran affiché : 0 heure et FC, 1 série, 2 progression, 3 dessin et comparaison
    var t0 = 0;            // System.getTimer() au lancement de la séance
    var img = null;        // dessin de l'exercice affiché (chargé à la demande)
    var imgE = "";
    var rests = [];         // vrai repos (s) avant chaque série enregistrée, aligné sur results (null = première série)
    var lastEnd = 0;        // System.getTimer() à la fin de la dernière série
    var setRest = null;     // vrai repos avant la série en cours
    var express = false;    // mode express : repos raccourcis à 60 %
    var xpUsed = false;     // le mode express a servi pendant la séance
    var chg = false;        // le repos en cours est un changement d'exercice
    var day = "";           // date de la séance (AAAA-MM-JJ)

    // live : séance en cours gardée en mémoire (reprise après un arrêt de l'appli), sinon null
    function initialize(seance, homeView, live) {
        View.initialize();
        S = seance;
        home = homeView;
        exos = S["x"] as Array;
        for (var i = 0; i < exos.size(); i++) {
            setsDone.add(0);
            extra.add(0);
        }
        timer = new Timer.Timer();
        t0 = System.getTimer();
        var g = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        startHM = g.hour.format("%02d") + ":" + g.min.format("%02d");
        day = g.year.toString() + "-" + (g.month as Number).format("%02d") + "-" + g.day.format("%02d");
        if (live instanceof Dictionary) {
            restore(live as Dictionary);
        }
        startSet();
        setRest = null;
        session = ActivityRecording.createSession({
            :name => "Cockpit " + S["id"].toString(),
            :sport => Activity.SPORT_TRAINING,
            :subSport => Activity.SUB_SPORT_STRENGTH_TRAINING
        });
        session.start();
        timerOn = true;
        timer.start(method(:onTick), 1000, true);
    }

    var timerOn = false;

    // le chrono continue même quand l'écran est caché (menu, montre retirée) : repos et vibrations restent justes
    function onShow() as Void {
        if (!timerOn) {
            timerOn = true;
            timer.start(method(:onTick), 1000, true);
        }
    }

    function onHide() as Void {
    }

    // ---------- séance gardée en mémoire : si l'appli est coupée, on la reprend depuis l'accueil ----------
    function persist() as Void {
        var el = (System.getTimer() - t0) / 1000;
        Application.Storage.setValue("live", {
            "id" => S["id"], "d" => day, "h" => startHM, "t0" => Time.now().value() - el,
            "ei" => ei, "sd" => setsDone, "xt" => extra, "r" => results, "re" => resEi, "rs" => rests,
            "xp" => xpUsed, "ex" => express
        });
    }

    function restore(L as Dictionary) as Void {
        day = L["d"] as String;
        startHM = L["h"] as String;
        var el = Time.now().value() - (L["t0"] as Number);
        t0 = System.getTimer() - (el > 0 ? el : 0) * 1000;
        if ((L["sd"] as Array).size() == exos.size()) {
            setsDone = L["sd"] as Array;
            extra = L["xt"] as Array;
        }
        results = L["r"] as Array;
        resEi = L["re"] as Array;
        rests = L["rs"] instanceof Array ? L["rs"] as Array : [];
        while (rests.size() < results.size()) {
            rests.add(null);
        }
        xpUsed = L["xp"] == true;
        express = L["ex"] == true;
        for (var j = 0; j < results.size(); j++) {
            var r = results[j] as Array;
            if (r[1] != null) {
                lastKg[r[0]] = r[1];
            }
        }
        ei = L["ei"] as Number;
        if (ei >= exos.size() || !isPending(ei)) {
            var n = upcoming();
            ei = n >= 0 ? n : 0;
        }
        si = setsDone[ei] as Number;
    }

    function onTick() as Void {
        var now = System.getTimer();
        if (restOn && !restPre && restLen > 15 && now >= restEnd - 15000) {
            restPre = true;
            preBuzz();       // plus que 15 s de repos
        }
        if (restOn && !restBuzzed && now >= restEnd) {
            restBuzzed = true;
            restPre = true;
            buzz();
        }
        // gainage par côté : vibration courte pour changer de côté à l'objectif d'un côté, longue à l'objectif total
        if (phase == PH_SET) {
            var e = ex();
            if (e["sd"] == 1 && e["tg"] != null) {
                var tg = e["tg"] as Number;
                var el = (now - setStart) / 1000;
                if (sideBuzz == 0 && el >= tg) {
                    sideBuzz = 1;
                    tick();
                } else if (sideBuzz == 1 && el >= 2 * tg) {
                    sideBuzz = 2;
                    buzz();
                }
            }
        }
        WatchUi.requestUpdate();
    }

    function ex() as Dictionary {
        return exos[ei] as Dictionary;
    }

    function startSet() as Void {
        phase = PH_SET;
        restOn = false;
        sideBuzz = 0;
        setStart = System.getTimer();
        setRest = lastEnd > 0 ? (setStart - lastEnd) / 1000 : null;   // vrai repos avant cette série
    }

    // séries à faire sur l'exercice : prévues + séries en plus demandées
    function setsOf(i as Number) as Number {
        return ((exos[i] as Dictionary)["s"] as Number) + (extra[i] as Number);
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
        phase = PH_REPS;   // la saisie s'affiche toujours en plein écran ; on revient ensuite sur l'écran choisi
        // le repos démarre tout de suite, pendant la saisie des répétitions et de la charge
        restOn = true;
        restBuzzed = false;
        restPre = false;
        lastEnd = System.getTimer();
        // dernière série de l'exercice (et il reste quelque chose à faire) : changement d'exercice
        chg = (setsDone[ei] as Number) + 1 >= setsOf(ei) && pendingAfter() > 0;
        restLen = chg ? chgLen() : e["rp"] as Number;
        if (express) {
            restLen = restLen * 6 / 10;
        }
        restEnd = lastEnd + restLen * 1000;
    }

    // durée du changement d'exercice, réglée dans Cockpit (4 min par défaut)
    function chgLen() as Number {
        return S["cg"] != null ? S["cg"] as Number : 240;
    }

    // exercices encore à faire une fois la série en cours enregistrée
    function pendingAfter() as Number {
        var n = 0;
        for (var i = 0; i < exos.size(); i++) {
            var left = setsOf(i) - (setsDone[i] as Number) - (i == ei ? 1 : 0);
            if (left > 0) {
                n += 1;
            }
        }
        return n;
    }

    function isEdit() as Boolean {
        return phase == PH_REPS || phase == PH_KG || phase == PH_KGD;
    }

    // changer d'écran (glisser ou HAUT / BAS), sauf pendant la saisie
    function turnPage(d as Number) as Void {
        page = (page + d + 4) % 4;
        WatchUi.requestUpdate();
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
            // gainage chronométré : pas de charge ; sinon on peut toujours saisir une charge
            // (lest au poids du corps, ou exercice sans charge prévue)
            if (e["t"] == 1) {
                saveSet();
            } else {
                phase = PH_KG;
            }
        } else if (phase == PH_KG) {
            if (kg == 0) {
                saveSet();      // 0 = poids du corps : pas de demi-kilo à régler
            } else {
                phase = PH_KGD;
            }
        } else if (phase == PH_KGD) {
            saveSet();
        } else if (phase == PH_REST) {
            nextSet();
        }
        WatchUi.requestUpdate();
    }

    function saveSet() as Void {
        var e = ex();
        var rv = reps;
        if (e["sd"] == 1) {
            rv = (reps + 1) / 2;   // gainage par côté : la durée totale couvre les deux côtés
        }
        results.add([e["e"], kg > 0 ? kg : null, rv]);
        resEi.add(ei);
        rests.add(setRest);
        setsDone[ei] = (setsDone[ei] as Number) + 1;
        if (kg > 0) {
            lastKg[e["e"]] = kg;
        }
        if (pendingCount() == 0) {
            finish(true);      // tout est fait, y compris les exercices sautés
            return;
        }
        phase = PH_REST;   // le repos tourne déjà depuis la fin de la série
        persist();
    }

    function nextSet() as Void {
        if (!isPending(ei)) {
            // exercice fini : le prochain pas encore fait, sinon on revient aux exercices sautés
            var n = upcoming();
            if (n >= 0) {
                ei = n;
            }
        }
        si = setsDone[ei] as Number;
        startSet();
    }

    // il reste des séries à faire sur cet exercice
    function isPending(i as Number) as Boolean {
        return (setsDone[i] as Number) < setsOf(i);
    }

    function pendingCount() as Number {
        var n = 0;
        for (var i = 0; i < exos.size(); i++) {
            if (isPending(i)) {
                n += 1;
            }
        }
        return n;
    }

    // prochain exercice à faire après l'exercice en cours (puis, en repartant du début, les exercices sautés) ; -1 s'il n'y en a pas
    function upcoming() as Number {
        for (var k = 1; k < exos.size(); k++) {
            var i = (ei + k) % exos.size();
            if (isPending(i)) {
                return i;
            }
        }
        return -1;
    }

    // START > Retour en arrière : annule la dernière étape (BACK appuyé par erreur)
    function canUndo() as Boolean {
        return phase != PH_SET || results.size() > 0;
    }

    function undo() as Void {
        if (phase == PH_KGD) {
            phase = PH_KG;
        } else if (phase == PH_KG) {
            phase = PH_REPS;
        } else if (phase == PH_REPS) {
            phase = PH_SET;          // la série n'était pas finie : son chrono continue
            restOn = false;
        } else if (phase == PH_REST) {
            // on reprend la saisie de la série qui vient d'être enregistrée
            var r = results[results.size() - 1] as Array;
            results = results.slice(0, results.size() - 1);
            resEi = resEi.slice(0, resEi.size() - 1);
            rests = rests.slice(0, rests.size() - 1);
            setsDone[ei] = (setsDone[ei] as Number) - 1;
            reps = (r[2] as Number) * (ex()["sd"] == 1 ? 2 : 1);   // gainage par côté : on revient au temps total
            kg = r[1] == null ? 0.0 : (r[1] as Numeric).toFloat();
            phase = PH_REPS;
        } else if (results.size() > 0) {
            // série lancée par erreur : retour au repos de la série d'avant (le chrono de repos n'a pas bougé)
            ei = resEi[resEi.size() - 1] as Number;
            si = (setsDone[ei] as Number) - 1;
            phase = PH_REST;
            restOn = true;
        }
        persist();
        WatchUi.requestUpdate();
    }

    // menu : exercice suivant / précédent pas encore fini (l'exercice quitté garde ses séries restantes pour plus tard)
    function isWarm(i as Number) as Boolean {
        return (exos[i] as Dictionary)["e"].toString().find("Warmup ") == 0;
    }

    function gotoExercise(d as Number) as Void {
        if (isWarm(ei) && isPending(ei)) {
            setsDone[ei] = setsOf(ei);   // échauffement sauté : il ne reviendra pas en fin de séance
        }
        for (var n = ei + d; n >= 0 && n < exos.size(); n += d) {
            if (isPending(n)) {
                ei = n;
                si = setsDone[ei] as Number;
                startSet();
                break;
            }
        }
        persist();
        WatchUi.requestUpdate();
    }

    // retour court quand on valide avec BACK
    function tick() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(60, 80)]);
        }
    }

    // 15 s avant la fin du repos : deux impulsions franches
    function preBuzz() as Void {
        if (Attention has :vibrate) {
            Attention.vibrate([new Attention.VibeProfile(100, 350), new Attention.VibeProfile(0, 150), new Attention.VibeProfile(100, 350)]);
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
        timerOn = false;
        Application.Storage.deleteValue("live");
        // chiffres de l'activité pour le récap, avant d'arrêter l'enregistrement
        var info = Activity.getActivityInfo();
        var cal = info != null ? info.calories : null;
        var avgHr = info != null ? info.averageHeartRate : null;
        var maxHr = info != null ? info.maxHeartRate : null;
        var dur = (System.getTimer() - t0) / 1000;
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
            // envoyée au script Cockpit, qui la rattache à l'activité Strava du même moment
            // r : vrai repos avant chaque série ; xp : mode express utilisé
            queueSeance({ "s" => S["id"], "d" => day, "h" => startHM, "x" => results, "r" => rests, "xp" => xpUsed ? 1 : 0 });
            uploader().send();
            home.status = "Séance " + S["id"].toString() + " enregistrée";
            // le récap remplace l'écran de séance : BACK ramènera à l'accueil
            var sv = new SummaryView(S, results, dur, cal, avgHr, maxHr);
            WatchUi.switchToView(sv, new SummaryDelegate(sv), WatchUi.SLIDE_LEFT);
            return;
        } else {
            home.status = "Séance abandonnée";
        }
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
    }

    function openMenu() as Void {
        var m = new WatchUi.Menu2({ :title => "Séance " + S["id"].toString() });
        m.addItem(new WatchUi.MenuItem("Reprendre", null, :resume, {}));
        if (canUndo()) {
            m.addItem(new WatchUi.MenuItem("Retour en arrière", "annule le dernier BACK", :undo, {}));
        }
        if (phase == PH_REST && restOn && !isPending(ei)) {
            m.addItem(new WatchUi.MenuItem("Série en plus", (exos[ei] as Dictionary)["n"].toString(), :extra, {}));
        }
        m.addItem(new WatchUi.MenuItem(express ? "Mode express : oui" : "Mode express : non", "repos à 60 %", :express, {}));
        m.addItem(new WatchUi.MenuItem("Exercice suivant", null, :next, {}));
        m.addItem(new WatchUi.MenuItem("Exercice précédent", null, :prev, {}));
        m.addItem(new WatchUi.MenuItem("Terminer et enregistrer", null, :save, {}));
        m.addItem(new WatchUi.MenuItem("Abandonner", "rien n'est enregistré", :discard, {}));
        WatchUi.pushView(m, new WorkoutMenuDelegate(self), WatchUi.SLIDE_UP);
    }

    function onMenuChoice(id) as Void {
        if (id == :undo) {
            undo();
        } else if (id == :extra) {
            extra[ei] = (extra[ei] as Number) + 1;   // BACK lancera une série de plus du même exercice
            if (chg && restOn) {
                // ce n'est plus un changement d'exercice : repos normal depuis la fin de la série
                chg = false;
                restLen = ex()["rp"] as Number;
                if (express) {
                    restLen = restLen * 6 / 10;
                }
                restEnd = lastEnd + restLen * 1000;
                restBuzzed = false;
                restPre = false;
            }
            persist();
            WatchUi.requestUpdate();
        } else if (id == :express) {
            express = !express;
            if (express) {
                xpUsed = true;
            }
            persist();
            WatchUi.requestUpdate();
        } else if (id == :next) {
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
        if (!isEdit() && page != 1) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
            dc.clear();
            if (page == 0) {
                drawClock(dc);
            } else if (page == 2) {
                drawProgress(dc);
            } else {
                drawExercise(dc);
            }
            drawDots(dc);
            return;
        }
        drawMain(dc);
        if (!isEdit()) {
            drawDots(dc);
        }
    }

    function drawMain(dc as Graphics.Dc) as Void {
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
            fitTextF(dc, h * 0.27, chg ? "Changement d'exercice" : (express ? "Repos express" : "Repos"), ACCENT, [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY]);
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
            var ns = setsDone[ei] as Number;
            var newEx = false;
            var back = false;    // retour sur un exercice sauté
            if (!isPending(ei)) {
                var ni = upcoming();
                if (ni >= 0) {
                    nx = exos[ni] as Dictionary;
                    ns = setsDone[ni] as Number;
                    newEx = true;
                    back = ni < ei;
                }
            }
            dc.setColor(back ? SUM_ORANGE_W : MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.645, Graphics.FONT_XTINY, back ? "Exercice sauté" : "Ensuite", c);
            fitTextF(dc, h * 0.72, nx["n"].toString() + " " + (ns + 1).toString() + "/" + setsOf(newEx ? upcoming() : ei).toString(), Graphics.COLOR_WHITE, [Graphics.FONT_TINY, Graphics.FONT_XTINY]);
            if (newEx) {
                // on change d'exercice : sa charge et son objectif
                dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
                dc.drawText(w / 2, h * 0.80, Graphics.FONT_XTINY, targetLine(nx), c);
            } else {
                fitTextF(dc, h * 0.80, nextExoText(), MUTED, [Graphics.FONT_XTINY]);
            }
            return;
        }

        // nom de l'exercice et série
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        fitText(dc, h * 0.27, e["n"].toString(), Graphics.COLOR_WHITE);
        dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
        var ps = e["s"] as Number;
        dc.drawText(w / 2, h * 0.38, Graphics.FONT_TINY, si >= ps ? "Série en plus " + (si + 1).toString() : "Série " + (si + 1).toString() + " / " + ps.toString(), c);

        if (phase == PH_SET) {
            // charge et objectif sur la même ligne : « 61,5 kg x 8-10 »
            var line = targetLine(e);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.56, Graphics.FONT_MEDIUM, line, c);
            if (e["t"] == 1) {
                // gainage : la durée tenue reste utile
                var el = (System.getTimer() - setStart) / 1000;
                dc.drawText(w / 2, h * 0.70, Graphics.FONT_NUMBER_MILD, fmtTime(el), c);
            }
            fitTextF(dc, h * 0.81, nextExoText(), MUTED, [Graphics.FONT_XTINY]);
        }
    }

    // « 52 kg x 12-15 » (ou « PDC x 10-15 ») pour un exercice
    function targetLine(x as Dictionary) as String {
        if (x["sd"] == 1 && x["tg"] != null) {
            return "Objectif 2 x " + x["tg"].toString() + " s";   // gainage : un côté puis l'autre
        }
        var k = lastKg[x["e"]];
        var t = fmtKg(k != null ? k : x["kg"]);
        return (t.equals("PDC") ? "PDC" : t + " kg") + " x " + fmtRange(x);
    }

    // l'exercice d'après
    function nextExoText() as String {
        var n = upcoming();
        if (n < 0) {
            return "Dernier exercice";
        }
        return (n < ei ? "Puis (sauté) : " : "Puis : ") + (exos[n] as Dictionary)["n"].toString();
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

    // ---------- écrans de données ----------

    // texte centré sur une ligne, réduit (puis coupé sur deux lignes) pour tenir dans le cercle
    function fitText(dc as Graphics.Dc, y, txt as String, color) as Void {
        fitTextF(dc, y, txt, color, [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY]);
    }

    function fitTextF(dc as Graphics.Dc, y, txt as String, color, fonts as Array) as Void {
        var w = dc.getWidth();
        var r = w / 2;
        var dy = y - r;
        if (dy < 0) {
            dy = -dy;
        }
        var avail = ((dy < r ? 2 * Math.sqrt(r * r - dy * dy) : w * 0.5) * 0.86).toNumber();
        var area = new WatchUi.TextArea({
            :text => txt,
            :color => color,
            :font => fonts,
            :justification => Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER,
            :locX => r - avail / 2,
            :locY => (y - 26).toNumber(),
            :width => avail,
            :height => 52
        });
        area.draw(dc);
    }

    // points sur le bord droit : quel écran est affiché
    function drawDots(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        for (var i = 0; i < 4; i++) {
            var y = h / 2 - 27 + i * 18;
            dc.setColor(i == page ? ACCENT : 0x3A4047, Graphics.COLOR_TRANSPARENT);
            if (i == page) {
                dc.fillRoundedRectangle(w - 16, y - 7, 7, 14, 3);
            } else {
                dc.fillCircle(w - 12, y, 3);
            }
        }
    }

    function hrNow() {
        var info = Activity.getActivityInfo();
        return info != null ? info.currentHeartRate : null;
    }

    // écran 1 : heure, fréquence cardiaque et zone
    function drawClock(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var c = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var ct = System.getClockTime();
        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.14, Graphics.FONT_XTINY, S["id"].toString() + " · " + (ei + 1).toString() + "/" + exos.size().toString(), c);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.33, Graphics.FONT_NUMBER_HOT, ct.hour.format("%02d") + ":" + ct.min.format("%02d"), c);
        var hr = hrNow();
        dc.setColor(0xFF6B4A, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w * 0.3, h * 0.56, Graphics.FONT_SMALL, "FC", c);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2 + 10, h * 0.56, Graphics.FONT_NUMBER_MEDIUM, hr == null ? "--" : hr.toString(), c);
        // zone cardiaque à partir des zones du profil Garmin
        var zones = null;
        try {
            zones = UserProfile.getHeartRateZones(UserProfile.HR_ZONE_SPORT_GENERIC);
        } catch (ex) {
            zones = null;
        }
        var cols = [0x9AA3AB, 0x5DA9FF, 0x7EE2A8, 0xFFB020, 0xFF6B4A];
        var bx = w * 0.2;
        var bw = w * 0.6 / 5;
        for (var i = 0; i < 5; i++) {
            dc.setColor(cols[i], Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(bx + i * bw + 1, h * 0.7, bw - 2, 8);
        }
        if (hr != null && zones != null && zones.size() >= 6) {
            var z = 1;
            for (var k = 1; k <= 4; k++) {
                if (hr >= zones[k]) {
                    z = k + 1;
                }
            }
            var lo = zones[z - 1];
            var hi = zones[z];
            var f = hi > lo ? (hr - lo).toFloat() / (hi - lo) : 0.5;
            f = f < 0 ? 0 : (f > 1 ? 1 : f);
            var mx = bx + (z - 1) * bw + f * bw;
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([[mx - 7, h * 0.7 - 12], [mx + 7, h * 0.7 - 12], [mx, h * 0.7 - 2]]);
            dc.setColor(cols[z - 1], Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.8, Graphics.FONT_TINY, "zone " + z.toString(), c);
        }
    }

    // écran 3 : progression de la séance
    function drawProgress(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var c = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var total = 0;
        for (var i = 0; i < exos.size(); i++) {
            total += setsOf(i);
        }
        var done = results.size();
        var vol = 0.0;
        for (var j = 0; j < results.size(); j++) {
            var r = results[j] as Array;
            if (r[1] != null) {
                vol += (r[1] as Float) * (r[2] as Number);
            }
        }
        var el = (System.getTimer() - t0) / 1000;
        // fin estimée : 35 s par série, 2 min de repos entre deux séries, 4 min entre deux exercices
        var e0 = exos[ei] as Dictionary;
        var inSet = phase == PH_SET;
        var rc = setsOf(ei) - si - (inSet ? 0 : 1);   // séries restantes de l'exercice en cours
        if (rc < 0) {
            rc = 0;
        }
        var left = rc * 35 + (rc > 1 ? (rc - 1) * 120 : 0);
        var sinceSet = inSet || lastEnd == 0 ? 0 : (System.getTimer() - lastEnd) / 1000;
        if (!inSet && rc > 0) {
            var r0 = 120 - sinceSet;          // fin du repos en cours
            left += r0 > 0 ? r0 : 0;
        }
        var firstN = true;
        for (var n = 0; n < exos.size(); n++) {
            if (n == ei || !isPending(n)) {
                continue;
            }
            var sn = setsOf(n) - (setsDone[n] as Number);
            var trans = chgLen() * (express ? 6 : 10) / 10;
            if (firstN && rc == 0 && !inSet) {
                trans = trans - sinceSet;     // changement d'exercice déjà entamé
                trans = trans > 0 ? trans : 0;
            }
            firstN = false;
            left += trans + sn * 35 + (sn - 1) * 120;
        }
        var ct = System.getClockTime();
        var endMin = ct.hour * 60 + ct.min + left / 60;
        var endTxt = ((endMin / 60) % 24).toString() + ":" + (endMin % 60).format("%02d");

        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.14, Graphics.FONT_XTINY, "Progression", c);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.27, Graphics.FONT_LARGE, done.toString() + " / " + total.toString(), c);
        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.37, Graphics.FONT_XTINY, "séries", c);
        dc.setColor(0x2A2D33, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(w * 0.2, h * 0.45, w * 0.6, 10, 5);
        if (total > 0 && done > 0) {
            dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(w * 0.2, h * 0.45, w * 0.6 * done / total, 10, 5);
        }
        var fin = 0;
        var skip = 0;
        for (var q = 0; q < exos.size(); q++) {
            if (!isPending(q)) {
                fin += 1;
            } else if (q < ei || (q != ei && (setsDone[q] as Number) > 0)) {
                skip += 1;     // laissé de côté pour plus tard
            }
        }
        var labels = ["Exos finis", "Volume", "Durée", "Fin vers"];
        var vals = [fin.toString() + " / " + exos.size().toString(), fmtKg(vol / 1000) + " t", fmtTime(el / 60) + " h", endTxt];
        if (skip > 0) {
            dc.setColor(SUM_ORANGE_W, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.865, Graphics.FONT_XTINY, skip.toString() + (skip > 1 ? " sautés, à reprendre" : " sauté, à reprendre"), c);
        }
        for (var k = 0; k < 4; k++) {
            var y = h * (0.55 + k * 0.075);
            dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w * 0.52 - 8, y, Graphics.FONT_XTINY, labels[k], Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);
            dc.setColor(k == 3 ? GOOD : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w * 0.52 + 8, y, Graphics.FONT_TINY, vals[k], Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    // écran 4 : dessin de l'exercice et comparaison avec la dernière séance du même type
    function drawExercise(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var e = ex();
        fitText(dc, h * 0.13, e["n"].toString(), Graphics.COLOR_WHITE);
        if (!imgE.equals(e["e"].toString())) {
            imgE = e["e"].toString();
            img = null;
            var id = imageFor(imgE);
            if (id != null) {
                img = WatchUi.loadResource(id);
            }
        }
        if (img != null) {
            var bm = img as WatchUi.BitmapResource;
            dc.drawBitmap((w - bm.getWidth()) / 2, h * 0.19, bm);
        }
        var pd = S["pd"];
        var small = [Graphics.FONT_TINY, Graphics.FONT_XTINY];
        fitTextF(dc, h * 0.56, pd == null ? "Pas encore de séance " + S["id"].toString() : "Dernière " + S["id"].toString() + " (" + pd.toString() + ")", MUTED, small);
        var pv = e["pv"];
        fitTextF(dc, h * 0.645, pv == null ? "-" : pv.toString(), Graphics.COLOR_WHITE, small);
        // tes séries du jour sur cet exercice, au même format : « 24 kg x 12 · 12 · 10 »
        var kgs = [] as Array;
        var rs = [] as Array;
        for (var i = 0; i < results.size(); i++) {
            var r = results[i] as Array;
            if (r[0].equals(e["e"])) {
                kgs.add(r[1]);
                rs.add(r[2]);
            }
        }
        if (rs.size() > 0) {
            var same = true;
            for (var j = 1; j < kgs.size(); j++) {
                if (kgs[j] != kgs[0]) {
                    same = false;
                }
            }
            var unit = e["t"] == 1 ? " s" : "";
            var txt = "";
            for (var k = 0; k < rs.size(); k++) {
                var part = same ? rs[k].toString() + unit : (kgs[k] == null ? "PDC" : fmtKg(kgs[k])) + "x" + rs[k].toString() + unit;
                txt += (k == 0 ? "" : " · ") + part;
            }
            if (same) {
                txt = (kgs[0] == null ? "PDC" : fmtKg(kgs[0]) + " kg") + " x " + txt;
            }
            dc.setColor(GOOD, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.73, Graphics.FONT_XTINY, "aujourd'hui", Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
            fitTextF(dc, h * 0.81, txt, GOOD, small);
        }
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
            if (view.isEdit()) {
                view.adjust(1);
            } else {
                view.turnPage(-1);
            }
            return true;
        }
        if (k == WatchUi.KEY_DOWN) {
            if (view.isEdit()) {
                view.adjust(-1);
            } else {
                view.turnPage(1);
            }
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
        if (!view.isEdit()) {
            return false;   // hors saisie, le glissement sert à changer d'écran
        }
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
        if (view.isEdit()) {
            return true;   // en saisie, c'est onDrag qui ajuste la valeur
        }
        // testé sur la fr165 : doigt vers le haut = SWIPE_DOWN (2), doigt vers le bas = SWIPE_UP (0)
        if (d == WatchUi.SWIPE_DOWN) {
            view.turnPage(1);
        } else if (d == WatchUi.SWIPE_UP) {
            view.turnPage(-1);
        }
        return true;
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
