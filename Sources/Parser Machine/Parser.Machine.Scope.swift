import Machine
import Ordinal

extension Parser.Machine {

    struct Scope<Checkpoint> {
        let node: Ordinal
        let start: Checkpoint
    }
}
