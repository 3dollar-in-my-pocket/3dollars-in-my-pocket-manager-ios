import CoreLocation
import Foundation

final class StubLocationManager: CLLocationManager {
    var stubbedLocation = CLLocation(latitude: 37.497941, longitude: 127.027616)

    override static func locationServicesEnabled() -> Bool {
        true
    }

    override var authorizationStatus: CLAuthorizationStatus {
        .authorizedWhenInUse
    }

    override func startUpdatingLocation() {
        let location = stubbedLocation
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            delegate?.locationManager?(self, didUpdateLocations: [location])
        }
    }

    override func stopUpdatingLocation() {}
}
