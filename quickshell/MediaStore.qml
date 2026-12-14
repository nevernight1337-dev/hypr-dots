// Что сейчас играет (MPRIS): выбранный плеер, его цвет по обложке и уровень звука для эквалайзера.
pragma Singleton
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // Plasma Browser Integration дублирует плеер браузера — берём его, только если других нет.
    readonly property var players: {
        const all = Mpris.players.values.filter(p => p.trackTitle);
        const own = all.filter(p => !(p.dbusName || "").includes("plasma-browser-integration"));
        return own.length ? own : all;
    }
    /** Играющий плеер, а если ничего не играет — последний игравший. */
    property var player: null
    function pick() {
        const playing = players.find(p => p.isPlaying);
        if (playing) player = playing;
        else if (!player || players.indexOf(player) < 0) player = players[0] ?? null;
    }
    onPlayersChanged: pick()
    Instantiator {
        model: Mpris.players
        delegate: Connections {
            required property var modelData
            target: modelData
            function onIsPlayingChanged() { root.pick(); }
        }
    }

    readonly property bool active: player !== null && (player.trackTitle ?? "") !== ""
    readonly property bool playing: !!(active && player.isPlaying)
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    readonly property string art: player?.trackArtUrl ?? ""

    /** Сменился трек (не пауза): название + исполнитель. */
    signal newTrack()
    property string lastKey: ""
    property bool ready: false
    Timer { running: true; interval: 3000; onTriggered: root.ready = true }
    readonly property string key: title + "\u0001" + artist
    onKeyChanged: {
        if (!title || key === lastKey) return;
        lastKey = key;
        if (ready && playing) newTrack();
    }

    // Цвет обложки — для эквалайзера и подсветки (как у Apple).
    // ColorQuantizer (и Image в части мест) не читает http: — а LyrX и браузеры отдают обложку
    // с локального веб-сервера. Такую обложку скачиваем в кэш и дальше берём файл.
    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/quickshell/art"
    property string artFile: ""
    readonly property bool remote: art.startsWith("http") || art.startsWith("data:")
    readonly property string artLocal: remote ? artFile : art
    onArtChanged: fetchArt()
    Component.onCompleted: fetchArt()
    function fetchArt() {
        artFile = "";
        if (!remote) return;
        const f = cacheDir + "/" + Qt.md5(art) + ".img";
        fetch.target = f;
        // http(s) — скачать; data: (Telegram и др.) — раскодировать base64.
        fetch.command = ["sh", "-c", 'mkdir -p "$1"; if [ ! -s "$2" ]; then case "$3" in data:*) printf %s "$3" | sed "s/^data:[^,]*,//" | base64 -d > "$2" ;; *) curl -sf -m 6 -o "$2" "$3" ;; esac; fi; find "$1" -type f -mmin +1440 -delete 2>/dev/null; [ -s "$2" ]',
                         "sh", cacheDir, f, art];
        fetch.running = true;
    }
    Process {
        id: fetch
        property string target: ""
        onExited: code => { if (code === 0) root.artFile = "file://" + target; }
    }

    ColorQuantizer {
        id: quant
        source: root.artLocal
        depth: 2
        rescaleSize: 48
    }
    readonly property color tone: {
        let best = Qt.rgba(1, 0.62, 0.35, 1), score = -1;
        for (const c of quant.colors) {
            const mx = Math.max(c.r, c.g, c.b), mn = Math.min(c.r, c.g, c.b);
            const s = (mx - mn) * (0.4 + mx);           // насыщенные и светлые — лучше
            if (s > score) { score = s; best = c; }
        }
        return Qt.hsla(best.hslHue < 0 ? 0 : best.hslHue, Math.max(0.45, best.hslSaturation), Math.max(0.62, best.hslLightness), 1);
    }
    /** Есть ли цвет обложки (иначе tone — запасной оранжевый). */
    readonly property bool toned: quant.colors.length > 0
    /** Глубокий тон обложки — подложка карточки плеера. */
    readonly property color toneDeep: Qt.hsla(tone.hslHue, Math.min(0.75, tone.hslSaturation), 0.22, 1)

    IpcHandler {
        target: "media"
        /** Отладка: откуда берётся цвет обложки. */
        function debug(): string { return "art=" + root.art.slice(0, 60) + " local=" + root.artLocal + " colors=" + quant.colors.length + " toned=" + root.toned + " tone=" + root.tone; }
    }

    // Уровень звука на выходе — пока играет музыка.
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    PwNodePeakMonitor {
        id: peakMon
        node: Pipewire.defaultAudioSink
        enabled: root.playing
    }
    readonly property real level: playing ? (Math.min(1, peakMon.peak || 0) || 0) : 0
}
