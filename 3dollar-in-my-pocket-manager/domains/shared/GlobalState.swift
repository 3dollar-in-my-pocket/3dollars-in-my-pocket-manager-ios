import Foundation
import RxSwift

final class GlobalState {
    static let shared = GlobalState()

    let updateStorePublisher = PublishSubject<Store>()

    let updateReviewCountPublisher = PublishSubject<Int>()
}
