import XCTest

@testable import _dollar_in_my_pocket_manager

final class ContactNumberFormatterTests: XCTestCase {
    func test_TH1678_TC23_휴대폰번호는_3_4_4로나뉜다() {
        XCTAssertEqual(ContactNumberFormatter.format("01012345678"), "010-1234-5678")
        XCTAssertEqual(ContactNumberFormatter.format("0101234"), "010-1234")
        XCTAssertEqual(ContactNumberFormatter.format("010"), "010")
    }

    func test_TH1678_TC23_서울번호는_2_3_4또는2_4_4로나뉜다() {
        XCTAssertEqual(ContactNumberFormatter.format("021234567"), "02-123-4567")
        XCTAssertEqual(ContactNumberFormatter.format("0212345678"), "02-1234-5678")
    }

    func test_TH1678_TC23_지역번호는_3_3_4또는3_4_4로나뉜다() {
        XCTAssertEqual(ContactNumberFormatter.format("0311234567"), "031-123-4567")
        XCTAssertEqual(ContactNumberFormatter.format("03112345678"), "031-1234-5678")
    }

    func test_TH1678_TC23_안심번호와대표번호() {
        XCTAssertEqual(ContactNumberFormatter.format("050412345678"), "0504-1234-5678")
        XCTAssertEqual(ContactNumberFormatter.format("15881234"), "1588-1234")
        XCTAssertEqual(ContactNumberFormatter.format("16001234"), "1600-1234")
        XCTAssertEqual(ContactNumberFormatter.format("18001234"), "1800-1234")
    }

    func test_TH1678_TC24_붙여넣은문자열은숫자만남겨다시나눈다() {
        XCTAssertEqual(ContactNumberFormatter.format("010 1234 5678"), "010-1234-5678")
        XCTAssertEqual(ContactNumberFormatter.format("010-1234-56789"), "010-1234-5678")
        XCTAssertEqual(ContactNumberFormatter.format("02)123-4567"), "02-123-4567")
    }

    func test_TH1678_TC23_011등옛휴대폰번호는_10자리면3_3_4_11자리면3_4_4로나뉜다() {
        XCTAssertEqual(ContactNumberFormatter.format("0111234567"), "011-123-4567")
        XCTAssertEqual(ContactNumberFormatter.format("01612345678"), "016-1234-5678")
    }

    func test_TH1678_TC24_기존값은완성된전화번호일때만하이픈으로바꾸고나머지는그대로둔다() {
        XCTAssertEqual(ContactNumberFormatter.formatIfPhoneNumber("01012345678"), "010-1234-5678")
        XCTAssertEqual(ContactNumberFormatter.formatIfPhoneNumber("02 123 4567"), "02-123-4567")
        XCTAssertEqual(ContactNumberFormatter.formatIfPhoneNumber("02-123-4567(내선 12)"), "02-123-4567(내선 12)")
        XCTAssertEqual(ContactNumberFormatter.formatIfPhoneNumber("카톡 문의"), "카톡 문의")
        XCTAssertEqual(ContactNumberFormatter.formatIfPhoneNumber("0101234"), "0101234")
    }
}
