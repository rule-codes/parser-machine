import Machine
import Ordinal

extension Parser.Machine {

    /// The frame a memoizing run pushes when it enters a node, so that the node's outcome is stored when the frame
    /// is popped.
    struct Scope<Checkpoint> {
        let node: Ordinal
        let start: Checkpoint
    }
}
