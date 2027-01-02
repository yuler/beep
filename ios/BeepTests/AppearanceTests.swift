import UIKit
import XCTest
@testable import Beep

final class AppearanceTests: XCTestCase {
    func testThemeModeMapsToUserInterfaceStyle() {
        XCTAssertEqual(AppThemeMode.system.userInterfaceStyle, .unspecified)
        XCTAssertEqual(AppThemeMode.light.userInterfaceStyle, .light)
        XCTAssertEqual(AppThemeMode.dark.userInterfaceStyle, .dark)
    }
}
