import XCTest

/// Walks through the app like a user and takes a picture of each screen. The pictures go to /tmp/shots.
final class TourTests: XCTestCase {
  private let app = XCUIApplication()

  override func setUp() {
    continueAfterFailure = false
    app.launch()
    XCTAssertTrue(app.staticTexts["682 exercises"].waitForExistence(timeout: 60))
  }

  @MainActor
  func testExploreAndForm() {
    shot("1-explore")
    app.buttons["Chest"].firstMatch.tap()
    shot("2-chest")
    app.staticTexts["Barbell Bench Press"].firstMatch.tap()
    XCTAssertTrue(app.staticTexts["Common mistakes"].waitForExistence(timeout: 20))
    sleep(6)
    shot("3-exercise")
    app.buttons["Elbows flare out"].firstMatch.tap()
    XCTAssertTrue(app.buttons["Correct form"].waitForExistence(timeout: 5))
    sleep(3)
    shot("4-mistake")
    app.buttons["Correct form"].tap()
    sleep(3)
    shot("5-correct")
    app.buttons["½×"].tap()
    app.buttons["Pause"].tap()
    XCTAssertTrue(app.sliders.firstMatch.waitForExistence(timeout: 5))
    shot("6-paused")
  }

  @MainActor
  func testWorkout() {
    app.tabBars.buttons["Workouts"].tap()
    shot("7-workouts")
    app.staticTexts["Push Day"].firstMatch.tap()
    XCTAssertTrue(app.buttons["Start workout"].waitForExistence(timeout: 5))
    shot("8-push-day")
    app.buttons["Edit"].firstMatch.tap()
    XCTAssertTrue(app.buttons["Add exercises"].waitForExistence(timeout: 5))
    shot("9-editor")
    app.buttons["Cancel"].firstMatch.tap()
    app.buttons["Start workout"].tap()
    XCTAssertTrue(app.buttons["Set done"].waitForExistence(timeout: 20))
    sleep(6)
    shot("10-set")
    app.buttons["Set done"].tap()
    XCTAssertTrue(app.buttons["Skip rest"].waitForExistence(timeout: 5))
    shot("11-rest")
    app.buttons["Skip rest"].tap()
    XCTAssertTrue(app.buttons["Set done"].waitForExistence(timeout: 5))
    app.buttons["Close"].firstMatch.tap()
    app.buttons["Finish and save"].tap()
    app.tabBars.buttons["Progress"].tap()
    XCTAssertTrue(app.staticTexts["History"].waitForExistence(timeout: 5))
    shot("12-progress")
    app.tabBars.buttons["Settings"].tap()
    shot("13-settings")
  }

  @MainActor
  private func shot(_ name: String) {
    sleep(1)
    let data = XCUIScreen.main.screenshot().pngRepresentation
    let folder = URL(fileURLWithPath: "/tmp/shots")
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try? data.write(to: folder.appendingPathComponent("\(name).png"))
  }
}
