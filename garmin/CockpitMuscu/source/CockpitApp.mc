// Cockpit Muscu — appli montre (Connect IQ) qui suit les séances A, B, C, D de l'appli Cockpit.
import Toybox.Application;
import Toybox.Communications;
import Toybox.PersistedContent;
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

// ---------- envoi des séances vers Cockpit ----------
// Les séances terminées attendent dans « pending » (mémoire de la montre) jusqu'à ce que le script
// les ait reçues : rien n'est perdu si le téléphone n'est pas à portée.

var gUploader = null;
var gUploadStatus = null;

function uploader() {
    if ($.gUploader == null) {
        $.gUploader = new Uploader();
    }
    return $.gUploader;
}

function queueSeance(payload as Dictionary) as Void {
    var pend = Application.Storage.getValue("pending");
    var list = pend instanceof Array ? pend as Array : [];
    list.add(payload);
    if (list.size() > 5) {
        list = list.slice(list.size() - 5, null);
    }
    Application.Storage.setValue("pending", list);
}

class Uploader {

    var busy = false;

    function initialize() {
    }

    function send() as Void {
        if (busy) {
            return;
        }
        var pend = Application.Storage.getValue("pending");
        if (!(pend instanceof Array) || (pend as Array).size() == 0) {
            return;
        }
        var url = readProp("url");
        var key = readProp("key");
        if (url.equals("") || key.equals("")) {
            return;
        }
        busy = true;
        $.gUploadStatus = "Envoi de la séance...";
        Communications.makeWebRequest(url + "?key=" + key + "&action=seance", pend[0] as Dictionary,
            {
                :method => Communications.HTTP_REQUEST_METHOD_POST,
                :headers => { "Content-Type" => Communications.REQUEST_CONTENT_TYPE_JSON },
                :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
            },
            method(:onDone));
    }

    function onDone(code as Number, data as Dictionary or String or PersistedContent.Iterator or Null) as Void {
        busy = false;
        // 302 : le script Google répond par une redirection, la séance est quand même reçue
        if (code == 200 || code == 302) {
            var pend = Application.Storage.getValue("pending");
            if (pend instanceof Array && (pend as Array).size() > 0) {
                Application.Storage.setValue("pending", (pend as Array).slice(1, null));
            }
            $.gUploadStatus = "Séance envoyée à Cockpit";
            send();
        } else {
            $.gUploadStatus = "Envoi en attente (" + code.toString() + ")";
        }
        WatchUi.requestUpdate();
    }
}
