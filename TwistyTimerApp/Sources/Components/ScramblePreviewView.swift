import SwiftUI
import TwistyTimerCore

struct ScramblePreviewView: View {
    let visualState: PuzzleVisualState
    let colorScheme: ColorSchemeConfig

    var body: some View {
        Canvas { context, size in
            switch visualState {
            case .cube(let cube):
                drawCubeNet(context: context, size: size, state: cube)
            case .pyraminx(let pyra):
                drawPyraminx(context: context, size: size, state: pyra)
            case .skewb(let skewb):
                drawSkewb(context: context, size: size, state: skewb)
            case .megaminx(let mega):
                drawMegaminx(context: context, size: size, state: mega)
            case .square1(let sq1):
                drawSquare1(context: context, size: size, state: sq1)
            case .clock(let clock):
                drawClock(context: context, size: size, state: clock)
            }
        }
    }

    // MARK: - NxN Cube Net (4x3 grid of faces)

    private func drawCubeNet(context: GraphicsContext, size: CGSize, state: CubeNetState) {
        let gap: CGFloat = max(2, min(size.width, size.height) * 0.025)
        let faceSize = min((size.width - gap * 5) / 4, (size.height - gap * 4) / 3)
        let totalW = faceSize * 4 + gap * 3
        let totalH = faceSize * 3 + gap * 2
        let ox = (size.width - totalW) / 2
        let oy = (size.height - totalH) / 2

        let layout: [(face: Int, col: Int, row: Int)] = [
            (0, 1, 0), // U
            (1, 0, 1), // L
            (2, 1, 1), // F
            (3, 2, 1), // R
            (4, 3, 1), // B
            (5, 1, 2), // D
        ]

        let n = state.size
        let stickerGap: CGFloat = max(0.6, faceSize / CGFloat(n) * 0.08)
        let stickerSize = (faceSize - stickerGap * CGFloat(n + 1)) / CGFloat(n)
        let strokeColor = Color.black.opacity(0.65)

        for item in layout {
            let fx = ox + CGFloat(item.col) * (faceSize + gap)
            let fy = oy + CGFloat(item.row) * (faceSize + gap)
            let bg = Path(roundedRect: CGRect(x: fx, y: fy, width: faceSize, height: faceSize), cornerRadius: 2)
            context.fill(bg, with: .color(Color(hex: "222222")))

            let face = state.faces[item.face]
            for r in 0..<n {
                for c in 0..<n {
                    let sx = fx + stickerGap + CGFloat(c) * (stickerSize + stickerGap)
                    let sy = fy + stickerGap + CGFloat(r) * (stickerSize + stickerGap)
                    let rect = CGRect(x: sx, y: sy, width: stickerSize, height: stickerSize)
                    let letter = face[r * n + c]
                    let color = Color(hex: colorScheme.hex(forFaceLetter: letter))
                    let p = Path(roundedRect: rect, cornerRadius: max(0.5, stickerSize * 0.1))
                    context.fill(p, with: .color(color))
                    context.stroke(p, with: .color(strokeColor), lineWidth: 0.4)
                }
            }
        }
    }

    // MARK: - Pyraminx (4 equilateral triangles)

    private func drawPyraminx(context: GraphicsContext, size: CGSize, state: PyraminxState) {
        let gap: CGFloat = max(3, size.height * 0.04)
        let triH = min((size.height - gap * 3) / 2, (size.width - gap * 3) / 3 * sqrt(3) / 2)
        let triW = triH * 2 / sqrt(3)
        let cx = size.width / 2
        let topY = (size.height - (triH * 2 + gap)) / 2

        // Front (pointing up, centered top)
        drawPyraFace(context: context, center: CGPoint(x: cx, y: topY + triH / 2), width: triW, height: triH, inverted: false, stickers: state.faces[0])
        // Left (pointing up, bottom-left)
        drawPyraFace(context: context, center: CGPoint(x: cx - triW * 0.55 - gap / 2, y: topY + triH * 1.5 + gap), width: triW, height: triH, inverted: false, stickers: state.faces[1])
        // Right (pointing up, bottom-right)
        drawPyraFace(context: context, center: CGPoint(x: cx + triW * 0.55 + gap / 2, y: topY + triH * 1.5 + gap), width: triW, height: triH, inverted: false, stickers: state.faces[2])
        // Down (pointing down, between L and R)
        drawPyraFace(context: context, center: CGPoint(x: cx, y: topY + triH * 1.5 + gap), width: triW, height: triH, inverted: true, stickers: state.faces[3])
    }

    private func drawPyraFace(
        context: GraphicsContext,
        center: CGPoint,
        width: CGFloat,
        height: CGFloat,
        inverted: Bool,
        stickers: [Character]
    ) {
        let rows = 3
        let rh = height / CGFloat(rows)
        let rw = width / CGFloat(rows)
        var idx = 0

        for r in 0..<rows {
            let count = r * 2 + 1
            let rowY = inverted
                ? (center.y + height / 2 - CGFloat(r + 1) * rh)
                : (center.y - height / 2 + CGFloat(r) * rh)
            let rowLeft = center.x - CGFloat(r + 1) * rw / 2

            for k in 0..<count {
                let isDown = inverted ? (k % 2 == 0) : (k % 2 == 1)
                let x0 = rowLeft + CGFloat(k) * rw / 2
                let p = Path { path in
                    if !isDown {
                        path.move(to: CGPoint(x: x0 + rw / 2, y: rowY))
                        path.addLine(to: CGPoint(x: x0, y: rowY + rh))
                        path.addLine(to: CGPoint(x: x0 + rw, y: rowY + rh))
                    } else {
                        path.move(to: CGPoint(x: x0, y: rowY))
                        path.addLine(to: CGPoint(x: x0 + rw, y: rowY))
                        path.addLine(to: CGPoint(x: x0 + rw / 2, y: rowY + rh))
                    }
                    path.closeSubpath()
                }
                let ch = idx < stickers.count ? stickers[idx] : "F"
                context.fill(p, with: .color(Color(hex: colorScheme.hex(forFaceLetter: ch))))
                context.stroke(p, with: .color(.black), lineWidth: 1.0)
                idx += 1
            }
        }
    }

    // MARK: - Skewb (4x3 net with diamond center + 4 corner triangles)

    private func drawSkewb(context: GraphicsContext, size: CGSize, state: SkewbState) {
        let gap: CGFloat = max(2, min(size.width, size.height) * 0.025)
        let faceSize = min((size.width - gap * 5) / 4, (size.height - gap * 4) / 3)
        let totalW = faceSize * 4 + gap * 3
        let totalH = faceSize * 3 + gap * 2
        let ox = (size.width - totalW) / 2
        let oy = (size.height - totalH) / 2

        let layout: [(face: Int, col: Int, row: Int)] = [
            (0, 1, 0), (1, 0, 1), (2, 1, 1), (3, 2, 1), (4, 3, 1), (5, 1, 2)
        ]

        for item in layout {
            let fx = ox + CGFloat(item.col) * (faceSize + gap)
            let fy = oy + CGFloat(item.row) * (faceSize + gap)
            let s = state.faces[item.face]
            let tl = CGPoint(x: fx, y: fy)
            let tr = CGPoint(x: fx + faceSize, y: fy)
            let br = CGPoint(x: fx + faceSize, y: fy + faceSize)
            let bl = CGPoint(x: fx, y: fy + faceSize)
            let tm = CGPoint(x: fx + faceSize / 2, y: fy)
            let rm = CGPoint(x: fx + faceSize, y: fy + faceSize / 2)
            let bm = CGPoint(x: fx + faceSize / 2, y: fy + faceSize)
            let lm = CGPoint(x: fx, y: fy + faceSize / 2)

            let polys: [(points: [CGPoint], color: Character)] = [
                ([tm, rm, bm, lm], s[0]), // center diamond
                ([tl, tm, lm], s[1]),     // TL corner
                ([tm, tr, rm], s[2]),     // TR corner
                ([rm, br, bm], s[3]),     // BR corner
                ([lm, bm, bl], s[4]),     // BL corner
            ]
            for poly in polys {
                let p = Path { path in
                    path.addLines(poly.points)
                    path.closeSubpath()
                }
                context.fill(p, with: .color(Color(hex: colorScheme.hex(forFaceLetter: poly.color))))
                context.stroke(p, with: .color(.black), lineWidth: 1.0)
            }
        }
    }

    // MARK: - Megaminx (two dodecahedral flower halves)

    private func drawMegaminx(context: GraphicsContext, size: CGSize, state: MegaminxState) {
        let r = min(size.width / 10.5, size.height / 5.5)
        let leftCenter = CGPoint(x: size.width * 0.28, y: size.height * 0.5)
        let rightCenter = CGPoint(x: size.width * 0.72, y: size.height * 0.5)
        let ringDist = r * 1.92

        // Left half: center face 0 (U), ring faces 1..5
        drawMegaminxFace(context: context, center: leftCenter, radius: r, stickers: state.faces[0], rotation: -.pi / 2)
        for i in 0..<5 {
            let angle = -.pi / 2 + CGFloat(i) * (2 * .pi / 5) + .pi / 5
            let fc = CGPoint(x: leftCenter.x + cos(angle) * ringDist, y: leftCenter.y + sin(angle) * ringDist)
            drawMegaminxFace(context: context, center: fc, radius: r, stickers: state.faces[i + 1], rotation: angle + .pi)
        }

        // Right half: center face 6 (D), ring faces 7..11
        drawMegaminxFace(context: context, center: rightCenter, radius: r, stickers: state.faces[6], rotation: -.pi / 2)
        for i in 0..<5 {
            let angle = -.pi / 2 + CGFloat(i) * (2 * .pi / 5) + .pi / 5
            let fc = CGPoint(x: rightCenter.x + cos(angle) * ringDist, y: rightCenter.y + sin(angle) * ringDist)
            drawMegaminxFace(context: context, center: fc, radius: r, stickers: state.faces[i + 7], rotation: angle + .pi)
        }
    }

    private func drawMegaminxFace(
        context: GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        stickers: [String],
        rotation: CGFloat
    ) {
        let outerPts = (0..<5).map { i -> CGPoint in
            let a = rotation + CGFloat(i) * (2 * .pi / 5)
            return CGPoint(x: center.x + cos(a) * radius, y: center.y + sin(a) * radius)
        }
        let innerRadius = radius * 0.52
        let innerPts = (0..<5).map { i -> CGPoint in
            let a = rotation + CGFloat(i) * (2 * .pi / 5)
            return CGPoint(x: center.x + cos(a) * innerRadius, y: center.y + sin(a) * innerRadius)
        }

        // Center pentagon (sticker 10)
        let centerPath = Path { path in
            path.addLines(innerPts)
            path.closeSubpath()
        }
        context.fill(centerPath, with: .color(Color(hex: stickers[10])))
        context.stroke(centerPath, with: .color(.black), lineWidth: 0.7)

        // 5 corner-edge pairs around perimeter (0..9)
        for i in 0..<5 {
            let next = (i + 1) % 5
            let midOut = CGPoint(x: (outerPts[i].x + outerPts[next].x) / 2, y: (outerPts[i].y + outerPts[next].y) / 2)
            let midIn = CGPoint(x: (innerPts[i].x + innerPts[next].x) / 2, y: (innerPts[i].y + innerPts[next].y) / 2)

            let seg1 = Path { path in
                path.addLines([outerPts[i], midOut, midIn, innerPts[i]])
                path.closeSubpath()
            }
            context.fill(seg1, with: .color(Color(hex: stickers[i * 2])))
            context.stroke(seg1, with: .color(.black), lineWidth: 0.6)

            let seg2 = Path { path in
                path.addLines([midOut, outerPts[next], innerPts[next], midIn])
                path.closeSubpath()
            }
            context.fill(seg2, with: .color(Color(hex: stickers[i * 2 + 1])))
            context.stroke(seg2, with: .color(.black), lineWidth: 0.6)
        }
    }

    // MARK: - Square-1 (top and bottom 12-sector rings + middle slice indicator)

    private func drawSquare1(context: GraphicsContext, size: CGSize, state: Square1State) {
        let r = min(size.width * 0.24, size.height * 0.36)
        let topCenter = CGPoint(x: size.width * 0.5, y: size.height * 0.28)
        let botCenter = CGPoint(x: size.width * 0.5, y: size.height * 0.74)

        drawSq1Layer(context: context, center: topCenter, radius: r, ring: state.top)
        drawSq1Layer(context: context, center: botCenter, radius: r, ring: state.bottom)

        // Middle slice bar
        let barW = r * 1.4
        let barH = max(5, r * 0.16)
        let barY = size.height * 0.51 - barH / 2
        let leftRect = CGRect(x: size.width / 2 - barW / 2, y: barY, width: barW * 0.35, height: barH)
        let rightRect = CGRect(x: leftRect.maxX + 2, y: barY, width: barW * (state.middleFlipped ? 0.3 : 0.65) - 2, height: barH)
        context.fill(Path(leftRect), with: .color(Color(hex: colorScheme.front)))
        context.stroke(Path(leftRect), with: .color(.black), lineWidth: 0.8)
        context.fill(Path(rightRect), with: .color(Color(hex: state.middleFlipped ? colorScheme.back : colorScheme.front)))
        context.stroke(Path(rightRect), with: .color(.black), lineWidth: 0.8)
    }

    private func drawSq1Layer(context: GraphicsContext, center: CGPoint, radius: CGFloat, ring: [Square1State.Sector]) {
        let sectorAngle = (2.0 * .pi) / 12.0
        var i = 0
        while i < 12 {
            let sector = ring[i]
            let span = (i + 1 < 12 && sector.isCorner && ring[i + 1] == sector) ? 2 : 1
            let startA = -.pi / 2 + CGFloat(i) * sectorAngle
            let endA = startA + CGFloat(span) * sectorAngle

            let outer = radius
            let inner = radius * 0.76
            let wedge = Path { p in
                p.move(to: center)
                p.addArc(center: center, radius: inner, startAngle: .radians(startA), endAngle: .radians(endA), clockwise: false)
                p.closeSubpath()
            }
            context.fill(wedge, with: .color(Color(hex: colorScheme.hex(forFaceLetter: sector.topColor))))
            context.stroke(wedge, with: .color(.black), lineWidth: 0.8)

            let rim = Path { p in
                p.addArc(center: center, radius: inner, startAngle: .radians(startA), endAngle: .radians(endA), clockwise: false)
                p.addArc(center: center, radius: outer, startAngle: .radians(endA), endAngle: .radians(startA), clockwise: true)
                p.closeSubpath()
            }
            context.fill(rim, with: .color(Color(hex: colorScheme.hex(forFaceLetter: sector.sideColor))))
            context.stroke(rim, with: .color(.black), lineWidth: 0.8)

            i += span
        }
    }

    // MARK: - Clock (front & back 9 dials + 4 pins)

    private func drawClock(context: GraphicsContext, size: CGSize, state: ClockState) {
        let r = min(size.width / 4.8, size.height / 2.3)
        let frontCenter = CGPoint(x: size.width * 0.27, y: size.height * 0.5)
        let backCenter = CGPoint(x: size.width * 0.73, y: size.height * 0.5)

        drawClockFace(
            context: context,
            center: frontCenter,
            radius: r,
            dials: state.front,
            pins: state.pinsUp,
            bodyColor: Color(hex: "3D4045"),
            dialColor: Color(hex: "ECEFF1"),
            handColor: Color(hex: "1E88E5")
        )
        drawClockFace(
            context: context,
            center: backCenter,
            radius: r,
            dials: state.back,
            pins: state.pinsUp.map { !$0 },
            bodyColor: Color(hex: "CFD8DC"),
            dialColor: Color(hex: "37474F"),
            handColor: Color(hex: "FFD54F")
        )
    }

    private func drawClockFace(
        context: GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        dials: [Int],
        pins: [Bool],
        bodyColor: Color,
        dialColor: Color,
        handColor: Color
    ) {
        let bodyRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
        context.fill(Path(ellipseIn: bodyRect), with: .color(bodyColor))
        context.stroke(Path(ellipseIn: bodyRect), with: .color(.black.opacity(0.6)), lineWidth: 1.2)

        let spacing = radius * 0.56
        let dialR = radius * 0.21
        for row in 0..<3 {
            for col in 0..<3 {
                let idx = row * 3 + col
                let cx = center.x + CGFloat(col - 1) * spacing
                let cy = center.y + CGFloat(row - 1) * spacing
                let dRect = CGRect(x: cx - dialR, y: cy - dialR, width: dialR * 2, height: dialR * 2)
                context.fill(Path(ellipseIn: dRect), with: .color(dialColor))

                // 12 o'clock tick
                let tick = Path { p in
                    p.move(to: CGPoint(x: cx, y: cy - dialR))
                    p.addLine(to: CGPoint(x: cx, y: cy - dialR * 0.72))
                }
                context.stroke(tick, with: .color(.red), lineWidth: 1.2)

                // Hand
                let angle = -.pi / 2 + CGFloat(dials[idx]) * (.pi / 6)
                let hand = Path { p in
                    p.move(to: CGPoint(x: cx, y: cy))
                    p.addLine(to: CGPoint(x: cx + cos(angle) * dialR * 0.8, y: cy + sin(angle) * dialR * 0.8))
                }
                context.stroke(hand, with: .color(handColor), style: StrokeStyle(lineWidth: 2.0, lineCap: .round))
            }
        }

        // 4 Pins between dials
        let pinOffsets: [(CGFloat, CGFloat)] = [(-0.5, -0.5), (0.5, -0.5), (-0.5, 0.5), (0.5, 0.5)]
        let pinR = radius * 0.08
        for (i, off) in pinOffsets.enumerated() {
            let px = center.x + off.0 * spacing
            let py = center.y + off.1 * spacing
            let pRect = CGRect(x: px - pinR, y: py - pinR, width: pinR * 2, height: pinR * 2)
            context.fill(Path(ellipseIn: pRect), with: .color(pins[i] ? Color(hex: "FFD54F") : Color(hex: "263238")))
            context.stroke(Path(ellipseIn: pRect), with: .color(.black), lineWidth: 0.7)
        }
    }
}
