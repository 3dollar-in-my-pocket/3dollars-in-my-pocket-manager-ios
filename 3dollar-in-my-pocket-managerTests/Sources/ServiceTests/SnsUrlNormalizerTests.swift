import XCTest

@testable import _dollar_in_my_pocket_manager

final class SnsUrlNormalizerTests: XCTestCase {
    func test_TH1678_TC25_스킴이없으면_https를붙이고앞뒤공백을지운다() {
        XCTAssertEqual(SnsUrlNormalizer.normalize("  instagram.com/boss "), "https://instagram.com/boss")
    }

    func test_TH1678_TC25_http나https가있으면_대소문자와관계없이그대로둔다() {
        XCTAssertEqual(SnsUrlNormalizer.normalize("http://blog.naver.com/boss"), "http://blog.naver.com/boss")
        XCTAssertEqual(SnsUrlNormalizer.normalize("HTTPS://instagram.com/boss"), "HTTPS://instagram.com/boss")
    }

    func test_TH1678_TC25_비어있거나공백뿐이면_빈값으로둔다() {
        XCTAssertEqual(SnsUrlNormalizer.normalize("   "), "")
        XCTAssertEqual(SnsUrlNormalizer.normalize(""), "")
        XCTAssertNil(SnsUrlNormalizer.normalize(nil))
    }
}
