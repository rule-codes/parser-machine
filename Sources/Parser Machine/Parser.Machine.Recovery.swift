import Machine
import Ordinal
import Tagged

extension Parser.Machine {

    /// Where a run continues after a failure: at an alternative, with a value, or by throwing the failure.
    enum Recovery {
        case `continue`(ID)
        case ready(Machine::Machine.Value<Machine::Machine.Capture.Mode.Unchecked>.Handle)
        case propagate
    }
}

extension Parser.Machine.Recovery {
    typealias ID = Tagged<Parser.Machine.Recovery, Ordinal>
}
