import Checkpoint
public import Cursor
import Iterator
public import Machine

extension Machine.Parser {

    public struct Reference<
        Input: Cursor.`Protocol` & ~Copyable,
        Failure: Swift::Error,
        Output
    > {
        package let node: Node<Input, Failure>.ID

        package init(node: Node<Input, Failure>.ID) {
            self.node = node
        }
    }
}

extension Machine.Parser.Reference {

    public func expression(
        in builder: inout Machine.Parser.Builder<Input, Failure>
    ) -> Machine.Parser.Expression<Input, Failure, Output> {
        let node = Machine.Parser.Node<Input, Failure>.ref(self.node)
        return Machine.Parser.Expression(node: builder.allocate(node))
    }
}
