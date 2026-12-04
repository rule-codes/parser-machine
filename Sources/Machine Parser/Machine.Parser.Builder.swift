import Checkpoint
public import Cursor
import Iterator
public import Machine

extension Machine.Parser {

    public struct Builder<
        Input: Cursor.`Protocol` & ~Copyable,
        Failure: Swift::Error
    >: ~Copyable {
        package var inner: Machine::Machine.Builder<Leaf<Input, Failure>, Failure, Machine.Capture.Mode.Unchecked>

        package init() {
            self.inner = Machine::Machine.Builder()
        }
    }
}

extension Machine.Parser.Builder where Input: ~Copyable {

    @usableFromInline
    package mutating func allocate(
        _ node: Machine.Parser.Node<Input, Failure>
    ) -> Machine.Parser.Node<Input, Failure>.ID {
        inner.allocate(node)
    }

    package var captures: Machine::Machine.Capture.Store<Machine.Capture.Mode.Unchecked> {
        get { inner.captures }
        _modify { yield &inner.captures }
    }

    package consuming func build() -> Machine.Parser.Program<Input, Failure> {
        inner.build()
    }
}
