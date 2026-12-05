public import Checkpoint
public import Parser_Collection_Test_Support
public import Cursor
import Index
public import Iterator
public import Ordinal
import Parser

typealias Input = CollectionParserTest.Input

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

        input = input[input.index(after: input.startIndex)..<input.endIndex]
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

        input = input[input.index(after: input.startIndex)..<input.endIndex]
        return byte
    }
}

func makeInput(_ bytes: [UInt8]) -> Input {
    Input(bytes)
}

func makeInput(_ string: Swift::String) -> Input {
    Input(utf8: string)
}

extension Input {
    func remainingBytes() -> [UInt8] {
        var result: [UInt8] = []
        var position = startIndex
        while position < endIndex {
            result.append(self[position])
            position = index(after: position)
        }
        return result
    }
}

extension CollectionParserTest.Input: @retroactive Iterator.`Protocol`, @retroactive Checkpoint.`Protocol`, @retroactive Cursor.`Protocol` {
    public typealias Failure = Never

    public var checkpoint: Ordinal { startIndex.underlying }

    public mutating func seek(to checkpoint: Ordinal) {
        self = self[Index::Index<UInt8>(_unchecked: checkpoint)..<endIndex]
    }

    public mutating func next() -> UInt8? {
        guard let element = first else { return nil }
        self = self[index(after: startIndex)..<endIndex]
        return element
    }
}

extension CollectionParserTest.Input: @retroactive Hashable {
    public func hash(into hasher: inout Hasher) {
        var position = startIndex
        while position < endIndex {
            hasher.combine(self[position])
            position = index(after: position)
        }
    }
}
