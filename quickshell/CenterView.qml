// Открытый остров (Super+N или клик по часам): дата заголовком, таймер, уведомления.
// Клик по дате — календарь месяца.
import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "glass"

ColumnLayout {
    id: root
    property Item backdrop: null
    spacing: 12

    SystemClock { id: clock; precision: SystemClock.Minutes }
    property int monthShift: 0
    readonly property date today: clock.date
    readonly property date shown: new Date(today.getFullYear(), today.getMonth() + monthShift, 1)
    readonly property var ru: Tr.locale

    /** Панель открыта (сбрасываем календарь к настройке при каждом открытии). */
    property bool open: false
    onOpenChanged: if (open) { calendarOpen = Settings.centerCalendar; monthShift = 0; }
    property bool calendarOpen: Settings.centerCalendar

    // ---- заголовок: день недели и дата (время — в часах над ним)
    Item {
        Layout.fillWidth: true
        implicitHeight: head.implicitHeight
        ColumnLayout {
            id: head
            width: parent.width
            spacing: 0
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: { const s = root.ru.standaloneDayName(root.today.getDay(), Locale.LongFormat); return s.charAt(0).toUpperCase() + s.slice(1); }
                    color: Theme.text
                    font.family: Theme.font; font.pixelSize: 26; font.weight: Font.Bold
                    Layout.fillWidth: true
                }
            }
            Text {
                text: root.ru.toString(root.today, "d MMMM yyyy") + (root.calendarOpen ? "  ▴" : "  ▾")
                color: Theme.textDim
                font.family: Theme.font; font.pixelSize: 13
            }
        }
        TapHandler { onTapped: { root.calendarOpen = !root.calendarOpen; root.monthShift = 0; } }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    // ---- что играет
    Rectangle {
        visible: MediaStore.active && Settings.centerMedia
        Layout.fillWidth: true
        implicitHeight: media.implicitHeight + 24
        radius: 16
        // В цвет обложки (Настройки → Остров), иначе нейтральная подложка.
        readonly property bool tinted: Settings.mediaTint && MediaStore.toned
        color: tinted ? Qt.rgba(MediaStore.toneDeep.r, MediaStore.toneDeep.g, MediaStore.toneDeep.b, Theme.dark ? 0.6 : 0.35) : Theme.ink(0.06)
        border.color: tinted ? Qt.rgba(MediaStore.tone.r, MediaStore.tone.g, MediaStore.tone.b, 0.35) : Theme.ink(0.08)
        Behavior on color { ColorAnimation { duration: 500 } }
        Behavior on border.color { ColorAnimation { duration: 500 } }
        MediaView {
            id: media
            x: 12; y: 12
            width: parent.width - 24
            backdrop: root.backdrop
        }
    }

    // ---- полка
    ShelfView {
        visible: Settings.centerShelf
        Layout.fillWidth: true
        backdrop: root.backdrop
    }

    // ---- таймер (запущенный виден, даже если виджет выключен)
    Rectangle {
        visible: Settings.centerTimer || TimerStore.active
        Layout.fillWidth: true
        implicitHeight: timerBox.implicitHeight + 20
        radius: 16
        color: Theme.ink(0.06)
        border.color: Theme.ink(0.08)
        ColumnLayout {
            id: timerBox
            x: 12; y: 10
            width: parent.width - 24
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: TimerStore.active ? TimerStore.fmt(TimerStore.remaining) : Tr.tr("Таймер")
                    color: TimerStore.active ? "#ff9f0a" : Theme.text
                    font.family: Theme.font
                    font.pixelSize: TimerStore.active ? 30 : 14
                    font.weight: TimerStore.active ? Font.Light : Font.DemiBold
                    font.features: { "tnum": 1 }
                    Layout.fillWidth: true
                }
                GlassButton {
                    visible: TimerStore.active
                    backdrop: root.backdrop; text: Tr.tr("+1 мин"); height: 28; fontSize: 11; tint: 0.25; pull: false
                    onClicked: TimerStore.add(60)
                }
                GlassButton {
                    visible: TimerStore.active
                    backdrop: root.backdrop; text: TimerStore.running ? Tr.tr("Пауза") : Tr.tr("Дальше"); height: 28; fontSize: 11
                    material: "tinted"; tintColor: "#ff9f0a"; tint: 0.55; pull: false
                    onClicked: TimerStore.toggle()
                }
                GlassButton {
                    visible: TimerStore.active
                    backdrop: root.backdrop; text: "✕"; height: 28; width: 28; fontSize: 12; tint: 0.25; pull: false
                    onClicked: TimerStore.reset()
                }
            }
            // Полоска прогресса, пока идёт
            Rectangle {
                visible: TimerStore.active
                Layout.fillWidth: true
                implicitHeight: 4
                radius: 2
                color: Theme.ink(0.12)
                Rectangle {
                    width: parent.width * TimerStore.progress
                    height: parent.height
                    radius: 2
                    color: "#ff9f0a"
                }
            }
            // Быстрый старт
            RowLayout {
                visible: !TimerStore.active
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [1, 5, 10, 15, 25, 60]
                    delegate: GlassButton {
                        required property int modelData
                        backdrop: root.backdrop
                        text: modelData === 60 ? Tr.tr("1 ч") : modelData + Tr.tr(" м")
                        height: 28; fontSize: 12; tint: 0.25; pull: false
                        Layout.fillWidth: true
                        onClicked: TimerStore.start(modelData * 60)
                    }
                }
            }
        }
    }

    // ---- календарь (по клику на дату)
    RowLayout {
        visible: root.calendarOpen
        Layout.fillWidth: true
        Text {
            text: { const s = root.ru.standaloneMonthName(root.shown.getMonth(), Locale.LongFormat); return s.charAt(0).toUpperCase() + s.slice(1) + " " + root.shown.getFullYear(); }
            color: Theme.text
            font.family: Theme.font; font.pixelSize: 16; font.weight: Font.Bold
            Layout.fillWidth: true
            TapHandler { onTapped: root.monthShift = 0 }
        }
        GlassButton { backdrop: root.backdrop; text: "‹"; height: 26; width: 26; fontSize: 15; tint: 0.25; pull: false; onClicked: root.monthShift-- }
        GlassButton { backdrop: root.backdrop; text: "›"; height: 26; width: 26; fontSize: 15; tint: 0.25; pull: false; onClicked: root.monthShift++ }
    }

    // ---- сетка дней
    GridLayout {
        visible: root.calendarOpen
        columns: 7
        rowSpacing: 2
        columnSpacing: 0
        Layout.fillWidth: true
        Repeater {
            model: [Tr.tr("Пн"), Tr.tr("Вт"), Tr.tr("Ср"), Tr.tr("Чт"), Tr.tr("Пт"), Tr.tr("Сб"), Tr.tr("Вс")]
            delegate: Text {
                required property string modelData
                required property int index
                text: modelData
                horizontalAlignment: Text.AlignHCenter
                color: index >= 5 ? Qt.rgba(1, 0.55, 0.5, 0.8) : Theme.textDim
                font.family: Theme.font; font.pixelSize: 11; font.weight: Font.Medium
                Layout.fillWidth: true
            }
        }
        Repeater {
            model: 42
            delegate: Item {
                required property int index
                readonly property int lead: (root.shown.getDay() + 6) % 7
                readonly property date day: new Date(root.shown.getFullYear(), root.shown.getMonth(), index - lead + 1)
                readonly property bool inMonth: day.getMonth() === root.shown.getMonth()
                readonly property bool isToday: day.toDateString() === root.today.toDateString()
                visible: index < 35 || (lead + new Date(root.shown.getFullYear(), root.shown.getMonth() + 1, 0).getDate()) > 35
                Layout.fillWidth: true
                implicitHeight: 30
                Rectangle {
                    anchors.centerIn: parent
                    width: 28; height: 28; radius: 14
                    color: Theme.accent
                    visible: parent.isToday
                }
                Text {
                    anchors.centerIn: parent
                    text: parent.day.getDate()
                    color: parent.isToday ? "white" : parent.inMonth ? Theme.text : Theme.ink(0.25)
                    font.family: Theme.font; font.pixelSize: 13
                    font.weight: parent.isToday ? Font.Bold : Font.Normal
                }
            }
        }
    }

    Rectangle { visible: Settings.centerNotifs; Layout.fillWidth: true; implicitHeight: 1; color: Theme.ink(0.1) }

    // ---- уведомления
    RowLayout {
        visible: Settings.centerNotifs
        Layout.fillWidth: true
        Text {
            text: Tr.tr("Уведомления")
            color: Theme.text
            font.family: Theme.font; font.pixelSize: 14; font.weight: Font.DemiBold
            Layout.fillWidth: true
        }
        GlassButton {
            visible: NotifStore.history.length > 0
            backdrop: root.backdrop; text: Tr.tr("Очистить"); height: 24; fontSize: 11; tint: 0.25; pull: false
            onClicked: NotifStore.clearHistory()
        }
    }
    Text {
        visible: Settings.centerNotifs && NotifStore.history.length === 0
        text: Tr.tr("Нет уведомлений")
        color: Theme.textDim
        font.family: Theme.font; font.pixelSize: 13
    }
    Repeater {
        model: Settings.centerNotifs ? NotifStore.history.slice(0, Settings.centerNotifMax) : []
        delegate: RowLayout {
            id: row
            required property var modelData
            spacing: 10
            Layout.fillWidth: true
            IconImage { source: row.modelData.icon; implicitSize: 28; Layout.alignment: Qt.AlignTop }
            ColumnLayout {
                spacing: 1
                Layout.fillWidth: true
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: row.modelData.summary
                        color: Theme.text
                        font.family: Theme.font; font.pixelSize: 13; font.weight: Font.DemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: Qt.formatTime(row.modelData.time, "HH:mm")
                        color: Theme.textDim
                        font.family: Theme.font; font.pixelSize: 11
                    }
                }
                Text {
                    visible: text !== ""
                    text: row.modelData.body
                    textFormat: Text.StyledText
                    color: Theme.ink(0.7)
                    font.family: Theme.font; font.pixelSize: 12
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    Layout.fillWidth: true
                }
            }
            TapHandler { onTapped: NotifStore.removeEntry(row.modelData) }
        }
    }
}
