import Checkpoint
public import Cursor
import Iterator
public import Machine
public import Parser

extension Parser.Machine {

    @frozen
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

extension Parser.Machine.Reference {

    public func expression(
        in builder: inout Parser.Machine.Builder<Input, Failure>
    ) -> Parser.Machine.Expression<Input, Failure, Output> {
        let node = Parser.Machine.Node<Input, Failure>.ref(self.node)
        return Parser.Machine.Expression(node: builder.allocate(node))
    }
}
