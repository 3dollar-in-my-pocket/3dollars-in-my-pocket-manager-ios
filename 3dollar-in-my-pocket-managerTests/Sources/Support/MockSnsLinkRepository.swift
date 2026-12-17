import Foundation

@testable import _dollar_in_my_pocket_manager

final class MockSnsLinkRepository: SnsLinkRepository {
    struct StartAuthorizationCall: Equatable {
        let storeId: String
        let snsPlatform: String
        let returnUrl: String
    }

    struct ConnectCall: Equatable {
        let storeId: String
        let snsPlatform: String
        let input: SnsLinkConnectRequest
    }

    struct DeleteCall: Equatable {
        let storeId: String
        let snsLinkId: String
    }

    var fetchSnsLinksResults: [ApiResult<SnsLinkListResponse>] = []
    var startSnsLinkAuthorizationResult: ApiResult<SnsLinkAuthorizationResponse> = .failure(MockError.notStubbed())
    var connectSnsLinkResult: ApiResult<SnsLinkResponse> = .failure(MockError.notStubbed())
    var deleteSnsLinkResult: ApiResult<String> = .failure(MockError.notStubbed())

    private(set) var fetchSnsLinksCallCount = 0
    private(set) var startAuthorizationCalls: [StartAuthorizationCall] = []
    private(set) var connectCalls: [ConnectCall] = []
    private(set) var deleteCalls: [DeleteCall] = []

    func fetchSnsLinks(storeId: String) async -> ApiResult<SnsLinkListResponse> {
        fetchSnsLinksCallCount += 1
        guard fetchSnsLinksResults.isEmpty == false else {
            return .failure(MockError.notStubbed())
        }
        return fetchSnsLinksResults.count > 1 ? fetchSnsLinksResults.removeFirst() : fetchSnsLinksResults[0]
    }

    func startSnsLinkAuthorization(
        storeId: String,
        snsPlatform: String,
        input: SnsLinkAuthorizationRequest
    ) async -> ApiResult<SnsLinkAuthorizationResponse> {
        startAuthorizationCalls.append(.init(storeId: storeId, snsPlatform: snsPlatform, returnUrl: input.returnUrl))
        return startSnsLinkAuthorizationResult
    }

    func connectSnsLink(storeId: String, snsPlatform: String, input: SnsLinkConnectRequest) async -> ApiResult<SnsLinkResponse> {
        connectCalls.append(.init(storeId: storeId, snsPlatform: snsPlatform, input: input))
        return connectSnsLinkResult
    }

    func deleteSnsLink(storeId: String, snsLinkId: String) async -> ApiResult<String> {
        deleteCalls.append(.init(storeId: storeId, snsLinkId: snsLinkId))
        return deleteSnsLinkResult
    }
}
