import CoreLocation

@testable import _dollar_in_my_pocket_manager

final class MockLocationRequester: LocationRequesting {
    var result: Result<CLLocation, Error> = .failure(MockError.notStubbed())

    func requestLocation() async throws -> CLLocation {
        try result.get()
    }
}
