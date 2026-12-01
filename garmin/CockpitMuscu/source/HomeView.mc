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
        dc.drawText(w / 2, h * 0.16, Graphics.FONT_XTINY, "COCKPIT MUSCU · v5", c);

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

class HomeDelegate extends WatchUi.BehaviorDelegate {

    var view;
    var lastTap = -10000;   // sur la fr165, toucher l'écran arrive aussi comme START

    function initialize(v) {
        BehaviorDelegate.initialize();
        view = v;
    }

    function onSelect() as Boolean {
        if (System.getTimer() - lastTap < 500) {
            return true;
        }
        var S = view.seance();
        if (S != null) {
            var wv = new WorkoutView(S, view);
            WatchUi.pushView(wv, new WorkoutDelegate(wv), WatchUi.SLIDE_LEFT);
        } else {
            view.fetchPlan();
        }
        return true;
    }

    function onNextPage() as Boolean {
        view.move(1);
        return true;
    }

    function onPreviousPage() as Boolean {
        view.move(-1);
        return true;
    }

    function onMenu() as Boolean {
        view.fetchPlan();
        return true;
    }

    // glisser vers le haut / le bas : changer de séance
    function onSwipe(evt as WatchUi.SwipeEvent) as Boolean {
        var d = evt.getDirection();
        return false;   // la montre le traduit en page suivante / précédente
    }

    // toucher l'écran ne lance pas la séance par erreur
    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        lastTap = System.getTimer();
        return true;
    }
}
