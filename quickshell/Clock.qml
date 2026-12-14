// Часы: «чт 11 дек. 14:05», а пока идёт таймер — ещё и его остаток (оранжевым, как в iOS).
import Quickshell
import QtQuick

Row {
    spacing: 10
    SystemClock { id: clock; precision: Settings.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }
    Text {
        text: Tr.locale.toString(clock.date, Settings.clockSeconds ? "ddd d MMM  HH:mm:ss" : "ddd d MMM  HH:mm")
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.weight: Font.Medium
        font.features: { "tnum": 1 }
    }
    Text {
        visible: TimerStore.active
        text: (TimerStore.running ? "◷ " : "❙❙ ") + TimerStore.fmt(TimerStore.remaining)
        color: "#ff9f0a"
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.weight: Font.DemiBold
        font.features: { "tnum": 1 }
    }
}
