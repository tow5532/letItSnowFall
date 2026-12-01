import XCTest
@testable import SnowCore

final class ExtrasTests: XCTestCase {
    func testEveryCarolRendersAudibleWithoutClipping() {
        XCTAssertEqual(Carols.all.count, 5)
        for carol in Carols.all {
            XCTAssertFalse(carol.notes.isEmpty, carol.title)
            let samples = Carols.render(carol, sampleRate: 8_000)
            let peak = samples.map(abs).max() ?? 0
            XCTAssertGreaterThan(peak, 0.05, carol.title)
            XCTAssertLessThan(peak, 1.0, carol.title)
        }
    }

    func testEveryWallpaperPaintsDeterministically() {
        XCTAssertEqual(WallpaperPainter.themes.count, 10)
        for theme in WallpaperPainter.themes {
            let a = WallpaperPainter.paint(theme, width: 320, height: 200)
            let b = WallpaperPainter.paint(theme, width: 320, height: 200)
            XCTAssertNotNil(a, theme.name)
            XCTAssertEqual(a?.dataProvider?.data, b?.dataProvider?.data, theme.name)
        }
    }
}
