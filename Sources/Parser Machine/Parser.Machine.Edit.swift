public import Parser

extension Parser.Machine {

    @frozen public struct Edit<Checkpoint: Comparable> {

        public let replaced: Range<Checkpoint>

        public let end: Checkpoint

        @inlinable
        public init(replaced: Range<Checkpoint>, end: Checkpoint) {
            self.replaced = replaced
            self.end = end
        }
    }
}

extension Parser.Machine.Edit: Sendable where Checkpoint: Sendable {}

extension Parser.Machine.Edit {

    @inlinable
    public var start: Checkpoint {
        replaced.lowerBound
    }

    @inlinable
    public static func delete(from start: Checkpoint, to end: Checkpoint) -> Self {
        Self(replaced: start..<end, end: start)
    }
}

extension Parser.Machine.Edit where Checkpoint: Numeric {

    @inlinable
    public static func insert(at position: Checkpoint, length: Checkpoint) -> Self {
        Self(replaced: position..<position, end: position + length)
    }
}
