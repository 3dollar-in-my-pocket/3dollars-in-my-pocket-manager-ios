import CoreLocation

protocol AddressRepository {
    func getAddressByLocation(location: CLLocation) async -> ApiResult<AddressResponse>
}

final class AddressRepositoryImpl: AddressRepository {
    func getAddressByLocation(location: CLLocation) async -> ApiResult<AddressResponse> {
        return await AddressApi.getAddressByLocation(location: location).asyncRequest()
    }
}
