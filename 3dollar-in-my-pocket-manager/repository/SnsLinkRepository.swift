import Foundation

protocol SnsLinkRepository {
    func fetchSnsLinks(storeId: String) async -> ApiResult<SnsLinkListResponse>

    func startSnsLinkAuthorization(
        storeId: String,
        snsPlatform: String,
        input: SnsLinkAuthorizationRequest
    ) async -> ApiResult<SnsLinkAuthorizationResponse>

    func connectSnsLink(storeId: String, snsPlatform: String, input: SnsLinkConnectRequest) async -> ApiResult<SnsLinkResponse>

    func deleteSnsLink(storeId: String, snsLinkId: String) async -> ApiResult<String>
}

final class SnsLinkRepositoryImpl: SnsLinkRepository {
    func fetchSnsLinks(storeId: String) async -> ApiResult<SnsLinkListResponse> {
        return await SnsLinkApi.fetchSnsLinks(storeId: storeId).asyncRequest()
    }

    func startSnsLinkAuthorization(
        storeId: String,
        snsPlatform: String,
        input: SnsLinkAuthorizationRequest
    ) async -> ApiResult<SnsLinkAuthorizationResponse> {
        return await SnsLinkApi.startSnsLinkAuthorization(storeId: storeId, snsPlatform: snsPlatform, input: input).asyncRequest()
    }

    func connectSnsLink(storeId: String, snsPlatform: String, input: SnsLinkConnectRequest) async -> ApiResult<SnsLinkResponse> {
        return await SnsLinkApi.connectSnsLink(storeId: storeId, snsPlatform: snsPlatform, input: input).asyncRequest()
    }

    func deleteSnsLink(storeId: String, snsLinkId: String) async -> ApiResult<String> {
        return await SnsLinkApi.deleteSnsLink(storeId: storeId, snsLinkId: snsLinkId).asyncRequest()
    }
}
