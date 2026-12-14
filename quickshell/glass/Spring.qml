// Затухающая пружина — та же формула, что stepSpring в engine.ts (liquid-glass, MIT).
//   omega — скорость (рад/с), zeta — коэффициент затухания (< 1 — с отскоком).
// Тикает только пока движется, в покое кадров не тратит.
//
//   Spring { id: press; target: mouse.pressed ? 1 : 0; omega: 16; zeta: 0.6 }
//   … press.value
import QtQuick

QtObject {
    id: s

    property real target: 0
    property real omega: 16
    property real zeta: 0.6
    property real value: 0
    property real velocity: 0
    readonly property bool moving: ticker.running

    // Готовые наборы из SPRINGS (engine.ts)
    readonly property var presets: ({
        press:      { omega: 16,    zeta: 0.6   },
        hoverX:     { omega: 17,    zeta: 0.42  },
        hoverY:     { omega: 12,    zeta: 0.34  },
        dropletOut: { omega: 5,     zeta: 0.72  },
        dropletIn:  { omega: 13,    zeta: 0.7   },
        budBody:    { omega: 9,     zeta: 0.6   },
        budOut:     { omega: 10.8,  zeta: 0.75  },
        budIn:      { omega: 31.46, zeta: 1     },
        slide:      { omega: 14,    zeta: 0.75  },
        drag:       { omega: 40,    zeta: 0.999 }
    })
    function use(name) { const p = presets[name]; if (p) { omega = p.omega; zeta = p.zeta; } }

    // Сразу в точку, без движения.
    function snap(v) {
        if (v !== undefined) target = v;
        value = target;
        velocity = 0;
        ticker.stop();
    }
    // Толчок (например, «кивок» при успехе).
    function kick(dv) { velocity += dv; ticker.start(); }

    // Начальное значение — без анимации (привязка value: target сбрасывала бы пружину).
    Component.onCompleted: { value = target; velocity = 0; }
    onTargetChanged: ticker.start()

    function step(dt) {
        const d = value - target;
        let x, v;
        if (zeta > 0.9995) {
            const b = velocity + omega * d;
            const e = Math.exp(-omega * dt);
            x = target + (d + b * dt) * e;
            v = (velocity - omega * b * dt) * e;
        } else {
            const wd = omega * Math.sqrt(1 - zeta * zeta);
            const b = (velocity + zeta * omega * d) / wd;
            const e = Math.exp(-zeta * omega * dt);
            const c = Math.cos(wd * dt), sn = Math.sin(wd * dt);
            const off = (d * c + b * sn) * e;
            x = target + off;
            v = e * wd * (b * c - d * sn) - zeta * omega * off;
        }
        // Порог масштабируется по цели, чтобы пиксельные пружины не «дрожали» на хвосте.
        const scale = Math.max(1, Math.abs(target));
        if (Math.abs(x - target) < 5e-4 * scale && Math.abs(v) < 0.005 * scale) {
            value = target;
            velocity = 0;
            return false;
        }
        value = x;
        velocity = v;
        return true;
    }

    property FrameAnimation ticker: FrameAnimation {
        running: false
        onTriggered: if (!s.step(Math.min(frameTime, 1 / 30))) stop()
    }
}
