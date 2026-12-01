// Écran d'accueil : récupère le plan publié par Cockpit, choix de la séance (HAUT / BAS), START pour commencer.
import Toybox.Application;
import Toybox.Communications;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.PersistedContent;
import Toybox.System;
import Toybox.WatchUi;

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
            var d = data["d"] == null ? "" : data["d"].toString();
            status = d.length() >= 10 ? "Plan du " + d.substring(8, 10) + "/" + d.substring(5, 7) + " à jour" : "Plan à jour";
        } else if (code == 200 && data instanceof Dictionary && data["error"] != null) {
            status = data["error"].toString();
        } else {
            status = "Pas de réseau (" + code.toString() + ")" + (plan != null ? ", plan en mémoire" : "");
        }
        WatchUi.requestUpdate();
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
        dc.drawText(w / 2, h * 0.16, Graphics.FONT_XTINY, "COCKPIT MUSCU · v6", c);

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
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.74, Graphics.FONT_XTINY, "START : go · glisse : séance", c);
        }
        if (status != null) {
            dc.setColor(MUTED, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 0.83, Graphics.FONT_XTINY, status, c);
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
        var S = view.seance();
        if (S != null) {
            var wv = new WorkoutView(S, view);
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
