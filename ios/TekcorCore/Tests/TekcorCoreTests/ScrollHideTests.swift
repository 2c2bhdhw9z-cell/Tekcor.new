import XCTest
@testable import TekcorCore

final class ScrollHideTests: XCTestCase {
    func testHidesGoingDownShowsGoingUpAndAtTheTop() {
        XCTAssertTrue(ScrollHide.next(hidden: false, old: 100, new: 120))
        XCTAssertFalse(ScrollHide.next(hidden: true, old: 300, new: 280))
        XCTAssertTrue(ScrollHide.next(hidden: true, old: 300, new: 302))   // jitter keeps it hidden
        XCTAssertFalse(ScrollHide.next(hidden: false, old: 300, new: 298))
        XCTAssertFalse(ScrollHide.next(hidden: true, old: 20, new: 4))      // back at the top
        XCTAssertFalse(ScrollHide.next(hidden: false, old: 0, new: 6))      // a tiny pull at the top
    }
}
