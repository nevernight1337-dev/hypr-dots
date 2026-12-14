pragma Singleton
// LyrX → оболочка: текст песни и время. LyrX пишет два файла в $XDG_RUNTIME_DIR/lyrx/:
//   song.json  — { v, key, title, artist, synced, lines: [{ s, e, text, tr, w: [[s, e, слово, пробел]], pause }], accent? }
//   clock.json — { key, t, playing, rate, at }   (at — время записи, с; дальше время досчитываем сами)
// Здесь — текущая строка и доля спетого в ней (для заливки по словам).
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root
    readonly property string dir: Quickshell.env("XDG_RUNTIME_DIR") + "/lyrx"

    property var song: null
    property var clock: null
    // Слежение за файлом (inotify) не годится: при запуске оболочки файлов может ещё не быть,
    // а LyrX пишет атомарно (временный файл + rename) — слежение теряет файл. Поэтому опрос раз в 1 с;
    // текст разбираем, только если он изменился.
    property string songText: ""
    property string clockText: ""
    Timer {
        interval: 1000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: { songFile.reload(); clockFile.reload(); }
    }
    FileView {
        id: songFile
        path: root.dir + "/song.json"
        onLoaded: {
            const t = text();
            if (t === root.songText) return;
            root.songText = t;
            try { root.song = JSON.parse(t); } catch (e) { root.song = null; }
        }
        onLoadFailed: { root.songText = ""; root.song = null; }
    }
    FileView {
        id: clockFile
        path: root.dir + "/clock.json"
        onLoaded: {
            const t = text();
            if (t === root.clockText) return;
            root.clockText = t;
            try { root.clock = JSON.parse(t); } catch (e) { root.clock = null; }
        }
        onLoadFailed: { root.clockText = ""; root.clock = null; }
    }

    IpcHandler {
        target: "lyrx"
        /** Отладка: что видно от LyrX. */
        function debug(): string {
            return "connected=" + root.connected + " synced=" + root.synced + " playing=" + root.playing + " active=" + root.active
                + " lines=" + root.lines.length + " now=" + root.now.toFixed(1) + " index=" + root.index + " line=" + root.line;
        }
    }
    readonly property bool connected: song !== null && (song.key ?? null) !== null
    readonly property string title: song?.title ?? ""
    readonly property string artist: song?.artist ?? ""
    readonly property var lines: song?.lines ?? []
    readonly property bool synced: (song?.synced ?? false) && lines.length > 0
    readonly property bool playing: connected && (clock?.playing ?? false) && (clock?.key ?? null) === song.key
    /** Есть что показать в острове. */
    /** LyrX пишет clock раз в 5 с, пока играет: дольше 15 с тишины — время уже неверное, не показываем. */
    property bool fresh: false
    readonly property bool active: synced && playing && fresh

    /** Текущее время трека, с (пересчитывается таймером, пока играет). */
    property real now: 0
    function tick() {
        if (!clock) return;
        fresh = !clock.playing || (Date.now() / 1000 - (clock.at ?? 0)) < 15;
        const k = clock.playing ? (Date.now() / 1000 - (clock.at ?? 0)) * (clock.rate ?? 1) : 0;
        now = (clock.t ?? 0) + Math.max(0, k);
        update();
    }
    Timer { interval: 80; repeat: true; running: root.synced && root.playing && Settings.islandLyrics; onTriggered: root.tick() }
    onClockChanged: tick()
    onSongChanged: { index = -1; tick(); }

    property int index: -1
    /** Текст текущей строки ("" — пауза/проигрыш). */
    property string line: ""
    /** Доля спетого в строке, 0…1. */
    property real progress: 0
    function update() {
        const L = lines;
        let i = -1;
        for (let j = 0; j < L.length; j++) {
            if (L[j].s === null || L[j].s === undefined) continue;
            if (L[j].s <= now + 0.05) i = j; else break;
        }
        if (i >= 0 && L[i].e !== null && L[i].e !== undefined && now > L[i].e + 1.5 && (i + 1 >= L.length || L[i + 1].s > now + 1.5)) i = -1;
        if (i !== index) index = i;
        const l = i >= 0 ? L[i] : null;
        const txt = !l || l.pause ? "" : ((Settings.lyricsTranslation && l.tr) ? l.tr : (l.text || ""));
        if (txt !== line) line = txt;
        progress = l ? fill(l) : 0;
    }
    function fill(l) {
        if (l.w && l.w.length) {
            let total = 0, done = 0;
            for (const w of l.w) {
                const n = String(w[2]).length;
                total += n;
                if (now >= w[1]) done += n;
                else if (now > w[0]) done += n * (now - w[0]) / Math.max(0.01, w[1] - w[0]);
            }
            return total > 0 ? done / total : 0;
        }
        const e = l.e ?? (l.s + 4);
        return Math.max(0, Math.min(1, (now - l.s) / Math.max(0.3, e - l.s)));
    }
}
