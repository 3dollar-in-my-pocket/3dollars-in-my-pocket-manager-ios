import UIKit

// swiftlint:disable:next no_new_uikit_view - 네이버맵(UIKit) 위 마커 좌표에 프레임으로 붙는 오버레이이고 기존 UIKit RatingView 를 재사용한다
final class OtherStoreBubbleView: BaseView {
    enum Layout {
        static let tailSize = CGSize(width: 16, height: 8)
        static let horizontalInset: CGFloat = 16
        static let verticalInset: CGFloat = 12
    }
    
    private let containerView: UIView = {
        let view = UIView()
        view.backgroundColor = .white
        view.layer.cornerRadius = 16
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOffset = CGSize(width: 0, height: 4)
        view.layer.shadowOpacity = 0.08
        return view
    }()
    
    private let tailView: UIView = {
        let view = UIView()
        view.backgroundColor = .clear
        let path = UIBezierPath()
        path.move(to: .zero)
        path.addLine(to: CGPoint(x: Layout.tailSize.width, y: 0))
        path.addLine(to: CGPoint(x: Layout.tailSize.width / 2, y: Layout.tailSize.height))
        path.close()
        let shapeLayer = CAShapeLayer()
        shapeLayer.path = path.cgPath
        shapeLayer.fillColor = UIColor.white.cgColor
        view.layer.addSublayer(shapeLayer)
        return view
    }()
    
    private let contentStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.alignment = .leading
        stackView.spacing = 4
        return stackView
    }()
    
    private let titleStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.spacing = 6
        return stackView
    }()
    
    private let nameLabel: UILabel = {
        let label = UILabel()
        label.font = .semiBold(size: 16)
        label.textColor = .gray100
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }()
    
    private let statusLabel: UILabel = {
        let label = UILabel()
        label.font = .medium(size: 12)
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
        label.setContentHuggingPriority(.required, for: .horizontal)
        return label
    }()
    
    private let infoStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .horizontal
        stackView.alignment = .center
        stackView.spacing = 6
        return stackView
    }()
    
    private let categoriesLabel: UILabel = {
        let label = UILabel()
        label.font = .regular(size: 14)
        label.textColor = .gray70
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }()
    
    private let ratingView = RatingView()
    
    private let distanceLabel: UILabel = {
        let label = UILabel()
        label.font = .regular(size: 14)
        label.textColor = .gray70
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
        return label
    }()
    
    private let addressLabel: UILabel = {
        let label = UILabel()
        label.font = .regular(size: 12)
        label.textColor = .gray50
        return label
    }()
    
    private var tailCenterXConstraint: NSLayoutConstraint?
    
    override func setup() {
        backgroundColor = .clear
        titleStackView.addArrangedSubview(nameLabel)
        titleStackView.addArrangedSubview(statusLabel)
        infoStackView.addArrangedSubview(categoriesLabel)
        infoStackView.addArrangedSubview(ratingView)
        infoStackView.addArrangedSubview(distanceLabel)
        contentStackView.addArrangedSubview(titleStackView)
        contentStackView.addArrangedSubview(infoStackView)
        contentStackView.addArrangedSubview(addressLabel)
        addSubViews([containerView, tailView, contentStackView])
    }
    
    override func bindConstraints() {
        containerView.snp.makeConstraints { make in
            make.leading.top.trailing.equalToSuperview()
        }
        
        contentStackView.snp.makeConstraints { make in
            make.leading.equalTo(containerView).offset(Layout.horizontalInset)
            make.trailing.equalTo(containerView).offset(-Layout.horizontalInset)
            make.top.equalTo(containerView).offset(Layout.verticalInset)
            make.bottom.equalTo(containerView).offset(-Layout.verticalInset)
        }
        
        tailView.snp.makeConstraints { make in
            make.top.equalTo(containerView.snp.bottom)
            make.size.equalTo(Layout.tailSize)
            make.bottom.equalToSuperview()
        }
        tailCenterXConstraint = tailView.centerXAnchor.constraint(equalTo: leadingAnchor)
        tailCenterXConstraint?.isActive = true
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        containerView.layer.shadowPath = UIBezierPath(
            roundedRect: containerView.bounds,
            cornerRadius: containerView.layer.cornerRadius
        ).cgPath
    }
    
    func bind(_ bubble: OtherStoreBubble) {
        nameLabel.text = bubble.name
        statusLabel.text = bubble.statusText
        statusLabel.textColor = bubble.isOpen ? .green : .gray40
        categoriesLabel.text = bubble.categoriesText
        categoriesLabel.isHidden = bubble.categoriesText.isEmpty
        if let rating = bubble.rating {
            ratingView.bind(rating: rating)
        }
        ratingView.isHidden = bubble.rating == nil
        distanceLabel.text = bubble.distanceText
        addressLabel.text = bubble.address
        addressLabel.isHidden = bubble.address.isEmpty
    }
    
    func pointTail(toX tailX: CGFloat) {
        let minimumX = containerView.layer.cornerRadius + Layout.tailSize.width / 2
        let maximumX = bounds.width - minimumX
        tailCenterXConstraint?.constant = min(max(tailX, minimumX), max(minimumX, maximumX))
    }
}
