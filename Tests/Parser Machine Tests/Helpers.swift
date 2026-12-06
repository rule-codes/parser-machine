import Cursor
import Ordinal
import Parser

/// The bytes a test parses, read from `position` on.
struct Input: Cursor.`Protocol`, Hashable, Sendable {
    let bytes: [UInt8]
    var position: Int

    init(_ bytes: [UInt8]) {
        self.bytes = bytes
        self.position = 0
    }

    init(utf8 string: Swift::String) {
        self.init(Array(string.utf8))
    }
}

extension Input {
    var first: UInt8? { position < bytes.count ? bytes[position] : nil }

    var isEmpty: Bool { position >= bytes.count }

    var checkpoint: Ordinal { Ordinal(UInt(position)) }

    mutating func advance() {
        position += 1
    }

    mutating func seek(to checkpoint: Ordinal) {
        position = Int(checkpoint.rawValue)
    }

    mutating func next() -> UInt8? {
        guard let element = first else { return nil }
        advance()
        return element
    }

    func remainingBytes() -> [UInt8] {
        Array(bytes[position...])
    }
}

/// Test parsers over bytes.
enum Fixture {}

extension Fixture {

    /// Any one byte.
    struct Byte: Parsing, Sendable {}

    /// One byte that equals `expected`.
    struct Match: Parsing, Sendable {
        let expected: UInt8
    }
}

extension Fixture.Byte {
    enum Error: Swift::Error, Sendable {
        case endOfInput
    }

    func parse(_ input: inout Input) throws(Error) -> UInt8 {
        guard let byte = input.first else {
            throw .endOfInput
        }

        input.advance()
        return byte
    }
}

extension Fixture.Match {
    enum Error: Swift::Error, Sendable {
        case mismatch(expected: UInt8, actual: UInt8?)
    }

    func parse(_ input: inout Input) throws(Error) -> UInt8 {
        guard let byte = input.first else {
            throw .mismatch(expected: expected, actual: nil)
        }
        guard byte == expected else {
            throw .mismatch(expected: expected, actual: byte)
        }

        input.advance()
        return byte
    }
}

func makeInput(_ bytes: [UInt8]) -> Input {
    Input(bytes)
}

func makeInput(_ string: Swift::String) -> Input {
    Input(utf8: string)
}
