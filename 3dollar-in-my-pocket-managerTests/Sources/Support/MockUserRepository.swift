import Foundation

@testable import _dollar_in_my_pocket_manager

final class MockUserRepository: UserRepository {
    var fetchUserResult: ApiResult<BossWithSettingsResponse> = .failure(MockError.notStubbed())
    var updateAccountSettingsResult: ApiResult<String> = .failure(MockError.notStubbed())
    private(set) var fetchUserCallCount = 0

    func fetchUser() async -> ApiResult<BossWithSettingsResponse> {
        fetchUserCallCount += 1
        return fetchUserResult
    }

    func updateAccountSettings(input: BossSettingPatchRequest) async -> ApiResult<String> {
        updateAccountSettingsResult
    }
}
