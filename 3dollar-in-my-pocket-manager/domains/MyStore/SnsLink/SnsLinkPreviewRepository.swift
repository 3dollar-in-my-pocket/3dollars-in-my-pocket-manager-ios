import Foundation

extension SnsLinkItem {
    static func preview(platform: SnsPlatform, status: SnsLinkStatus) -> SnsLinkItem {
        SnsLinkItem(id: "\(platform.rawValue)-\(status.rawValue)", platform: platform, username: "bungeo.lab", status: status)
    }
}

extension SnsLinkResponse {
    static func preview(platform: SnsPlatform, status: SnsLinkStatus) -> SnsLinkResponse {
        SnsLinkResponse(
            snsLinkId: "\(platform.rawValue)-\(status.rawValue)",
            snsPlatform: platform.rawValue,
            status: status.rawValue,
            username: "bungeo.lab",
            connectedAt: "2026-12-13T14:05:00"
        )
    }
}

final class SnsLinkPreviewRepository: SnsLinkRepository {
    private let links: [SnsLinkResponse]

    init(links: [SnsLinkResponse]) {
        self.links = links
    }

    func fetchSnsLinks(storeId: String) async -> ApiResult<SnsLinkListResponse> {
        .success(SnsLinkListResponse(contents: links))
    }

    func startSnsLinkAuthorization(
        storeId: String,
        snsPlatform: String,
        input: SnsLinkAuthorizationRequest
    ) async -> ApiResult<SnsLinkAuthorizationResponse> {
        .failure(ApiError.emptyData)
    }

    func connectSnsLink(storeId: String, snsPlatform: String, input: SnsLinkConnectRequest) async -> ApiResult<SnsLinkResponse> {
        .failure(ApiError.emptyData)
    }

    func deleteSnsLink(storeId: String, snsLinkId: String) async -> ApiResult<String> {
        .success("OK")
    }
}
