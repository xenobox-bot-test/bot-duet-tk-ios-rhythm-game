enum NoteGuide: String, CaseIterable, Identifiable, Sendable {
    case beat
    case hold
    case heart
    case shield
    case bolt
    case wall
    case longWall
    case slide
    case doubleWall

    var id: Self { self }

    var title: String {
        switch self {
        case .beat: "노트"
        case .hold: "길게 누르는 노트"
        case .heart: "하트"
        case .shield: "방패"
        case .bolt: "번개"
        case .wall: "장애물"
        case .longWall: "긴 장애물"
        case .slide: "미끄러지는 장애물"
        case .doubleWall: "두 레인을 막는 장애물"
        }
    }

    var text: String {
        switch self {
        case .beat: "선에 닿을 때 그 레인을 눌러요. 정확할수록 점수가 높아요."
        case .hold: "꼬리가 끝날 때까지 떼지 않으면 점수를 더 받아요."
        case .heart: "치면 체력이 \(ScoreBoard.heartHealing) 돌아와요."
        case .shield: "치면 다음에 부딪히는 장애물을 한 번 막아 줘요."
        case .bolt: "치면 피버 게이지가 많이 차고, 피버 중이면 \(Int(ScoreBoard.boltExtension))초 더 이어져요."
        case .wall: "다른 레인으로 옮겨서 피해요. 부딪히면 체력이 줄고 콤보가 끊겨요."
        case .longWall: "끝까지 지나갈 때까지 그 레인에 들어가지 마세요."
        case .slide: "옆 레인에서 넘어와요. 선에 닿기 전에 어느 레인으로 가는지 보세요."
        case .doubleWall: "하나 남은 빈 레인으로 옮겨요."
        }
    }

    var kind: Note.Kind {
        switch self {
        case .beat, .hold: .beat
        case .heart: .heart
        case .shield: .shield
        case .bolt: .bolt
        case .wall, .longWall, .slide, .doubleWall: .obstacle
        }
    }

    var easiest: Difficulty {
        switch self {
        case .longWall: .normal
        case .slide, .doubleWall: .hard
        default: .easy
        }
    }

    var difficultyText: String? {
        easiest == .easy ? nil : "\(easiest.title)부터"
    }
}
