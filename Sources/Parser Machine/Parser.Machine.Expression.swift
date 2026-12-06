import Checkpoint
public import Cursor
import Iterator
public import Machine

extension Parser.Machine {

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

extension Parser.Machine.Expression {

    public func map<T>(
        _ transform: @escaping (Output) -> T,
        in builder: inout Parser.Machine.Builder<Input, Failure>
    ) -> Parser.Machine.Expression<Input, Failure, T> {
        let capture = builder.captures.insert(transform)
        let node = Parser.Machine.Node<Input, Failure>.map(
            child: self.node,
            transform: Machine::Machine.Transform.Erased(capture: capture)
        )
        return Parser.Machine.Expression(node: builder.allocate(node))
    }

    /// A transform that throws fails the expression, recovered exactly like a leaf's failure.
    public func map<T>(
        throwing transform: @escaping (Output) throws(Failure) -> T,
        in builder: inout Parser.Machine.Builder<Input, Failure>
    ) -> Parser.Machine.Expression<Input, Failure, T> {
        let capture = builder.captures.insert(transform)
        let node = Parser.Machine.Node<Input, Failure>.tryMap(
            child: self.node,
            transform: Machine::Machine.Transform.Throwing(capture: capture)
        )
        return Parser.Machine.Expression(node: builder.allocate(node))
    }

    public func flatMap<T>(
        _ next: @escaping (Output) -> Parser.Machine.Expression<Input, Failure, T>,
        in builder: inout Parser.Machine.Builder<Input, Failure>
    ) -> Parser.Machine.Expression<Input, Failure, T> {
        let follow: (Output) -> Parser.Machine.Node<Input, Failure>.ID = { output in
            next(output).node
        }
        let capture = builder.captures.insert(follow)
        let node = Parser.Machine.Node<Input, Failure>.flatMap(
            child: self.node,
            next: Machine::Machine.Next.Erased(capture: capture)
        )
        return Parser.Machine.Expression(node: builder.allocate(node))
    }
}
