import Foundation

@testable import _dollar_in_my_pocket_manager

final class MockUserRepository: UserRepository {
    var fetchUserResult: ApiResult<BossWithSettingsResponse> = .failure(MockError.notStubbed())
    var updateAccountSettingsResult: ApiResult<String> = .failure(MockError.notStubbed())
    var fetchUserDelayNanoseconds: UInt64 = 0
    private(set) var fetchUserCallCount = 0

    func fetchUser() async -> ApiResult<BossWithSettingsResponse> {
        fetchUserCallCount += 1
        if fetchUserDelayNanoseconds > 0 {
            try? await Task.sleep(nanoseconds: fetchUserDelayNanoseconds)
        }
        return fetchUserResult
    }

    func updateAccountSettings(input: BossSettingPatchRequest) async -> ApiResult<String> {
        updateAccountSettingsResult
    }
}
