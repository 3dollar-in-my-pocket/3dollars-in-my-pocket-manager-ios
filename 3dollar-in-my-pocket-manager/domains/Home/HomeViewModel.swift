import CoreLocation
import Combine

extension HomeViewModel {
    enum Constant {
        static let aroundDistance = 1
        static let maximumOpenDistance: Double = 100
        static let addressRefetchMinimumDistance: CLLocationDistance = 30
        static let addressDebounceInterval: DispatchQueue.SchedulerTimeType.Stride = .milliseconds(700)
    }
    
    struct Input {
        let load = PassthroughSubject<Void, Never>()
        let didTapShowOtherStore = PassthroughSubject<Void, Never>()
        let didTapCurrentLocation = PassthroughSubject<Void, Never>()
        let didTapSalesToggle = PassthroughSubject<Void, Never>()
        let moveCamera = PassthroughSubject<CLLocation, Never>()
        let cameraWillMove = PassthroughSubject<Void, Never>()
        let cameraIdle = PassthroughSubject<CLLocation, Never>()
        let didTapOperationSetting = PassthroughSubject<Void, Never>()
        let didTapAutoOpenCloseGuide = PassthroughSubject<Void, Never>()
        let didTapOtherStoreMarker = PassthroughSubject<String, Never>()
        let didTapMap = PassthroughSubject<Void, Never>()
    }
    
    struct Output {
        let screen: ScreenName = .home
        let address = CurrentValueSubject<String, Never>("")
        let isShowOtherStore = CurrentValueSubject<Bool, Never>(false)
        let myLocation = CurrentValueSubject<CLLocation?, Never>(nil)
        let cameraLocation = CurrentValueSubject<CLLocation?, Never>(nil)
        let store = CurrentValueSubject<BossStoreResponse?, Never>(nil)
        let aroundStores = PassthroughSubject<[BossStoreSimpleResponse], Never>()
        let selectedOtherStore = CurrentValueSubject<OtherStoreBubble?, Never>(nil)
        let isShowAutoOpenCloseGuide = CurrentValueSubject<Bool, Never>(false)
        let route = PassthroughSubject<Route, Never>()
    }
    
    struct State {
        var autoOpenCloseControl: Bool?
        var aroundStores: [BossStoreSimpleResponse] = []
        var idleCameraLocation: CLLocation?
        var lastAddressLocation: CLLocation?
        var latestAddressRequestId = 0
        
        var isAutoOpen: Bool {
            return autoOpenCloseControl ?? false
        }
    }
    
    struct Dependency {
        let addressRepository: AddressRepository
        let storeRepository: StoreRepository
        let preferenceRepository: PreferenceRepository
        let locationManager: LocationRequesting
        var preference: Preference
        let logManager: LogManagerProtocol
        let globalEventService: GlobalEventServiceType
        let addressDebounceInterval: DispatchQueue.SchedulerTimeType.Stride
        
        init(
            addressRepository: AddressRepository = AddressRepositoryImpl(),
            storeRepository: StoreRepository = StoreRepositoryImpl(),
            preferenceRepository: PreferenceRepository = PreferenceRepositoryImpl(),
            locationManager: LocationRequesting = CLLocationManager(),
            preference: Preference = Preference.shared,
            logManager: LogManagerProtocol = LogManager.shared,
            globalEventService: GlobalEventServiceType = GlobalEventService.shared,
            addressDebounceInterval: DispatchQueue.SchedulerTimeType.Stride = Constant.addressDebounceInterval
        ) {
            self.addressRepository = addressRepository
            self.storeRepository = storeRepository
            self.preferenceRepository = preferenceRepository
            self.locationManager = locationManager
            self.preference = preference
            self.logManager = logManager
            self.globalEventService = globalEventService
            self.addressDebounceInterval = addressDebounceInterval
        }
    }
    
    enum Route {
        case showInvalidPositionAlert
        case showErrorAlert(Error)
        case pushOperationSetting
        case presentAutoAlert
    }
}

final class HomeViewModel: BaseViewModel {
    let input = Input()
    let output = Output()
    private var state = State()
    private let dependency: Dependency
    
    init(dependency: Dependency = Dependency()) {
        self.dependency = dependency
        super.init()
        bind()
    }
    
    private func bind() {
        input.load
            .withUnretained(self)
            .sink { (owner: HomeViewModel, _) in
                owner.fetchCurrentLocation()
                owner.fetchMyStoreInfo()
            }
            .store(in: &cancellables)
        
        input.didTapCurrentLocation
            .withUnretained(self)
            .sink { (owner: HomeViewModel, _) in
                owner.fetchCurrentLocation()
            }
            .store(in: &cancellables)
        
        input.didTapShowOtherStore
            .withUnretained(self)
            .sink { (owner: HomeViewModel, _) in
                let showOtherStore = !owner.output.isShowOtherStore.value
                owner.sendClickShowOtherStoreEvent(showOtherStore: showOtherStore)
                owner.output.isShowOtherStore.send(showOtherStore)
                
                if showOtherStore, let myLocation = owner.output.myLocation.value {
                    owner.fetchAroundStores(location: myLocation)
                } else {
                    owner.updateAroundStores([])
                }
            }
            .store(in: &cancellables)
        
        input.didTapSalesToggle
            .withUnretained(self)
            .sink { (owner: HomeViewModel, _) in
                if let store = owner.output.store.value,
                   store.openStatus.status == .open {
                    
                    if owner.state.isAutoOpen {
                        owner.output.route.send(.presentAutoAlert)
                    } else {
                        owner.closeStore()
                    }
                } else {
                    if owner.isInRightPosition() {
                        owner.openStore()
                    } else {
                        owner.output.route.send(.showInvalidPositionAlert)
                    }
                }
            }
            .store(in: &cancellables)
        
        input.moveCamera
            .withUnretained(self)
            .sink { (owner: HomeViewModel, location: CLLocation) in
                owner.output.cameraLocation.send(location)
                if owner.output.isShowOtherStore.value {
                    owner.fetchAroundStores(location: location)
                }
            }
            .store(in: &cancellables)
        
        input.didTapOperationSetting
            .map { Route.pushOperationSetting }
            .subscribe(output.route)
            .store(in: &cancellables)
        
        input.didTapAutoOpenCloseGuide
            .withUnretained(self)
            .sink { (owner: HomeViewModel, _) in
                owner.sendClickAutoOpenCloseSettingGuideEvent()
                owner.output.route.send(.pushOperationSetting)
            }
            .store(in: &cancellables)
        
        input.didTapOtherStoreMarker
            .withUnretained(self)
            .sink { (owner: HomeViewModel, bossStoreId: String) in
                owner.selectOtherStore(bossStoreId: bossStoreId)
            }
            .store(in: &cancellables)
        
        input.didTapMap
            .withUnretained(self)
            .sink { (owner: HomeViewModel, _) in
                owner.output.selectedOtherStore.send(nil)
            }
            .store(in: &cancellables)
        
        bindAddressUpdates()
    }
    
    private func bindAddressUpdates() {
        input.cameraIdle
            .withUnretained(self)
            .sink { (owner: HomeViewModel, location: CLLocation) in
                owner.state.idleCameraLocation = location
            }
            .store(in: &cancellables)
        
        let cameraWillMove = input.cameraWillMove.map { Optional<CLLocation>.none }
        let cameraIdle = input.cameraIdle.map { Optional($0) }
        
        cameraWillMove.merge(with: cameraIdle)
            .debounce(for: dependency.addressDebounceInterval, scheduler: DispatchQueue.main)
            .compactMap { $0 }
            .withUnretained(self)
            .filter { (owner: HomeViewModel, _) in owner.output.myLocation.value != nil }
            .sink { (owner: HomeViewModel, location: CLLocation) in
                owner.fetchAddressIfNeeded(location: owner.addressLocation(cameraLocation: location))
            }
            .store(in: &cancellables)
    }
    
    private func fetchCurrentLocation() {
        Task { @MainActor in
            do {
                let location = try await dependency.locationManager.requestLocation()
                
                output.cameraLocation.send(location)
                output.myLocation.send(location)
                fetchAddress(location: addressLocation(cameraLocation: location))
            } catch {
                output.route.send(.showErrorAlert(error))
                output.cameraLocation.send(.gangnamStation)
                output.myLocation.send(.gangnamStation)
                fetchAddress(location: addressLocation(cameraLocation: .gangnamStation))
            }
        }
    }
    
    private func addressLocation(cameraLocation: CLLocation) -> CLLocation {
        guard let store = output.store.value,
              store.openStatus.status == .open,
              let storeLocation = store.location else { return cameraLocation }
        
        return CLLocation(latitude: storeLocation.latitude, longitude: storeLocation.longitude)
    }
    
    private func fetchAddressIfNeeded(location: CLLocation) {
        if let lastAddressLocation = state.lastAddressLocation,
           lastAddressLocation.distance(from: location) < Constant.addressRefetchMinimumDistance {
            return
        }
        requestAddress(location: location, reportsFailure: false)
    }
    
    private func fetchAddress(location: CLLocation) {
        requestAddress(location: location, reportsFailure: true)
    }
    
    private func requestAddress(location: CLLocation, reportsFailure: Bool) {
        state.lastAddressLocation = location
        state.latestAddressRequestId += 1
        let requestId = state.latestAddressRequestId
        
        Task { @MainActor [weak self] in
            guard let self else { return }
            let result = await dependency.addressRepository.getAddressByLocation(location: location)
            
            guard requestId == state.latestAddressRequestId else { return }
            
            switch result {
            case .success(let response):
                if let fullAddress = response.fullAddress, fullAddress.isEmpty.isNot {
                    output.address.send(fullAddress)
                } else if reportsFailure {
                    output.address.send(Strings.locationAddressUnknown)
                } else {
                    state.lastAddressLocation = nil
                }
            case .failure(let error):
                state.lastAddressLocation = nil
                if reportsFailure {
                    output.route.send(.showErrorAlert(error))
                }
            }
        }
    }
    
    private func fetchMyStoreInfo() {
        Task { @MainActor in
            let result = await dependency.storeRepository.fetchMyStore()
            
            switch result {
            case .success(let storeInfo):
                output.store.send(storeInfo)
                updateAutoOpenCloseGuide()
                fetchAddressOfOpenStoreIfNeeded()
                dependency.preference.storeId = storeInfo.bossStoreId
                dependency.preference.storeName = storeInfo.name
                fetchPreference()
            case .failure(let error):
                output.route.send(.showErrorAlert(error))
            }
        }
    }
    
    private func fetchAroundStores(location: CLLocation) {
        Task { @MainActor in
            let result = await dependency.storeRepository.fetchAroundStores(
                location: location,
                deviceLocation: output.myLocation.value,
                distance: Constant.aroundDistance
            )
            
            switch result {
            case .success(let stores):
                updateAroundStores(stores)
            case .failure(let error):
                output.route.send(.showErrorAlert(error))
            }
        }
    }
    
    private func fetchPreference() {
        Task { @MainActor in
            let result = await dependency.preferenceRepository.fetchPreference(storeId: dependency.preference.storeId)
            
            switch result {
            case .success(let preference):
                state.autoOpenCloseControl = preference.autoOpenCloseControl
                updateAutoOpenCloseGuide()
            case .failure(let error):
                output.route.send(.showErrorAlert(error))
            }
        }
    }
    
    private func closeStore() {
        Task { @MainActor [weak self] in
            guard let self, var store = output.store.value else { return }
            
            let result = await dependency.storeRepository.closeStore(storeId: store.bossStoreId)
            
            switch result {
            case .success:
                store.openStatus.status = .closed
                output.store.send(store)
                updateAutoOpenCloseGuide()
                fetchAddressOfCameraCenter()
            case .failure(let error):
                output.route.send(.showErrorAlert(error))
            }
        }
    }
    
    private func isInRightPosition() -> Bool {
        guard let myLocation = output.myLocation.value,
              let cameraLocation = output.cameraLocation.value else { return false }
        
        return cameraLocation.distance(from: myLocation) <= Constant.maximumOpenDistance
    }
    
    private func openStore() {
        Task { @MainActor [weak self] in
            guard let self,
                  var store = output.store.value,
                  let openLocation = output.cameraLocation.value else { return }
            
            let result = await dependency.storeRepository.openStore(storeId: store.bossStoreId, location: openLocation)
            
            switch result {
            case .success:
                store.location = LocationResponse(
                    latitude: openLocation.coordinate.latitude,
                    longitude: openLocation.coordinate.longitude
                )
                store.openStatus.status = .open
                store.openStatus.openStartDateTime = DateUtils.toString(date: Date())
                output.store.send(store)
                updateAutoOpenCloseGuide()
                fetchAddressOfOpenStoreIfNeeded()
            case .failure(let error):
                output.route.send(.showErrorAlert(error))
            }
        }
    }
}

extension HomeViewModel {
    private func fetchAddressOfOpenStoreIfNeeded() {
        guard let store = output.store.value,
              store.openStatus.status == .open,
              let storeLocation = store.location else { return }
        
        fetchAddressIfNeeded(location: CLLocation(latitude: storeLocation.latitude, longitude: storeLocation.longitude))
    }
    
    private func fetchAddressOfCameraCenter() {
        guard let cameraLocation = state.idleCameraLocation ?? output.cameraLocation.value else { return }
        
        fetchAddressIfNeeded(location: cameraLocation)
    }
    
    private func updateAutoOpenCloseGuide() {
        let isClosed = output.store.value.map { $0.openStatus.status != .open } ?? false
        let isAutoOpenCloseOff = state.autoOpenCloseControl == false
        
        output.isShowAutoOpenCloseGuide.send(isClosed && isAutoOpenCloseOff)
    }
    
    private func updateAroundStores(_ stores: [BossStoreSimpleResponse]) {
        state.aroundStores = stores
        output.aroundStores.send(stores)
        
        guard let selectedId = output.selectedOtherStore.value?.bossStoreId else { return }
        let selectedStore = stores.first { $0.bossStoreId == selectedId }
        output.selectedOtherStore.send(selectedStore.map(OtherStoreBubble.init(store:)))
    }
    
    private func selectOtherStore(bossStoreId: String) {
        guard let store = state.aroundStores.first(where: { $0.bossStoreId == bossStoreId }) else { return }
        
        output.selectedOtherStore.send(OtherStoreBubble(store: store))
    }
}

extension HomeViewModel {
    private func sendClickAutoOpenCloseSettingGuideEvent() {
        dependency.logManager.sendEvent(.init(
            screen: output.screen,
            eventName: .clickAutoOpenCloseSettingGuide
        ))
    }
    
    private func sendClickShowOtherStoreEvent(showOtherStore: Bool) {
        dependency.logManager.sendEvent(.init(
            screen: output.screen,
            eventName: .showOtherBoss,
            extraParameters: [.isOn: showOtherStore]
        ))
    }
}
