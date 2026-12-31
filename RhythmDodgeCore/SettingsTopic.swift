import Foundation

enum SettingsTopic: String, CaseIterable, Identifiable, Sendable {
    enum Place: CaseIterable, Sendable {
        case first
        case sound
        case display
        case control
        case timing

        var title: String {
            switch self {
            case .first: "설정 첫 화면"
            case .sound: "소리와 박자"
            case .display: "플레이 화면"
            case .control: "조작"
            case .timing: "타이밍 보정"
            }
        }
    }

    case music, effects, haptics, speed, mirror, neverFails, endsOnMistake, strict, hidden, shuffled, rankTarget, reminder
    case hitSound, volume, instrument, beatHaptics, ticks, warning, lanePan
    case timingBar, countIn, beatLines, timingRing, ghost, hiddenScore, bigCombo, backdrop, fireworks, noteColors, offbeats
    case noteLook, hitEffect, judgementText, hitLine, playSide, calm
    case slide, fever, repeatPart, rewind, playOn
    case offset

    var id: Self { self }

    var place: Place {
        switch self {
        case .music, .effects, .haptics, .speed, .mirror, .neverFails, .endsOnMistake, .strict, .hidden, .shuffled,
             .rankTarget, .reminder:
            .first
        case .hitSound, .volume, .instrument, .beatHaptics, .ticks, .warning, .lanePan:
            .sound
        case .timingBar, .countIn, .beatLines, .timingRing, .ghost, .hiddenScore, .bigCombo, .backdrop, .fireworks, .noteColors,
             .offbeats, .noteLook, .hitEffect, .judgementText, .hitLine, .playSide, .calm:
            .display
        case .slide, .fever, .repeatPart, .rewind, .playOn:
            .control
        case .offset:
            .timing
        }
    }

    var title: String {
        switch self {
        case .music: "음악"
        case .effects: "효과음"
        case .haptics: "진동"
        case .speed: "노트 속도"
        case .mirror: "좌우 뒤집기"
        case .neverFails: "실패 없이 하기"
        case .endsOnMistake: "한 번 틀리면 끝"
        case .strict: "엄격한 판정"
        case .hidden: "노트 숨기기"
        case .shuffled: "노트 섞기"
        case .rankTarget: "목표 등급"
        case .reminder: "오늘의 도전 알림"
        case .hitSound: "치는 소리"
        case .volume: "소리 크기"
        case .instrument: "멜로디 악기"
        case .beatHaptics: "박자마다 진동"
        case .ticks: "박자마다 똑딱 소리"
        case .warning: "장애물을 소리로 알리기"
        case .lanePan: "레인 쪽에서 들리는 소리"
        case .timingBar: "타이밍 막대"
        case .countIn: "시작할 때 박자 세기"
        case .beatLines: "박자 선"
        case .timingRing: "타이밍 고리"
        case .ghost: "최고 기록 그림자"
        case .hiddenScore: "점수 숨기기"
        case .bigCombo: "콤보를 크게 보기"
        case .backdrop: "배경과 밝기"
        case .fireworks: "콤보 불꽃놀이"
        case .noteColors: "노트 색"
        case .offbeats: "엇박자 노트 색 다르게"
        case .noteLook: "노트 크기와 모양"
        case .hitEffect: "치는 효과와 흔적"
        case .judgementText: "판정 글자"
        case .hitLine: "판정선 높이"
        case .playSide: "레인 위치"
        case .calm: "움직임 줄이기"
        case .slide: "밀어서 피하기"
        case .fever: "피버 모아 두기"
        case .repeatPart: "고른 부분 반복해서 연습"
        case .rewind: "연습에서 틀리면 되감기"
        case .playOn: "깨면 다음 곡 이어서 하기"
        case .offset: "타이밍 보정"
        }
    }

    var words: String {
        switch self {
        case .music, .effects: "소리 끄기 켜기"
        case .volume: "볼륨 음량 음악 효과음"
        case .haptics, .beatHaptics: "햅틱 떨림"
        case .speed: "빠르기 느리게 빠르게"
        case .neverFails: "연습 쉽게 체력"
        case .endsOnMistake: "풀콤보 도전 다시 시작"
        case .strict: "어렵게 Perfect"
        case .hidden, .shuffled: "어렵게 도전"
        case .rankTarget: "S A B"
        case .reminder: "시간 알람"
        case .hitSound: "종 나무 북 손뼉 박수 물방울 멜로디"
        case .instrument: "신시사이저 오르골 오르간 기타"
        case .ticks: "메트로놈"
        case .warning: "경고 피하기"
        case .lanePan: "왼쪽 오른쪽 입체 방향"
        case .timingBar, .timingRing: "빠름 느림 언제"
        case .countIn: "준비 카운트"
        case .ghost: "친구 고스트"
        case .hiddenScore: "집중 등급"
        case .backdrop: "눈 별 꽃잎 단풍 계절 어둡게"
        case .fireworks: "폭죽 축하 콤보"
        case .noteColors: "색약 색맹 구별"
        case .noteLook: "크게 작게 플레이어"
        case .playSide: "한 손 왼손 오른손"
        case .calm: "어지러움 멀미 깜빡임"
        case .slide: "스와이프 손가락"
        case .fever: "번개 스와이프"
        case .repeatPart: "구간 되풀이"
        case .rewind: "실수 다시 뒤로"
        case .playOn: "자동 연속 재생"
        case .offset: "싱크 지연 이어폰 블루투스 박자가 안 맞아요"
        case .hitEffect: "고리 불꽃 별 하트 꽃잎 잔상 무지개"
        case .mirror, .beatLines, .bigCombo, .offbeats, .judgementText, .hitLine: ""
        }
    }

    var toggle: WritableKeyPath<GameSettings, Bool>? {
        switch self {
        case .music: \.playsMusic
        case .effects: \.playsEffects
        case .haptics: \.usesHaptics
        case .mirror: \.mirrorsLanes
        case .neverFails: \.neverFails
        case .endsOnMistake: \.endsOnMistake
        case .strict: \.judgesStrictly
        case .hidden: \.hidesNotes
        case .shuffled: \.shufflesNotes
        case .reminder: \.remindsDaily
        case .beatHaptics: \.vibratesOnBeats
        case .ticks: \.ticksOnBeats
        case .warning: \.warnsBySound
        case .lanePan: \.pansByLane
        case .timingBar: \.showsTimingBar
        case .countIn: \.countsIn
        case .beatLines: \.showsBeatLines
        case .fireworks: \.showsFireworks
        case .timingRing: \.showsTimingRing
        case .ghost: \.showsGhost
        case .hiddenScore: \.hidesScore
        case .bigCombo: \.showsBigCombo
        case .offbeats: \.tintsOffbeats
        case .calm: \.calmsMotion
        case .slide: \.slidesToDodge
        case .fever: \.savesFever
        case .repeatPart: \.repeatsPart
        case .rewind: \.rewindsOnMistake
        case .playOn: \.playsOn
        case .speed, .rankTarget, .hitSound, .volume, .instrument, .backdrop, .noteColors, .noteLook, .hitEffect,
             .judgementText, .hitLine, .playSide, .offset:
            nil
        }
    }

    static func matching(_ text: String) -> [SettingsTopic] {
        let parts = text.lowercased().split(whereSeparator: \.isWhitespace)
        return allCases.filter { topic in
            let searched = "\(topic.title) \(topic.words) \(topic.place.title)".lowercased()
            return parts.allSatisfy { searched.contains($0) }
        }
    }
}
