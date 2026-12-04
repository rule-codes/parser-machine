import Checkpoint
public import Cursor
import Iterator
public import Machine

extension Machine.Parser {

    public struct Expression<
        Input: Cursor.`Protocol` & ~Copyable,
        Failure: Swift::Error,
        Output
    > {
        package let node: Node<Input, Failure>.ID

        @usableFromInline
        package init(node: Node<Input, Failure>.ID) {
            self.node = node
        }
    }
}

extension Machine.Parser.Expression {

    public func map<T>(
        _ transform: @escaping (Output) -> T,
        in builder: inout Machine.Parser.Builder<Input, Failure>
    ) -> Machine.Parser.Expression<Input, Failure, T> {
        let capture = builder.captures.insert(transform)
        let node = Machine.Parser.Node<Input, Failure>.map(
            child: self.node,
            transform: Machine.Transform.Erased(capture: capture)
        )
        return Machine.Parser.Expression(node: builder.allocate(node))
    }

    /// A transform that throws fails the expression, recovered exactly like a leaf's failure.
    public func map<T>(
        throwing transform: @escaping (Output) throws(Failure) -> T,
        in builder: inout Machine.Parser.Builder<Input, Failure>
    ) -> Machine.Parser.Expression<Input, Failure, T> {
        let capture = builder.captures.insert(transform)
        let node = Machine.Parser.Node<Input, Failure>.tryMap(
            child: self.node,
            transform: Machine.Transform.Throwing(capture: capture)
        )
        return Machine.Parser.Expression(node: builder.allocate(node))
    }

    public func flatMap<T>(
        _ next: @escaping (Output) -> Machine.Parser.Expression<Input, Failure, T>,
        in builder: inout Machine.Parser.Builder<Input, Failure>
    ) -> Machine.Parser.Expression<Input, Failure, T> {
        let follow: (Output) -> Machine.Parser.Node<Input, Failure>.ID = { output in
            next(output).node
        }
        let capture = builder.captures.insert(follow)
        let node = Machine.Parser.Node<Input, Failure>.flatMap(
            child: self.node,
            next: Machine.Next.Erased(capture: capture)
        )
        return Machine.Parser.Expression(node: builder.allocate(node))
    }
}
