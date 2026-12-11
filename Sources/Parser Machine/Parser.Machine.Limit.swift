import Machine

extension Parser.Machine {

    @usableFromInline
    struct Limit<Failure: Swift::Error> {
        let depth: Int
        let failure: () -> Failure
    }
}
