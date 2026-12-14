// Стеклянная поверхность — ядро библиотеки. Рисует одно «стекло» (тело с тенью) шейдером
// shaders/glass.frag: преломление того, что под ним, матовость, блики, отражение соседей.
// Параметры и формулы — из glass-layer.tsx / engine.ts проекта liquid-glass
// (MIT © 2026 Bilal Abdullah Gürşen, https://github.com/bilalgursen/liquid-glass).
//
// Размер элемента — это тело стекла. Холст шейдера шире: вокруг место для тени и «набухания».
//
// ВАЖНО: backdrop — то, что лежит ПОД стеклом (обои, фон окна, страница). Само стекло
// не должно находиться внутри backdrop, иначе оно будет пытаться преломить само себя.
//
//   GlassSurface {
//       backdrop: page            // слой под стеклом
//       width: 160; height: 48
//       press: pressSpring.value  // 0…1 — нажатие (набухание, тень, глубина)
//   }
import QtQuick
import QtQuick.Window
import Quickshell

Item {
    id: root

    // ---------------------------------------------------------------- что и как рисуем
    property Item backdrop: null
    /** clear — прозрачное стекло, преломляет backdrop; tinted — стекло своего цвета. */
    property string material: "clear"
    /** Как гнётся край: edge (по краю, как кнопки), radial (к центру, как карточки), bezel (линза Glisse). */
    property string bendMode: "edge"
    /** Тёмная тема: тёмный тон стекла, белая линия по краю. */
    property bool dark: GlassStyle.dark
    /** Радиус углов; ≥ height/2 — «пилюля». */
    property real radius: height / 2
    /** Матовость прозрачного стекла: сколько его цвета поверх (0 — совсем прозрачное). */
    property real tint: 0.6
    /** Размытие того, что видно сквозь стекло, px (как CSS blur()). */
    property real blur: 0
    /** Цвет стекла: тон матового прозрачного или цвет tinted. */
    property color tintColor: dark ? "#282828" : "#ffffff"
    /** Цвет страницы под стеклом (где backdrop пуст). */
    property color surfaceColor: dark ? "#1c1c1e" : "#f2f2f7"

    // ---------------------------------------------------------------- состояние (обычно — пружины)
    /** Нажатие 0…1 (немного выходит за пределы на отскоке). */
    property real press: 0
    /** Набухание при наведении по ширине и высоте (пружины hoverX / hoverY). */
    property real hoverX: 0
    property real hoverY: 0
    /** false — стекло не набухает (карточки, панели). */
    property bool swell: true
    /** Свет нажатия (GLOW): точка от центра тела, px; сила; насколько разошёлся (0…1). */
    property point glowAt: Qt.point(0, 0)
    property real glow: 0
    property real glowSpread: 0
    /** Белый свет под пальцем (LIGHT): точка от центра тела, px; 0…1. */
    property point shineAt: Qt.point(0, 0)
    property real shine: 0
    /** Блик по краю тянется к курсору: насколько (0…1) и где курсор (координаты элемента). */
    property real lightMix: 0
    property point cursor: Qt.point(width / 2, -1000)
    /** Отделяющаяся капля: центр по x от центра тела, радиус, мягкость перемычки (px). */
    property real dropX: 0
    property real dropR: 0
    property real dropK: 0
    /** Сдвиг тела по x (тело отступает, пока капля отделяется), px. */
    property real bodyX: 0

    // ---------------------------------------------------------------- тонкая настройка (GlassOptics)
    property real light: 1           // сила света: блики, внутренняя тень, каустика (0…3)
    property real rim: 1
    /** 0 — жидкое стекло, 1 — классическое размытие (по умолчанию — общий GlassStyle). */
    property real classic: GlassStyle.classic
    property real classicBlur: GlassStyle.classicBlur
    /** true — стекло под окном рисует плагин Hyprland; здесь только тонировка, кант и блики. */
    // Только в окнах-слоях со стеклом плагина (есть glassNs); окно настроек и прочие — своё стекло.
    property bool compositor: GlassStyle.compositor && layerNs !== ""
    readonly property real liquid: 1 - Math.max(0, Math.min(1, classic))
    property real rimWidth: 1
    property real fresnel: 1
    property real inner: 1
    property real reflection: 1
    property real caustic: 1
    property real mirror: 1          // отражение соседей на крае (только прозрачное)
    property real bendCurve: 1.6
    property real bendDepth: 1
    property real saturation: 1
    property real frostEdge: 1
    property real refraction: 1
    property real dispersion: 0.12
    property real magnify: 0
    property real clearBlur: 0.35
    property real clearBlurEdge: 2.2
    property real frostMix: 1
    property real shadow: 1
    property real shadowSoftness: 1
    property real shadowOffset: 1
    property real bevelScale: 1
    property color borderColor: dark ? "#ffffff" : "#000000"
    property real borderAlpha: 0
    property real borderWidth: 1
    property color outlineColor: "#000000"
    property real outlineAlpha: 0
    property real outlineWidth: 1
    /** bezel: ширина фаски (доля половины меньшей стороны; <0 — авто), увеличение, блик по краю. */
    property real bezelDepth: -1
    property real bezelZoom: 1
    property real rimShine: 0

    // ---------------------------------------------------------------- вторая капля (выпадающая панель)
    /** Панель, «вытекающая» из стекла (gooey popup): включена, центр от центра тела (px), полуразмеры, радиус. */
    property bool blob: false
    property real blobX: 0
    property real blobY: 0
    property real blobHX: 0
    property real blobHY: 0
    property real blobRadius: 22
    /** Мягкость перемычки (px): чем больше, тем толще «шея»; 0.05 — почти без неё. */
    property real blobSoft: 0.05
    /** Шея собирается к точке neckX (от центра тела) на ширине neckW (px). */
    property real neckX: 0
    property real neckW: 0
    property real blobFade: 0
    property real blobFadeReach: 0.5
    /** Своё стекло у панели: матовость, размытие (px), изгиб, глубина изгиба, линия по краю, цвет, насыщенность. */
    property bool blobOwnGlass: true
    property real blobTint: 0.6
    property real blobBlur: 10
    property real blobBendCurve: 12
    property real blobBendDepth: 0.7
    property real blobBorderAlpha: 0.22
    property real blobBorderWidth: 0.6
    property color blobColor: "#000000"
    property real blobSaturation: 1.5

    // ---------------------------------------------------------------- режим линзы (Switch, Slider, Checkbox)
    /** Линза: в покое матовая «пилюля» (restFrost), при нажатии — прозрачная линза (pressedLens). */
    property bool lens: false
    property real restFrost: 1
    property real restRefraction: 6
    property real lensRefraction: 37
    /** Высота в покое (px) — от неё фаска; в покое и в нажатии разные размеры задаёт сам компонент. */
    property real restHeight: height
    /** Высота, под которую рассчитана оптика (px). 0 — текущая высота. */
    property real designHeight: 0

    // ---------------------------------------------------------------- расчёт
    readonly property real dpr: Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
    readonly property bool clear: material === "clear"
    readonly property real unit: Math.max(designHeight > 0 ? designHeight : height, 1) / 120   // px на единицу дизайна
    readonly property real pc: Math.max(0, Math.min(1, press))
    readonly property real kSwell: swell ? lerp(1, 1.08, Math.max(-0.12, Math.min(1.15, press))) : 1
    readonly property real grow: swell ? height * 0.08 : 0
    readonly property real hx: (width / 2) * kSwell + grow * hoverX
    readonly property real hy: (height / 2) * kSwell + grow * hoverY
    readonly property bool pill: radius >= height / 2 - 0.5
    readonly property real cornerPx: pill ? 999 : radius * (hy / Math.max(height / 2, 0.5))
    readonly property real bevelBase: lens ? lerp(restHeight * 0.42 / unit, 62, pc) : lerp(120 * 0.42, 62, pc)
    readonly property real bevelPx: bendMode === "bezel"
        ? (bezelDepth < 0 ? Math.min(0.3 * Math.min(width, height), 36) : bezelDepth * Math.min(width, height) / 2) : 0
    readonly property real strength: Math.max(Math.min(Math.max(light, 0), 3), 1e-4)
    readonly property bool casts: shadow > 0
    readonly property real frostAmt: lens ? restFrost * (1 - pc) : tint
    readonly property real clearAmt: lens ? 1 - frostAmt : 1
    readonly property real reached: clear ? Math.max(24, Math.min(96, height * 0.55)) : 0

    // Поля холста вокруг тела: место для набухания, тени и линзы.
    readonly property real padX: Math.ceil(Math.max(8, hx - width / 2 + 10, grow + 10,
        blob ? Math.abs(blobX) + blobHX - width / 2 + 24 : 0))
    readonly property real padTop: Math.ceil(Math.max(10, hy - height / 2 + 10, grow + 10))
    readonly property real padBottom: Math.max(casts ? Math.round(height * 0.85 + 4) : padTop,
        blob ? Math.ceil(blobY + blobHY - height / 2 + 30) : 0)

    function lerp(a, b, t) { return a + (b - a) * t; }
    function smooth(a, b, x) { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t); }
    function rgb(c) { return Qt.vector3d(c.r, c.g, c.b); }

    // Где холст лежит в координатах backdrop: пересчитывается при движении.
    property point canvasPos: Qt.point(0, 0)
    function updatePosition() {
        if (root.exact) {
            // Где стекло в окне и насколько его уменьшили предки (scale): плагину нужен размер на экране.
            const a = fx.mapToItem(null, 0, 0), b = fx.mapToItem(null, fx.width, fx.height);
            const r = Qt.rect(a.x, a.y, b.x - a.x, b.y - a.y);
            if (r.x !== sceneRect.x || r.y !== sceneRect.y || r.width !== sceneRect.width || r.height !== sceneRect.height) sceneRect = r;
        }
        if (!backdrop) return;
        const p = fx.mapToItem(backdrop, 0, 0);
        if (p.x !== canvasPos.x || p.y !== canvasPos.y) canvasPos = Qt.point(p.x, p.y);
    }
    /** true — следить за положением каждый кадр (стекло ездит, родители анимируются). */
    property bool follow: false
    /** Прямоугольник fx в координатах окна (для плагина). */
    property rect sceneRect: Qt.rect(0, 0, 0, 0)
    onXChanged: updatePosition()
    onYChanged: updatePosition()
    onWidthChanged: updatePosition()
    onHeightChanged: updatePosition()
    onBackdropChanged: updatePosition()
    // id — по общему флагу: окно (и с ним layerNs) при создании ещё может быть неизвестно.
    Component.onCompleted: { if (GlassStyle.compositor) glassId = GlassStyle.newId(); updatePosition(); }
    Component.onDestruction: if (glassId > 0) GlassStyle.put(glassId, "")
    FrameAnimation { running: root.follow && root.visible; onTriggered: root.updatePosition() }
    // Стекло рисует плагин: где оно, сверяем на каждом кадре, который окно и так рисует
    // (сдвинулся любой предок — например, раскрывается остров с кнопками). Лишних кадров нет.
    Connections {
        target: root.exact && root.visible ? root.Window.window : null
        ignoreUnknownSignals: true
        function onAfterAnimating() { root.updatePosition(); GlassStyle.flushStream(); }
    }
    // Родитель сдвинулся (якоря, Row/Column) — стекло сдвинулось вместе с ним.
    Connections {
        target: root.parent
        ignoreUnknownSignals: true
        function onXChanged() { root.updatePosition() }
        function onYChanged() { root.updatePosition() }
    }
    // Раскладка окна устаканивается после создания: первые полсекунды сверяемся сами.
    Timer {
        interval: 50; repeat: true; running: root.backdrop !== null || root.exact
        property int n: 0
        onTriggered: { root.updatePosition(); if (++n > 10) stop(); }
    }

    ShaderEffectSource {
        id: back
        visible: false
        sourceItem: root.compositor ? null : root.backdrop
        hideSource: false
        live: true
        mipmap: true
        smooth: true
        sourceRect: Qt.rect(root.canvasPos.x, root.canvasPos.y, fx.width, fx.height)
        textureSize: Qt.size(Math.ceil(fx.width * root.dpr), Math.ceil(fx.height * root.dpr))
    }

    ShaderEffect {
        id: fx
        x: -root.padX
        y: -root.padTop
        width: root.width + 2 * root.padX
        height: root.height + root.padTop + root.padBottom
        onXChanged: root.updatePosition()
        onYChanged: root.updatePosition()
        fragmentShader: Qt.resolvedUrl("shaders/glass.frag.qsb")
        blending: true
        visible: !root.compositor

        readonly property real u: root.unit
        readonly property real band: !root.clear ? 0
            : root.bendMode === "bezel" ? root.bevelPx / u
            : root.pill ? 0 : root.bevelBase * 0.35 * Math.max(0.05, root.bendDepth)
        readonly property real r: Math.max(0, Math.min(root.cornerPx, root.hx - 0.5, root.hy - 0.5) / u)
        readonly property real fieldR: Math.min(Math.max(r, band), Math.max(0, (Math.min(root.hx, root.hy) - 0.5) / u))
        readonly property real outlined: root.outlineAlpha > 0 ? Math.max(0, root.outlineWidth) : 0
        readonly property real mirrorK: (root.clear ? 1 : 0) * root.mirror * root.liquid
        readonly property real deep: 0.58 * Math.max(1, Math.min(root.hx, root.hy, root.reached > 0 ? root.reached : 1e9)) / u
        readonly property real pageL: 0.2126 * root.surfaceColor.r + 0.7152 * root.surfaceColor.g + 0.0722 * root.surfaceColor.b
        readonly property real lightSpan: Math.max(36, Math.min(180, 0.9 * 2 * Math.max(root.hx, root.hy)))
        readonly property real aim: root.lightMix > 0
            ? Math.atan2(root.cursor.y - root.height / 2, root.cursor.x - root.width / 2) : -Math.PI / 2

        // текстуры
        property var uBack: back
        property var uAround: back

        // геометрия
        property size uSize: Qt.size(width * root.dpr, height * root.dpr)
        property point uCenter: Qt.point((root.padX + root.width / 2) / u, (root.padTop + root.height / 2) / u)
        property point uHalf: Qt.point(Math.max(root.hx / u, 0.5), Math.max(root.hy / u, 0.5))
        property real uUnit: u * root.dpr
        property real uDevicePx: 1 / (u * root.dpr)
        property real uCssPx: 1 / u
        property real uRadius: r
        property real uBand: band
        property real uFieldRadius: fieldR
        property vector4d uCorners: Qt.vector4d(r, r, r, r)
        property vector4d uFieldCorners: Qt.vector4d(fieldR, fieldR, fieldR, fieldR)
        property real uBodyX: root.bodyX / u
        property vector3d uDrop: Qt.vector3d(root.dropX / u, root.dropR / u, root.dropK / u)
        property vector4d uDrop0: Qt.vector4d(0, 0, 0, 0)
        property vector4d uDrop1: Qt.vector4d(0, 0, 0, 0)
        property vector4d uDrop2: Qt.vector4d(0, 0, 0, 0)
        property vector4d uDrop3: Qt.vector4d(0, 0, 0, 0)
        property real uDropCount: 0
        readonly property bool hasBlob: root.blob && root.blobHX > 0.5 && root.blobHY > 0.5
        property vector4d uBlob: hasBlob ? Qt.vector4d(root.blobX / u, root.blobY / u, root.blobHX / u, root.blobHY / u) : Qt.vector4d(0, 0, 0, 0)
        property point uBlobShape: hasBlob ? Qt.point(Math.min(root.blobRadius, root.blobHX, root.blobHY) / u, Math.max(0.05, root.blobSoft) / u) : Qt.point(0, 0)
        property point uBlobNeck: hasBlob && root.neckW > 0 ? Qt.point(root.neckX / u, root.neckW / u) : Qt.point(0, 0)
        property point uBlobFade: Qt.point(root.blobFade, root.blobFadeReach)
        property vector4d uBlobMat: Qt.vector4d(Math.max(0, Math.min(1, root.blobTint)), Math.max(0, root.blobBlur) / u,
            Math.max(0.05, root.blobBendCurve), 0.35 * Math.max(0.05, root.blobBendDepth))
        property vector4d uBlobLine: Qt.vector4d(Math.max(0, root.blobBorderWidth) / u, Math.max(0, Math.min(1, root.blobBorderAlpha)),
            hasBlob && root.blobOwnGlass ? 1 : 0, 1)
        property vector4d uBlobLook: root.blobOwnGlass
            ? Qt.vector4d(root.blobColor.r, root.blobColor.g, root.blobColor.b, Math.max(0, root.blobSaturation))
            : Qt.vector4d(root.tintColor.r, root.tintColor.g, root.tintColor.b, Math.max(0, root.saturation))

        // свет и тень
        property real uBevel: Math.max(2, (root.pill ? root.bevelBase : Math.min(root.bevelBase, (r) * 1.2)) * Math.max(0.05, root.bevelScale))
        property real uRim: 0.55 * root.strength * root.rim * root.lerp(0.22, 1, root.liquid) * (root.lens ? root.lerp(0.04, 1, root.clearAmt) : 1)
        property real uCaustic: 0.08 * root.strength * root.caustic * root.clearAmt * root.liquid
        property real uInner: 0.1 * root.strength * root.inner * root.clearAmt * root.liquid
        property real uTopRefl: 0.3 * root.strength * root.reflection * root.clearAmt * root.lerp(0.25, 1, root.liquid)
        property real uTopBase: 0.02 * root.strength * root.reflection
        property real uRimWidth: Math.max(0.05, root.rimWidth)
        property real uFresnel: 0.02 * root.fresnel
        property real uShadow: 0.12 * root.lerp(0.55, 1, root.pc) * Math.max(0, root.shadow) * root.clearAmt
        property real uShadowSoft: 34 * root.lerp(0.6, 1, root.pc) * Math.max(0.05, root.shadowSoftness)
        property real uShadowOffset: 22 * root.lerp(0.5, 1, root.pc) * Math.max(0, root.shadowOffset)
        property real uShadowFlush: 0
        property point uLightDir: Qt.point(Math.cos(aim), Math.sin(aim))
        property real uLightMix: root.lightMix
        property vector4d uGlow: Qt.vector4d(root.glowAt.x / u, root.glowAt.y / u,
            root.height * (1.65 + 3 * Math.max(0, Math.min(1, root.glowSpread))) / u, Math.max(0, root.glow) * 3.55)
        property point uGlowHalo: Qt.point(0, 0)
        property real uGlowBlob: 1
        property vector4d uLight: root.shine > 0
            ? Qt.vector4d(root.shineAt.x / u, root.shineAt.y / u, lightSpan / u,
                          Math.min(1, root.shine) * root.lerp(0.16, 0.3, root.smooth(0.25, 0.6, pageL)))
            : Qt.vector4d(0, 0, 1, 0)

        // цвета и линии
        property vector3d uSurface: root.rgb(root.surfaceColor)
        property vector3d uColor: root.rgb(root.tintColor)
        property real uEdgeClear: 0.2
        property vector3d uBorder: root.rgb(root.borderColor)
        property real uBorderWidth: (Math.max(0, root.borderWidth) + outlined) / u
        property real uBorderAlpha: Math.max(0, Math.min(1, root.borderAlpha))
        property vector4d uOutline: Qt.vector4d(root.outlineColor.r, root.outlineColor.g, root.outlineColor.b, outlined > 0 ? root.outlineAlpha : 0)
        property real uOutlineWidth: outlined / u

        // преломление
        property real uTextured: root.clear ? 1 : 0
        property real uRefract: root.liquid * (root.lens
            ? root.lerp(root.restRefraction, root.lensRefraction, root.pc) * root.lerp(0.06, 1, root.clearAmt)
            : root.lerp(44, 37, root.pc) * Math.max(0, root.refraction))
        property real uMag: Math.max(0, root.magnify)
        property real uDisp: Math.max(0, root.dispersion) * root.clearAmt * root.liquid
        property real uBlurCenter: root.lens ? root.lerp(root.clearBlur, 4, root.frostAmt) : Math.max(0, root.clearBlur)
        property real uBlurEdge: root.lens ? root.lerp(root.clearBlurEdge, 4, root.frostAmt) : Math.max(0, root.clearBlurEdge)
        property real uBlurShift: Math.log(Math.max(u * root.dpr / 2.27, 1e-3)) / Math.LN2
        property real uFrost: Math.max(0, Math.min(1, root.frostAmt))
        property real uFrostBlur: root.lerp(Math.max(0, root.blur), Math.max(root.blur, root.classicBlur), 1 - root.liquid) / u
        property real uFrostMix: root.lerp(1, Math.max(0, Math.min(1, root.frostMix)), root.liquid)
        property real uFrostEdge: Math.max(0.05, root.frostEdge)
        property real uSaturation: root.lerp(1.8, Math.max(0, root.saturation), root.liquid)
        property real uBendCurve: Math.max(0.05, root.bendCurve)
        property real uEdgeBand: 0.35 * Math.max(0.05, root.bendDepth)
        property real uBackSkip: 0
        property point uRadial: root.bendMode === "radial" && root.Window.window
            ? Qt.point(0.065 * (root.refraction * root.liquid) * root.Window.width / u, 0.065 * (root.refraction * root.liquid) * root.Window.height / u)
            : Qt.point(0, 0)
        property vector4d uBezel: root.bendMode === "bezel"
            ? Qt.vector4d(root.bevelPx / u, (root.refraction * root.liquid) * 0.5 * root.bevelPx / u, Math.max(0.25, Math.min(8, root.bezelZoom)), 0.2 * Math.max(0, root.dispersion))
            : Qt.vector4d(0, 0, 1, 0)
        property real uBezelShine: root.bendMode === "bezel" ? Math.max(0, Math.min(1, root.rimShine)) : 0

        // отражение окружения на крае (MIRROR)
        property vector4d uAroundBox: Qt.vector4d(0, 0, width / u, height / u)
        property real uAroundScale: u * root.dpr
        property real uReach: root.reached / u
        property vector4d uMirror: Qt.vector4d(1 * mirrorK, 0.7 * mirrorK, deep, 0.65)
        property real uSoft: root.reached / u
        property vector4d uSeen: Qt.vector4d(0.25, 0.35, 0.4, 1.8)
        property point uBounce: Qt.point(0.6, root.clear ? 1 : 0)
        property real uFall: 1
        property point uUnder: Qt.point(0.08, 0.24)
    }

    // ---------------------------------------------------------------- точное стекло композитора
    // Плагин Hyprland умеет рисовать этот же шейдер (glass.frag) сам: ему уходят униформы fx,
    // где fx стоит в окне, namespace окна и монитор. Оболочка тогда не рисует ничего,
    // а вид совпадает с собственным стеклом оболочки один в один.
    /** namespace слоя окна (свойство glassNs у PanelWindow); у обычных окон его нет. */
    readonly property var qsWindow: QsWindow.window
    readonly property string layerNs: qsWindow ? (qsWindow.glassNs ?? "") : ""
    /** Плагин рисует стекло по описанию (решает GlassStyle.exact, проверяя плагин). */
    readonly property bool exact: compositor && GlassStyle.exact && layerNs !== ""
    property int glassId: 0
    readonly property string exactDesc: exact && glassId > 0 ? describe() : ""
    onExactDescChanged: if (glassId > 0) GlassStyle.put(glassId, exactDesc)
    onExactChanged: updatePosition()

    function num(v) { return String(Math.round(v * 10000) / 10000); }
    // Строка для плагина: ns монитор x y w h dpr прозрачность глубина имя=числа … (см. GlassStyle).
    // Положение (sceneRect) обновляет updatePosition: на каждом кадре окна (см. onAfterAnimating).
    // Всё, что читается здесь, становится зависимостью привязки exactDesc: изменилось — ушло заново.
    function describe() {
        const w = root.qsWindow;
        const ns = root.layerNs;
        if (ns === "" || !root.visible || sceneRect.width < 1 || sceneRect.height < 1) return "";
        let op = 1, depth = 0;
        for (let p = fx; p; p = p.parent) { op *= p.opacity; depth++; }
        if (op <= 0.003) return "";
        const k = sceneRect.width / Math.max(1, fx.width);
        const out = [ns, w.screen ? w.screen.name : "", num(sceneRect.x), num(sceneRect.y), num(sceneRect.width), num(sceneRect.height),
                     num(root.dpr / Math.max(k, 1e-3)), num(op), depth];
        for (const key of GlassStyle.names) {
            const v = fx[key];
            if (typeof v === "number") out.push(key + "=" + num(v));
            else if (v && v.w !== undefined) out.push(key + "=" + num(v.x) + "," + num(v.y) + "," + num(v.z) + "," + num(v.w));
            else if (v && v.z !== undefined) out.push(key + "=" + num(v.x) + "," + num(v.y) + "," + num(v.z));
            else if (v && v.width !== undefined) out.push(key + "=" + num(v.width) + "," + num(v.height));
            else if (v && v.x !== undefined) out.push(key + "=" + num(v.x) + "," + num(v.y));
        }
        return out.join(" ");
    }

    // ---------------------------------------------------------------- стекло композитора
    // Плагин берёт форму стекла из альфы слоя: всё, что здесь видно (α > 0.05), он считает
    // стеклом и подкладывает под него живой размытый фон с преломлением у края. Поэтому
    // тени нет, а заливка не прозрачнее 0.12 — иначе края «дырявые».
    Item {
        id: comp
        visible: root.compositor && !root.exact
        readonly property real r: Math.max(0, Math.min(root.cornerPx, root.hx, root.hy))
        x: root.width / 2 - root.hx + root.bodyX
        y: root.height / 2 - root.hy
        width: 2 * root.hx
        height: 2 * root.hy
        readonly property real lift: Math.min(1, Math.max(0, root.glow) * 0.5 + Math.min(1, root.shine) * 0.35 + root.pc * 0.25)

        // тонировка
        Rectangle {
            anchors.fill: parent
            radius: comp.r
            color: root.tintColor
            opacity: Math.max(0.12, Math.min(0.75, 0.12 + root.frostAmt * 0.55 - root.clearAmt * 0.02))
        }
        // свет нажатия: стекло светлеет
        Rectangle {
            anchors.fill: parent
            radius: comp.r
            color: "#ffffff"
            opacity: 0.14 * comp.lift
            visible: opacity > 0.003
        }
        // блик сверху
        Rectangle {
            anchors.fill: parent
            radius: comp.r
            opacity: Math.min(1, 0.5 * root.strength * root.reflection)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, root.dark ? 0.10 : 0.22) }
                GradientStop { position: 0.45; color: Qt.rgba(1, 1, 1, 0) }
            }
        }
        // кант
        Rectangle {
            anchors.fill: parent
            radius: comp.r
            color: "transparent"
            border.width: root.borderAlpha > 0 ? Math.max(0.6, root.borderWidth) : 1
            border.color: root.borderAlpha > 0
                ? Qt.rgba(root.borderColor.r, root.borderColor.g, root.borderColor.b, root.borderAlpha)
                : Qt.rgba(1, 1, 1, (root.dark ? 0.13 : 0.3) * Math.min(2, root.rim) * (0.8 + 0.4 * root.lightMix))
        }
    }
}
