struct BossStoreMenu: Hashable {
    var image: BossStoreImage?
    var name: String
    var price: Int
    var count: Int?
    
    init(
        image: BossStoreImage? = nil,
        name: String = "",
        price: Int = 0,
        count: Int? = nil
    ) {
        self.image = image
        self.name = name
        self.price = price
        self.count = count
    }
    
    enum CodingKeys: String, CodingKey {
        case imageUrl
        case name
        case price
        case count
    }
}

extension BossStoreMenu: Decodable {
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        
        let imageUrl = try values.decodeIfPresent(String.self, forKey: .imageUrl)
        self.image = BossStoreImage(imageUrl: imageUrl)
        self.name = try values.decode(String.self, forKey: .name)
        self.price = try values.decode(Int.self, forKey: .price)
        self.count = try values.decodeIfPresent(Int.self, forKey: .count)
    }
}

extension BossStoreMenu: Encodable {
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        if let imageUrl = image?.imageUrl {
            try container.encodeIfPresent(imageUrl, forKey: .imageUrl)
        }
        try container.encode(name, forKey: .name)
        try container.encode(price, forKey: .price)
        try container.encodeIfPresent(count, forKey: .count)
    }
}
