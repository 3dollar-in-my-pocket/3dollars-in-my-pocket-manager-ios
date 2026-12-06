import XCTest

@testable import _dollar_in_my_pocket_manager

final class DeepLinkDestinationTests: XCTestCase {
    private let scheme = "dollars-manager"

    func test_TH1697_TC1_home링크면_홈으로이동한다() {
        XCTAssertEqual(destination("dollars-manager://home"), .home)
    }

    func test_TH1697_TC2_storePreferences링크면_영업설정으로이동한다() {
        XCTAssertEqual(destination("dollars-manager://store-preferences"), .storePreferences)
    }

    func test_TH1697_TC3_my링크면_설정마이탭으로이동한다() {
        XCTAssertEqual(destination("dollars-manager://my"), .setting)
    }

    func test_TH1697_TC4_store링크의tab값이면_대응하는가게관리하위탭으로이동한다() {
        let expectedSubTabs: [String: MyPageSubTabType] = [
            "info": .info,
            "reviews": .statistics,
            "news": .notice,
            "messages": .message,
            "coupons": .coupon
        ]

        for (tabValue, subTab) in expectedSubTabs {
            XCTAssertEqual(destination("dollars-manager://store?tab=\(tabValue)"), .store(subTab), tabValue)
        }
    }

    func test_TH1697_TC5_store링크에tab이없으면_가게정보로이동한다() {
        XCTAssertEqual(destination("dollars-manager://store"), .store(.info))
    }

    func test_TH1697_TC5_store링크의tab이모르는값이면_가게정보로이동한다() {
        XCTAssertEqual(destination("dollars-manager://store?tab=statistics"), .store(.info))
        XCTAssertEqual(destination("dollars-manager://store?tab="), .store(.info))
    }

    func test_TH1697_TC7_reviewList링크는_그대로리뷰목록으로이동한다() {
        XCTAssertEqual(destination("dollars-manager://reviewList"), .reviewList)
    }

    func test_TH1697_TC8_모르는경로면_무시한다() {
        XCTAssertNil(destination("dollars-manager://unknown-path"))
        XCTAssertNil(destination("dollars-manager://"))
    }

    func test_TH1697_TC8_다른스킴이면_무시한다() {
        XCTAssertNil(destination("dollars-manager-dev://home"))
        XCTAssertNil(destination("https://threedollars.co.kr/home"))
    }

    private func destination(_ urlString: String) -> DeepLinkDestination? {
        DeepLinkDestination(urlString: urlString, scheme: scheme)
    }
}
