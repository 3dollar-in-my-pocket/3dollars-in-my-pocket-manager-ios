import Combine
import UIKit
import XCTest

@testable import _dollar_in_my_pocket_manager

final class EditMenuViewModelTests: XCTestCase {
    func test_TH1678_TC28_개수를입력하면_저장버튼이켜지고0이나빈값은개수없음이다() throws {
        let viewModel = EditMenuViewModel(config: .init(store: try makeStore()), dependency: makeDependency())

        viewModel.input.inputMenuCount.send((index: 0, count: 5))
        XCTAssertTrue(viewModel.output.isEnableSaveButton.value)

        viewModel.input.inputMenuCount.send((index: 0, count: 0))
        XCTAssertFalse(viewModel.output.isEnableSaveButton.value)

        viewModel.input.inputMenuCount.send((index: 0, count: nil))
        XCTAssertFalse(viewModel.output.isEnableSaveButton.value)
    }

    @MainActor
    func test_TH1678_TC28_개수를넣고저장하면_요청메뉴에개수가담긴다() async throws {
        let storeRepository = MockStoreRepository()
        storeRepository.editStoreResult = .success("OK")
        let viewModel = EditMenuViewModel(config: .init(store: try makeStore()), dependency: makeDependency(storeRepository: storeRepository))

        viewModel.input.inputMenuCount.send((index: 1, count: 3))
        viewModel.input.didTapSave.send(())

        try await waitUntil(timeout: 5) { storeRepository.editStoreRequests.count == 1 }
        XCTAssertEqual(storeRepository.editStoreRequests.first?.menus?.map(\.count), [nil, 3])
    }

    @MainActor
    func test_TH1678_TC29_사진을새로고른메뉴도_저장하면제자리를지킨다() async throws {
        let storeRepository = MockStoreRepository()
        storeRepository.editStoreResult = .success("OK")
        let imageRepository = MockImageRepository()
        imageRepository.uploadImagesResult = .success([BossStoreImage(imageUrl: "https://example.com/uploaded-1.png")])
        let viewModel = EditMenuViewModel(
            config: .init(store: try makeStore()),
            dependency: makeDependency(storeRepository: storeRepository, imageRepository: imageRepository)
        )

        viewModel.input.addPhoto.send((index: 0, photo: makeImage()))
        viewModel.input.didTapSave.send(())

        try await waitUntil(timeout: 5) { storeRepository.editStoreRequests.count == 1 }
        let menus = try XCTUnwrap(storeRepository.editStoreRequests.first?.menus)
        XCTAssertEqual(menus.map(\.name), ["팥붕어빵", "슈크림붕어빵"])
        XCTAssertEqual(menus.map { $0.image?.imageUrl }, ["https://example.com/uploaded-1.png", "https://example.com/menu-2.png"])
        XCTAssertEqual(imageRepository.uploadedImages.first?.count, 1)
    }

    func test_TH1678_TC29_기존사진메뉴에새사진을고르면_새사진으로바뀐다() throws {
        let viewModel = EditMenuViewModel(config: .init(store: try makeStore()), dependency: makeDependency())
        let photo = makeImage()

        viewModel.input.addPhoto.send((index: 1, photo: photo))

        let image = try XCTUnwrap(viewModel.output.menus.value[1].image)
        XCTAssertNil(image.imageUrl)
        XCTAssertTrue(image.image === photo)
    }

    func test_TH1678_TC30_메뉴를옮기면_순서가바뀌고저장버튼이켜진다() throws {
        let viewModel = EditMenuViewModel(config: .init(store: try makeStore()), dependency: makeDependency())

        viewModel.input.moveMenu.send(.init(sourceIndex: 1, destinationIndex: 0))

        XCTAssertEqual(viewModel.output.menus.value.map(\.name), ["슈크림붕어빵", "팥붕어빵"])
        XCTAssertTrue(viewModel.output.isEnableSaveButton.value)

        viewModel.input.moveMenu.send(.init(sourceIndex: 0, destinationIndex: 1))

        XCTAssertEqual(viewModel.output.menus.value.map(\.name), ["팥붕어빵", "슈크림붕어빵"])
        XCTAssertFalse(viewModel.output.isEnableSaveButton.value)
    }

    @MainActor
    func test_TH1678_TC30_순서를바꿔저장하면_바뀐순서로요청한다() async throws {
        let storeRepository = MockStoreRepository()
        storeRepository.editStoreResult = .success("OK")
        let viewModel = EditMenuViewModel(config: .init(store: try makeStore()), dependency: makeDependency(storeRepository: storeRepository))

        viewModel.input.moveMenu.send(.init(sourceIndex: 1, destinationIndex: 0))
        viewModel.input.didTapSave.send(())

        try await waitUntil(timeout: 5) { storeRepository.editStoreRequests.count == 1 }
        XCTAssertEqual(storeRepository.editStoreRequests.first?.menus?.map(\.name), ["슈크림붕어빵", "팥붕어빵"])
    }

    func test_TH1678_TC30_범위를벗어난이동은_무시된다() throws {
        let viewModel = EditMenuViewModel(config: .init(store: try makeStore()), dependency: makeDependency())

        viewModel.input.moveMenu.send(.init(sourceIndex: 0, destinationIndex: 7))

        XCTAssertEqual(viewModel.output.menus.value.map(\.name), ["팥붕어빵", "슈크림붕어빵"])
        XCTAssertFalse(viewModel.output.isEnableSaveButton.value)
    }

    @MainActor
    func test_TH1678_TC29_중간에끼운새사진메뉴들도_저장하면각자제자리와제사진을지킨다() async throws {
        let storeRepository = MockStoreRepository()
        storeRepository.editStoreResult = .success("OK")
        let imageRepository = MockImageRepository()
        imageRepository.uploadImagesResult = .success([
            BossStoreImage(imageUrl: "https://example.com/uploaded-b.png"),
            BossStoreImage(imageUrl: "https://example.com/uploaded-d.png")
        ])
        let photoB = makeImage()
        let photoD = makeImage()
        var store = try makeStore()
        store.menus = [
            BossStoreMenu(image: BossStoreImage(imageUrl: "https://example.com/a.png"), name: "A", price: 1000),
            BossStoreMenu(image: BossStoreImage(image: photoB), name: "B", price: 1000),
            BossStoreMenu(image: BossStoreImage(imageUrl: "https://example.com/c.png"), name: "C", price: 1000),
            BossStoreMenu(image: BossStoreImage(image: photoD), name: "D", price: 1000)
        ]
        let viewModel = EditMenuViewModel(
            config: .init(store: store),
            dependency: makeDependency(storeRepository: storeRepository, imageRepository: imageRepository)
        )

        viewModel.input.inputMenuPrice.send((index: 0, price: 1500))
        viewModel.input.didTapSave.send(())

        try await waitUntil(timeout: 5) { storeRepository.editStoreRequests.count == 1 }
        let uploadedImages = try XCTUnwrap(imageRepository.uploadedImages.first)
        XCTAssertEqual(uploadedImages.count, 2)
        XCTAssertTrue(uploadedImages[0] === photoB)
        XCTAssertTrue(uploadedImages[1] === photoD)
        let menus = try XCTUnwrap(storeRepository.editStoreRequests.first?.menus)
        XCTAssertEqual(menus.map(\.name), ["A", "B", "C", "D"])
        XCTAssertEqual(menus.map { $0.image?.imageUrl }, [
            "https://example.com/a.png",
            "https://example.com/uploaded-b.png",
            "https://example.com/c.png",
            "https://example.com/uploaded-d.png"
        ])
    }

    @MainActor
    func test_TH1678_TC29_업로드응답이모자라면_저장하지않고에러를띄운다() async throws {
        let storeRepository = MockStoreRepository()
        storeRepository.editStoreResult = .success("OK")
        let imageRepository = MockImageRepository()
        imageRepository.uploadImagesResult = .success([])
        let viewModel = EditMenuViewModel(
            config: .init(store: try makeStore()),
            dependency: makeDependency(storeRepository: storeRepository, imageRepository: imageRepository)
        )
        var didShowError = false
        let cancellable = viewModel.output.route.sink { route in
            if case .showErrorAlert = route {
                didShowError = true
            }
        }

        viewModel.input.addPhoto.send((index: 0, photo: makeImage()))
        viewModel.input.didTapSave.send(())

        try await waitUntil(timeout: 5) { didShowError }
        XCTAssertTrue(storeRepository.editStoreRequests.isEmpty)
        cancellable.cancel()
    }

    func test_TH1678_TC28_개수입력값은_숫자만남기고앞자리0을지우며4자리까지다() {
        XCTAssertEqual(EditMenuViewModel.sanitizedCountText("5"), "5")
        XCTAssertEqual(EditMenuViewModel.sanitizedCountText("0"), "")
        XCTAssertEqual(EditMenuViewModel.sanitizedCountText("007"), "7")
        XCTAssertEqual(EditMenuViewModel.sanitizedCountText("12a3"), "123")
        XCTAssertEqual(EditMenuViewModel.sanitizedCountText("99999999999999999999"), "9999")
    }

    func test_TH1678_TC28_개수가있으면_개수와원을함께표시한다() {
        XCTAssertEqual(MenuPriceText.make(price: 2000, count: 5), "5개 2,000원")
        XCTAssertEqual(MenuPriceText.make(price: 2000, count: nil), "2,000")
    }

    @MainActor
    func test_TH1728_TC1_사진없이이름과가격만넣은메뉴를저장하면_경고없이imageUrl없는메뉴로저장한다() async throws {
        let storeRepository = MockStoreRepository()
        storeRepository.editStoreResult = .success("OK")
        let imageRepository = MockImageRepository()
        let viewModel = EditMenuViewModel(
            config: .init(store: try makeStore()),
            dependency: makeDependency(storeRepository: storeRepository, imageRepository: imageRepository)
        )
        var warningIndices: [Int] = []
        let cancellable = viewModel.output.showWarning.sink { warningIndices.append($0) }

        viewModel.input.didTapAddMenu.send(())
        viewModel.input.inputMenuName.send((index: 2, name: "어묵"))
        viewModel.input.inputMenuPrice.send((index: 2, price: 1000))
        viewModel.input.didTapSave.send(())

        try await waitUntil(timeout: 5) { storeRepository.editStoreRequests.count == 1 }
        let menus = try XCTUnwrap(storeRepository.editStoreRequests.first?.menus)
        XCTAssertEqual(menus.map(\.name), ["팥붕어빵", "슈크림붕어빵", "어묵"])
        XCTAssertNil(menus[2].image?.imageUrl)
        XCTAssertTrue(warningIndices.isEmpty)
        XCTAssertTrue(imageRepository.uploadedImages.isEmpty)
        cancellable.cancel()
    }

    func test_TH1728_TC2_이름이나가격이비면_그메뉴에경고를띄우고저장하지않는다() throws {
        let storeRepository = MockStoreRepository()
        let viewModel = EditMenuViewModel(
            config: .init(store: try makeStore()),
            dependency: makeDependency(storeRepository: storeRepository)
        )
        var warningIndices: [Int] = []
        let cancellable = viewModel.output.showWarning.sink { warningIndices.append($0) }

        viewModel.input.didTapAddMenu.send(())
        viewModel.input.inputMenuName.send((index: 2, name: "어묵"))
        viewModel.input.didTapSave.send(())

        viewModel.input.inputMenuName.send((index: 2, name: ""))
        viewModel.input.inputMenuPrice.send((index: 2, price: 1000))
        viewModel.input.didTapSave.send(())

        XCTAssertEqual(warningIndices, [2, 2])
        XCTAssertTrue(storeRepository.editStoreRequests.isEmpty)
        cancellable.cancel()
    }

    func test_TH1728_TC2_사진이없어도이름과가격이있으면_유효한메뉴다() {
        var menu = Menu()
        menu.name = "어묵"
        menu.price = 1000

        XCTAssertTrue(menu.isValid)

        menu.price = 0

        XCTAssertFalse(menu.isValid)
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
    ) -> EditMenuViewModel.Dependency {
        EditMenuViewModel.Dependency(
            storeRepository: storeRepository,
            imageRepository: imageRepository,
            logManager: MockLogManager()
        )
    }
}
