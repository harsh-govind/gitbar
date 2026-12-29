import Foundation

public struct ProcessResult: Sendable {
    public let status: Int32
    public let out: Data
    public let err: String
    public var text: String { String(decoding: out, as: UTF8.self) }
}
