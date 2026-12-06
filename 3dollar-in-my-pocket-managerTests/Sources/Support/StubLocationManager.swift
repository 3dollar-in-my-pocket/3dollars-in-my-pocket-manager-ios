import CoreLocation
import Foundation

@testable import _dollar_in_my_pocket_manager

final class StubLocationManager: CLLocationManager {
    private enum Constant {
        static let awaitingRetryInterval: TimeInterval = 0.005
    }

    var stubbedLocation = CLLocation(latitude: 37.497941, longitude: 127.027616)
    private var retainedDelegate: CLLocationManagerDelegate?

    override var delegate: CLLocationManagerDelegate? {
        get { retainedDelegate }
        set { retainedDelegate = newValue }
    }

    override static func locationServicesEnabled() -> Bool {
        true
    }

    override var authorizationStatus: CLAuthorizationStatus {
        .authorizedWhenInUse
    }

    override func startUpdatingLocation() {
        deliverLocationWhenAwaiting(stubbedLocation)
    }

    override func stopUpdatingLocation() {}

    override func startUpdatingHeading() {}

    private func deliverLocationWhenAwaiting(_ location: CLLocation) {
        DispatchQueue.main.asyncAfter(deadline: .now() + Constant.awaitingRetryInterval) { [weak self] in
            guard let self, let locationDelegate = retainedDelegate as? LocationManagerDelegate else { return }
            guard locationDelegate.continuation != nil else {
                deliverLocationWhenAwaiting(location)
                return
            }
            locationDelegate.locationManager(self, didUpdateLocations: [location])
        }
    }
}
