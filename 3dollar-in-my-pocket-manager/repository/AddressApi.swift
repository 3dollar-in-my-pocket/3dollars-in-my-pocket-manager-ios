import CoreLocation

import Alamofire

enum AddressApi {
    case getAddressByLocation(location: CLLocation)
}

extension AddressApi: ApiRequest {
    var path: String {
        switch self {
        case .getAddressByLocation:
            return "/v1/addresses/by-location"
        }
    }

    var method: HTTPMethod {
        switch self {
        case .getAddressByLocation:
            return .get
        }
    }

    var parameters: Parameters? {
        switch self {
        case .getAddressByLocation(let location):
            return [
                "latitude": location.coordinate.latitude,
                "longitude": location.coordinate.longitude
            ]
        }
    }
}
