import Machine

extension Machine.Parser.Compiled where P: ~Copyable {

    /// The source parser until its first use, the program it compiled to after.
    enum State: ~Copyable {
        case source(P)
        case prepared(Machine.Parser.Prepared<P.Input, P.Output, P.Failure>)
    }
}

extension Machine.Parser.Compiled.State where P: ~Copyable {

    mutating func resolve(
        using witness: Machine.Parser.Witness<P>
    ) -> Machine.Parser.Prepared<P.Input, P.Output, P.Failure> {
        switch consume self {
        case .source(let source):
            let prepared = Machine.Parser.Prepared(source: source, witness: witness)
            self = .prepared(prepared)
            return prepared

        case .prepared(let prepared):
            self = .prepared(prepared)
            return prepared
        }
    }
}
