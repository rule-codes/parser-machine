import Machine

extension Machine.Parser {

    /// The deepest nesting through references a run enters, and the failure it throws when nothing recovers from
    /// going deeper.
    struct Limit<Failure: Swift::Error> {
        let depth: Int
        let failure: () -> Failure
    }
}
