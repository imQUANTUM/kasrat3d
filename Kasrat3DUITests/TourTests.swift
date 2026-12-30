import XCTest

/// Walks through the app like a user and takes a picture of each screen. The pictures go to /tmp/shots.
final class TourTests: XCTestCase {
  private let app = XCUIApplication()

  override func setUp() {
    continueAfterFailure = false
    app.launch()
    XCTAssertTrue(app.staticTexts["682 exercises"].waitForExistence(timeout: 60))
  }

  /// A picture shows more than the message.
  override func record(_ issue: XCTIssue) {
    MainActor.assumeIsolated { shot("99-failed-\(name.filter(\.isLetter))") }
    super.record(issue)
  }

  @MainActor
  func testWithout3D() {
    app.tabBars.buttons["Progress"].tap()
    XCTAssertTrue(app.staticTexts["No workouts done yet"].waitForExistence(timeout: 120))
    shot("20-no-progress")
    app.tabBars.buttons["Settings"].tap()
    app.buttons["Female"].tap()
    app.buttons["Dark"].tap()
    shot("21-settings")
    app.tabBars.buttons["Workouts"].tap()
    app.buttons["New workout"].firstMatch.tap()
    app.buttons["Add exercises"].tap()
    XCTAssertTrue(app.navigationBars["Add exercises"].waitForExistence(timeout: 120))
    let search = app.searchFields.firstMatch
    search.tap()
    search.typeText("pushup")
    app.staticTexts["Push Up"].firstMatch.tap()
    shot("22-picker")
    app.buttons["Add"].firstMatch.tap()
    XCTAssertTrue(app.staticTexts["Push Up"].firstMatch.waitForExistence(timeout: 120))
    app.buttons["Save"].tap()
    XCTAssertTrue(app.staticTexts["My workout"].firstMatch.waitForExistence(timeout: 120))
    shot("23-saved")
    app.tabBars.buttons["Settings"].tap()
    app.buttons["Male"].tap()
    app.buttons["System"].tap()
  }

  @MainActor
  func testExploreAndForm() {
    shot("1-explore")
    app.buttons["Chest"].firstMatch.tap()
    shot("2-chest")
    app.staticTexts["Barbell Bench Press"].firstMatch.tap()
    XCTAssertTrue(app.staticTexts["Common mistakes"].waitForExistence(timeout: 120))
    sleep(6)
    shot("3-exercise")
    app.buttons["Elbows flare out"].firstMatch.tap()
    XCTAssertTrue(app.buttons["Correct form"].waitForExistence(timeout: 30))
    sleep(3)
    shot("4-mistake")
    app.buttons["Correct form"].tap()
    sleep(3)
    shot("5-correct")
    app.buttons["½×"].tap()
    app.buttons["Pause"].tap()
    XCTAssertTrue(app.sliders.firstMatch.waitForExistence(timeout: 30))
    shot("6-paused")
  }

  @MainActor
  func testWorkout() {
    app.tabBars.buttons["Workouts"].tap()
    shot("7-workouts")
    app.staticTexts["Push Day"].firstMatch.tap()
    XCTAssertTrue(app.buttons["Start workout"].waitForExistence(timeout: 30))
    shot("8-push-day")
    app.buttons["Edit"].firstMatch.tap()
    XCTAssertTrue(app.buttons["Add exercises"].waitForExistence(timeout: 30))
    shot("9-editor")
    app.buttons["Cancel"].firstMatch.tap()
    app.buttons["Start workout"].tap()
    XCTAssertTrue(app.buttons["Set done"].waitForExistence(timeout: 120))
    sleep(6)
    shot("10-set")
    app.buttons["Set done"].tap()
    XCTAssertTrue(app.buttons["Skip rest"].waitForExistence(timeout: 30))
    shot("11-rest")
    app.buttons["Skip rest"].tap()
    XCTAssertTrue(app.buttons["Set done"].waitForExistence(timeout: 30))
    app.buttons["Close"].firstMatch.tap()
    app.buttons["Finish and save"].tap()
    app.tabBars.buttons["Progress"].tap()
    XCTAssertTrue(app.staticTexts["History"].waitForExistence(timeout: 30))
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
