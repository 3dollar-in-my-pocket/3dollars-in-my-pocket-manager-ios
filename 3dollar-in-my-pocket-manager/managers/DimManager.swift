import UIKit

public final class DimManager {
    public static let shared = DimManager()
    
    private let dimView = UIView(frame: UIScreen.main.bounds)

    public func showDim(targetView: UIView) {
        targetView.addSubview(self.dimView)
        
        UIView.animate(withDuration: 0.3) { [weak self] in
            self?.dimView.backgroundColor = .black.withAlphaComponent(0.8)
        }
    }
    
    public func hideDim() {
        UIView.animate(withDuration: 0.3) { [weak self] in
            self?.dimView.backgroundColor = .clear
        } completion: { [weak self] _ in
            self?.dimView.removeFromSuperview()
        }
    }
}
