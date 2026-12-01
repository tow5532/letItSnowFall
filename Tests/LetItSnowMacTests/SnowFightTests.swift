import XCTest
@testable import LetItSnowMac

final class SnowFightTests: XCTestCase {
    /// 화면 없이 장면을 seconds초 동안 60fps로 돌린다. 매 프레임 check를 부른다.
    private func run(_ scene: SnowScene, seconds: Double, check: (SnowScene) -> Void = { _ in }) {
        var t = 1.0
        for _ in 0..<Int(seconds * 60) {
            scene.update(t)
            check(scene)
            t += 1.0 / 60
        }
    }

    func testSpawnedSnowmenSurviveLandingAndThrowAtEachOther() {
        let scene = SnowScene(size: CGSize(width: 1200, height: 800))
        scene.amount = .light
        scene.spawnSnowman(atX: 300)
        scene.spawnSnowman(atX: 900)

        var threw = false
        run(scene, seconds: 12) { if !$0.shots.isEmpty { threw = true } }

        XCTAssertEqual(scene.toys.filter(\.isSnowman).count, 2, "새로 만든 눈사람이 떨어지며 부서지면 안 된다")
        XCTAssertTrue(threw, "12초 안에 한 번은 던져야 한다")
    }

    func testFightOffMeansNoThrows() {
        let scene = SnowScene(size: CGSize(width: 1200, height: 800))
        scene.fightEnabled = false
        scene.spawnSnowman(atX: 300)
        scene.spawnSnowman(atX: 900)
        run(scene, seconds: 10) { XCTAssertTrue($0.shots.isEmpty) }
    }
}
