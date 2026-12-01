// Cockpit Muscu — appli montre (Connect IQ) qui suit les séances A, B, C, D de l'appli Cockpit.
import Toybox.Application;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

class CockpitApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function onStart(state as Dictionary?) as Void {
    }

    function onStop(state as Dictionary?) as Void {
    }

    function getInitialView() {
        var view = new HomeView();
        return [view, new HomeDelegate(view)];
    }
}

// ---------- outils communs ----------

const ACCENT = 0xB58CFF;
const GOOD = 0x7EE2A8;
const MUTED = 0x9AA3AB;

// Réglage compilé dans resources-local/properties.xml (adresse du script, clé)
function readProp(id as String) as String {
    try {
        var v = Application.Properties.getValue(id);
        return v == null ? "" : v.toString();
    } catch (e) {
        return "";
    }
}

// 72.5 -> "72,5" ; 70.0 -> "70" ; null ou 0 -> "PDC"
function fmtKg(v) as String {
    if (v == null || v == 0) {
        return "PDC";
    }
    var f = v.toFloat();
    var whole = f.toNumber();
    var dec = Math.round((f - whole) * 10).toNumber();
    if (dec == 10) {
        whole += 1;
        dec = 0;
    }
    return dec == 0 ? whole.toString() : whole.toString() + "," + dec.toString();
}

// secondes -> "1:05"
function fmtTime(sec as Number) as String {
    if (sec < 0) {
        sec = 0;
    }
    return (sec / 60).toString() + ":" + (sec % 60).format("%02d");
}

// "8-10" ou "60-90 s"
function fmtRange(ex as Dictionary) as String {
    var t = ex["t"] == 1 ? " s" : "";
    return ex["lo"].toString() + "-" + ex["hi"].toString() + t;
}
