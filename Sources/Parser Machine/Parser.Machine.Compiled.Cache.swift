import Machine

extension Parser.Machine.Compiled where P: ~Copyable {

    @usableFromInline
    final class Cache {
        var state: State

        let witness: Parser.Machine.Witness<P>

        init(source: consuming P, witness: Parser.Machine.Witness<P>) {
            self.state = .source(source)
            self.witness = witness
        }
    }
}

extension Parser.Machine.Compiled.Cache where P: ~Copyable {

    func prepared() -> Parser.Machine.Prepared<P.Input, P.Output, P.Failure> {
        state.resolve(using: witness)
    }
}
