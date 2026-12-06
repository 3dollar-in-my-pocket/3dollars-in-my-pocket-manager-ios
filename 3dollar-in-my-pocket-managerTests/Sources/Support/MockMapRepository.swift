import Foundation

@testable import _dollar_in_my_pocket_manager

final class MockMapRepository: MapRepository {
    struct SearchAddressCall: Equatable {
        let latitude: Double
        let longitude: Double
    }

    var searchAddressResult: ApiResult<String> = .failure(MockError.notStubbed())

    private let lock = NSLock()
    private var _searchAddressCalls: [SearchAddressCall] = []

    var searchAddressCalls: [SearchAddressCall] {
        lock.withLock { _searchAddressCalls }
    }

    func searchAddress(latitude: Double, longitude: Double) async -> ApiResult<String> {
        lock.withLock {
            _searchAddressCalls.append(.init(latitude: latitude, longitude: longitude))
        }
        return searchAddressResult
    }
}
