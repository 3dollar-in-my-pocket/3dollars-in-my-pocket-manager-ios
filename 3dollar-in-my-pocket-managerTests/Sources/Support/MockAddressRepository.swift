import CoreLocation
import Foundation

@testable import _dollar_in_my_pocket_manager

final class MockAddressRepository: AddressRepository {
    struct Response {
        let result: ApiResult<AddressResponse>
        let delayNanoseconds: UInt64
    }

    var responses: [Response] = []
    var defaultResult: ApiResult<AddressResponse> = .failure(MockError.notStubbed())

    private let lock = NSLock()
    private var requestedLocations: [CLLocation] = []

    var requestedCoordinates: [CLLocationCoordinate2D] {
        lock.withLock { requestedLocations.map(\.coordinate) }
    }

    func getAddressByLocation(location: CLLocation) async -> ApiResult<AddressResponse> {
        let response: Response? = lock.withLock {
            let index = requestedLocations.count
            requestedLocations.append(location)
            return index < responses.count ? responses[index] : nil
        }
        guard let response else { return defaultResult }
        if response.delayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: response.delayNanoseconds)
        }
        return response.result
    }
}
