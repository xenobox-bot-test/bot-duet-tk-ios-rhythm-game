import SpriteKit

final class TimingBar: SKNode {
    static let tickLimit = 12

    private let line = SKSpriteNode(color: SKColor(white: 1, alpha: 0.25), size: .zero)
    private let perfectRange = SKSpriteNode(color: SKColor(red: 0.20, green: 0.90, blue: 0.95, alpha: 0.35), size: .zero)
    private let center = SKSpriteNode(color: .white, size: CGSize(width: 2, height: 16))
    private var ticks: [SKSpriteNode] = []
    private var halfWidth: CGFloat = 0
    private let window: JudgementWindow

    init(window: JudgementWindow = .standard) {
        self.window = window
        super.init()
        [line, perfectRange, center].forEach { addChild($0) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        return nil
    }

    var tickPositions: [CGFloat] {
        ticks.map(\.position.x)
    }

    func resize(to width: CGFloat) {
        halfWidth = width / 2
        line.size = CGSize(width: width, height: 4)
        perfectRange.size = CGSize(width: width * CGFloat(window.perfect / window.good), height: 4)
        ticks.forEach { $0.removeFromParent() }
        ticks = []
    }

    func add(offset: TimeInterval, color: SKColor) {
        let tick = SKSpriteNode(color: color, size: CGSize(width: 3, height: 14))
        tick.position.x = halfWidth * CGFloat(min(max(offset / window.good, -1), 1))
        addChild(tick)
        ticks.append(tick)
        if ticks.count > Self.tickLimit {
            ticks.removeFirst().removeFromParent()
        }
        tick.run(.sequence([.wait(forDuration: 0.6), .fadeAlpha(to: 0, duration: 1.4)]))
    }
}
