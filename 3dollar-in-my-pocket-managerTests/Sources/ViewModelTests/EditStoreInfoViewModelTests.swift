import Combine
import UIKit
import XCTest

@testable import _dollar_in_my_pocket_manager

final class EditStoreInfoViewModelTests: XCTestCase {
    private var cancellables = Set<AnyCancellable>()

    override func tearDown() {
        cancellables.removeAll()
        super.tearDown()
    }

    func test_TH1678_TC20_사진을옮기면_순서가바뀌고저장버튼이켜진다() throws {
        let store = try FixtureLoader.decode(BossStoreResponse.self, from: "BossStoreResponse", overriding: [
            "categories": [[
                "categoryId": "BUNGEOPPANG",
                "name": "붕어빵",
                "imageUrl": "",
                "description": "",
                "classification": ["type": "SNACK", "description": "간식"],
                "isNew": false
            ]]
        ])
        let viewModel = EditStoreInfoViewModel(config: .init(store: store), dependency: makeDependency())

        viewModel.input.movePhoto.send(.init(sourceIndex: 1, destinationIndex: 0))

        XCTAssertEqual(viewModel.output.store.value.representativeImages.map(\.imageUrl), [
            "https://example.com/store-2.png",
            "https://example.com/store-1.png"
        ])
        XCTAssertTrue(viewModel.output.isEnableSaveButton.value)
    }

    func test_TH1678_TC20_범위밖으로옮기면_무시한다() throws {
        let viewModel = EditStoreInfoViewModel(config: .init(store: try makeStore()), dependency: makeDependency())

        viewModel.input.movePhoto.send(.init(sourceIndex: 0, destinationIndex: 5))

        XCTAssertEqual(viewModel.output.store.value.representativeImages.map(\.imageUrl), [
            "https://example.com/store-1.png",
            "https://example.com/store-2.png"
        ])
    }

    @MainActor
    func test_TH1678_TC21_새사진을기존사진뒤로옮기고저장하면_업로드결과가새사진자리에들어간다() async throws {
        let storeRepository = MockStoreRepository()
        storeRepository.editStoreResult = .success("OK")
        let imageRepository = MockImageRepository()
        imageRepository.uploadImagesResult = .success([
            BossStoreImage(imageUrl: "https://example.com/uploaded-1.png"),
            BossStoreImage(imageUrl: "https://example.com/uploaded-2.png")
        ])
        let newImageA = makeImage()
        let newImageB = makeImage()
        let viewModel = EditStoreInfoViewModel(
            config: .init(store: try makeStore()),
            dependency: makeDependency(storeRepository: storeRepository, imageRepository: imageRepository)
        )
        viewModel.input.addPhotos.send([newImageA, newImageB])
        viewModel.input.movePhoto.send(.init(sourceIndex: 0, destinationIndex: 3))

        viewModel.input.didTapSave.send(())

        try await waitUntil { storeRepository.editStoreRequests.count == 1 }
        let uploadedImages = try XCTUnwrap(imageRepository.uploadedImages.first)
        XCTAssertEqual(uploadedImages.count, 2)
        XCTAssertTrue(uploadedImages[0] === newImageB)
        XCTAssertTrue(uploadedImages[1] === newImageA)
        XCTAssertEqual(storeRepository.editStoreRequests.first?.representativeImages?.map(\.imageUrl), [
            "https://example.com/uploaded-1.png",
            "https://example.com/store-1.png",
            "https://example.com/store-2.png",
            "https://example.com/uploaded-2.png"
        ])
    }

    @MainActor
    func test_TH1678_TC24_TC25_저장하면_연락처는하이픈으로SNS는https를붙여보낸다() async throws {
        let storeRepository = MockStoreRepository()
        storeRepository.editStoreResult = .success("OK")
        let viewModel = EditStoreInfoViewModel(
            config: .init(store: try makeStore()),
            dependency: makeDependency(storeRepository: storeRepository)
        )
        viewModel.input.inputSNS.send(" instagram.com/new ")
        viewModel.input.inputContactNumber.send("0212345678")

        viewModel.input.didTapSave.send(())

        try await waitUntil { storeRepository.editStoreRequests.count == 1 }
        let request = try XCTUnwrap(storeRepository.editStoreRequests.first)
        XCTAssertEqual(request.snsUrl, "https://instagram.com/new")
        XCTAssertEqual(request.contactsNumbers?.map(\.number), ["02-1234-5678"])
    }

    @MainActor
    func test_TH1678_TC25_SNS를지우고저장하면_빈값으로보낸다() async throws {
        let storeRepository = MockStoreRepository()
        storeRepository.editStoreResult = .success("OK")
        let viewModel = EditStoreInfoViewModel(
            config: .init(store: try makeStore()),
            dependency: makeDependency(storeRepository: storeRepository)
        )
        viewModel.input.inputSNS.send("  ")

        viewModel.input.didTapSave.send(())

        try await waitUntil { storeRepository.editStoreRequests.count == 1 }
        XCTAssertEqual(storeRepository.editStoreRequests.first?.snsUrl, "")
    }

    private func makeStore() throws -> BossStoreResponse {
        try FixtureLoader.decode(BossStoreResponse.self, from: "BossStoreResponse")
    }

    private func makeImage() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).image { context in
            UIColor.gray.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        }
    }

    private func makeDependency(
        storeRepository: MockStoreRepository = MockStoreRepository(),
        imageRepository: MockImageRepository = MockImageRepository()
    ) -> EditStoreInfoViewModel.Dependency {
        EditStoreInfoViewModel.Dependency(
            storeRepository: storeRepository,
            categoryRepository: MockCategoryRepository(),
            imageRepository: imageRepository,
            logManager: MockLogManager()
        )
    }
}
