package import Cardinal
package import Machine
package import Ordinal

extension Parser.Machine {

    /// The outcomes of a memoizing run, by position and node.
    package struct Memoization<Checkpoint: Hashable, Failure: Swift::Error> {
        var storage: [Key: Outcome<Checkpoint, Failure>]

        package init() {
            self.storage = [:]
        }

        package init(capacity: Cardinal) {
            self.storage = Dictionary(minimumCapacity: capacity)
        }
    }
}

extension Parser.Machine.Memoization {
    package func lookup(
        at position: Checkpoint,
        node: Ordinal
    ) -> Parser.Machine.Outcome<Checkpoint, Failure>? {
        storage[Key(position: position, node: node)]
    }

    package mutating func store(
        _ outcome: Parser.Machine.Outcome<Checkpoint, Failure>,
        at position: Checkpoint,
        node: Ordinal
    ) {
        storage[Key(position: position, node: node)] = outcome
    }
}

extension Parser.Machine.Memoization {
    package var count: Int {
        storage.count
    }

    package var isEmpty: Bool {
        storage.isEmpty
    }

    package mutating func clear() {
        storage.removeAll(keepingCapacity: true)
    }
}

extension Parser.Machine.Memoization where Checkpoint: Comparable {

    package mutating func invalidate(_ edit: Parser.Machine.Edit<Checkpoint>) {
        invalidate(from: edit.start)
    }

    package mutating func invalidate(from position: Checkpoint) {
        storage = storage.filter { _, outcome in
            outcome.reach < position
        }
    }
}
