// Écran d'accueil : récupère le plan publié par Cockpit, choix de la séance (HAUT / BAS), START pour commencer.
import Toybox.Application;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.PersistedContent;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

const SUM_ORANGE_H = 0xFFA040;

class HomeView extends WatchUi.View {

    var plan as Dictionary or Null = null;   // Dictionary reçu du script : { next, d, s: [ { id, t, x: [...] } ] }
    var idx = 0;              // séance affichée
    var status = null;        // message en bas de l'écran
    var loading = false;
    var fetched = false;      // une synchro au lancement suffit

    function initialize() {
        View.initialize();
        var saved = Application.Storage.getValue("plan");
        if (saved instanceof Dictionary) {
            plan = saved;
            idx = indexOf(saved["next"]);
        }
    }

    function onShow() as Void {
        if (!fetched) {
            fetched = true;
            fetchPlan();
            uploader().send();   // une séance restée en attente part au lancement
        }
    }

    function indexOf(id) as Number {
        var p = plan;
        if (p == null) {
            return 0;
        }
        var s = p["s"] as Array;
        for (var i = 0; i < s.size(); i++) {
            if ((s[i] as Dictionary)["id"].equals(id)) {
                return i;
            }
        }
        return 0;
    }

    function fetchPlan() as Void {
        var url = readProp("url");
        var key = readProp("key");
        if (url.equals("") || key.equals("")) {
            status = "Réglage manquant (url / clé)";
            WatchUi.requestUpdate();
            return;
        }
        loading = true;
        status = "Synchro avec Cockpit...";
        WatchUi.requestUpdate();
        Communications.makeWebRequest(url, { "key" => key, "montre" => "1" },
            { :method => Communications.HTTP_REQUEST_METHOD_GET, :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON },
            method(:onPlan));
    }

    function onPlan(code as Number, data as Dictionary or String or PersistedContent.Iterator or Null) as Void {
        loading = false;
        if (code == 200 && data instanceof Dictionary && data["s"] != null) {
            plan = data;
            Application.Storage.setValue("plan", data);
            idx = indexOf(data["next"]);
            status = planLabel();
        } else if (code == 200 && data instanceof Dictionary && data["error"] != null) {
            status = data["error"].toString();
        } else {
            status = "Pas de réseau (" + code.toString() + ")" + (plan != null ? ", plan en mémoire" : "");
        }
        WatchUi.requestUpdate();
    }

    // « Plan du 17/12 07:52 » : quand Cockpit a envoyé le plan
    function planLabel() as String {
        var p = plan;
        if (p == null) {
            return "Aucun plan";
        }
        var d = p["d"] == null ? "" : p["d"].toString();
        var ts = p["ts"] == null ? "" : " " + p["ts"].toString();
        return d.length() >= 10 ? "Plan du " + d.substring(8, 10) + "/" + d.substring(5, 7) + ts : "Plan à jour";
    }

    // séance en cours gardée en mémoire (appli coupée pendant la séance), le jour même
    function live() {
        var L = Application.Storage.getValue("live");
        if (!(L instanceof Dictionary)) {
            return null;
        }
        var g = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var today = g.year.toString() + "-" + (g.month as Number).format("%02d") + "-" + g.day.format("%02d");
        if (!today.equals(L["d"]) || (L["r"] as Array).size() == 0) {
            return null;
        }
        return L;
    }

    function seanceOf(id) {
        var p = plan;
        if (p == null) {
            return null;
        }
        var s = p["s"] as Array;
        for (var i = 0; i < s.size(); i++) {
            if ((s[i] as Dictionary)["id"].equals(id)) {
                return s[i];
            }
        }
        return null;
    }

    function seance() {
        var p = plan;
        return p == null ? null : (p["s"] as Array)[idx];
    }

    function move(d as Number) as Void {
        var p = plan;
        if (p == null) {
            return;
        }
        var n = (p["s"] as Array).size();
        idx = (idx + d + n) % n;
        WatchUi.requestUpdate();
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        var c = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;

        dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(w / 2, h * 0.16, Graphics.FONT_XTINY, "COCKPIT MUSCU · v1.9", c);

        var L = live();
        if (L != null && seanceOf(L["id"]) != null) {
            dc.setColor(SUM_ORANGE_H, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.32, Graphics.FONT_LARGE, "Séance " + L["id"].toString(), c);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.5, Graphics.FONT_SMALL, "en cours depuis " + L["h"].toString(), c);
            dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.6, Graphics.FONT_XTINY, (L["r"] as Array).size().toString() + " séries faites", c);
            dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.68, Graphics.FONT_XTINY, "START pour reprendre", c);
            return;
        }
        var S = seance();
        if (S == null) {
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.45, Graphics.FONT_SMALL, loading ? "Chargement..." : "Aucun plan", c);
        } else {
            dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.32, Graphics.FONT_LARGE, "Séance " + S["id"].toString(), c);
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.5, Graphics.FONT_SMALL, S["t"].toString(), c);
            var x = S["x"] as Array;
            var series = 0;
            for (var i = 0; i < x.size(); i++) {
                series += (x[i] as Dictionary)["s"] as Number;
            }
            dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.59, Graphics.FONT_XTINY, x.size().toString() + " exercices · " + series.toString() + " séries", c);
            var p = plan;
            if (p != null && S["id"].equals(p["next"])) {
                dc.setColor(GOOD, Graphics.COLOR_TRANSPARENT);
                dc.drawText(w / 2, h * 0.66, Graphics.FONT_XTINY, "prochaine du cycle", c);
            }
        }
        var msg = $.gUploadStatus != null ? $.gUploadStatus : status;
        if (msg != null) {
            dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.83, Graphics.FONT_XTINY, msg, c);
        }
    }
}

// Mêmes commandes que pendant la séance : START commence, glisser ou HAUT / BAS change de séance,
// BACK quitte, toucher l'écran ne fait rien.
class HomeDelegate extends WatchUi.InputDelegate {

    var view;

    function initialize(v) {
        InputDelegate.initialize();
        view = v;
    }

    function start() as Void {
        var L = view.live();
        if (L != null && view.seanceOf(L["id"]) != null) {
            // reprise de la séance coupée : mêmes séries, même heure de début
            var wl = new WorkoutView(view.seanceOf(L["id"]), view, L);
            WatchUi.pushView(wl, new WorkoutDelegate(wl), WatchUi.SLIDE_LEFT);
            return;
        }
        var S = view.seance();
        if (S != null) {
            var wv = new WorkoutView(S, view, null);
            WatchUi.pushView(wv, new WorkoutDelegate(wv), WatchUi.SLIDE_LEFT);
        } else {
            view.fetchPlan();
        }
    }

    function onKey(evt as WatchUi.KeyEvent) as Boolean {
        var k = evt.getKey();
        if (k == WatchUi.KEY_ENTER || k == WatchUi.KEY_START) {
            start();
            return true;
        }
        if (k == WatchUi.KEY_DOWN) {
            view.move(1);
            return true;
        }
        if (k == WatchUi.KEY_UP) {
            view.move(-1);
            return true;
        }
        if (k == WatchUi.KEY_MENU) {
            view.fetchPlan();
            return true;
        }
        return false;   // BACK : quitte l'appli
    }

    function onSwipe(evt as WatchUi.SwipeEvent) as Boolean {
        var d = evt.getDirection();
        if (d == WatchUi.SWIPE_DOWN) {
            view.move(1);
        } else if (d == WatchUi.SWIPE_UP) {
            view.move(-1);
        }
        return true;
    }

    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        return true;
    }
}
