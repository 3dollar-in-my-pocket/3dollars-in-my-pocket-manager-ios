import Foundation

extension FixtureLoader {
    static func decode<T: Decodable>(_ type: T.Type, from name: String, overriding fields: [String: Any]) throws -> T {
        var object = try dictionary(from: JSONSerialization.jsonObject(with: data(name)))
        fields.forEach { object[$0.key] = $0.value }
        let overriddenData = try JSONSerialization.data(withJSONObject: object)
        return try JSONDecoder().decode(type, from: overriddenData)
    }

    private static func dictionary(from object: Any) throws -> [String: Any] {
        guard let dictionary = object as? [String: Any] else { throw FixtureError.notFound("object") }
        return dictionary
    }
}
