import SwiftUI

struct NoteGuideView: View {
    let colors: NoteColors
    let shape: NoteShape
    let onPractice: (NoteGuide) -> Void

    var body: some View {
        List {
            Section {
                rows(NoteGuide.allCases.filter(\.kind.isHittable))
            } header: {
                Text("치는 것")
            } footer: {
                Text("하나를 누르면 그것만 따로 연습해요. 기록에는 남지 않아요.")
            }
            Section("피하는 것") {
                rows(NoteGuide.allCases.filter { !$0.kind.isHittable })
            }
            Section("키보드와 게임패드") {
                Label(KeyboardPlay.guideText, systemImage: "keyboard")
                    .font(.subheadline)
                    .accessibilityIdentifier("keyboard-guide")
                Label(GamepadPlay.guideText, systemImage: "gamecontroller")
                    .font(.subheadline)
                    .accessibilityIdentifier("gamepad-guide")
            }
        }
        .navigationTitle("노트와 장애물")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func rows(_ guides: [NoteGuide]) -> some View {
        ForEach(guides) { guide in
            Button {
                onPractice(guide)
            } label: {
                row(for: guide)
            }
            .buttonStyle(.plain)
            .accessibilityHint("이것만 따로 연습해요")
            .accessibilityIdentifier("guide-\(guide.rawValue)")
        }
    }

    private func row(for guide: NoteGuide) -> some View {
        HStack(spacing: 14) {
            NoteGuideIcon(guide: guide, shape: shape, color: colors.tone(for: guide.kind).color)
                .frame(width: 60, height: 52)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(guide.title)
                        .font(.headline)
                    if let difficulty = guide.difficultyText {
                        Text(difficulty)
                            .font(.caption.bold())
                            .foregroundStyle(.orange)
                    }
                }
                Text(guide.text)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "play.fill")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .contentShape(.rect)
    }
}

private struct NoteGuideIcon: View {
    let guide: NoteGuide
    let shape: NoteShape
    let color: Color

    private static let radius: CGFloat = 14
    private static let block = CGSize(width: 36, height: 28)

    var body: some View {
        Canvas { context, size in
            context.translateBy(x: size.width / 2, y: size.height / 2)
            context.scaleBy(x: 1, y: -1)
            draw(in: &context)
        }
    }

    private func draw(in context: inout GraphicsContext) {
        switch guide {
        case .beat:
            drawNote(at: .zero, in: &context)
        case .hold:
            let bottom = CGPoint(x: 0, y: -10)
            let tail = Path(CGRect(x: -Self.radius / 2, y: bottom.y, width: Self.radius, height: 34))
            context.fill(tail, with: .color(color.opacity(0.3)))
            context.stroke(tail, with: .color(color), lineWidth: 1.5)
            drawNote(at: bottom, in: &context)
        case .heart:
            drawNote(at: .zero, in: &context)
            context.fill(Path(NoteMark.heart(radius: Self.radius * 0.55)), with: .color(color))
        case .shield:
            drawNote(at: .zero, in: &context)
            context.stroke(circle(at: .zero, radius: Self.radius * 1.3), with: .color(color), lineWidth: 1.5)
            context.fill(Path(NoteMark.shield(radius: Self.radius * 0.55)), with: .color(color))
        case .bolt:
            drawNote(at: .zero, in: &context)
            context.fill(Path(NoteMark.bolt(radius: Self.radius * 0.65)), with: .color(color))
        case .wall:
            drawBlock(at: 0, width: Self.block.width, in: &context)
        case .longWall:
            let path = Path(roundedRect: CGRect(x: -13, y: -24, width: 26, height: 48), cornerRadius: 6)
            context.fill(path, with: .color(color.opacity(0.55)))
            context.stroke(path, with: .color(color), lineWidth: 2)
            for y in [-13.0, 13] {
                let cross = Path(NoteMark.cross(reach: 5)).applying(CGAffineTransform(translationX: 0, y: y))
                context.stroke(cross, with: .color(.white), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            }
        case .slide:
            context.fill(blockPath(at: -11, width: Self.block.width), with: .color(color.opacity(0.25)))
            drawBlock(at: 11, width: Self.block.width, in: &context)
        case .doubleWall:
            drawBlock(at: -15, width: 26, in: &context)
            drawBlock(at: 15, width: 26, in: &context)
        }
    }

    private func circle(at center: CGPoint, radius: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }

    private func drawNote(at center: CGPoint, in context: inout GraphicsContext) {
        let path = Path(shape.path(radius: Self.radius)).applying(CGAffineTransform(translationX: center.x, y: center.y))
        context.fill(path, with: .color(color.opacity(0.35)))
        context.stroke(path, with: .color(color), lineWidth: 2)
    }

    private func blockPath(at x: CGFloat, width: CGFloat) -> Path {
        Path(
            roundedRect: CGRect(x: x - width / 2, y: -Self.block.height / 2, width: width, height: Self.block.height),
            cornerRadius: 6
        )
    }

    private func drawBlock(at x: CGFloat, width: CGFloat, in context: inout GraphicsContext) {
        let path = blockPath(at: x, width: width)
        context.fill(path, with: .color(color.opacity(0.55)))
        context.stroke(path, with: .color(color), lineWidth: 2)
        let cross = Path(NoteMark.cross(reach: 6)).applying(CGAffineTransform(translationX: x, y: 0))
        context.stroke(cross, with: .color(.white), style: StrokeStyle(lineWidth: 3, lineCap: .round))
    }
}
