import Foundation

extension CharacterSet {
    // Только unreserved из RFC 3986: alphanumerics включает и не-ASCII буквы.
    static let urlUnreserved = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
}
