extension MyPageSubTabType {
    init(deepLinkTabValue: String?) {
        switch deepLinkTabValue {
        case "reviews":
            self = .statistics
        case "news":
            self = .notice
        case "messages":
            self = .message
        case "coupons":
            self = .coupon
        default:
            self = .info
        }
    }
}
