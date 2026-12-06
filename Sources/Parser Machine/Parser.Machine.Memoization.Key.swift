import Machine
import Ordinal

extension Parser.Machine.Memoization {

    struct Key: Hashable {
        let position: Checkpoint
        let node: Ordinal
    }
}
