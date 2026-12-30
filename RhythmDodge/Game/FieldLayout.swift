import CoreGraphics

struct FieldLayout: Equatable {
    static let slideMargin = 0.2
    static let feverSwipe: CGFloat = 60

    var size: CGSize
    var hitLine = HitLineHeight.normal
    var side = PlaySide.full

    var width: CGFloat {
        size.width * CGFloat(side.widthRatio)
    }

    var minX: CGFloat {
        side == .right ? size.width - width : 0
    }

    var midX: CGFloat {
        minX + width / 2
    }

    var laneWidth: CGFloat {
        width / CGFloat(Lane.allCases.count)
    }

    var hitLineY: CGFloat {
        size.height * CGFloat(hitLine.ratio)
    }

    var spawnY: CGFloat {
        size.height + 40
    }

    func x(of lane: Lane) -> CGFloat {
        leadingX(of: lane) + laneWidth / 2
    }

    func x(atLanePosition position: Double) -> CGFloat {
        minX + laneWidth * CGFloat(position + 0.5)
    }

    func leadingX(of lane: Lane) -> CGFloat {
        minX + laneWidth * CGFloat(lane.rawValue)
    }

    func y(progress: Double) -> CGFloat {
        spawnY + (hitLineY - spawnY) * CGFloat(progress)
    }

    func lane(atX x: CGFloat) -> Lane {
        guard laneWidth > 0 else {
            return .center
        }
        let index = Int(((x - minX) / laneWidth).rounded(.down))
        return Lane(rawValue: min(max(index, 0), Lane.allCases.count - 1)) ?? .center
    }

    func isFeverSwipe(from start: CGFloat, to end: CGFloat) -> Bool {
        end - start >= Self.feverSwipe
    }

    func slideLane(from lane: Lane, toX x: CGFloat) -> Lane? {
        let margin = laneWidth * CGFloat(Self.slideMargin)
        guard x < leadingX(of: lane) - margin || x > leadingX(of: lane) + laneWidth + margin else {
            return nil
        }
        let reached = self.lane(atX: x)
        return reached == lane ? nil : reached
    }

    func height(duration: Double, approachTime: Double) -> CGFloat {
        (spawnY - hitLineY) * CGFloat(duration / approachTime)
    }
}
