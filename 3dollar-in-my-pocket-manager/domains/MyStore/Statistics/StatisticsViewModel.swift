import Foundation
import Combine

extension StatisticsViewModel {
    struct Input {
        let viewDidLoad = PassthroughSubject<Void, Never>()
        let refresh = PassthroughSubject<Void, Never>()
        let didTapReview = PassthroughSubject<Int, Never>()
        let didTapMoreReview = PassthroughSubject<Void, Never>()
    }
    
    struct Output {
        let screenName: ScreenName = .statistics
        let sections = CurrentValueSubject<[StatisticsSection], Never>([])
        let route = PassthroughSubject<Route, Never>()
    }
    
    struct Relay {
        let didTapPhoto = PassthroughSubject<(review: StoreReviewResponse, index: Int), Never>()
    }
    
    struct State {
        var store: BossStoreResponse? = nil
        var reviews: ContentListWithCursorAndCount<StoreReviewResponse>?
    }
    
    enum Route {
        case presentPhotoDetail(PhotoDetailViewModel)
        case pushReviewList(ReviewListViewModel)
        case pushReviewDetail(ReviewDetailViewModel)
        case showErrorAlert(Error)
    }
    
    struct Dependency {
        let storeRepository: StoreRepository
        let reviewRepository: ReviewRepository
        let logManager: LogManagerProtocol
        let preference: Preference
        let globalEventService: GlobalEventServiceType
        
        init(
            storeRepository: StoreRepository = StoreRepositoryImpl(),
            reviewRepository: ReviewRepository = ReviewRepositoryImpl(),
            logManager: LogManagerProtocol = LogManager.shared,
            preference: Preference = .shared,
            globalEventService: GlobalEventServiceType = GlobalEventService.shared
        ) {
            self.storeRepository = storeRepository
            self.reviewRepository = reviewRepository
            self.logManager = logManager
            self.preference = preference
            self.globalEventService = globalEventService
        }
    }
}

final class StatisticsViewModel: BaseViewModel {
    let input = Input()
    let output = Output()
    private let relay = Relay()
    private var state = State()
    private let dependency: Dependency
    
    init(dependency: Dependency = Dependency()) {
        self.dependency = dependency
        
        super.init()
        
        bind()
        bindRelay()
        bindGlobalEvent()
    }
    
    private func bind() {
        Publishers.Merge(input.viewDidLoad, input.refresh)
            .withUnretained(self)
            .sink { (owner: StatisticsViewModel, _) in
                owner.fetchDatas()
            }
            .store(in: &cancellables)
        
        input.didTapMoreReview
            .withUnretained(self)
            .sink { (owner: StatisticsViewModel, _) in
                owner.pushReviewList()
            }
            .store(in: &cancellables)
        
        input.didTapReview
            .withUnretained(self)
            .sink { (owner: StatisticsViewModel, index: Int) in
                owner.pushReviewDetail(index: index)
            }
            .store(in: &cancellables)
    }
    
    private func bindRelay() {
        relay.didTapPhoto
            .withUnretained(self)
            .sink { (owner: StatisticsViewModel, data) in
                let (review, index) = data
                owner.presentPhotoDetail(review: review, index: index)
            }
            .store(in: &cancellables)
    }
    
    private func bindGlobalEvent() {
        dependency.globalEventService.didUpdateReview
            .withUnretained(self)
            .sink { (owner: StatisticsViewModel, review: StoreReviewResponse) in
                guard let targetIndex = owner.state.reviews?.contents.firstIndex(where: { $0.reviewId == review.reviewId }) else { return }
                owner.state.reviews?.contents[targetIndex] = review
                owner.output.sections.send(owner.createSections())
            }
            .store(in: &cancellables)
    }
    
    private func fetchDatas() {
        Task {
            do {
                let myStore = try await dependency.storeRepository.fetchMyStore().get()
                state.store = myStore
                state.reviews = myStore.reviews
                
                output.sections.send(createSections())
            } catch {
                output.route.send(.showErrorAlert(error))
            }
        }
    }
    
    private func createSections() -> [StatisticsSection] {
        var sections: [StatisticsSection] = []
        if let reviews = state.reviews {
            let totalReviewCount = reviews.cursor.totalCount
            let headerType = StatisticsSectionType.review(
                totalReviewCount: totalReviewCount,
                rating: state.store?.rating ?? 0
            )
            
            if reviews.contents.isEmpty {
                sections.append(.init(type: headerType, items: [.emptyReview]))
            } else {
                let cellViewModels = reviews.contents.map { createReviewItemViewModel(review: $0) }
                let items: [StatisticsSectionItem] = cellViewModels.map { .review($0) }
                sections.append(.init(type: headerType, items: items))
            }
        }
        
        return sections
    }
    
    private func createReviewItemViewModel(review: StoreReviewResponse) ->  ReviewItemViewModel {
        let config = ReviewItemViewModel.Config(review: review)
        let viewModel = ReviewItemViewModel(config: config)
        
        viewModel.output.didTapPhoto
            .subscribe(relay.didTapPhoto)
            .store(in: &viewModel.cancellables)
        return viewModel
    }
    
    private func presentPhotoDetail(review: StoreReviewResponse, index: Int) {
        let config = PhotoDetailViewModel.Config(images: review.images, currentIndex: index)
        let viewModel = PhotoDetailViewModel(config: config)
        output.route.send(.presentPhotoDetail(viewModel))
    }
    
    private func pushReviewList() {
        let viewModel = ReviewListViewModel()
        output.route.send(.pushReviewList(viewModel))
    }
    
    private func pushReviewDetail(index: Int) {
        guard let review = state.reviews?.contents[safe: index] else { return }
        let config = ReviewDetailViewModel.Config(reviewId: review.reviewId)
        let viewModel = ReviewDetailViewModel(config: config)
        
        output.route.send(.pushReviewDetail(viewModel))
    }
}
