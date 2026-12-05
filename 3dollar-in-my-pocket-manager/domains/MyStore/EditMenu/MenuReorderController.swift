import UIKit
import Combine

final class MenuReorderController: NSObject {
    private enum Constant {
        static let minimumPressDuration: TimeInterval = 0.15
        static let autoScrollEdge: CGFloat = 80
        static let autoScrollStep: CGFloat = 12
        static let liftedScale: CGFloat = 1.03
        static let itemSpacing: CGFloat = 16
        static let lastItemSpacing: CGFloat = 24
    }
    
    private struct Session {
        let itemView: EditMenuItemView
        let snapshotView: UIView
        let sourceIndex: Int
        var currentIndex: Int
        let touchOffsetY: CGFloat
    }
    
    let didMoveMenu = PassthroughSubject<EditMenuViewModel.MenuMove, Never>()
    
    private weak var containerView: UIView?
    private weak var scrollView: UIScrollView?
    private weak var stackView: UIStackView?
    private var itemViews: [EditMenuItemView] = []
    private var session: Session?
    
    init(containerView: UIView, scrollView: UIScrollView, stackView: UIStackView) {
        self.containerView = containerView
        self.scrollView = scrollView
        self.stackView = stackView
        super.init()
    }
    
    func attach(to itemViews: [EditMenuItemView]) {
        self.itemViews = itemViews
        for itemView in itemViews {
            let gesture = UILongPressGestureRecognizer(target: self, action: #selector(handleReorderGesture(_:)))
            gesture.minimumPressDuration = Constant.minimumPressDuration
            itemView.reorderHandleView.addGestureRecognizer(gesture)
        }
    }
    
    @objc private func handleReorderGesture(_ gesture: UILongPressGestureRecognizer) {
        switch gesture.state {
        case .began:
            beginSession(with: gesture)
        case .changed:
            updateSession(with: gesture)
        case .ended, .cancelled, .failed:
            finishSession()
        default:
            break
        }
    }
    
    private func beginSession(with gesture: UILongPressGestureRecognizer) {
        guard let containerView,
              let sourceIndex = itemViews.firstIndex(where: { $0.reorderHandleView === gesture.view }) else { return }
        
        containerView.endEditing(true)
        let itemView = itemViews[sourceIndex]
        let snapshotView = itemView.snapshotView(afterScreenUpdates: true) ?? UIView()
        snapshotView.frame = itemView.convert(itemView.bounds, to: containerView)
        snapshotView.layer.shadowColor = UIColor.black.cgColor
        snapshotView.layer.shadowOpacity = 0.12
        snapshotView.layer.shadowOffset = CGSize(width: 0, height: 6)
        snapshotView.layer.shadowRadius = 12
        containerView.addSubview(snapshotView)
        itemView.alpha = 0
        
        UIView.animate(withDuration: 0.15) {
            snapshotView.transform = CGAffineTransform(scaleX: Constant.liftedScale, y: Constant.liftedScale)
        }
        
        session = Session(
            itemView: itemView,
            snapshotView: snapshotView,
            sourceIndex: sourceIndex,
            currentIndex: sourceIndex,
            touchOffsetY: gesture.location(in: containerView).y - snapshotView.center.y
        )
    }
    
    private func updateSession(with gesture: UILongPressGestureRecognizer) {
        guard let containerView, var session else { return }
        
        scrollIfNearEdge(gesture: gesture)
        session.snapshotView.center.y = gesture.location(in: containerView).y - session.touchOffsetY
        
        let targetIndex = targetIndex(forCenterY: session.snapshotView.center.y, dragging: session.itemView)
        if targetIndex != session.currentIndex {
            moveItemView(session.itemView, from: session.currentIndex, to: targetIndex)
            session.currentIndex = targetIndex
        }
        self.session = session
    }
    
    private func finishSession() {
        guard let containerView, let session else { return }
        self.session = nil
        
        let targetFrame = session.itemView.convert(session.itemView.bounds, to: containerView)
        UIView.animate(withDuration: 0.2) {
            session.snapshotView.transform = .identity
            session.snapshotView.frame = targetFrame
        } completion: { _ in
            session.snapshotView.removeFromSuperview()
            session.itemView.alpha = 1
        }
        
        guard session.currentIndex != session.sourceIndex else { return }
        didMoveMenu.send(.init(sourceIndex: session.sourceIndex, destinationIndex: session.currentIndex))
    }
    
    private func targetIndex(forCenterY centerY: CGFloat, dragging draggingView: EditMenuItemView) -> Int {
        guard let containerView else { return 0 }
        return itemViews
            .filter { $0 !== draggingView }
            .filter { $0.convert($0.bounds, to: containerView).midY < centerY }
            .count
    }
    
    private func moveItemView(_ itemView: EditMenuItemView, from sourceIndex: Int, to destinationIndex: Int) {
        guard let stackView,
              let firstItemStackIndex = stackView.arrangedSubviews.firstIndex(where: { $0 is EditMenuItemView }) else { return }
        
        itemViews.remove(at: sourceIndex)
        itemViews.insert(itemView, at: destinationIndex)
        stackView.removeArrangedSubview(itemView)
        stackView.insertArrangedSubview(itemView, at: firstItemStackIndex + destinationIndex)
        updateItemSpacings(in: stackView)
        
        UIView.animate(withDuration: 0.2) {
            stackView.layoutIfNeeded()
        }
    }
    
    private func updateItemSpacings(in stackView: UIStackView) {
        for (index, itemView) in itemViews.enumerated() {
            let isLast = index == itemViews.count - 1
            stackView.setCustomSpacing(isLast ? Constant.lastItemSpacing : Constant.itemSpacing, after: itemView)
        }
    }
    
    private func scrollIfNearEdge(gesture: UILongPressGestureRecognizer) {
        guard let scrollView else { return }
        let visibleY = gesture.location(in: scrollView).y - scrollView.contentOffset.y
        let step: CGFloat
        if visibleY < Constant.autoScrollEdge {
            step = -Constant.autoScrollStep
        } else if visibleY > scrollView.bounds.height - Constant.autoScrollEdge {
            step = Constant.autoScrollStep
        } else {
            return
        }
        
        let minOffsetY = -scrollView.adjustedContentInset.top
        let maxOffsetY = max(minOffsetY, scrollView.contentSize.height - scrollView.bounds.height + scrollView.adjustedContentInset.bottom)
        let offsetY = min(max(scrollView.contentOffset.y + step, minOffsetY), maxOffsetY)
        scrollView.contentOffset.y = offsetY
    }
}
