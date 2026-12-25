import SpriteKit

final class GameScene: SKScene {
    private let session: GameSession
    private var spawner: NoteSpawner
    private var layout: FieldLayout
    private var activeNotes: [Int: (note: Note, node: SKShapeNode)] = [:]
    private var shownLane = Lane.center

    private let field = SKNode()
    private let laneLayer = SKNode()
    private let noteLayer = SKNode()
    private let player = SKShapeNode(path: GameScene.playerPath)

    var onFinish: ((Bool) -> Void)?

    init(session: GameSession, size: CGSize) {
        self.session = session
        spawner = NoteSpawner(chart: session.chart)
        layout = FieldLayout(size: size)
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = SKColor(red: 0.04, green: 0.04, blue: 0.10, alpha: 1)
        player.fillColor = .white
        player.strokeColor = Palette.beat
        player.lineWidth = 3
        player.glowWidth = 4
        player.zPosition = 3
        noteLayer.zPosition = 2
        field.addChild(laneLayer)
        field.addChild(noteLayer)
        field.addChild(player)
        addChild(field)
        rebuildField()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        return nil
    }

    var visibleNoteIDs: Set<Int> {
        Set(activeNotes.keys)
    }

    var playerPosition: CGPoint {
        player.position
    }

    override func didMove(to view: SKView) {
        view.isMultipleTouchEnabled = true
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard size != oldSize, size.width > 0, size.height > 0 else {
            return
        }
        layout = FieldLayout(size: size)
        rebuildField()
    }

    override func update(_ currentTime: TimeInterval) {
        let events = session.frame(at: currentTime)
        for note in spawner.notesDue(at: session.time) {
            addNode(for: note)
        }
        render(events)
        placeNotes()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            tap(layout.lane(atX: touch.location(in: self).x), at: touch.timestamp)
        }
    }

    func tap(_ lane: Lane, at timestamp: TimeInterval) {
        render(session.tap(lane, at: timestamp))
    }
}

private extension GameScene {
    enum Palette {
        static let beat = SKColor(red: 0.20, green: 0.90, blue: 0.95, alpha: 1)
        static let obstacle = SKColor(red: 1.00, green: 0.25, blue: 0.35, alpha: 1)
        static let good = SKColor(red: 1.00, green: 0.85, blue: 0.30, alpha: 1)
        static let early = SKColor(red: 0.45, green: 0.75, blue: 1.00, alpha: 1)
        static let late = SKColor(red: 1.00, green: 0.60, blue: 0.35, alpha: 1)
        static let line = SKColor(white: 1, alpha: 0.14)
    }

    static var playerPath: CGPath {
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 0, y: 22))
        path.addLine(to: CGPoint(x: 20, y: -18))
        path.addLine(to: CGPoint(x: 0, y: -8))
        path.addLine(to: CGPoint(x: -20, y: -18))
        path.closeSubpath()
        return path
    }

    func rebuildField() {
        laneLayer.removeAllChildren()
        for index in 1..<Lane.allCases.count {
            let x = layout.laneWidth * CGFloat(index)
            laneLayer.addChild(line(from: CGPoint(x: x, y: 0), to: CGPoint(x: x, y: size.height), width: 1))
        }
        let hitLine = line(
            from: CGPoint(x: 0, y: layout.hitLineY),
            to: CGPoint(x: size.width, y: layout.hitLineY),
            width: 3
        )
        hitLine.strokeColor = Palette.beat.withAlphaComponent(0.6)
        laneLayer.addChild(hitLine)
        player.removeAllActions()
        player.position = CGPoint(x: layout.x(of: shownLane), y: layout.hitLineY)
        placeNotes()
    }

    func line(from start: CGPoint, to end: CGPoint, width: CGFloat) -> SKShapeNode {
        let path = CGMutablePath()
        path.move(to: start)
        path.addLine(to: end)
        let node = SKShapeNode(path: path)
        node.strokeColor = Palette.line
        node.lineWidth = width
        return node
    }

    func addNode(for note: Note) {
        let node: SKShapeNode
        switch note.kind {
        case .beat:
            node = SKShapeNode(circleOfRadius: min(layout.laneWidth * 0.24, 30))
            node.fillColor = Palette.beat.withAlphaComponent(0.35)
            node.strokeColor = Palette.beat
        case .obstacle:
            let height = layout.height(
                duration: GameEngine.obstacleHalfWidth * 2,
                approachTime: spawner.approachTime
            )
            node = SKShapeNode(
                rectOf: CGSize(width: layout.laneWidth * 0.8, height: height),
                cornerRadius: 8
            )
            node.fillColor = Palette.obstacle.withAlphaComponent(0.55)
            node.strokeColor = Palette.obstacle
        }
        node.lineWidth = 3
        noteLayer.addChild(node)
        activeNotes[note.id] = (note, node)
    }

    func placeNotes() {
        for (id, entry) in activeNotes {
            let progress = spawner.progress(of: entry.note, at: session.time)
            entry.node.position = CGPoint(x: layout.x(of: entry.note.lane), y: layout.y(progress: progress))
            if entry.node.position.y < -60 {
                entry.node.removeFromParent()
                activeNotes[id] = nil
            }
        }
    }

    func render(_ events: [GameEvent]) {
        movePlayerIfNeeded()
        for event in events {
            switch event {
            case .judged(let note, let judgement, let side):
                show(judgement, side: side, for: note)
            case .obstacleHit(let note):
                removeNode(for: note)
                showObstacleHit()
            case .obstacleDodged:
                break
            case .finished(let cleared):
                onFinish?(cleared)
            }
        }
    }

    func movePlayerIfNeeded() {
        guard session.lane != shownLane else {
            return
        }
        shownLane = session.lane
        player.run(.moveTo(x: layout.x(of: shownLane), duration: 0.06), withKey: "move")
    }

    func removeNode(for note: Note) {
        activeNotes.removeValue(forKey: note.id)?.node.removeFromParent()
    }

    func show(_ judgement: Judgement, side: TimingSide?, for note: Note) {
        let style: (color: SKColor, text: String) = switch judgement {
        case .perfect: (Palette.beat, "PERFECT")
        case .good: (Palette.good, "GOOD")
        case .miss: (Palette.obstacle, "MISS")
        }
        let position = CGPoint(x: layout.x(of: note.lane), y: layout.hitLineY)
        if judgement != .miss {
            removeNode(for: note)
            addBurst(at: position, color: style.color)
        }
        let label = SKLabelNode(text: style.text)
        label.fontName = "AvenirNext-Heavy"
        label.fontSize = 20
        label.fontColor = style.color
        label.position = CGPoint(x: position.x, y: position.y + 48)
        label.zPosition = 4
        if let side {
            let detail = SKLabelNode(text: side == .early ? "빠름" : "느림")
            detail.fontName = "AppleSDGothicNeo-Bold"
            detail.fontSize = 14
            detail.fontColor = side == .early ? Palette.early : Palette.late
            detail.position = CGPoint(x: 0, y: -18)
            label.addChild(detail)
        }
        field.addChild(label)
        label.run(.sequence([
            .group([.moveBy(x: 0, y: 30, duration: 0.4), .fadeOut(withDuration: 0.4)]),
            .removeFromParent()
        ]))
    }

    func addBurst(at position: CGPoint, color: SKColor) {
        let ring = SKShapeNode(circleOfRadius: 26)
        ring.position = position
        ring.strokeColor = color
        ring.lineWidth = 4
        ring.zPosition = 1
        field.addChild(ring)
        ring.run(.sequence([
            .group([.scale(to: 2.2, duration: 0.25), .fadeOut(withDuration: 0.25)]),
            .removeFromParent()
        ]))
    }

    func showObstacleHit() {
        field.removeAction(forKey: "shake")
        field.position = .zero
        field.run(.sequence([
            .moveTo(x: -10, duration: 0.04),
            .moveTo(x: 10, duration: 0.06),
            .moveTo(x: 0, duration: 0.04)
        ]), withKey: "shake")
        addBurst(at: player.position, color: Palette.obstacle)
    }
}
