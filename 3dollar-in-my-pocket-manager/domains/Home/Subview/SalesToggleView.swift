import UIKit
import Combine

import SnapKit

final class SalesToggleView: BaseView {
    private var cancellable: AnyCancellable?
    private var closedCardTopConstraint: Constraint?
    private var openCardTopConstraint: Constraint?
    
    private let backgroundView: UIView = {
        let view = UIView()
        view.backgroundColor = .white
        view.layer.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMinYCorner]
        view.layer.masksToBounds = true
        view.layer.cornerRadius = 20
        return view
    }()
    
    private let offTitleLabel: UILabel = {
        let label = UILabel()
        label.font = .extraBold(size: 18)
        label.textColor = .gray100
        label.text = "home_off_title".localized
        label.isHidden = true
        return label
    }()
    
    private let offDescriptionLabel: UILabel = {
        let label = UILabel()
        label.font = .regular(size: 14)
        label.textColor = .gray100
        label.text = "home_off_description".localized
        label.numberOfLines = 0
        label.isHidden = true
        return label
    }()
    
    private let onTitleLabel: UILabel = {
        let label = UILabel()
        label.font = .extraBold(size: 18)
        label.textColor = .white
        label.text = "home_on_title".localized
        label.isHidden = true
        return label
    }()
    
    private let timerView: PaddingLabel = {
        let label = PaddingLabel(topInset: 4, bottomInset: 4, leftInset: 8, rightInset: 8)
        label.backgroundColor = UIColor(r: 51, g: 209, b: 133)
        label.layer.cornerRadius = 8
        label.layer.masksToBounds = true
        label.textColor = .white
        label.font = .bold(size: 16)
        return label
    }()
    
    private let onDescriptionLabel: UILabel = {
        let label = UILabel()
        label.font = .extraBold(size: 18)
        label.textColor = .white
        label.text = "home_on_description".localized
        label.isHidden = true
        return label
    }()
    
    
    let toggleButton: UIButton = {
        let button = UIButton()
        button.titleLabel?.font = .bold(size: 16)
        button.setTitleColor(.white, for: .normal)
        button.layer.cornerRadius = 8
        return button
    }()
    
    private let bottomStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 16
        return stackView
    }()
    
    private let autoOpenCloseGuideStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.alignment = .center
        stackView.spacing = 2
        stackView.isHidden = true
        return stackView
    }()
    
    private let autoOpenCloseGuideDescriptionLabel: UILabel = {
        let label = UILabel()
        label.font = .regular(size: 12)
        label.textColor = .gray50
        label.textAlignment = .center
        label.text = Strings.Home.AutoOpenCloseGuide.description
        return label
    }()
    
    let autoOpenCloseGuideButton: UIButton = {
        var config = UIButton.Configuration.plain()
        var title = AttributedString(Strings.Home.AutoOpenCloseGuide.action)
        title.uiKit.font = UIFont.semiBold(size: 14)
        title.uiKit.foregroundColor = UIColor.green
        config.attributedTitle = title
        config.image = Assets.icArrowRight.image
            .resizeImage(scaledTo: 14)
            .withRenderingMode(.alwaysTemplate)
        config.imagePlacement = .trailing
        config.imagePadding = 2
        config.contentInsets = .init(top: 4, leading: 8, bottom: 4, trailing: 8)
        let button = UIButton(configuration: config)
        button.tintColor = .green
        return button
    }()
    
    override func setup() {
        super.setup()
        
        addSubViews([
            backgroundView,
            offTitleLabel,
            offDescriptionLabel,
            onTitleLabel,
            timerView,
            onDescriptionLabel,
            bottomStackView
        ])
        autoOpenCloseGuideStackView.addArrangedSubview(autoOpenCloseGuideDescriptionLabel)
        autoOpenCloseGuideStackView.addArrangedSubview(autoOpenCloseGuideButton)
        bottomStackView.addArrangedSubview(toggleButton)
        bottomStackView.addArrangedSubview(autoOpenCloseGuideStackView)
        
        backgroundView.snp.makeConstraints { make in
            make.left.equalToSuperview()
            make.right.equalToSuperview()
            make.bottom.equalToSuperview()
            closedCardTopConstraint = make.top.equalTo(offTitleLabel).offset(-24).constraint
            openCardTopConstraint = make.top.equalTo(onTitleLabel).offset(-25).constraint
        }
        openCardTopConstraint?.deactivate()
        
        bottomStackView.snp.makeConstraints { make in
            make.leading.equalTo(backgroundView).offset(24)
            make.trailing.equalTo(backgroundView).offset(-24)
            make.bottom.equalTo(backgroundView).offset(-32)
        }
        
        toggleButton.snp.makeConstraints { make in
            make.height.equalTo(48)
        }
        
        offDescriptionLabel.snp.makeConstraints { make in
            make.left.equalTo(backgroundView).offset(26)
            make.trailing.lessThanOrEqualTo(backgroundView).offset(-24)
            make.bottom.equalTo(toggleButton.snp.top).offset(-28)
        }
        
        offTitleLabel.snp.makeConstraints { make in
            make.left.equalTo(offDescriptionLabel)
            make.bottom.equalTo(offDescriptionLabel.snp.top).offset(-8)
        }
        
        onDescriptionLabel.snp.makeConstraints { make in
            make.left.equalTo(backgroundView).offset(25)
            make.bottom.equalTo(toggleButton.snp.top).offset(-28)
        }
        
        onTitleLabel.snp.makeConstraints { make in
            make.left.equalTo(onDescriptionLabel)
            make.bottom.equalTo(onDescriptionLabel.snp.top).offset(-2)
        }
        
        timerView.snp.makeConstraints { make in
            make.left.equalTo(onTitleLabel.snp.right).offset(4)
            make.centerY.equalTo(onTitleLabel)
        }
        
        snp.makeConstraints { make in
            make.edges.equalTo(backgroundView).priority(.high)
        }
    }
    
    func bindStatus(isOn: Bool) {
        offTitleLabel.isHidden = isOn
        offDescriptionLabel.isHidden = isOn
        onTitleLabel.isHidden = !isOn
        timerView.isHidden = !isOn
        onDescriptionLabel.isHidden = !isOn
        updateCardTop(isOn: isOn)
        toggleButton.setTitle(
            isOn ? "home_on_toggle".localized : "home_off_toggle".localized,
            for: .normal
        )
        toggleButton.setTitleColor(isOn ? .green : .white, for: .normal)
        
        UIView.transition(with: self, duration: 0.3) { [weak self] in
            self?.toggleButton.backgroundColor = isOn ? .white : .green
            self?.backgroundView.backgroundColor = isOn ? .green : .white
        }
    }
    
    private func updateCardTop(isOn: Bool) {
        if isOn {
            closedCardTopConstraint?.deactivate()
            openCardTopConstraint?.activate()
        } else {
            openCardTopConstraint?.deactivate()
            closedCardTopConstraint?.activate()
        }
    }
    
    func bindAutoOpenCloseGuide(isVisible: Bool) {
        autoOpenCloseGuideStackView.isHidden = !isVisible
    }
    
    func bindTimer(startDate: Date) {
        resetTimer()
        
        cancellable = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()
            .sink { [weak self] _ in
                let dateFormatter = DateComponentsFormatter()
                var calendar = Calendar.current
                calendar.locale = Locale(identifier: "ko_KR")
                
                dateFormatter.unitsStyle = .full
                dateFormatter.calendar = calendar
                dateFormatter.allowedUnits = [.hour, .minute, .second]
                let timeDiff = Date().timeIntervalSinceReferenceDate - startDate.timeIntervalSinceReferenceDate
                
                self?.timerView.text = dateFormatter.string(from: timeDiff)
            }
    }
    
    private func resetTimer() {
        cancellable?.cancel()
        cancellable = nil
        timerView.text = nil
    }
}
