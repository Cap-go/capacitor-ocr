import CoreGraphics
import XCTest
@testable import OcrPlugin

class OcrTests: XCTestCase {
    func testStripDataUriPrefix() {
        XCTAssertEqual(
            Ocr.stripDataUriPrefix("data:image/png;base64,iVBORw0KGgo="),
            "iVBORw0KGgo="
        )
        XCTAssertEqual(
            Ocr.stripDataUriPrefix("  DATA:IMAGE/JPEG;BASE64, /9j/4AAQ== \n"),
            "/9j/4AAQ=="
        )
        XCTAssertEqual(
            Ocr.stripDataUriPrefix("iVBORw0KGgo="),
            "iVBORw0KGgo="
        )
    }

    func testConvertNormalizedBoundingBox() {
        let normalized = CGRect(x: 0.1, y: 0.2, width: 0.5, height: 0.3)
        let box = Ocr.convertNormalizedBoundingBox(normalized, imageWidth: 1000.0, imageHeight: 2000.0)

        XCTAssertEqual(box["left"] ?? -1, 100.0, accuracy: 0.001)
        XCTAssertEqual(box["top"] ?? -1, 1000.0, accuracy: 0.001)
        XCTAssertEqual(box["width"] ?? -1, 500.0, accuracy: 0.001)
        XCTAssertEqual(box["height"] ?? -1, 600.0, accuracy: 0.001)
    }

    func testExtractWordRanges() {
        let text = "Total  $12.99\tUSD"
        let ranges = Ocr.extractWordRanges(in: text)
        let tokens = ranges.map { String(text[$0]) }

        XCTAssertEqual(tokens, ["Total", "$12.99", "USD"])
    }

    func testIsSupported() {
        let implementation = Ocr()
        XCTAssertTrue(implementation.isSupported())
    }
}
