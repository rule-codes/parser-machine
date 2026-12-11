import Machine
import Ordinal
import Tagged

extension Parser.Machine {

    enum Recovery {
        case `continue`(ID)
        case ready(Machine::Machine.Value<Machine::Machine.Capture.Mode.Unchecked>.Handle)
        case propagate
    }
}

extension Parser.Machine.Recovery {
    typealias ID = Tagged<Parser.Machine.Recovery, Ordinal>
}
