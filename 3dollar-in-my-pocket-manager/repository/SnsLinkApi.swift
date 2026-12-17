import Alamofire

enum SnsLinkApi {
    case fetchSnsLinks(storeId: String)
    case startSnsLinkAuthorization(storeId: String, snsPlatform: String, input: SnsLinkAuthorizationRequest)
    case connectSnsLink(storeId: String, snsPlatform: String, input: SnsLinkConnectRequest)
    case deleteSnsLink(storeId: String, snsLinkId: String)
}

extension SnsLinkApi: ApiRequest {
    var path: String {
        switch self {
        case .fetchSnsLinks(let storeId):
            return "/v1/boss/store/\(storeId)/sns-links"
        case .startSnsLinkAuthorization(let storeId, let snsPlatform, _):
            return "/v1/boss/store/\(storeId)/sns-link/\(snsPlatform)/authorization"
        case .connectSnsLink(let storeId, let snsPlatform, _):
            return "/v1/boss/store/\(storeId)/sns-link/\(snsPlatform)"
        case .deleteSnsLink(let storeId, let snsLinkId):
            return "/v1/boss/store/\(storeId)/sns-link/\(snsLinkId)"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .fetchSnsLinks:
            return .get
        case .startSnsLinkAuthorization, .connectSnsLink:
            return .post
        case .deleteSnsLink:
            return .delete
        }
    }

    var parameters: Parameters? {
        switch self {
        case .fetchSnsLinks, .deleteSnsLink:
            return nil
        case .startSnsLinkAuthorization(_, _, let input):
            return input.toDictionary
        case .connectSnsLink(_, _, let input):
            return input.toDictionary
        }
    }
}
