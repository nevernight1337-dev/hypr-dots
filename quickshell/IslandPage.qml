// Настройки → Остров: что показывает верхний остров и как выглядит плеер.
import Quickshell
import QtQuick
import "glass"

Flickable {
    id: root
    property Item backdrop: null
    contentHeight: col.implicitHeight + 20
    clip: true
    boundsBehavior: Flickable.StopAtBounds

    component Hint: Text {
        color: Theme.textDim; font.family: Theme.font; font.pixelSize: 12
        wrapMode: Text.WordWrap
    }
    // Строка: подпись, пояснение и переключатель справа.
    component Toggle: Item {
        id: t
        property string label: ""
        property string hint: ""
        property bool checked: false
        property Item glass: null
        signal toggled(bool v)
        width: parent ? parent.width : 400
        height: Math.max(sw.height, txt.implicitHeight)
        Column {
            id: txt
            anchors.left: parent.left
            anchors.right: sw.left
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text { text: t.label; color: Theme.text; font.family: Theme.font; font.pixelSize: 14 }
            Hint { visible: t.hint !== ""; width: parent.width; text: t.hint }
        }
        GlassSwitch {
            id: sw
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            backdrop: t.glass
            checked: t.checked
            onToggled: v => t.toggled(v)
        }
    }
    component Card: GlassCard {
        id: cardRoot
        backdrop: root.backdrop
        width: col.width
        height: inner.implicitHeight + 2 * padding
        radius: 22
        shadow: false
        default property alias rows: inner.data
        property string title: ""
        Column {
            id: inner
            width: parent.width
            spacing: 14
            Text { text: cardRoot.title; color: Theme.text; font.family: Theme.font; font.pixelSize: 16; font.weight: Font.DemiBold }
        }
    }

    Column {
        id: col
        width: root.width
        spacing: 22

        Text {
            text: Tr.tr("Остров")
            color: Theme.text
            font.family: "SF Pro Display"; font.pixelSize: 28; font.weight: Font.Bold
            topPadding: 8
        }

        Card {
            id: cCenter
            title: Tr.tr("Средняя панель (Super+N)")
            Toggle {
                glass: cCenter.surface
                label: Tr.tr("Плеер")
                hint: Tr.tr("Что играет: обложка, прогресс, кнопки.")
                checked: Settings.centerMedia
                onToggled: v => Settings.centerMedia = v
            }
            Toggle {
                glass: cCenter.surface
                label: Tr.tr("Полка")
                hint: Tr.tr("Файлы, картинки и ссылки с сайтов, текст — перетащите на остров; окно — Super+D. Потом щелчок открывает (окно возвращает), а предмет можно утащить в программу.")
                checked: Settings.centerShelf
                onToggled: v => Settings.centerShelf = v
            }
            Toggle {
                glass: cCenter.surface
                label: Tr.tr("Подсказка при перетаскивании")
                hint: Tr.tr("Поднесли что-то к острову — он раскрывается плашкой «Отпустите — положу на полку».")
                checked: Settings.shelfDropOpen
                onToggled: v => Settings.shelfDropOpen = v
            }
            Toggle {
                glass: cCenter.surface
                label: Tr.tr("Таймер")
                hint: Tr.tr("Запущенный таймер виден всегда.")
                checked: Settings.centerTimer
                onToggled: v => Settings.centerTimer = v
            }
            Toggle {
                glass: cCenter.surface
                label: Tr.tr("Календарь раскрыт")
                hint: Tr.tr("Иначе — по щелчку на дату.")
                checked: Settings.centerCalendar
                onToggled: v => Settings.centerCalendar = v
            }
            Toggle {
                glass: cCenter.surface
                label: Tr.tr("Уведомления")
                checked: Settings.centerNotifs
                onToggled: v => Settings.centerNotifs = v
            }
            Row {
                visible: Settings.centerNotifs
                spacing: 14
                Text { text: Tr.tr("Сколько показывать"); color: Theme.text; font.family: Theme.font; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
                GlassTabs {
                    backdrop: cCenter.surface
                    model: ["5", "10", "20"]
                    currentIndex: [5, 10, 20].indexOf(Settings.centerNotifMax) < 0 ? 1 : [5, 10, 20].indexOf(Settings.centerNotifMax)
                    onActivated: i => Settings.centerNotifMax = [5, 10, 20][i]
                }
            }
        }

        Card {
            id: cPlayer
            title: Tr.tr("Плеер")
            Toggle {
                glass: cPlayer.surface
                label: Tr.tr("В цвет обложки")
                hint: Tr.tr("Карточка плеера, кнопка, полоска и эквалайзер берут цвет обложки трека.")
                checked: Settings.mediaTint
                onToggled: v => Settings.mediaTint = v
            }
            Toggle {
                glass: cPlayer.surface
                label: Tr.tr("Эквалайзер в острове")
                hint: Tr.tr("Столбики рядом с часами, пока играет музыка.")
                checked: Settings.pillWaveform
                onToggled: v => Settings.pillWaveform = v
            }
            Toggle {
                glass: cPlayer.surface
                label: Tr.tr("Новый трек")
                hint: Tr.tr("На 4 секунды вместо часов — обложка и название, затем остров сжимается обратно.")
                checked: Settings.trackFlash
                onToggled: v => Settings.trackFlash = v
            }
        }

        Card {
            id: cLyrx
            title: "LyrX"
            Toggle {
                glass: cLyrx.surface
                label: Tr.tr("Строка песни")
                hint: Tr.tr("Пока играет LyrX, в острове идёт текущая строка текста.")
                checked: Settings.islandLyrics
                onToggled: v => Settings.islandLyrics = v
            }
            Toggle {
                glass: cLyrx.surface
                label: Tr.tr("Перевод")
                hint: Tr.tr("Показывать перевод строки, если он есть в LyrX.")
                checked: Settings.lyricsTranslation
                onToggled: v => Settings.lyricsTranslation = v
            }
            Hint {
                width: parent.width
                text: LyrxStore.connected ? Tr.tr("LyrX подключён: ") + (LyrxStore.title || Tr.tr("трек без названия"))
                    : Tr.tr("LyrX не отвечает: он не запущен или ещё без поддержки оболочки.")
            }
        }

        Card {
            id: cOther
            title: Tr.tr("Часы и уведомления")
            Toggle {
                glass: cOther.surface
                label: Tr.tr("Секунды")
                checked: Settings.clockSeconds
                onToggled: v => Settings.clockSeconds = v
            }
            Toggle {
                glass: cOther.surface
                label: Tr.tr("Волна при уведомлении")
                hint: Tr.tr("Пространство под оболочкой на миг стягивается к острову.")
                checked: Settings.notifWave
                onToggled: v => Settings.notifWave = v
            }
        }
    }
}
