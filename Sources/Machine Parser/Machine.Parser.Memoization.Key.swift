import Machine
import Ordinal

extension Machine.Parser.Memoization {

    struct Key: Hashable {
        let position: Checkpoint
        let node: Ordinal
    }
}
