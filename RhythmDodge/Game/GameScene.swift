import GameController
import SpriteKit

final class GameScene: SKScene {
    private let session: GameSession
    private var spawner: NoteSpawner
    private var layout: FieldLayout
    private var activeNotes: [Int: (note: Note, node: SKShapeNode)] = [:]
    private var heldNoteID: Int?
    private var nextHoldRing: TimeInterval = 0
    private(set) var holdRings = 0
    private var touchLanes: [ObjectIdentifier: Lane] = [:]
    private var keyLanes: [AnyHashable: Lane] = [:]
    private var touchHeights: [ObjectIdentifier: CGFloat] = [:]
    private var shownLane = Lane.center
    private var shownMultiplier = 1
    private var shownCombo = 0
    private var comeback = Comeback()
    private var comboRecord: ComboRecord
    private var shownTime: TimeInterval?
    private let cheersMoments: Bool
    private let finaleID: Int?
    private let slidesToDodge: Bool
    private let noteScale: CGFloat
    private let noteShape: NoteShape
    private let hitEffect: HitEffect
    private let moveTrail: MoveTrail
    private let timingRing: SKShapeNode?
    private let tintsOffbeats: Bool
    private var shownStage = Endless.stages[0].difficulty
    private let pulse: BeatPulse
    private let reducesMotion: Bool

    private let field = SKNode()
    private let laneLayer = SKNode()
    private let beatLayer = SKNode()
    private let showsBeatLines: Bool
    private let showsFireworks: Bool
    private let glow = SKSpriteNode(texture: GameScene.glowTexture)
    private let hitLine = SKShapeNode()
    private let laneLights = Lane.allCases.map { _ in SKSpriteNode(texture: GameScene.glowTexture) }
    private let warning = SKSpriteNode(texture: GameScene.glowTexture)
    private let noteLayer = SKNode()
    private var starField: StarField
    private let backdrop: Backdrop
    private let backdropLight: Double
    private let isHoliday: Bool
    private let bigCombo: SKLabelNode?
    private let starNodes: [SKShapeNode]
    private let player: SKShapeNode
    private let ghost: SKShapeNode?
    private var shownGhostLane = Lane.center
    private let tint: PlayerTint
    private let judgementText: JudgementText
    private let shield = SKShapeNode(circleOfRadius: 32)
    private let aura = SKSpriteNode(texture: GameScene.auraTexture)
    private let timingBar: TimingBar?
    let noteColors: NoteColors

    var onFinish: ((Bool) -> Void)?

    init(
        session: GameSession,
        size: CGSize,
        skin: PlayerSkin = .arrow,
        tint: PlayerTint = .white,
        backdrop: Backdrop = .stars,
        backdropLight light: BackdropLight = .normal,
        noteSize: NoteSize = .normal,
        noteShape: NoteShape = .circle,
        playerSize: PlayerSize = .normal,
        hitEffect: HitEffect = .ring,
        moveTrail: MoveTrail = .shadow,
        judgementText: JudgementText = .all,
        hitLine lineHeight: HitLineHeight = .normal,
        side: PlaySide = .full,
        noteColors: NoteColors = .standard,
        showsTimingBar: Bool = true,
        showsBeatLines: Bool = true,
        showsFireworks: Bool = true,
        showsTimingRing: Bool = false,
        tintsOffbeats: Bool = false,
        showsBigCombo: Bool = false,
        slidesToDodge: Bool = false,
        holiday: Holiday? = nil,
        reducesMotion: Bool = UIAccessibility.isReduceMotionEnabled
    ) {
        self.session = session
        comboRecord = ComboRecord(best: session.bestCombo)
        self.reducesMotion = reducesMotion
        self.showsBeatLines = showsBeatLines
        self.showsFireworks = showsFireworks
        noteScale = noteSize.scale
        self.noteShape = noteShape
        self.hitEffect = hitEffect
        self.moveTrail = moveTrail
        self.tintsOffbeats = tintsOffbeats
        timingRing = showsTimingRing && !session.rules.hidesNotes
            ? SKShapeNode(circleOfRadius: 24 * CGFloat(noteSize.scale))
            : nil
        self.slidesToDodge = slidesToDodge
        self.judgementText = judgementText
        self.noteColors = noteColors
        let cheers = session.intro != nil && !session.isEndless
        cheersMoments = cheers
        finaleID = cheers && session.intro?.hasFinale == true && session.startTime == 0
            ? session.chart.notes.last { $0.kind.isHittable }?.id
            : nil
        player = SKShapeNode(path: skin.path)
        ghost = session.ghostLane == nil ? nil : SKShapeNode(path: skin.path)
        self.tint = tint
        timingBar = showsTimingBar ? TimingBar(window: session.rules.window) : nil
        self.backdrop = backdrop
        backdropLight = light.level
        isHoliday = holiday != nil
        bigCombo = showsBigCombo ? SKLabelNode(fontNamed: "AvenirNext-Heavy") : nil
        let stars = StarField(
            count: backdrop.count,
            seed: 7,
            speed: backdrop.speed,
            sway: backdrop.sway,
            rises: backdrop.rises
        )
        starField = stars
        starNodes = stars.stars.map { star in
            let size = backdrop.size(depth: star.depth)
            return SKShapeNode(rectOf: size, cornerRadius: size.width / 2)
        }
        pulse = BeatPulse(beatDuration: session.chart.beatDuration)
        spawner = NoteSpawner(chart: session.chart)
        layout = FieldLayout(size: size, hitLine: lineHeight, side: side)
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = SKColor(hue: session.hue, saturation: 0.6, brightness: 0.1 * light.level, alpha: 1)
        player.fillColor = tint.fillColor
        player.strokeColor = tint.strokeColor
        player.lineWidth = 3
        player.glowWidth = 4
        player.zPosition = 3
        player.setScale(playerSize.scale)
        if let holiday {
            wear(holiday.hat, on: skin)
        }
        ghost?.fillColor = .white.withAlphaComponent(0.12)
        ghost?.strokeColor = session.isRacingFriend ? .systemOrange : .white
        ghost?.lineWidth = 2
        ghost?.alpha = 0.4
        ghost?.zPosition = 2.5
        ghost?.setScale(playerSize.scale)
        shield.strokeColor = noteColors.shield.skColor
        shield.fillColor = noteColors.shield.skColor.withAlphaComponent(0.15)
        shield.lineWidth = 3
        shield.isHidden = true
        player.addChild(shield)
        aura.blendMode = .add
        aura.colorBlendFactor = 1
        aura.zPosition = -1.5
        aura.isHidden = true
        player.addChild(aura)
        noteLayer.zPosition = 2
        glow.anchorPoint = .zero
        glow.blendMode = .add
        glow.colorBlendFactor = 1
        glow.zPosition = -1
        hitLine.lineWidth = 3
        for (star, node) in zip(stars.stars, starNodes) {
            let color = SKColor(
                hue: backdrop.tone.hue,
                saturation: backdrop.tone.saturation,
                brightness: 1,
                alpha: 1
            )
            node.fillColor = backdrop.isHollow ? color.withAlphaComponent(0.15) : color
            node.strokeColor = backdrop.isHollow ? color : .clear
            node.lineWidth = 1.5
            node.alpha = (0.15 + 0.35 * star.depth) * light.level
            node.zPosition = -2
            field.addChild(node)
        }
        field.addChild(glow)
        if let bigCombo {
            bigCombo.fontSize = 120
            bigCombo.verticalAlignmentMode = .center
            bigCombo.alpha = 0.22
            bigCombo.zPosition = -0.5
            bigCombo.isHidden = true
            field.addChild(bigCombo)
        }
        for light in laneLights {
            light.anchorPoint = .zero
            light.blendMode = .add
            light.color = baseColor
            light.colorBlendFactor = 1
            light.alpha = 0
            field.addChild(light)
        }
        warning.anchorPoint = .zero
        warning.blendMode = .add
        warning.color = noteColors.obstacle.skColor
        warning.colorBlendFactor = 1
        warning.alpha = 0
        field.addChild(warning)
        field.addChild(laneLayer)
        field.addChild(beatLayer)
        field.addChild(hitLine)
        field.addChild(noteLayer)
        field.addChild(player)
        if let ghost {
            field.addChild(ghost)
        }
        if let timingBar {
            timingBar.zPosition = 1
            field.addChild(timingBar)
        }
        if let timingRing {
            timingRing.strokeColor = .white
            timingRing.fillColor = .clear
            timingRing.lineWidth = 3
            timingRing.zPosition = 1.5
            timingRing.isHidden = true
            field.addChild(timingRing)
        }
        addChild(field)
        rebuildField()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        return nil
    }

    var hitPieces: Int {
        field.children.filter { $0.name == "hit-piece" }.count
    }

    var timingRingScale: CGFloat? {
        timingRing.flatMap { $0.isHidden ? nil : $0.xScale }
    }

    var trailPieces: Int {
        field.children.filter { $0.name == "trail" }.count
    }

    var bursts: Int {
        field.children.filter { $0.name == "burst" }.count
    }

    var fireworks: Int {
        field.children.filter { $0.name == "firework" }.count
    }

    var fireworkHeights: [CGFloat] {
        field.children.filter { $0.name == "firework" }.map(\.position.y)
    }

    var lostComboText: String? {
        (field.childNode(withName: "lost-combo") as? SKLabelNode)?.text
    }

    var beatLineHeights: [CGFloat] {
        beatLayer.children.filter { !$0.isHidden }.map(\.position.y)
    }

    var visibleNoteIDs: Set<Int> {
        Set(activeNotes.keys)
    }

    func opacity(ofNote id: Int) -> CGFloat? {
        activeNotes[id]?.node.alpha
    }

    func position(ofNote id: Int) -> CGPoint? {
        activeNotes[id]?.node.position
    }

    func strokeColor(ofNote id: Int) -> SKColor? {
        activeNotes[id]?.node.strokeColor
    }

    func radius(ofNote id: Int) -> CGFloat? {
        activeNotes[id]?.node.path.map { $0.boundingBox.width / 2 }
    }

    var auraRadius: CGFloat? {
        aura.isHidden ? nil : aura.size.width / 2
    }

    var auraColor: UIColor {
        aura.color
    }

    var playerWearsHat: Bool {
        player.childNode(withName: "hat") != nil
    }

    var hatHeight: CGFloat? {
        player.childNode(withName: "hat")?.position.y
    }

    var playerScale: CGFloat {
        player.xScale
    }

    var playerColor: UIColor {
        player.fillColor
    }

    func hasMark(onNote id: Int) -> Bool {
        activeNotes[id]?.node.childNode(withName: "mark") != nil
    }

    var backdropSizes: [CGSize] {
        starNodes.compactMap { $0.path?.boundingBox.size }
    }

    var bigComboText: String? {
        bigCombo.flatMap { $0.isHidden ? nil : $0.text }
    }

    var backdropAlphas: [CGFloat] {
        starNodes.map(\.alpha)
    }

    var starTravel: Double {
        starField.travel
    }

    var shownCloseDodge: String? {
        (field.childNode(withName: "close-dodge") as? SKLabelNode)?.text
    }

    var shownJudgement: String? {
        (field.childNode(withName: "judgement") as? SKLabelNode)?.text
    }

    var shownHeart: String? {
        (field.childNode(withName: "heart") as? SKLabelNode)?.text
    }

    var shownBolt: String? {
        (field.childNode(withName: "bolt") as? SKLabelNode)?.text
    }

    var shownMoment: String? {
        (field.childNode(withName: "moment") as? SKLabelNode)?.text
    }

    var shownNewGround: String? {
        (field.childNode(withName: "new-ground") as? SKLabelNode)?.text
    }

    var shownFinale: String? {
        (field.childNode(withName: "finale") as? SKLabelNode)?.text
    }

    func isFinale(note id: Int) -> Bool {
        activeNotes[id]?.node.childNode(withName: "finale-ring") != nil
    }

    var glowStrength: CGFloat {
        glow.alpha
    }

    var glowColor: UIColor {
        glow.color
    }

    var showsShield: Bool {
        !shield.isHidden
    }

    var shownMilestone: String? {
        (field.childNode(withName: "milestone") as? SKLabelNode)?.text
    }

    var shownComeback: String? {
        (field.childNode(withName: "comeback") as? SKLabelNode)?.text
    }

    var shownComboRecord: String? {
        (field.childNode(withName: "combo-record") as? SKLabelNode)?.text
    }

    var bannerWidths: [CGFloat] {
        ["comeback", "combo-record", "finale", "milestone", "moment", "new-ground"]
            .compactMap { field.childNode(withName: $0)?.frame.width }
    }

    var shownStageBanner: String? {
        (field.childNode(withName: "stage") as? SKLabelNode)?.text
    }

    var timingTicks: [CGFloat]? {
        timingBar?.tickPositions
    }

    var showsCloseDodge: Bool {
        shownCloseDodge != nil
    }

    func brightness(of lane: Lane) -> CGFloat {
        laneLights[lane.rawValue].alpha
    }

    var warningStrength: CGFloat {
        warning.alpha
    }

    var heldTailLength: CGFloat? {
        heldNoteID
            .flatMap { activeNotes[$0]?.node.childNode(withName: "tail") }
            .map { $0.frame.height }
    }

    var ghostLane: Lane? {
        ghost == nil ? nil : shownGhostLane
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
        layout.size = size
        rebuildField()
    }

    override func update(_ currentTime: TimeInterval) {
        let events = session.frame(at: currentTime)
        for note in spawner.notesDue(at: session.time) where note.endTime >= session.startTime {
            addNode(for: note)
        }
        render(events)
        placeNotes()
        placeBeatLines()
        updateTimingRing()
        updateGhost()
        updateHoldRings()
        updateStars()
        updateBackground()
        updatePlayerColor()
        updateStage()
        updateMoment()
        updateWarning()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            let lane = layout.lane(atX: touch.location(in: self).x)
            touchLanes[ObjectIdentifier(touch)] = lane
            touchHeights[ObjectIdentifier(touch)] = touch.location(in: self).y
            tap(lane, at: touch.timestamp)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            let id = ObjectIdentifier(touch)
            if let start = touchHeights[id], layout.isFeverSwipe(from: start, to: touch.location(in: self).y) {
                touchHeights[id] = nil
                startFever(at: touch.timestamp)
            }
        }
        guard slidesToDodge, !session.isHolding else {
            return
        }
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            let id = ObjectIdentifier(touch)
            guard let from = touchLanes[id],
                  let lane = layout.slideLane(from: from, toX: touch.location(in: self).x) else {
                continue
            }
            touchLanes[id] = lane
            if !isPressed(from) {
                fadeLight(of: from)
            }
            slide(to: lane, at: touch.timestamp)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        endTouches(touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        endTouches(touches)
    }

    func tap(_ lane: Lane, at timestamp: TimeInterval) {
        if session.state.acceptsInput {
            lightUp(lane)
        }
        render(session.tap(lane, at: timestamp))
    }

    func slide(to lane: Lane, at timestamp: TimeInterval) {
        if session.state.acceptsInput {
            lightUp(lane)
        }
        render(session.slide(to: lane, at: timestamp))
    }

    func startFever(at timestamp: TimeInterval) {
        render(session.startFever(at: timestamp))
    }

    func release(_ lane: Lane, at timestamp: TimeInterval) {
        render(session.release(lane, at: timestamp))
    }

    func key(_ code: GCKeyCode, isDown: Bool, at timestamp: TimeInterval) {
        if let action = KeyboardPlay.action(for: code) {
            perform(action, from: code, isDown: isDown, at: timestamp)
        }
    }

    func press(_ button: GamepadPlay, isDown: Bool, at timestamp: TimeInterval) {
        perform(button.action, from: button, isDown: isDown, at: timestamp)
    }

    private func perform(
        _ action: KeyboardPlay.Action,
        from source: AnyHashable,
        isDown: Bool,
        at timestamp: TimeInterval
    ) {
        switch action {
        case .lane(let lane):
            if isDown {
                keyLanes[source] = lane
                tap(lane, at: timestamp)
            } else if keyLanes.removeValue(forKey: source) != nil, !isPressed(lane) {
                fadeLight(of: lane)
                release(lane, at: timestamp)
            }
        case .fever where isDown:
            startFever(at: timestamp)
        case .pause where isDown:
            if session.state.phase == .paused {
                session.resume()
            } else {
                session.pause()
            }
        default:
            break
        }
    }

    private func isPressed(_ lane: Lane) -> Bool {
        touchLanes.values.contains(lane) || keyLanes.values.contains(lane)
    }

    private func endTouches(_ touches: Set<UITouch>) {
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            touchHeights[ObjectIdentifier(touch)] = nil
            guard let lane = touchLanes.removeValue(forKey: ObjectIdentifier(touch)), !isPressed(lane) else {
                continue
            }
            fadeLight(of: lane)
            release(lane, at: touch.timestamp)
        }
    }
}

private extension GameScene {
    enum Palette {
        static let good = SKColor(red: 1.00, green: 0.85, blue: 0.30, alpha: 1)
        static let early = SKColor(red: 0.45, green: 0.75, blue: 1.00, alpha: 1)
        static let late = SKColor(red: 1.00, green: 0.60, blue: 0.35, alpha: 1)
        static let tiers = [
            SKColor(red: 0.35, green: 1.00, blue: 0.55, alpha: 1),
            SKColor(red: 1.00, green: 0.80, blue: 0.25, alpha: 1),
            SKColor(red: 1.00, green: 0.35, blue: 0.90, alpha: 1)
        ]
        static let fever = SKColor(red: 1.00, green: 0.55, blue: 0.15, alpha: 1)
        static let line = SKColor(white: 1, alpha: 0.14)
    }

    var baseColor: SKColor {
        SKColor(hue: session.hue, saturation: 0.78, brightness: 0.95, alpha: 1)
    }

    func wear(_ hat: HolidayHat, on skin: PlayerSkin) {
        let cone = SKShapeNode(path: HolidayHat.cone)
        cone.name = "hat"
        cone.fillColor = SKColor(hue: hat.hue, saturation: hat.saturation, brightness: hat.brightness, alpha: 1)
        cone.strokeColor = .clear
        cone.position = CGPoint(x: 0, y: HolidayHat.restingHeight(on: skin))
        cone.zPosition = 0.1
        let trim = SKShapeNode(path: hat.trim)
        trim.fillColor = SKColor(hue: hat.trimHue, saturation: hat.trimSaturation, brightness: 1, alpha: 1)
        trim.strokeColor = .clear
        trim.zPosition = 0.1
        cone.addChild(trim)
        player.addChild(cone)
    }

    func rebuildField() {
        laneLayer.removeAllChildren()
        let edges = Lane.allCases.map { layout.leadingX(of: $0) } + [layout.minX + layout.width]
        for x in edges where x > 1 && x < size.width - 1 {
            laneLayer.addChild(line(from: CGPoint(x: x, y: 0), to: CGPoint(x: x, y: size.height), width: 1))
        }
        let hitPath = CGMutablePath()
        hitPath.move(to: CGPoint(x: layout.minX, y: layout.hitLineY))
        hitPath.addLine(to: CGPoint(x: layout.minX + layout.width, y: layout.hitLineY))
        hitLine.path = hitPath
        glow.size = CGSize(width: size.width, height: size.height * 0.75)
        for lane in Lane.allCases {
            let light = laneLights[lane.rawValue]
            light.size = CGSize(width: layout.laneWidth, height: size.height * 0.6)
            light.position = CGPoint(x: layout.leadingX(of: lane), y: 0)
        }
        warning.size = CGSize(width: layout.laneWidth, height: size.height * 0.6)
        timingBar?.resize(to: min(layout.width * 0.5, 220))
        timingBar?.position = CGPoint(x: layout.midX, y: layout.hitLineY * 0.36)
        updateBackground()
        updateWarning()
        player.removeAllActions()
        player.position = CGPoint(x: layout.x(of: shownLane), y: layout.hitLineY)
        ghost?.removeAllActions()
        ghost?.position = CGPoint(x: layout.x(of: shownGhostLane), y: layout.hitLineY)
        placeNotes()
    }

    func updateGhost() {
        guard let ghost, let lane = session.ghostLane, lane != shownGhostLane else {
            return
        }
        shownGhostLane = lane
        ghost.run(.moveTo(x: layout.x(of: lane), duration: 0.06), withKey: "move")
    }

    func updateTimingRing() {
        guard let timingRing else {
            return
        }
        let waiting = activeNotes.values.map { $0.note }.filter { $0.id != heldNoteID }
        guard let ring = TimingRing(notes: waiting, at: session.time) else {
            timingRing.isHidden = true
            return
        }
        timingRing.isHidden = false
        timingRing.position = CGPoint(x: layout.x(of: ring.lane), y: layout.hitLineY)
        timingRing.setScale(CGFloat(ring.scale))
        timingRing.alpha = CGFloat(ring.opacity)
    }

    func updateWarning() {
        let level = Threat.level(of: activeNotes.values.map { $0.note }, in: session.lane, at: session.time)
        warning.position = CGPoint(x: layout.leadingX(of: session.lane), y: 0)
        warning.alpha = 0.55 * CGFloat(level)
    }

    func addTrail(from start: CGPoint) {
        guard !reducesMotion, let path = player.path else {
            return
        }
        let count = moveTrail.pieceCount
        let piecePath = moveTrail.piecePath ?? path
        for index in 0..<count {
            let ghost = SKShapeNode(path: piecePath)
            ghost.zRotation = moveTrail.rotation(at: index)
            ghost.setScale(player.xScale)
            let part = CGFloat(index) / CGFloat(count)
            ghost.name = "trail"
            ghost.position = CGPoint(x: start.x + (layout.x(of: shownLane) - start.x) * part, y: start.y)
            ghost.fillColor = moveTrail.hue(at: index).map {
                SKColor(hue: CGFloat($0), saturation: 0.8, brightness: 1, alpha: 1)
            } ?? baseColor
            ghost.strokeColor = .clear
            ghost.alpha = (moveTrail == .shadow ? 0.25 : 0.45) + 0.15 * part
            ghost.zPosition = 1
            field.addChild(ghost)
            ghost.run(.sequence([.fadeOut(withDuration: moveTrail.duration), .removeFromParent()]))
        }
    }

    func lightUp(_ lane: Lane) {
        let light = laneLights[lane.rawValue]
        light.removeAllActions()
        light.alpha = 0.4
        if !isPressed(lane) {
            fadeLight(of: lane)
        }
    }

    func fadeLight(of lane: Lane) {
        laneLights[lane.rawValue].run(.fadeOut(withDuration: 0.25))
    }

    static let holdRingInterval: TimeInterval = 0.15

    static var auraTexture: SKTexture {
        let side: CGFloat = 128
        let center = CGPoint(x: side / 2, y: side / 2)
        let image = UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { context in
            let colors = [UIColor.white.cgColor, UIColor.white.withAlphaComponent(0).cgColor] as CFArray
            guard let gradient = CGGradient(colorsSpace: nil, colors: colors, locations: [0, 1]) else {
                return
            }
            context.cgContext.drawRadialGradient(
                gradient,
                startCenter: center,
                startRadius: 0,
                endCenter: center,
                endRadius: side / 2,
                options: []
            )
        }
        return SKTexture(image: image)
    }

    static var glowTexture: SKTexture {
        let size = CGSize(width: 4, height: 256)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            let colors = [UIColor.white.withAlphaComponent(0).cgColor, UIColor.white.cgColor] as CFArray
            guard let gradient = CGGradient(colorsSpace: nil, colors: colors, locations: [0, 1]) else {
                return
            }
            context.cgContext.drawLinearGradient(
                gradient,
                start: .zero,
                end: CGPoint(x: 0, y: size.height),
                options: []
            )
        }
        return SKTexture(image: image)
    }

    func updateStars() {
        if !reducesMotion {
            starField.advance(to: session.time, isFever: session.isFever)
        }
        for (star, node) in zip(starField.stars, starNodes) {
            let fall = starField.fall(of: star)
            node.position = starField.position(of: star, in: size)
            node.zRotation = backdrop.turn(at: fall)
            node.alpha = (0.15 + 0.35 * star.depth) * backdrop.brightness(at: fall) * backdropLight
        }
    }

    func updatePlayerColor() {
        guard tint.changesColor, !reducesMotion, !session.isSilent else {
            return
        }
        let beat = max(session.time, 0) / session.chart.beatDuration
        player.fillColor = tint.fillColor(atBeat: beat)
        player.strokeColor = tint.strokeColor(atBeat: beat)
    }

    func updateBackground() {
        let multiplier = session.board.multiplier
        let color = multiplier == 1 ? baseColor : Palette.tiers[min(multiplier - 1, Palette.tiers.count) - 1]
        let strength = session.isSilent ? 0 : reducesMotion ? 0.3 : pulse.strength(at: session.time)
        glow.color = color
        glow.alpha = (0.05 + 0.05 * CGFloat(multiplier)) * CGFloat((0.4 + 0.6 * strength) * backdropLight)
        hitLine.strokeColor = color
        hitLine.alpha = 0.5 + 0.5 * CGFloat(strength)
        updateAura(color: session.isFever ? Palette.fever : color, beat: strength)
        if multiplier > shownMultiplier {
            showTier(multiplier, color: color)
        }
        shownMultiplier = multiplier
        let breaksRecord = comboRecord.breaks(at: session.board.combo)
        if breaksRecord {
            showBanner(ComboRecord.text, name: "combo-record", color: Palette.fever, height: 0.38)
        }
        if let milestone = ScoreBoard.milestone(from: shownCombo, to: session.board.combo) {
            if !breaksRecord {
                showBanner("\(milestone) 콤보!", name: "milestone", color: Palette.good, height: 0.38)
            }
            launch(Firework.show(combo: milestone, isHoliday: isHoliday))
        }
        if let lost = ScoreBoard.lostCombo(from: shownCombo, to: session.board.combo) {
            showLostCombo(lost)
        }
        if comeback.reaches(from: shownCombo, to: session.board.combo), !breaksRecord {
            showBanner(Comeback.text, name: "comeback", color: Palette.good, height: 0.38)
        }
        shownCombo = session.board.combo
        updateBigCombo(color: session.isFever ? Palette.fever : color)
    }

    func updateBigCombo(color: SKColor) {
        guard let bigCombo else {
            return
        }
        let text = "\(shownCombo)"
        if bigCombo.text != text {
            bigCombo.text = text
        }
        bigCombo.isHidden = shownCombo < ScoreBoard.shownCombo
        bigCombo.fontColor = color
        bigCombo.position = CGPoint(x: layout.midX, y: (layout.hitLineY + size.height) / 2)
        bigCombo.setScale(min(1, layout.width / 390))
    }

    func updateAura(color: SKColor, beat: Double) {
        let level = PlayerAura(multiplier: session.board.multiplier, isFever: session.isFever)
        aura.isHidden = level == .hidden
        aura.color = color
        aura.alpha = CGFloat(level.opacity)
        let side = 2 * CGFloat(level.scaled(by: beat))
        aura.size = CGSize(width: side, height: side)
    }

    func showLostCombo(_ combo: Int) {
        let label = SKLabelNode(text: "\(combo) 콤보에서 끊겼어요")
        label.name = "lost-combo"
        label.fontName = "AppleSDGothicNeo-Bold"
        label.fontSize = 22
        label.fontColor = SKColor(white: 1, alpha: 0.75)
        label.position = CGPoint(x: size.width / 2, y: size.height * 0.45)
        label.zPosition = 4
        field.childNode(withName: "lost-combo")?.removeFromParent()
        field.addChild(label)
        label.run(.sequence([.wait(forDuration: 0.5), .fadeOut(withDuration: 0.4), .removeFromParent()]))
    }

    func updateStage() {
        guard session.isEndless else {
            return
        }
        let stage = Endless.difficulty(at: session.time)
        if stage != shownStage {
            shownStage = stage
            showBanner("\(stage.title)!", name: "stage", color: Palette.good, height: 0.45)
        }
    }

    func updateMoment() {
        let old = shownTime ?? session.time
        shownTime = session.time
        guard cheersMoments else {
            return
        }
        if NewGround.isEntered(
            from: old,
            to: session.time,
            reachedBefore: session.reachedBefore,
            duration: session.chart.duration
        ) {
            showBanner(NewGround.text, name: "new-ground", color: Palette.good, height: 0.45)
        }
        guard let moment = SongMoment.passed(from: old, to: session.time, duration: session.chart.duration) else {
            return
        }
        let isFlawless = session.board.hitCount > 0 && session.board.mistakes == 0
        showBanner(
            moment.text(isFlawless: isFlawless),
            name: "moment",
            color: isFlawless ? Palette.good : .white,
            height: 0.52
        )
    }

    func showBanner(_ text: String, name: String, color: SKColor, height: CGFloat) {
        let label = SKLabelNode(text: text)
        label.name = name
        label.fontName = "AppleSDGothicNeo-Bold"
        label.fontSize = 40
        label.fontColor = color
        label.position = CGPoint(x: size.width / 2, y: size.height * height)
        label.zPosition = 4
        if label.frame.width > size.width * 0.9 {
            label.setScale(size.width * 0.9 / label.frame.width)
        }
        field.addChild(label)
        label.run(.sequence([.wait(forDuration: 0.5), .fadeOut(withDuration: 0.5), .removeFromParent()]))
        guard !reducesMotion else {
            return
        }
        for lane in Lane.allCases {
            let ring = SKShapeNode(circleOfRadius: 30)
            ring.position = CGPoint(x: layout.x(of: lane), y: layout.hitLineY)
            ring.strokeColor = color
            ring.lineWidth = 5
            ring.zPosition = 1
            field.addChild(ring)
            ring.run(.sequence([
                .group([.scale(to: 3, duration: 0.5), .fadeOut(withDuration: 0.5)]),
                .removeFromParent()
            ]))
        }
    }

    func launch(_ fireworks: [Firework]) {
        guard showsFireworks, !reducesMotion, backdrop != .plain else {
            return
        }
        for firework in fireworks {
            let node = SKNode()
            node.name = "firework"
            node.position = CGPoint(x: size.width * firework.x, y: size.height * firework.y)
            node.zPosition = -1.5
            node.alpha = 0
            let color = SKColor(hue: firework.hue, saturation: 0.6, brightness: 1, alpha: 1)
            let reach = Double(size.width) * firework.reach
            for index in 0..<Firework.sparks {
                let angle = Firework.angle(ofSpark: index)
                let spark = SKShapeNode(circleOfRadius: 3)
                spark.fillColor = color
                spark.strokeColor = .clear
                spark.blendMode = .add
                node.addChild(spark)
                let flight = SKAction.moveBy(
                    x: reach * cos(angle),
                    y: reach * sin(angle),
                    duration: Firework.duration
                )
                flight.timingMode = .easeOut
                spark.run(.sequence([.wait(forDuration: firework.delay), flight]))
            }
            field.addChild(node)
            node.run(.sequence([
                .wait(forDuration: firework.delay),
                .fadeAlpha(to: 0.7 * backdropLight, duration: 0.05),
                .fadeOut(withDuration: Firework.duration),
                .removeFromParent()
            ]))
        }
    }

    func showTier(_ multiplier: Int, color: SKColor) {
        let label = SKLabelNode(text: "×\(multiplier)")
        label.name = "tier"
        label.fontName = "AvenirNext-Heavy"
        label.fontSize = 72
        label.fontColor = color
        label.position = CGPoint(x: size.width / 2, y: size.height * 0.45)
        label.zPosition = 4
        field.addChild(label)
        let rise = reducesMotion ? SKAction.wait(forDuration: 0.6) : .scale(to: 1.5, duration: 0.6)
        label.run(.sequence([.group([rise, .fadeOut(withDuration: 0.6)]), .removeFromParent()]))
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
        case .beat, .shield, .heart, .bolt:
            let radius = min(layout.laneWidth * 0.24, 30) * noteScale
            let isTinted = tintsOffbeats && note.kind == .beat && session.chart.isOffbeat(note)
            let color = (isTinted ? noteColors.offbeat : noteColors.tone(for: note.kind)).skColor
            node = SKShapeNode(path: noteShape.path(radius: radius))
            node.fillColor = color.withAlphaComponent(0.35)
            node.strokeColor = color
            if note.isHold {
                node.addChild(tail(for: note, width: radius, color: color))
            }
            if note.id == finaleID {
                node.addChild(finaleRing(radius: radius * 1.6))
            }
            if note.kind == .shield {
                let ring = SKShapeNode(circleOfRadius: radius * 1.3)
                ring.strokeColor = color
                ring.lineWidth = 2
                node.addChild(ring)
                node.addChild(mark(NoteMark.shield(radius: radius * 0.55), fill: color))
            }
            if note.kind == .heart {
                node.addChild(mark(NoteMark.heart(radius: radius * 0.55), fill: color))
            }
            if note.kind == .bolt {
                node.addChild(mark(NoteMark.bolt(radius: radius * 0.65), fill: color))
            }
        case .obstacle:
            let height = layout.height(
                duration: GameEngine.obstacleHalfWidth * 2,
                approachTime: spawner.approachTime
            )
            let width = layout.laneWidth * 0.8
            let length = tailLength(of: note)
            node = SKShapeNode(
                rect: CGRect(x: -width / 2, y: -height / 2, width: width, height: height + length),
                cornerRadius: 8
            )
            node.fillColor = noteColors.obstacle.skColor.withAlphaComponent(0.55)
            node.strokeColor = noteColors.obstacle.skColor
            let reach = min(layout.laneWidth * 0.14 * noteScale, height * 0.28)
            node.addChild(mark(NoteMark.cross(reach: reach), stroke: .white))
            if note.isLongWall {
                let end = mark(NoteMark.cross(reach: reach), stroke: .white)
                end.position.y = length
                node.addChild(end)
            }
        }
        node.lineWidth = 3
        noteLayer.addChild(node)
        activeNotes[note.id] = (note, node)
    }

    func finaleRing(radius: CGFloat) -> SKShapeNode {
        let ring = SKShapeNode(circleOfRadius: radius)
        ring.name = "finale-ring"
        ring.strokeColor = Palette.good
        ring.fillColor = .clear
        ring.lineWidth = 4
        ring.glowWidth = 2
        if !reducesMotion {
            ring.run(.repeatForever(.sequence([.scale(to: 1.15, duration: 0.25), .scale(to: 1, duration: 0.25)])))
        }
        return ring
    }

    func mark(_ path: CGPath, fill: SKColor = .clear, stroke: SKColor = .clear) -> SKShapeNode {
        let mark = SKShapeNode(path: path)
        mark.name = "mark"
        mark.fillColor = fill
        mark.strokeColor = stroke
        mark.lineWidth = 5
        mark.lineCap = .round
        mark.zPosition = 0.1
        return mark
    }

    func tailLength(of note: Note) -> CGFloat {
        layout.height(duration: note.hold, approachTime: spawner.approachTime)
    }

    func tail(for note: Note, width: CGFloat, color: SKColor) -> SKShapeNode {
        let tail = SKShapeNode(
            rect: CGRect(x: -width / 2, y: 0, width: width, height: tailLength(of: note)),
            cornerRadius: width / 4
        )
        tail.name = "tail"
        tail.fillColor = color.withAlphaComponent(0.3)
        tail.strokeColor = color
        tail.lineWidth = 2
        tail.zPosition = -1
        return tail
    }

    func placeNotes() {
        for (id, entry) in activeNotes {
            if id == heldNoteID {
                let remaining = max(entry.note.endTime - max(session.time, entry.note.time), 0)
                entry.node.position = CGPoint(x: layout.x(of: entry.note.lane), y: layout.hitLineY)
                entry.node.childNode(withName: "tail")?.yScale = max(CGFloat(remaining / entry.note.hold), 0.001)
                entry.node.alpha = 1
                continue
            }
            let progress = spawner.progress(of: entry.note, at: session.time)
            let x = reducesMotion
                ? layout.x(of: entry.note.lane)
                : layout.x(atLanePosition: entry.note.lanePosition(at: progress))
            entry.node.position = CGPoint(x: x, y: layout.y(progress: progress))
            if entry.note.kind.isHittable {
                entry.node.alpha = CGFloat(session.rules.noteOpacity(at: progress))
            }
            if entry.node.position.y < -60 - tailLength(of: entry.note) {
                entry.node.removeFromParent()
                activeNotes[id] = nil
            }
        }
    }

    func render(_ events: [GameEvent]) {
        movePlayerIfNeeded()
        shield.isHidden = !session.hasShield
        for event in events {
            switch event {
            case .judged(let note, let judgement, let side):
                show(judgement, side: side, for: note)
            case .holdCompleted(let note):
                endHold(note, text: "HOLD!", color: Palette.good)
            case .holdBroken(let note):
                endHold(note, text: "끊김", color: noteColors.obstacle.skColor)
            case .obstacleBlocked(let note):
                removeNode(for: note)
                addBurst(at: player.position, color: noteColors.shield.skColor)
            case .obstacleHit(let note):
                removeNode(for: note)
                showObstacleHit()
            case .obstacleDodged(_, let isClose):
                if isClose {
                    showCloseDodge()
                }
            case .feverStarted:
                showBanner("피버! 점수 두 배", name: "fever", color: Palette.late, height: 0.32)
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
        addTrail(from: player.position)
        player.run(.moveTo(x: layout.x(of: shownLane), duration: 0.06), withKey: "move")
    }

    func removeNode(for note: Note) {
        activeNotes.removeValue(forKey: note.id)?.node.removeFromParent()
    }

    func show(_ judgement: Judgement, side: TimingSide?, for note: Note) {
        let style: (color: SKColor, text: String) = switch judgement {
        case .perfect: (noteColors.beat.skColor, "PERFECT")
        case .good: (Palette.good, "GOOD")
        case .miss: (noteColors.obstacle.skColor, "MISS")
        }
        let position = CGPoint(x: layout.x(of: note.lane), y: layout.hitLineY)
        if judgement != .miss {
            if note.isHold {
                heldNoteID = note.id
                nextHoldRing = session.time + Self.holdRingInterval
            } else {
                removeNode(for: note)
            }
            addHit(judgement, at: position, color: style.color)
            if note.id == finaleID {
                let text = session.board.mistakes == 0 ? "끝까지 완벽해요!" : "마지막 노트까지 쳤어요!"
                showBanner(text, name: "finale", color: Palette.good, height: 0.58)
                launch(Firework.finale(isPerfect: session.board.mistakes == 0, isHoliday: isHoliday))
            }
            if note.kind == .heart {
                showBonus("체력 +\(ScoreBoard.heartHealing)", named: "heart", color: noteColors.heart.skColor)
            }
            if note.kind == .bolt {
                showBonus("번개!", named: "bolt", color: noteColors.bolt.skColor)
            }
            let hit = session.board.timeline.last { $0.time == note.time && $0.lane == note.lane }
            if let offset = hit?.offset {
                timingBar?.add(offset: offset, color: style.color)
            }
        }
        guard judgementText.shows(judgement) else {
            return
        }
        let label = SKLabelNode(text: style.text)
        label.name = "judgement"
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

    func endHold(_ note: Note, text: String, color: SKColor) {
        heldNoteID = nil
        removeNode(for: note)
        let position = CGPoint(x: layout.x(of: note.lane), y: layout.hitLineY)
        addHit(.perfect, at: position, color: color)
        let label = SKLabelNode(text: text)
        label.name = "hold"
        label.fontName = "AppleSDGothicNeo-Bold"
        label.fontSize = 20
        label.fontColor = color
        label.position = CGPoint(x: position.x, y: position.y + 48)
        label.zPosition = 4
        field.addChild(label)
        label.run(.sequence([
            .group([.moveBy(x: 0, y: 30, duration: 0.4), .fadeOut(withDuration: 0.4)]),
            .removeFromParent()
        ]))
    }

    func showBonus(_ text: String, named name: String, color: SKColor) {
        let label = SKLabelNode(text: text)
        label.name = name
        label.fontName = "AppleSDGothicNeo-Bold"
        label.fontSize = 18
        label.fontColor = color
        label.position = CGPoint(x: layout.midX, y: layout.hitLineY - 88)
        label.zPosition = 4
        field.childNode(withName: name)?.removeFromParent()
        field.addChild(label)
        label.run(.sequence([.wait(forDuration: 0.4), .fadeOut(withDuration: 0.4), .removeFromParent()]))
    }

    func showCloseDodge() {
        let bonus = session.board.isFever(at: session.time) ? ScoreBoard.feverBonus : 1
        let label = SKLabelNode(text: "아슬아슬! +\(ScoreBoard.closeDodgePoints * bonus)")
        label.name = "close-dodge"
        label.fontName = "AppleSDGothicNeo-Bold"
        label.fontSize = 18
        label.fontColor = Palette.good
        label.position = CGPoint(x: layout.midX, y: layout.hitLineY - 64)
        label.zPosition = 4
        field.childNode(withName: "close-dodge")?.removeFromParent()
        field.addChild(label)
        label.run(.sequence([.wait(forDuration: 0.3), .fadeOut(withDuration: 0.4), .removeFromParent()]))
    }

    func placeBeatLines() {
        let lines = showsBeatLines ? session.chart.beatLines(at: session.time) : []
        while beatLayer.children.count < lines.count {
            let node = SKSpriteNode(color: .white, size: .zero)
            node.anchorPoint = CGPoint(x: 0, y: 0.5)
            beatLayer.addChild(node)
        }
        for (index, child) in beatLayer.children.enumerated() {
            child.isHidden = index >= lines.count
            guard index < lines.count, let node = child as? SKSpriteNode else {
                continue
            }
            let line = lines[index]
            node.size = CGSize(width: layout.width, height: line.isBarStart ? 2 : 1)
            node.alpha = line.isBarStart ? 0.3 : 0.1
            node.position = CGPoint(x: layout.minX, y: layout.y(progress: line.progress))
        }
    }

    func updateHoldRings() {
        guard heldNoteID != nil, !reducesMotion, hitEffect != .off, session.time >= nextHoldRing else {
            return
        }
        nextHoldRing = session.time + Self.holdRingInterval
        holdRings += 1
        addBurst(at: CGPoint(x: layout.x(of: session.lane), y: layout.hitLineY), color: noteColors.beat.skColor, radius: 16)
    }

    func addHit(_ judgement: Judgement, at position: CGPoint, color: SKColor) {
        guard hitEffect != .off else {
            return
        }
        let count = hitEffect.pieceCount(for: judgement)
        guard count > 0, !reducesMotion else {
            addBurst(at: position, color: color)
            return
        }
        let reach = layout.laneWidth * 0.45
        let path = hitEffect.piecePath
        for direction in HitEffect.directions(count: count) {
            let piece = SKShapeNode(path: path)
            piece.name = "hit-piece"
            piece.zRotation = hitEffect.rotation(toward: direction)
            piece.position = position
            piece.fillColor = color
            piece.strokeColor = .clear
            piece.zPosition = 1
            field.addChild(piece)
            let travel = SKAction.moveBy(x: direction.dx * reach, y: direction.dy * reach, duration: 0.3)
            travel.timingMode = .easeOut
            piece.run(.sequence([
                .group([travel, .fadeOut(withDuration: 0.3), .scale(to: 0.4, duration: 0.3)]),
                .removeFromParent()
            ]))
        }
    }

    func addBurst(at position: CGPoint, color: SKColor, radius: CGFloat = 26) {
        let ring = SKShapeNode(circleOfRadius: radius)
        ring.name = "burst"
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
        addBurst(at: player.position, color: noteColors.obstacle.skColor)
        guard !reducesMotion else {
            return
        }
        field.removeAction(forKey: "shake")
        field.position = .zero
        field.run(.sequence([
            .moveTo(x: -10, duration: 0.04),
            .moveTo(x: 10, duration: 0.06),
            .moveTo(x: 0, duration: 0.04)
        ]), withKey: "shake")
    }
}
