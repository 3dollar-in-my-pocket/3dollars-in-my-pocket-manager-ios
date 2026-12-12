import CoreLocation
import Foundation

@testable import _dollar_in_my_pocket_manager

final class MockStoreRepository: StoreRepository {
    var fetchMyStoreResult: ApiResult<BossStoreResponse> = .failure(MockError.notStubbed())
    var openStoreResult: ApiResult<String> = .failure(MockError.notStubbed())
    var closeStoreResult: ApiResult<String> = .failure(MockError.notStubbed())
    var renewStoreResult: ApiResult<String> = .failure(MockError.notStubbed())
    var fetchAroundStoresResult: ApiResult<[BossStoreSimpleResponse]> = .failure(MockError.notStubbed())
    var editStoreResult: ApiResult<String> = .failure(MockError.notStubbed())

    private(set) var editStoreRequests: [BossStorePatchRequest] = []
    private(set) var openStoreCallCount = 0
    private(set) var closeStoreCallCount = 0

    func fetchMyStore() async -> ApiResult<BossStoreResponse> {
        fetchMyStoreResult
    }

    func openStore(storeId: String, location: CLLocation) async -> ApiResult<String> {
        openStoreCallCount += 1
        return openStoreResult
    }

    func closeStore(storeId: String) async -> ApiResult<String> {
        closeStoreCallCount += 1
        return closeStoreResult
    }

    func renewStore(storeId: String, location: CLLocation) async -> ApiResult<String> {
        renewStoreResult
    }

    func fetchAroundStores(location: CLLocation, distance: Int) async -> ApiResult<[BossStoreSimpleResponse]> {
        fetchAroundStoresResult
    }

    func editStore(storeId: String, request: BossStorePatchRequest) async -> ApiResult<String> {
        editStoreRequests.append(request)
        return editStoreResult
    }
}
