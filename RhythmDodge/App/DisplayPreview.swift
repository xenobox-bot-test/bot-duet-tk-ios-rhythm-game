import SwiftUI

struct DisplayPreview: View {
    let settings: GameSettings
    @Environment(\.accessibilityReduceMotion) private var systemReducesMotion

    private static let size = CGSize(width: 220, height: 150)

    var body: some View {
        let isStill = systemReducesMotion || settings.calmsMotion
        TimelineView(.animation(minimumInterval: 1 / 30, paused: isStill)) { context in
            let time = isStill ? DisplaySample.still : context.date.timeIntervalSinceReferenceDate
            Canvas { canvas, size in
                draw(DisplaySample(at: time, speed: settings.noteSpeed), in: &canvas, size: size)
            }
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .background(.black, in: .rect(cornerRadius: 12))
        .clipShape(.rect(cornerRadius: 12))
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(.bar)
        .accessibilityElement()
        .accessibilityLabel("고른 모습 미리 보기")
        .accessibilityIdentifier("display-preview")
    }

    private func draw(_ sample: DisplaySample, in canvas: inout GraphicsContext, size: CGSize) {
        canvas.translateBy(x: 0, y: size.height)
        canvas.scaleBy(x: 1, y: -1)
        let layout = FieldLayout(size: size, hitLine: settings.hitLine, side: settings.playSide)
        for lane in Lane.allCases {
            let edge = CGRect(x: layout.leadingX(of: lane), y: 0, width: layout.laneWidth, height: size.height)
            canvas.stroke(Path(edge), with: .color(.white.opacity(0.14)), lineWidth: 1)
        }
        if settings.showsBeatLines {
            for progress in sample.lines {
                drawLine(at: layout.y(progress: progress), .white.opacity(0.25), 1, layout, in: &canvas)
            }
        }
        drawLine(at: layout.hitLineY, .accentColor, 3, layout, in: &canvas)
        for item in sample.items {
            let place = CGPoint(x: layout.x(of: item.note.lane), y: layout.y(progress: item.progress))
            draw(item, at: place, layout, in: &canvas)
        }
    }

    private func drawLine(
        at y: CGFloat,
        _ color: Color,
        _ width: CGFloat,
        _ layout: FieldLayout,
        in canvas: inout GraphicsContext
    ) {
        var line = Path()
        line.move(to: CGPoint(x: layout.minX, y: y))
        line.addLine(to: CGPoint(x: layout.minX + layout.width, y: y))
        canvas.stroke(line, with: .color(color), lineWidth: width)
    }

    private func draw(
        _ item: DisplaySample.Item,
        at place: CGPoint,
        _ layout: FieldLayout,
        in canvas: inout GraphicsContext
    ) {
        let isTinted = settings.tintsOffbeats && item.isOffbeat && item.note.kind == .beat
        let color = (isTinted ? settings.noteColors.offbeat : settings.noteColors.tone(for: item.note.kind)).color
        let move = CGAffineTransform(translationX: place.x, y: place.y)
        guard item.note.kind.isHittable else {
            let block = CGRect(x: -layout.laneWidth * 0.36, y: -9, width: layout.laneWidth * 0.72, height: 18)
            let path = Path(roundedRect: block, cornerRadius: 5).applying(move)
            canvas.fill(path, with: .color(color.opacity(0.55)))
            canvas.stroke(path, with: .color(color), lineWidth: 2)
            return
        }
        let radius = layout.laneWidth * 0.2 * CGFloat(settings.noteSize.scale)
        let path = Path(settings.noteShape.path(radius: radius)).applying(move)
        canvas.fill(path, with: .color(color.opacity(0.35)))
        canvas.stroke(path, with: .color(color), lineWidth: 2)
        if item.note.kind == .shield {
            canvas.fill(Path(NoteMark.shield(radius: radius * 0.55)).applying(move), with: .color(color))
        }
    }
}
