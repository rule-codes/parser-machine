import Machine

extension Machine.Parser.Compiled where P: ~Copyable {

    final class Cache {
        var state: State

        let witness: Machine.Parser.Witness<P>

        init(source: consuming P, witness: Machine.Parser.Witness<P>) {
            self.state = .source(source)
            self.witness = witness
        }
    }
}

extension Machine.Parser.Compiled.Cache where P: ~Copyable {

    func prepared() -> Machine.Parser.Prepared<P.Input, P.Output, P.Failure> {
        state.resolve(using: witness)
    }
}
