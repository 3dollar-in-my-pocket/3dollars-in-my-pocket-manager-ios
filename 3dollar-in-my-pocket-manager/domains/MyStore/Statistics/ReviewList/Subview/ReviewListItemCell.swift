import UIKit
import Combine

final class ReviewListItemCell: BaseCollectionViewCell {
    enum Layout {
        static let estimatedHeight: CGFloat = 300
        static let imageHeight: CGFloat = 96
        static func calculateHeight(review: StoreReviewResponse) -> CGFloat {
            var height: CGFloat = 0
            let headerTopSpacing: CGFloat = 20
            let headerBottomSpacing: CGFloat = 12
            let headerHeight: CGFloat = ReviewItemView.HeaderView.Layout.height + headerTopSpacing + headerBottomSpacing
            height += headerHeight
            
            if review.images.isNotEmpty {
                height += imageHeight
                let imageBottomSpacing: CGFloat = 12
                height += imageBottomSpacing
            }
            
            let reviewHeight = contentsHeight(text: review.contents, horizontalPadding: 24)
            let reviewBottomSpacing: CGFloat = 12
            height += (reviewHeight + reviewBottomSpacing)
            
            let liveButtonHeight: CGFloat = 16
            height += liveButtonHeight
            
            if let comment = review.comments.contents.first {
                let commentTopSpacing: CGFloat = 12
                height += commentTopSpacing
                let commentHeight = contentsHeight(text: comment.content, horizontalPadding: 40)
                height += commentHeight
                let commentChromeHeightExcludingContent: CGFloat = 50
                height += commentChromeHeightExcludingContent
            }
            
            let lastElementBottomSpacing: CGFloat = 20
            height += lastElementBottomSpacing
            return height
        }
        
        static func contentsHeight(text: String?, horizontalPadding: CGFloat) -> CGFloat {
            guard let text else { return .zero }
            let constraintRect = CGSize(
                width: UIUtils.windowBounds.width - (horizontalPadding * 2),
                height: .greatestFiniteMagnitude
            )
            let height = text.boundingRect(
                with: constraintRect,
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                attributes: [.font: UIFont.regular(size: 14) as Any],
                context: nil
            ).height
            
            return height
        }
    }
    
    private let stackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        return stackView
    }()
    
    private let reviewItemView = ReviewItemView()
    
    private let commentView = CommentView()
    
    private var viewModel: ReviewListItemCellViewModel?
    
    override func setup() {
        contentView.backgroundColor = .white
        contentView.addSubview(stackView)
        
        stackView.addArrangedSubview(reviewItemView)
        stackView.snp.makeConstraints {
            $0.leading.top.trailing.equalToSuperview()
        }
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        
        reviewItemView.prepareForReuse()
        
        if commentView.superview.isNotNil {
            commentView.removeFromSuperview()
        }
    }
    
    func bind(viewModel: ReviewListItemCellViewModel) {
        self.viewModel = viewModel
        reviewItemView.bind(viewModel: viewModel.reviewItemViewModel)
        let review = viewModel.output.review
        
        if let comment = review.comments.contents.first(where: { $0.isOwner }) {
            stackView.setCustomSpacing(-8, after: reviewItemView)
            stackView.addArrangedSubview(commentView)
            commentView.bind(comment: comment)
        } else {
            stackView.setCustomSpacing(20, after: reviewItemView)
        }
    }
}
