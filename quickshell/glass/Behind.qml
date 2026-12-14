// Копия того, что лежит за элементом (кусок другого Item), — для «дна» контролов:
// линза переключателя или слайдера преломляет не пустоту, а карточку/обои под собой.
// Кладётся первым ребёнком в слой, который преломляет GlassSurface.
//
//   Behind { source: card.surface; anchors.fill: parent }
import QtQuick

ShaderEffectSource {
    id: b
    property Item source: null
    /** Следить за положением каждый кадр (если двигаются родители). */
    property bool follow: false
    sourceItem: source
    visible: source !== null
    hideSource: false
    live: true
    smooth: true
    property point at: Qt.point(0, 0)
    sourceRect: Qt.rect(at.x, at.y, width, height)
    function update() {
        if (!source) return;
        const p = mapToItem(source, 0, 0);
        if (p.x !== at.x || p.y !== at.y) at = Qt.point(p.x, p.y);
    }
    onSourceChanged: update()
    onXChanged: update()
    onYChanged: update()
    Component.onCompleted: Qt.callLater(update)
    // Раскладка (Column, Row) двигает предков уже после создания — пару кадров проверяем сами.
    Timer { interval: 50; repeat: true; running: b.source !== null; property int n: 0
            onTriggered: { b.update(); if (++n > 10 && !b.follow) stop(); } }
    FrameAnimation { running: b.follow && b.visible; onTriggered: b.update() }
}
