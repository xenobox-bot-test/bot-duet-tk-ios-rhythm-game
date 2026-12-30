import XCTest
@testable import RhythmDodge

final class InstrumentTests: XCTestCase {
    private let duration = 0.5
    private let sampleRate = 8000.0

    private func samples(of instrument: Instrument, frequency: Double = 440) -> [Double] {
        (0..<Int(duration * sampleRate)).map {
            instrument.sample(frequency: frequency, at: Double($0) / sampleRate, duration: duration)
        }
    }

    func testEachInstrumentSoundsDifferent() {
        XCTAssertEqual(Set(Instrument.allCases.map { samples(of: $0) }).count, Instrument.allCases.count)
    }

    func testNoInstrumentIsMuchLouderThanTheOthers() {
        for instrument in Instrument.allCases {
            for frequency in [440.0, 554, 784] {
                let sound = samples(of: instrument, frequency: frequency)
                let peak = sound.map(abs).max() ?? 0
                XCTAssertGreaterThan(peak, 0.05, instrument.rawValue)
                XCTAssertLessThan(peak, 0.16, instrument.rawValue)
            }
        }
    }

    func testNotesStartAndEndSoftly() {
        for instrument in Instrument.allCases {
            let sound = samples(of: instrument)
            XCTAssertEqual(sound[0], 0, accuracy: 0.001, instrument.rawValue)
            XCTAssertLessThan(abs(sound[sound.count - 1]), 0.02, instrument.rawValue)
        }
    }

    func testTheSongsUseEveryInstrument() {
        XCTAssertEqual(Set(Song.library.map(\.instrument)), Set(Instrument.allCases))
    }

    func testTheInstrumentCourseHasThreeDifferentInstruments() throws {
        let course = try XCTUnwrap(Course.library.first { $0.id == "instruments" })
        XCTAssertEqual(course.songs.map(\.title), ["반딧불 숲", "골목 시장", "오래된 성당"])
        XCTAssertEqual(course.songs.map(\.instrument), [.musicBox, .guitar, .organ])
    }

    func testOnlyTheMelodyChangesWithTheInstrument() {
        var song = Song.library[0]
        let first = SongSynthesizer(song: song, sampleRate: sampleRate).loop()
        song.instrument = .organ
        let second = SongSynthesizer(song: song, sampleRate: sampleRate).loop()
        XCTAssertEqual(first.count, second.count)
        XCTAssertNotEqual(first, second)
        XCTAssertEqual(Chart(song: song, difficulty: .hard).notes, Chart(song: Song.library[0], difficulty: .hard).notes)
    }

    func testAChosenInstrumentReplacesTheSongsOwn() throws {
        let song = Song.library[0]
        XCTAssertEqual(song.voiced(by: nil), song)
        XCTAssertEqual(song.voiced(by: .guitar).instrument, .guitar)
        XCTAssertEqual(song.voiced(by: .guitar).id, song.id)
        var settings = GameSettings()
        XCTAssertNil(settings.melody)
        settings.melody = .musicBox
        let data = try JSONEncoder().encode(settings)
        XCTAssertEqual(try JSONDecoder().decode(GameSettings.self, from: data).melody, .musicBox)
        let unknown = try JSONDecoder().decode(GameSettings.self, from: Data(#"{"melody":"trumpet"}"#.utf8))
        XCTAssertNil(unknown.melody)
    }

    func testCopiesKeepTheInstrument() throws {
        let song = try XCTUnwrap(Song.library.first { $0.instrument == .musicBox })
        XCTAssertEqual(try XCTUnwrap(song.turbo).instrument, .musicBox)
        XCTAssertEqual(song.played(at: 0.75).instrument, .musicBox)
        XCTAssertEqual(song.reseeded(3).instrument, .musicBox)
        XCTAssertEqual(song.renamed("a").instrument, .musicBox)
        XCTAssertEqual(try XCTUnwrap(song.turbo).original, song)
    }
}
