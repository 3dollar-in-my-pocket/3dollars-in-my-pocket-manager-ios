import Foundation

@testable import _dollar_in_my_pocket_manager

final class MockPreferenceRepository: PreferenceRepository {
    var fetchPreferenceResult: ApiResult<StorePreferenceResponse> = .failure(MockError.notStubbed())
    var updatePreferenceResult: ApiResult<String> = .failure(MockError.notStubbed())
    private(set) var fetchPreferenceCallCount = 0

    func fetchPreference(storeId: String) async -> ApiResult<StorePreferenceResponse> {
        fetchPreferenceCallCount += 1
        return fetchPreferenceResult
    }

    func updatePreference(storeId: String, storePreferencePatchRequest: StorePreferencePatchRequest) async -> ApiResult<String> {
        updatePreferenceResult
    }
}
