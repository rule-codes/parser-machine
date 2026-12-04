import Machine
import Ordinal
import Tagged

extension Machine.Parser {

    /// Where a run continues after a failure: at an alternative, with a value, or by throwing the failure.
    enum Recovery {
        case `continue`(ID)
        case ready(Machine.Value<Machine.Capture.Mode.Unchecked>.Handle)
        case propagate
    }
}

extension Machine.Parser.Recovery {
    typealias ID = Tagged<Machine.Parser.Recovery, Ordinal>
}
