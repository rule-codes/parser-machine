import Machine

extension Parser.Machine.Compiled where P: ~Copyable {

    /// The source parser until its first use, the program it compiled to after.
    enum State: ~Copyable {
        case source(P)
        case prepared(Parser.Machine.Prepared<P.Input, P.Output, P.Failure>)
    }
}

extension Parser.Machine.Compiled.State where P: ~Copyable {

    mutating func resolve(
        using witness: Parser.Machine.Witness<P>
    ) -> Parser.Machine.Prepared<P.Input, P.Output, P.Failure> {
        switch consume self {
        case .source(let source):
            let prepared = Parser.Machine.Prepared(source: source, witness: witness)
            self = .prepared(prepared)
            return prepared

        case .prepared(let prepared):
            self = .prepared(prepared)
            return prepared
        }
    }
}
