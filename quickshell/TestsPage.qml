// Настройки → Тесты: вызвать эффекты оболочки руками — уведомления, волну, остров,
// всплывашки, лаунчер, таймер, снимок экрана.
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "glass"

Flickable {
    id: root
    property Item backdrop: null
    contentHeight: col.implicitHeight + 20
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    // Нажать кнопку теста из консоли (пока открыты настройки): qs ipc call tests press "Обычное"
    IpcHandler {
        target: "tests"
        function press(name: string): string {
            for (const g of root.groups) for (const it of g.items) if (it.name === name) { it.act(); return "ok"; }
            return Tr.tr("нет такого теста");
        }
    }

    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]); }
    function notify(app, icon, title, body, extra) {
        run("notify-send -a '" + app + "' -i '" + icon + "' " + (extra || "") + " '" + title + "' '" + body + "'");
    }

    readonly property var groups: [
        { title: Tr.tr("Уведомления"), items: [
            { name: Tr.tr("Обычное"), hint: Tr.tr("Остров раскрывается, по экрану идёт волна"),
              act: () => root.notify("Telegram", "telegram", Tr.tr("Аня"), Tr.tr("Привет! Это тестовое уведомление")) },
            { name: Tr.tr("С кнопками"), hint: Tr.tr("Кнопки действий под текстом"),
              act: () => root.notify("Discord", "discord", Tr.tr("Новое сообщение"), Tr.tr("Ответить сейчас?"), Tr.tr("-A reply=Ответить -A later=Позже")) },
            { name: Tr.tr("Длинное"), hint: Tr.tr("Перенос и обрезка длинного текста"),
              act: () => root.notify(Tr.tr("Почта"), "mail-unread", Tr.tr("Очень длинная тема письма, которая не помещается в одну строку"),
                                     Tr.tr("Здравствуйте! Это длинное письмо, чтобы проверить, как остров показывает несколько строк текста и где обрезает остальное.")) },
            { name: Tr.tr("Очередь из трёх"), hint: Tr.tr("Показываются по одному, друг за другом"),
              act: () => { for (let i = 1; i <= 3; i++) root.notify(Tr.tr("Тест"), "dialog-information", Tr.tr("Уведомление ") + i, Tr.tr("Номер ") + i + Tr.tr(" из 3")); } },
            { name: Tr.tr("Срочное"), hint: Tr.tr("Уровень critical"),
              act: () => root.notify(Tr.tr("Система"), "dialog-warning", Tr.tr("Мало места на диске"), Tr.tr("Осталось 2 ГБ"), "-u critical") }
        ] },
        { title: Tr.tr("Эффекты"), items: [
            { name: Tr.tr("Волна"), hint: Tr.tr("Без уведомления, по центру сверху"), act: () => root.run("qs ipc call gather play") },
            { name: Tr.tr("Остров"), hint: Tr.tr("Открыть/закрыть панель (как Super+N)"), act: () => root.run("qs ipc call island toggle") },
            { name: Tr.tr("Раскладка"), hint: Tr.tr("Всплывашка смены языка"), act: () => root.run("qs ipc call osd layout") },
            { name: Tr.tr("Громкость"), hint: Tr.tr("Всплывашка громкости"), act: () => root.run("qs ipc call osd volume") },
            { name: Tr.tr("Лаунчер"), hint: Tr.tr("Как Alt+Space"), act: () => root.run("qs ipc call launcher open") },
            { name: Tr.tr("Меню выхода"), hint: Tr.tr("Волна Sweep, без выключения"), act: () => root.run("qs ipc call power demo") }
        ] },
        { title: Tr.tr("Разное"), items: [
            { name: Tr.tr("Таймер 10 с"), hint: Tr.tr("Отсчёт у часов, потом уведомление со звуком"), act: () => TimerStore.start(10) },
            { name: Tr.tr("Звук таймера"), hint: Tr.tr("Только звук"), act: () => root.run("pw-play /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga") },
            { name: Tr.tr("Снимок области"), hint: Tr.tr("Как Super+Shift+S — экран замирает, снимок в буфер"), act: () => root.run("sleep 0.3; $HOME/.local/bin/shot") },
            { name: Tr.tr("Перезапуск оболочки"), hint: Tr.tr("Если что-то зависло"), act: () => root.run("setsid -f sh -c 'if pgrep -x qs-run >/dev/null; then pkill -KILL -x qs; pkill -KILL -x quickshell; else qs kill; sleep 1; hyprctl dispatch \"hl.dsp.exec_cmd(\\\"$HOME/.local/bin/qs-run\\\")\"; fi' >/dev/null 2>&1") }
        ] }
    ]

    Column {
        id: col
        width: root.width
        spacing: 22

        Text {
            text: Tr.tr("Тесты")
            color: Theme.text
            font.family: "SF Pro Display"; font.pixelSize: 28; font.weight: Font.Bold
            topPadding: 8
        }

        Repeater {
            model: root.groups
            delegate: GlassCard {
                id: card
                required property var modelData
                backdrop: root.backdrop
                width: col.width
                height: 50 + Math.ceil(modelData.items.length / 2) * 62
                radius: 22
                shadow: false
                Column {
                    width: parent.width
                    spacing: 12
                    Text { text: card.modelData.title; color: Theme.text; font.family: Theme.font; font.pixelSize: 16; font.weight: Font.DemiBold }
                    GridLayout {
                        width: parent.width
                        columns: 2
                        columnSpacing: 14
                        rowSpacing: 10
                        Repeater {
                            model: card.modelData.items
                            delegate: RowLayout {
                                id: item
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                spacing: 10
                                GlassButton {
                                    backdrop: card.surface
                                    text: item.modelData.name
                                    height: 32; fontSize: 13; tint: 0.3; pull: false
                                    Layout.preferredWidth: 150
                                    onClicked: item.modelData.act()
                                }
                                Text {
                                    text: item.modelData.hint
                                    color: Theme.textDim; font.family: Theme.font; font.pixelSize: 11
                                    wrapMode: Text.WordWrap
                                    Layout.fillWidth: true
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
