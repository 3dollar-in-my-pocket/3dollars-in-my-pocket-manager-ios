import UIKit
import Combine

import RxSwift

class BaseView: UIView {
    var disposeBag = DisposeBag()
    var cancellables = Set<AnyCancellable>()
    
    override public init(frame: CGRect) {
        super.init(frame: frame)
        
        self.setup()
        self.bindConstraints()
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setup() { }

    func bindConstraints() { }
}

