import UIKit

import Kingfisher

extension UIImageView {
    func setImage(_ image: BossStoreImage) {
        if let imageUrl = image.imageUrl {
            setImage(urlString: imageUrl)
        } else if let image = image.image {
            self.image = image
        }
    }

    func setImage(_ image: BossStoreImage?, placeholder: UIImage) {
        kf.cancelDownloadTask()

        if let url = image?.imageUrl.flatMap(URL.init(string:)) {
            kf.setImage(with: url, placeholder: placeholder, options: [.transition(.fade(0.2))])
        } else {
            self.image = image?.image ?? placeholder
        }
    }
}
