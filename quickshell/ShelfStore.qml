pragma Singleton
// Полка (как Yoink / Dropover на Mac). Что на ней бывает:
//   файлы и папки — ссылки на них, сами файлы не копируются;
//   картинки из браузера — скачиваются в ~/.local/share/quickshell/shelf/ (уходят с полки — удаляются);
//   ссылки и текст — открыть / скопировать щелчком, перетащить в программу;
//   окна — Super+D прячет активное окно на полку (особый стол special:shelf), щелчок возвращает его.
// Список (кроме окон) хранится в ~/.local/state/quickshell/shelf.json; окна — это просто то,
// что лежит на special:shelf, поэтому переживают и перезапуск оболочки.
//   qs ipc call shelf add /путь   ·   qs ipc call shelf stashWindow   ·   qs ipc call shelf list
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

Singleton {
    id: root
    readonly property string home: Quickshell.env("HOME")
    readonly property string store: home + "/.local/share/quickshell/shelf"
    /** [{ kind: "file"|"link"|"text", path?, url?, text?, name, dir?, owned? }] — новые сверху. */
    property var items: []
    /** Окна на полке: [{ address, title, cls }]. */
    property var windows: []
    /** Сколько картинок ещё скачивается. */
    property int busy: 0
    readonly property int count: items.length + windows.length
    readonly property int max: 30

    FileView {
        id: file
        path: root.home + "/.local/state/quickshell/shelf.json"
        blockWrites: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                root.items = (Array.isArray(d.items) ? d.items : []).map(x => Object.assign({ kind: "file" }, x));
            } catch (e) { root.items = []; }
        }
    }
    function save() { file.setText(JSON.stringify({ items: items }, null, 1)); }

    function pathOf(u) {
        let s = String(u);
        if (s.startsWith("file://")) s = decodeURIComponent(s.slice(7));
        return s;
    }
    function nameOf(p) { const s = p.replace(/\/+$/, ""); return s.slice(s.lastIndexOf("/") + 1) || s; }
    function keyOf(it) { return it.kind === "link" ? "l:" + it.url : it.kind === "text" ? "t:" + it.text : "f:" + it.path; }

    /** Положить предметы наверх; такие же, что уже лежат, поднимаются. */
    function put(list) {
        const keys = list.map(keyOf);
        items = list.concat(items.filter(x => keys.indexOf(keyOf(x)) < 0)).slice(0, max);
        save();
    }

    /** Положить файлы (пути или file:// адреса). */
    function add(list) {
        const add = [];
        for (const u of list) {
            const p = pathOf(u);
            if (p.startsWith("/")) add.push({ kind: "file", path: p, name: nameOf(p), dir: false });
        }
        if (!add.length) return;
        put(add);
        checkDirs(add.map(x => x.path));
    }

    function addLink(url, title) {
        let name = (title || "").trim();
        if (!name) { const m = String(url).match(/^\w+:\/\/([^\/?#]+)/); name = m ? m[1] : String(url); }
        put([{ kind: "link", url: String(url), name: name.slice(0, 120) }]);
    }
    function addText(t) {
        t = String(t);
        if (!t.trim()) return;
        put([{ kind: "text", text: t.slice(0, 20000), name: t.trim().split("\n")[0].slice(0, 80) }]);
    }

    /** Брошенное перетаскиванием (DropArea): файлы, картинки и ссылки из браузера, текст. */
    function addDrop(drop) {
        const urls = drop.hasUrls ? drop.urls.map(u => String(u)) : [];
        const html = drop.hasHtml ? String(drop.html) : "";
        const files = urls.filter(u => u.startsWith("file://"));
        if (files.length) { add(files); return true; }
        // Картинка: <img src> из html (у картинки-ссылки адрес в uri-list — это ссылка, а не картинка).
        const img = html.match(/<img\b[^>]*?\ssrc\s*=\s*["']([^"']+)["']/i);
        const web = urls.find(u => /^(https?|data):/.test(u));
        const imgUrl = img ? img[1].replace(/&amp;/g, "&") : (web && (/^data:image\//.test(web) || /\.(png|jpe?g|gif|webp|avif|bmp|svg)([?#]|$)/i.test(web)) ? web : "");
        if (imgUrl && /^(https?|data):/.test(imgUrl)) { fetchImage(imgUrl, web && web !== imgUrl ? web : ""); return true; }
        if (web) {
            const a = html.match(/<a\b[^>]*>([\s\S]*?)<\/a>/i);
            const title = a ? a[1].replace(/<[^>]+>/g, "").replace(/&amp;/g, "&").replace(/&quot;/g, "\"").replace(/&#39;/g, "'").replace(/&lt;/g, "<").replace(/&gt;/g, ">").trim()
                            : (drop.hasText && String(drop.text) !== web ? String(drop.text) : "");
            addLink(web, title);
            return true;
        }
        if (drop.hasText && String(drop.text).trim()) { addText(drop.text); return true; }
        return false;
    }

    // ---- картинки из браузера: скачиваем по одной
    property var queue: []
    function fetchImage(url, fallback) {
        queue = queue.concat([{ url: url, fallback: fallback }]);
        busy = queue.length;
        nextFetch();
    }
    function nextFetch() {
        if (fetcher.running || !queue.length) return;
        fetcher.job = queue[0];
        fetcher.command = [Quickshell.shellDir + "/scripts/shelf-fetch.sh", fetcher.job.url, root.store];
        fetcher.running = true;
    }
    Process {
        id: fetcher
        property var job: null
        stdout: StdioCollector { id: fetchOut }
        onExited: code => {
            const p = fetchOut.text.trim();
            if (code === 0 && p.startsWith("/")) root.put([{ kind: "file", path: p, name: root.nameOf(p), owned: true }]);
            else if (!fetcher.job.url.startsWith("data:")) root.addLink(fetcher.job.fallback || fetcher.job.url, "");
            root.queue = root.queue.slice(1);
            root.busy = root.queue.length;
            root.nextFetch();
        }
    }

    // ---- действия с предметами
    function dropOwned(it) {
        if (it.owned && it.path && it.path.startsWith(store + "/")) Quickshell.execDetached(["rm", "-f", "--", it.path]);
    }
    function removeItem(it) {
        items = items.filter(x => keyOf(x) !== keyOf(it));
        dropOwned(it);
        save();
    }
    function remove(path) { const it = items.find(x => x.path === path); if (it) removeItem(it); }
    /** Очистить: предметы убираются, окна возвращаются на текущий стол. */
    function clear() {
        for (const it of items) dropOwned(it);
        items = [];
        save();
        for (const w of windows) restoreWindow(w.address);
    }
    function activate(it) {
        if (it.kind === "link") Quickshell.execDetached(["xdg-open", it.url]);
        else if (it.kind === "text") Quickshell.execDetached(["wl-copy", "--", it.text]);
        else Quickshell.execDetached(["xdg-open", it.path]);
    }
    /** Правая кнопка: файл — показать в Dolphin, ссылку — скопировать. */
    function reveal(it) {
        if (it.path) Quickshell.execDetached(["dolphin", "--select", it.path]);
        else if (it.kind === "link") Quickshell.execDetached(["wl-copy", "--", it.url]);
    }
    function url(path) { return "file://" + encodeURI(path); }
    /** Что отдаём при перетаскивании наружу. */
    function mime(it) {
        if (it.kind === "link") return { "text/uri-list": it.url + "\r\n", "text/plain": it.url };
        if (it.kind === "text") return { "text/plain": it.text };
        return { "text/uri-list": url(it.path) + "\r\n" };
    }

    // Папка или файл — у новых узнаём у системы (иконка папки, «открыть» = открыть папку).
    function checkDirs(paths) {
        dirProc.command = ["sh", "-c", 'for p in "$@"; do [ -d "$p" ] && printf "%s\\n" "$p"; done; true', "sh"].concat(paths);
        dirProc.running = true;
    }
    Process {
        id: dirProc
        stdout: StdioCollector {
            onStreamFinished: {
                const dirs = text.split("\n").filter(x => x);
                if (!dirs.length) return;
                root.items = root.items.map(x => dirs.indexOf(x.path) >= 0 ? Object.assign({}, x, { dir: true }) : x);
                root.save();
            }
        }
    }

    // ---- окна: лежат на особом столе special:shelf
    readonly property string shelfWs: "special:shelf"
    function stashWindow(address) {
        const sel = address ? "address:" + address : "activewindow";
        Hyprland.dispatch("hl.dsp.window.move({ window = '" + sel + "', workspace = '" + shelfWs + "', follow = false })");
        refreshWindows.restart();
    }
    /** Вернуть окно на текущий стол и дать ему фокус. */
    function restoreWindow(address) {
        const ws = Hyprland.focusedWorkspace?.id ?? 1;
        Hyprland.dispatch("hl.dsp.window.move({ window = 'address:" + address + "', workspace = '" + ws + "' })");
        Hyprland.dispatch("hl.dsp.focus({ window = 'address:" + address + "' })");
        windows = windows.filter(w => w.address !== address);
        refreshWindows.restart();
    }
    Process {
        id: clients
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.windows = JSON.parse(text)
                        .filter(c => c.workspace && c.workspace.name === root.shelfWs)
                        .map(c => ({ address: c.address, title: c.title || c.class, cls: c.class || c.initialClass || "" }));
                } catch (e) {}
            }
        }
    }
    Timer { id: refreshWindows; interval: 150; onTriggered: clients.running = true }
    Component.onCompleted: clients.running = true
    Connections {
        target: Hyprland
        function onRawEvent(ev) {
            if (/^(openwindow|closewindow|movewindowv2|windowtitlev2)$/.test(ev.name)) refreshWindows.restart();
        }
    }
    function windowIcon(w) {
        const e = DesktopEntries.heuristicLookup(w.cls);
        return Quickshell.iconPath(e?.icon ?? w.cls.toLowerCase(), "application-x-executable");
    }

    /** Значок по типу (тема значков системы). */
    function icon(it) {
        if (it.kind === "link") return "text-html";
        if (it.kind === "text") return "text-x-generic";
        if (it.dir) return "folder";
        const ext = (it.name.match(/\.([^.]+)$/) || ["", ""])[1].toLowerCase();
        const m = {
            pdf: "application-pdf", txt: "text-x-generic", md: "text-markdown", json: "application-json",
            zip: "package-x-generic", "7z": "package-x-generic", rar: "package-x-generic", gz: "package-x-generic", xz: "package-x-generic", tar: "package-x-generic",
            doc: "x-office-document", docx: "x-office-document", odt: "x-office-document",
            xls: "x-office-spreadsheet", xlsx: "x-office-spreadsheet", ods: "x-office-spreadsheet",
            ppt: "x-office-presentation", pptx: "x-office-presentation", odp: "x-office-presentation",
            mp3: "audio-x-generic", flac: "audio-x-generic", ogg: "audio-x-generic", wav: "audio-x-generic", m4a: "audio-x-generic", opus: "audio-x-generic",
            mp4: "video-x-generic", mkv: "video-x-generic", webm: "video-x-generic", mov: "video-x-generic", avi: "video-x-generic",
            html: "text-html", js: "text-x-script", ts: "text-x-script", py: "text-x-python", sh: "text-x-script", qml: "text-x-script", rs: "text-x-script",
            iso: "media-optical", exe: "application-x-executable", appimage: "application-x-executable", deb: "package-x-generic"
        };
        return m[ext] || "text-x-generic";
    }
    function isImage(it) { return it.kind === "file" && !it.dir && /\.(png|jpe?g|gif|webp|bmp|svg|avif)$/i.test(it.name); }

    IpcHandler {
        target: "shelf"
        function add(path: string): void { root.add([path]); }
        /** Как будто бросили ссылку/картинку из браузера: qs ipc call shelf addUrl https://… */
        function addUrl(url: string): void { root.addDrop({ hasUrls: true, urls: [url], hasHtml: false, hasText: false }); }
        function addText(text: string): void { root.addText(text); }
        /** Убрать активное окно на полку (Super+D). */
        function stashWindow(): void { root.stashWindow(""); }
        function clear(): void { root.clear(); }
        function restoreWindow(address: string): void { root.restoreWindow(address); }
        function list(): string {
            return root.items.map(x => x.kind + "\t" + (x.path || x.url || x.name))
                .concat(root.windows.map(w => "window\t" + w.cls + "\t" + w.title)).join("\n");
        }
    }
}
