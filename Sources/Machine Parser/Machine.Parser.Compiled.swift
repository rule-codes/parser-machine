import Checkpoint
public import Cursor
import Iterator
public import Machine
public import Parser

extension Machine.Parser {

    /// A `Parsing` value compiled into the machine on its first use; every copy shares the program.
    public struct Compiled<
        P: Parser::Parsing<P.Input, P.Output, P.Failure> & ~Copyable
    >: Copyable
    where
        P.Input: Cursor.`Protocol`,
        P.Failure: Swift::Error
    {
        let cache: Cache

        public init(source: consuming P, witness: Witness<P>) {
            self.cache = Cache(source: source, witness: witness)
        }
    }
}

extension Machine.Parser.Compiled where P: ~Copyable {

    public borrowing func prepared() -> Machine.Parser.Prepared<P.Input, P.Output, P.Failure> {
        cache.prepared()
    }
}

extension Machine.Parser.Compiled: Parser::Parsing where P: ~Copyable {

    public typealias Input = P.Input

    public typealias Output = P.Output

    public typealias Failure = P.Failure

    public borrowing func parse(_ input: inout Input) throws(Failure) -> Output {
        try cache.prepared().parse(&input)
    }
}
