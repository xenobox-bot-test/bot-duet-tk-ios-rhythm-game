import SpriteKit
import XCTest
@testable import RhythmDodge

@MainActor
final class SceneRenderTests: XCTestCase {
    private struct Pixel {
        let red: Int
        let green: Int
        let blue: Int
    }

    private struct Bitmap {
        let width: Int
        let height: Int
        let bytes: [UInt8]

        init(_ image: CGImage) throws {
            let width = image.width
            let height = image.height
            var bytes = [UInt8](repeating: 0, count: width * height * 4)
            try bytes.withUnsafeMutableBytes { buffer in
                let context = try XCTUnwrap(CGContext(
                    data: buffer.baseAddress,
                    width: width,
                    height: height,
                    bitsPerComponent: 8,
                    bytesPerRow: width * 4,
                    space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                ))
                context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            }
            self.width = width
            self.height = height
            self.bytes = bytes
        }

        func pixel(at point: CGPoint, in size: CGSize) -> Pixel {
            let x = min(Int(point.x / size.width * CGFloat(width)), width - 1)
            let y = min(Int((1 - point.y / size.height) * CGFloat(height)), height - 1)
            let index = (y * width + x) * 4
            return Pixel(red: Int(bytes[index]), green: Int(bytes[index + 1]), blue: Int(bytes[index + 2]))
        }
    }

    func testBeatsAndObstaclesAreDrawnInTheirLanes() throws {
        let size = CGSize(width: 300, height: 600)
        let notes = [
            Note(id: 0, kind: .beat, lane: .left, time: 1.5),
            Note(id: 1, kind: .obstacle, lane: .right, time: 1.5)
        ]
        let chart = Chart(notes: notes, approachTime: 1, duration: 5)
        let scene = GameScene(session: GameSession(chart: chart), size: size)
        scene.update(100)
        scene.update(101)

        let view = SKView(frame: CGRect(origin: .zero, size: size))
        let texture = try XCTUnwrap(view.texture(from: scene, crop: CGRect(origin: .zero, size: size)))
        let bitmap = try Bitmap(texture.cgImage())
        let layout = FieldLayout(size: size)
        let y = layout.y(progress: 0.5)

        let beat = bitmap.pixel(at: CGPoint(x: layout.x(of: .left), y: y), in: size)
        XCTAssertGreaterThan(beat.green, beat.red + 30)
        let obstacle = bitmap.pixel(at: CGPoint(x: layout.x(of: .right) + layout.laneWidth * 0.3, y: y), in: size)
        XCTAssertGreaterThan(obstacle.red, obstacle.green + 60)
        let cross = bitmap.pixel(at: CGPoint(x: layout.x(of: .right), y: y), in: size)
        XCTAssertGreaterThan(min(cross.red, cross.green, cross.blue), 200)
        let empty = bitmap.pixel(at: CGPoint(x: layout.x(of: .center), y: y), in: size)
        XCTAssertLessThan(max(empty.red, empty.green), 40)
        let player = bitmap.pixel(at: CGPoint(x: layout.x(of: .center), y: layout.hitLineY + 6), in: size)
        XCTAssertGreaterThan(min(player.red, player.green, player.blue), 200)
    }
}
