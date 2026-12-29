import SwiftUI

struct ChartMapView: View {
    let title: String
    let makeMap: () -> ChartMap
    let colors: NoteColors
    let shape: NoteShape

    private static let partHeight: CGFloat = 640
    private static let laneWidth: CGFloat = 76

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(makeMap().parts) { part in
                    HStack(alignment: .top, spacing: 12) {
                        Text(part.title)
                            .font(.caption.bold())
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                            .frame(width: 44, alignment: .trailing)
                        Canvas { context, size in
                            draw(part, in: &context, size: size)
                        }
                        .frame(width: Self.laneWidth * 3, height: Self.partHeight)
                        Color.clear
                            .frame(width: 44, height: 1)
                    }
                    .frame(maxWidth: .infinity)
                    .overlay(alignment: .top) {
                        Divider()
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(part.summary)
                    .accessibilityIdentifier("map-part-\(part.id)")
                }
            }
            .padding(.vertical, 12)
        }
        .safeAreaInset(edge: .top) {
            Text("위에서 아래로 곡이 흘러가요")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity)
                .background(.bar)
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func draw(_ part: ChartMap.Part, in context: inout GraphicsContext, size: CGSize) {
        for lane in 0...3 {
            var line = Path()
            line.move(to: CGPoint(x: CGFloat(lane) * Self.laneWidth, y: 0))
            line.addLine(to: CGPoint(x: CGFloat(lane) * Self.laneWidth, y: size.height))
            context.stroke(line, with: .color(.white.opacity(0.14)), lineWidth: 1)
        }
        for note in part.notes {
            let color = colors.tone(for: note.kind).color
            let center = CGPoint(
                x: (CGFloat(note.lane.rawValue) + 0.5) * Self.laneWidth,
                y: size.height * CGFloat(part.offset(of: note.time))
            )
            let length = size.height * CGFloat(note.hold / part.length)
            if note.kind.isHittable {
                drawHit(note, at: center, length: length, color: color, in: &context)
            } else {
                drawWall(at: center, length: length, color: color, in: &context)
            }
        }
    }

    private func drawHit(_ note: Note, at center: CGPoint, length: CGFloat, color: Color, in context: inout GraphicsContext) {
        if note.isHold {
            let tail = Path(CGRect(x: center.x - 5, y: center.y, width: 10, height: length))
            context.fill(tail, with: .color(color.opacity(0.35)))
        }
        let move = CGAffineTransform(translationX: center.x, y: center.y).scaledBy(x: 1, y: -1)
        let path = Path(shape.path(radius: 11)).applying(move)
        context.fill(path, with: .color(color.opacity(0.35)))
        context.stroke(path, with: .color(color), lineWidth: 2)
        switch note.kind {
        case .heart: context.fill(Path(NoteMark.heart(radius: 6)).applying(move), with: .color(color))
        case .shield: context.fill(Path(NoteMark.shield(radius: 6)).applying(move), with: .color(color))
        case .bolt: context.fill(Path(NoteMark.bolt(radius: 7)).applying(move), with: .color(color))
        case .beat, .obstacle: break
        }
    }

    private func drawWall(at center: CGPoint, length: CGFloat, color: Color, in context: inout GraphicsContext) {
        let rect = CGRect(x: center.x - 28, y: center.y - 7, width: 56, height: 14 + length)
        let path = Path(roundedRect: rect, cornerRadius: 5)
        context.fill(path, with: .color(color.opacity(0.55)))
        context.stroke(path, with: .color(color), lineWidth: 2)
        let cross = Path(NoteMark.cross(reach: 4)).applying(CGAffineTransform(translationX: center.x, y: center.y))
        context.stroke(cross, with: .color(.white), style: StrokeStyle(lineWidth: 2, lineCap: .round))
    }
}
