public import Machine

extension Machine.Parser {

    /// A change to the input: the text in `replaced` was replaced by text that now ends at `end`.
    public struct Edit<Checkpoint: Comparable> {

        public let replaced: Range<Checkpoint>

        public let end: Checkpoint

        @inlinable
        public init(replaced: Range<Checkpoint>, end: Checkpoint) {
            self.replaced = replaced
            self.end = end
        }
    }
}

extension Machine.Parser.Edit: Sendable where Checkpoint: Sendable {}

extension Machine.Parser.Edit {

    /// Where the edit begins, in the input before and after it.
    @inlinable
    public var start: Checkpoint {
        replaced.lowerBound
    }

    @inlinable
    public static func delete(from start: Checkpoint, to end: Checkpoint) -> Self {
        Self(replaced: start..<end, end: start)
    }
}

extension Machine.Parser.Edit where Checkpoint: Numeric {

    @inlinable
    public static func insert(at position: Checkpoint, length: Checkpoint) -> Self {
        Self(replaced: position..<position, end: position + length)
    }
}
