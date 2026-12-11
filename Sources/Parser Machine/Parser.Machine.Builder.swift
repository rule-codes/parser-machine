import Checkpoint
public import Cursor
import Iterator
public import Machine

extension Parser.Machine {

    @frozen
    public struct Builder<
        Input: Cursor.`Protocol` & ~Copyable,
        Failure: Swift::Error
    >: ~Copyable {
        package var inner: Machine::Machine.Builder<Leaf<Input, Failure>, Failure, Machine::Machine.Capture.Mode.Unchecked>

        package init() {
            self.inner = Machine::Machine.Builder()
        }
    }
}

extension Parser.Machine.Builder where Input: ~Copyable {

    @usableFromInline
    package mutating func allocate(
        _ node: Parser.Machine.Node<Input, Failure>
    ) -> Parser.Machine.Node<Input, Failure>.ID {
        inner.allocate(node)
    }

    package var captures: Machine::Machine.Capture.Store<Machine::Machine.Capture.Mode.Unchecked> {
        get { inner.captures }
        _modify { yield &inner.captures }
    }

    package consuming func build() -> Parser.Machine.Program<Input, Failure> {
        inner.build()
    }
}
