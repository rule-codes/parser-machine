import Checkpoint
public import Cursor
import Iterator
public import Machine
public import Parser

extension Parser.Machine {

    /// How a `Parsing` value is compiled into the machine's nodes.
    public struct Witness<P: Parser::Parsing & ~Copyable>
    where
        P.Input: Cursor.`Protocol`,
        P.Failure: Swift::Error
    {
        @usableFromInline
        let _compile:
            (
                consuming P,
                inout Parser.Machine.Builder<P.Input, P.Failure>
            ) -> Parser.Machine.Expression<P.Input, P.Failure, P.Output>

        @inlinable
        public init(
            compile:
                @escaping (
                    consuming P,
                    inout Parser.Machine.Builder<P.Input, P.Failure>
                ) -> Parser.Machine.Expression<P.Input, P.Failure, P.Output>
        ) {
            self._compile = compile
        }
    }
}

extension Parser.Machine.Witness where P: ~Copyable {

    @inlinable
    public func compile(
        _ parser: consuming P,
        into builder: inout Parser.Machine.Builder<P.Input, P.Failure>
    ) -> Parser.Machine.Expression<P.Input, P.Failure, P.Output> {
        _compile(parser, &builder)
    }

    /// Compiles the whole parser into one leaf.
    @inlinable
    public static var leaf: Self {
        Self { parser, builder in
            Parser.Machine.leaf(parser, in: &builder)
        }
    }
}
