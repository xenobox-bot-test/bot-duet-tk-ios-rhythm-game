import CoreGraphics

struct FieldLayout: Equatable {
    let size: CGSize
    var hitLine = HitLineHeight.normal

    var laneWidth: CGFloat {
        size.width / CGFloat(Lane.allCases.count)
    }

    var hitLineY: CGFloat {
        size.height * CGFloat(hitLine.ratio)
    }

    var spawnY: CGFloat {
        size.height + 40
    }

    func x(of lane: Lane) -> CGFloat {
        laneWidth * (CGFloat(lane.rawValue) + 0.5)
    }

    func y(progress: Double) -> CGFloat {
        spawnY + (hitLineY - spawnY) * CGFloat(progress)
    }

    func lane(atX x: CGFloat) -> Lane {
        guard laneWidth > 0 else {
            return .center
        }
        let index = Int((x / laneWidth).rounded(.down))
        return Lane(rawValue: min(max(index, 0), Lane.allCases.count - 1)) ?? .center
    }

    func height(duration: Double, approachTime: Double) -> CGFloat {
        (spawnY - hitLineY) * CGFloat(duration / approachTime)
    }
}
