import XCTest

final class CalculatorTests: AppTestCase {
    override func setUp() async throws {
        try await super.setUp()
        XCUIDevice.shared.orientation = .portrait
        open(expecting: "Result 0")
    }

    override func tearDown() async throws {
        XCUIDevice.shared.orientation = .portrait
    }

    func testPortrait() throws {
        press("1", "2", "5", "Multiply", "8", "Equals")
        expect("Result 1,000")
        press("Subtract", "2", "7", "4", "Equals")
        expect("Result 726")
        press("Divide", "0", "Equals")
        expect("Cannot divide by zero.")
        press("1", "9", "Percent")
        expect("Result 0.19")
        press("Multiply", "2", "5", "0", "0")
        expect("Expression 0.19 ×")
        try screenshot("portrait")
        press("Equals")
        expect("Result 475")

        tap("Calculation history")
        expect("1,000 − 274")
        try screenshot("history")
    }

    func testLandscape() throws {
        XCUIDevice.shared.orientation = .landscapeLeft
        press("2", "Square root")
        expect("Result 1.41421356")
        press("Square")
        expect("Result 2")
        press("Pi", "Multiply", "6")
        for key in ["Sine", "Euler's number", "All clear", "Clear", "0"] where app.buttons[key].exists {
            XCTAssertTrue(app.buttons[key].isHittable, "\(key) is outside the screen")
        }
        press("Equals")
        expect("Result 18.84955592")
        try screenshot("landscape")
    }

    private func press(_ keys: String...) {
        for key in keys { tap(key) }
    }
}
