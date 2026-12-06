import Foundation

@testable import _dollar_in_my_pocket_manager

final class MockCategoryRepository: CategoryRepository {
    var fetchCategoriesResult: ApiResult<[StoreFoodCategoryResponse]> = .success([])

    func fetchCategories() async -> ApiResult<[StoreFoodCategoryResponse]> {
        fetchCategoriesResult
    }
}
