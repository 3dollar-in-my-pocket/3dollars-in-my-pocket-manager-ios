import UIKit

import NMapsMap

final class HomeView: BaseView {
    enum Constant {
        static let gangnamStationFallbackLocation = CLLocation(latitude: 127.027681, longitude: 37.497970)
        static let otherStoreMarkerSize: CGFloat = 24
        static let selectedOtherStoreMarkerSize: CGFloat = 32
        static let selectedOtherStoreMarkerZIndex = 100
        static let bubbleMarkerSpacing: CGFloat = 4
        static let bubbleHorizontalMargin: CGFloat = 16
    }
    
    let mapView: NMFMapView = {
        let mapView = NMFMapView()
        mapView.positionMode = .direction
        mapView.zoomLevel = 17
        return mapView
    }()
    
    let centerMarker: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(named: "ic_marker_active")
        return imageView
    }()
    
    let addressView = AddressView()
    
    let operationSettingButton: UIButton = {
        var config = UIButton.Configuration.plain()
        config.image = UIImage(named: "ic_setting")?
            .resizeImage(scaledTo: 30)
            .withRenderingMode(.alwaysTemplate)
        config.contentInsets = .init(top: 13, leading: 13, bottom: 13, trailing: 13)
        let button = UIButton(configuration: config)
        button.tintColor = .gray90
        button.backgroundColor = .white
        button.layer.cornerRadius = 13
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOpacity = 0.08
        button.layer.shadowOffset = CGSize(width: 0, height: 4)
        return button
    }()
    
    let showOtherButton = ShowOtherButton()
    
    let salesToggleView = SalesToggleView()
    
    let currentLocationButton: UIButton = {
        var config = UIButton.Configuration.plain()
        config.image = UIImage(named: "ic_location")
        config.contentInsets = .init(top: 8, leading: 8, bottom: 8, trailing: 8)
        
        let button = UIButton(configuration: config)
        button.backgroundColor = .white
        button.layer.cornerRadius = 20
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor.gray20.cgColor
        button.layer.shadowColor = UIColor.black.cgColor
        button.layer.shadowOffset = CGSize(width: 0, height: 4)
        button.layer.shadowOpacity = 0.15
        return button
    }()
    
    private let rangeOverlayView: NMFCircleOverlay = {
        let overlayView = NMFCircleOverlay()
        overlayView.radius = 100
        overlayView.fillColor = .pink.withAlphaComponent(0.2)
        return overlayView
    }()
    
    private let marker: NMFMarker = {
        let marker = NMFMarker()
        marker.iconImage = NMFOverlayImage(name: "ic_marker_active")
        marker.width = 30
        marker.height = 40
        return marker
    }()
    
    private var otherStoreMarkers: [String: NMFMarker] = [:]
    
    private var selectedOtherStoreId: String?
    
    private let otherStoreBubbleView: OtherStoreBubbleView = {
        let view = OtherStoreBubbleView()
        view.isHidden = true
        return view
    }()
    
    var onTapOtherStoreMarker: ((String) -> Void)?
    
    override func setup() {
        backgroundColor = .white
        addSubViews([
            mapView,
            centerMarker,
            otherStoreBubbleView,
            addressView,
            operationSettingButton,
            showOtherButton,
            salesToggleView,
            currentLocationButton
        ])
    }
    
    override func bindConstraints() {
        mapView.snp.makeConstraints { make in
            make.leading.equalToSuperview()
            make.top.equalToSuperview()
            make.trailing.equalToSuperview()
            make.bottom.equalTo(salesToggleView.snp.top).offset(20)
        }
        
        centerMarker.snp.makeConstraints { make in
            make.centerX.equalToSuperview()
            make.bottom.equalTo(mapView.snp.centerY)
            make.width.equalTo(30)
            make.height.equalTo(40)
        }
        
        addressView.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(24)
            make.trailing.equalTo(operationSettingButton.snp.leading).offset(-8)
            make.top.equalTo(safeAreaLayoutGuide)
        }
        
        operationSettingButton.snp.makeConstraints { make in
            make.centerY.equalTo(addressView)
            make.trailing.equalToSuperview().offset(-24)
            make.size.equalTo(56)
        }
        
        showOtherButton.snp.makeConstraints { make in
            make.leading.equalToSuperview().offset(24)
            make.bottom.equalTo(salesToggleView.snp.top).offset(-32)
        }
        
        currentLocationButton.snp.makeConstraints { make in
            make.width.height.equalTo(40)
            make.trailing.equalToSuperview().offset(-32)
            make.centerY.equalTo(showOtherButton)
        }
        
        salesToggleView.snp.makeConstraints { make in
            make.leading.equalToSuperview()
            make.trailing.equalToSuperview()
            make.bottom.equalTo(safeAreaLayoutGuide)
        }
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        layoutOtherStoreBubble()
    }
    
    func moveCameraPosition(location: CLLocation) {
        let cameraPosition = NMFCameraPosition(
            NMGLatLng(
                lat: location.coordinate.latitude,
                lng: location.coordinate.longitude
            ),
            zoom: mapView.zoomLevel
        )
        let cameraUpdate = NMFCameraUpdate(position: cameraPosition)
        
        cameraUpdate.animation = .easeIn
        mapView.moveCamera(cameraUpdate)
    }
    
    func bind(store: Store) {
        marker.mapView = nil
        centerMarker.isHidden = store.isOpen
        if store.isOpen {
            if let location = store.location {
                let position = NMGLatLng(
                    lat: location.coordinate.latitude,
                    lng: location.coordinate.longitude
                )
                
                marker.position = position
                marker.mapView = mapView
            }
        }
    }
    
    func bindStore(_ store: BossStoreResponse) {
        marker.mapView = nil
        let isOpen = store.openStatus.status == .open
        centerMarker.isHidden = isOpen
        
        guard isOpen else { return }
        if store.location != nil {
            let position = NMGLatLng(
                lat: store.location?.latitude ?? Constant.gangnamStationFallbackLocation.coordinate.latitude,
                lng: store.location?.longitude ?? Constant.gangnamStationFallbackLocation.coordinate.longitude
            )
            
            marker.position = position
            marker.mapView = mapView
        }
    }
    
    func setupAvailableArea(location: CLLocation) {
        rangeOverlayView.mapView = nil
        setupRangeOverlayView(
            latitude: location.coordinate.latitude,
            longitude: location.coordinate.longitude
        )
    }
    
    func bindAddress(_ address: String) {
        addressView.bind(address)
    }
    
    func bindShowOtherStores(_ showOtherStores: Bool) {
        showOtherButton.bind(showOtherStores)
    }
    
    func bindOtherStores(_ stores: [BossStoreSimpleResponse]) {
        clearOtherStoreMarkers()
        for store in stores {
            if let location = store.location {
                let marker = NMFMarker()
                marker.iconImage = NMFOverlayImage(name: "ic_store")
                marker.position = NMGLatLng(lat: location.latitude, lng: location.longitude)
                marker.touchHandler = { [weak self] _ in
                    self?.onTapOtherStoreMarker?(store.bossStoreId)
                    return true
                }
                marker.mapView = mapView
                otherStoreMarkers[store.bossStoreId] = marker
            }
        }
        updateOtherStoreMarkerStyles()
    }
    
    func bindSelectedOtherStore(_ bubble: OtherStoreBubble?) {
        selectedOtherStoreId = bubble?.bossStoreId
        updateOtherStoreMarkerStyles()
        
        guard let bubble else {
            otherStoreBubbleView.isHidden = true
            return
        }
        otherStoreBubbleView.bind(bubble)
        otherStoreBubbleView.isHidden = false
        layoutOtherStoreBubble()
    }
    
    func layoutOtherStoreBubble() {
        guard let selectedOtherStoreId,
              let marker = otherStoreMarkers[selectedOtherStoreId],
              !otherStoreBubbleView.isHidden else { return }
        
        let markerPoint = mapView.projection.point(from: marker.position)
        let bubbleSize = otherStoreBubbleFittingSize()
        let maximumOriginX = max(Constant.bubbleHorizontalMargin, bounds.width - Constant.bubbleHorizontalMargin - bubbleSize.width)
        let originX = min(max(markerPoint.x - bubbleSize.width / 2, Constant.bubbleHorizontalMargin), maximumOriginX)
        let originY = markerPoint.y - Constant.selectedOtherStoreMarkerSize - Constant.bubbleMarkerSpacing - bubbleSize.height
        let mapPoint = mapView.convert(CGPoint(x: originX, y: originY), to: self)
        
        otherStoreBubbleView.frame = CGRect(origin: mapPoint, size: bubbleSize)
        otherStoreBubbleView.pointTail(toX: markerPoint.x - originX)
        otherStoreBubbleView.layoutIfNeeded()
    }
    
    private func otherStoreBubbleFittingSize() -> CGSize {
        let maximumWidth = bounds.width - Constant.bubbleHorizontalMargin * 2
        let naturalWidth = otherStoreBubbleView.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize).width
        let width = min(naturalWidth, maximumWidth)
        let height = otherStoreBubbleView.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required,
            verticalFittingPriority: .fittingSizeLevel
        ).height
        return CGSize(width: width, height: height)
    }
    
    private func updateOtherStoreMarkerStyles() {
        for (bossStoreId, marker) in otherStoreMarkers {
            let isSelected = bossStoreId == selectedOtherStoreId
            let size = isSelected ? Constant.selectedOtherStoreMarkerSize : Constant.otherStoreMarkerSize
            marker.width = size
            marker.height = size
            marker.zIndex = isSelected ? Constant.selectedOtherStoreMarkerZIndex : 0
        }
    }
    
    private func clearOtherStoreMarkers() {
        for marker in otherStoreMarkers.values {
            marker.mapView = nil
        }
        otherStoreMarkers.removeAll()
    }
    
    private func setupRangeOverlayView(latitude: Double, longitude: Double) {
        rangeOverlayView.center = NMGLatLng(lat: latitude, lng: longitude)
        rangeOverlayView.mapView = mapView
    }
}
