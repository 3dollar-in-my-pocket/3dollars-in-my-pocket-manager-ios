import UIKit
import Combine

extension EditStoreInfoViewModel {
    enum Constant {
        static let maxPhotoCount = 10
    }
    
    struct Input {
        let load = PassthroughSubject<Void, Never>()
        let inputStoreName = PassthroughSubject<String, Never>()
        let selectCategory = PassthroughSubject<Int, Never>()
        let deselectCategory = PassthroughSubject<Int, Never>()
        let didTapAddPhoto = PassthroughSubject<Void, Never>()
        let addPhotos = PassthroughSubject<[UIImage], Never>()
        let deletePhoto = PassthroughSubject<Int, Never>()
        let movePhoto = PassthroughSubject<PhotoMove, Never>()
        let inputSNS = PassthroughSubject<String, Never>()
        let inputContactNumber = PassthroughSubject<String, Never>()
        let didTapSave = PassthroughSubject<Void, Never>()
    }
    
    struct Output {
        let screenName: ScreenName = .editStoreInfo
        let store: CurrentValueSubject<BossStoreResponse, Never>
        let categories = CurrentValueSubject<[StoreFoodCategoryResponse], Never>([])
        let isEnableSaveButton = CurrentValueSubject<Bool, Never>(false)
        let route = PassthroughSubject<Route, Never>()
        let toast = PassthroughSubject<String, Never>()
        let showLoading = PassthroughSubject<Bool, Never>()
        let updatedStore = PassthroughSubject<BossStoreResponse, Never>()
    }
    
    struct Config {
        let store: BossStoreResponse
    }
    
    struct PhotoMove: Equatable {
        let sourceIndex: Int
        let destinationIndex: Int
    }
    
    struct State {
        var store: BossStoreResponse
        var categories: [StoreFoodCategoryResponse] = []
    }
    
    enum Route {
        case showErrorAlert(Error)
        case pop
        case presentPhotoPicker(limit: Int)
    }
    
    struct Dependency {
        let storeRepository: StoreRepository
        let categoryRepository: CategoryRepository
        let imageRepository: ImageRepository
        let logManager: LogManagerProtocol
        
        init(
            storeRepository: StoreRepository = StoreRepositoryImpl(),
            categoryRepository: CategoryRepository = CategoryRepositoryImpl(),
            imageRepository: ImageRepository = ImageRepositoryImpl(),
            logManager: LogManagerProtocol = LogManager.shared
        ) {
            self.storeRepository = storeRepository
            self.categoryRepository = categoryRepository
            self.imageRepository = imageRepository
            self.logManager = logManager
        }
    }
}

final class EditStoreInfoViewModel: BaseViewModel {
    let input = Input()
    let output: Output
    let snsLinkSectionViewModel: SnsLinkSectionViewModel
    private let config: Config
    private let originalStore: BossStoreResponse
    private var state: State
    private let dependency: Dependency
    
    init(config: Config, dependency: Dependency = Dependency()) {
        self.config = config
        self.dependency = dependency
        let originalStore = Self.storeWithFormattedContactNumbers(config.store)
        self.originalStore = originalStore
        self.state = State(store: originalStore)
        self.output = Output(store: .init(originalStore))
        self.snsLinkSectionViewModel = SnsLinkSectionViewModel(
            config: .init(
                storeId: config.store.bossStoreId,
                callbackScheme: Bundle.deeplinkScheme,
                hasSavedAddress: (config.store.snsUrl ?? "").isEmpty.isNot
            )
        )
        super.init()
        
        bind()
    }
    
    private func bind() {
        input.load
            .withUnretained(self)
            .sink { (owner: EditStoreInfoViewModel, _) in
                owner.fetchCategories()
            }
            .store(in: &cancellables)
        
        input.inputStoreName
            .dropFirst()
            .withUnretained(self)
            .sink { (owner: EditStoreInfoViewModel, storeName: String) in
                owner.state.store.name = storeName
                owner.output.isEnableSaveButton.send(owner.validateStore())
            }
            .store(in: &cancellables)
        
        input.selectCategory
            .withUnretained(self)
            .sink { (owner: EditStoreInfoViewModel, index: Int) in
                owner.selectCategory(index: index)
                owner.output.isEnableSaveButton.send(owner.validateStore())
            }
            .store(in: &cancellables)
        
        input.deselectCategory
            .withUnretained(self)
            .sink { (owner: EditStoreInfoViewModel, index: Int) in
                owner.deselectCategory(index: index)
                owner.output.isEnableSaveButton.send(owner.validateStore())
            }
            .store(in: &cancellables)
        
        input.didTapAddPhoto
            .withUnretained(self)
            .sink { (owner: EditStoreInfoViewModel, _) in
                owner.presentPhotoPickerIfNeeded()
            }
            .store(in: &cancellables)
        
        input.addPhotos
            .withUnretained(self)
            .sink { (owner: EditStoreInfoViewModel, photos: [UIImage]) in
                owner.addPhotos(photos: photos)
                owner.output.isEnableSaveButton.send(owner.validateStore())
            }
            .store(in: &cancellables)
        
        input.deletePhoto
            .withUnretained(self)
            .sink { (owner: EditStoreInfoViewModel, index: Int) in
                owner.deletePhoto(index: index)
                owner.output.isEnableSaveButton.send(owner.validateStore())
            }
            .store(in: &cancellables)
        
        input.movePhoto
            .withUnretained(self)
            .sink { (owner: EditStoreInfoViewModel, move: PhotoMove) in
                owner.movePhoto(move)
                owner.output.isEnableSaveButton.send(owner.validateStore())
            }
            .store(in: &cancellables)
        
        input.inputSNS
            .withUnretained(self)
            .sink { (owner: EditStoreInfoViewModel, snsUrl: String) in
                owner.state.store.snsUrl = snsUrl
                owner.output.isEnableSaveButton.send(owner.validateStore())
            }
            .store(in: &cancellables)
        
        input.inputContactNumber
            .withUnretained(self)
            .sink { (owner: EditStoreInfoViewModel, contactNumber: String) in
                owner.updateContactNumber(contactNumber)
                owner.output.isEnableSaveButton.send(owner.validateStore())
            }
            .store(in: &cancellables)
        
        input.didTapSave
            .withUnretained(self)
            .sink { (owner: EditStoreInfoViewModel, _) in
                owner.editStoreInfo()
            }
            .store(in: &cancellables)
    }
    
    private func fetchCategories() {
        Task {
            let result = await dependency.categoryRepository.fetchCategories()
            
            switch result {
            case .success(let categories):
                state.categories = categories
                output.categories.send(categories)
            case .failure(let error):
                output.route.send(.showErrorAlert(error))
            }
        }
    }
    
    private func validateStore() -> Bool {
        return state.store != originalStore
        && state.store.name.isNotEmpty
        && state.store.categories.isNotEmpty
        && state.store.representativeImages.isNotEmpty
    }
    
    private func selectCategory(index: Int) {
        guard let selectedCategory = state.categories[safe: index] else { return }
        
        state.store.categories.append(selectedCategory)
    }
    
    private func deselectCategory(index: Int) {
        guard let deselectedCategory = state.categories[safe: index] else { return }
        
        state.store.categories.removeAll { $0.categoryId == deselectedCategory.categoryId }
    }
    
    private func presentPhotoPickerIfNeeded() {
        if state.store.representativeImages.count < Constant.maxPhotoCount {
            let limit = Constant.maxPhotoCount - state.store.representativeImages.count
            output.route.send(.presentPhotoPicker(limit: limit))
        } else {
            output.toast.send("edit_store_info.toast.maximum_photo".localized)
        }
    }
    
    private func addPhotos(photos: [UIImage]) {
        let bossStoreImages = photos.map { BossStoreImage(image: $0) }
        state.store.representativeImages.insert(contentsOf: bossStoreImages, at: 0)
        output.store.send(state.store)
    }
    
    private func deletePhoto(index: Int) {
        guard state.store.representativeImages[safe: index].isNotNil else { return }
        state.store.representativeImages.remove(at: index)
        output.store.send(state.store)
    }
    
    private func movePhoto(_ move: PhotoMove) {
        let images = state.store.representativeImages
        guard move.sourceIndex != move.destinationIndex,
              images.indices.contains(move.sourceIndex),
              images.indices.contains(move.destinationIndex) else { return }
        
        let image = state.store.representativeImages.remove(at: move.sourceIndex)
        state.store.representativeImages.insert(image, at: move.destinationIndex)
        output.store.send(state.store)
    }
    
    private static func storeWithFormattedContactNumbers(_ store: BossStoreResponse) -> BossStoreResponse {
        var store = store
        store.contactsNumbers = store.contactsNumbers.map {
            BossStoreContactsNumberResponse(number: ContactNumberFormatter.formatIfPhoneNumber($0.number), description: $0.description)
        }
        return store
    }
    
    private func updateContactNumber(_ contactNumber: String) {
        guard contactNumber.isNotEmpty else {
            state.store.contactsNumbers = []
            return
        }
        let description = state.store.contactsNumbers.first?.description
        state.store.contactsNumbers = [.init(number: contactNumber, description: description)]
    }
    
    private func normalizeInputsForSave() {
        state.store.snsUrl = SnsUrlNormalizer.normalize(state.store.snsUrl)
    }
    
    private func editStoreInfo() {
        normalizeInputsForSave()
        output.showLoading.send(true)
        uploadImagesIfNeeded {
            Task { [weak self] in
                guard let self else { return }
                
                let request = state.store.toPatchRequest()
                let result = await dependency.storeRepository.editStore(storeId: state.store.bossStoreId, request: request)
                
                switch result {
                case .success(_):
                    sendEditStoreLog()
                    output.showLoading.send(false)
                    output.updatedStore.send(state.store)
                    output.toast.send("정보가 업데이트 되었습니다")
                    output.route.send(.pop)
                case .failure(let error):
                    output.showLoading.send(false)
                    output.route.send(.showErrorAlert(error))
                }
            }
        }
    }
    
    private func uploadImagesIfNeeded(completion: @escaping (() -> ())) {
        let newImageIndices = state.store.representativeImages.indices.filter {
            state.store.representativeImages[$0].image.isNotNil
        }
        let images = newImageIndices.compactMap { state.store.representativeImages[$0].image }
        
        guard images.isNotEmpty else {
            completion()
            return
        }
        
        Task {
            let imageUploadResult = await dependency.imageRepository.uploadImages(
                images: images, fileType: .store,
                imageType: .jpeg
            )
            
            switch imageUploadResult {
            case .success(let responses):
                for (index, imageUploadResponse) in zip(newImageIndices, responses) {
                    state.store.representativeImages[index] = imageUploadResponse
                }
                completion()
            case .failure(let error):
                output.showLoading.send(false)
                output.route.send(.showErrorAlert(error))
            }
        }
    }
}

extension EditStoreInfoViewModel {
    func sendEditStoreLog() {
        dependency.logManager.sendEvent(.init(
            screen: output.screenName,
            eventName: .editStoreInfo,
            extraParameters: [.storeId: state.store.bossStoreId])
        )
    }
}
