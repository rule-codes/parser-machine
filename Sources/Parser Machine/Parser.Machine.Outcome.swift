package import Machine

extension Parser.Machine {

    /// What running one node from one position gave, and the furthest position the run read to decide it.
    package enum Outcome<Checkpoint, Failure: Swift::Error> {

        case success(output: Machine::Machine.Value<Machine::Machine.Capture.Mode.Unchecked>, end: Checkpoint, reach: Checkpoint)

        case failure(Failure, reach: Checkpoint)
    }
}

extension Parser.Machine.Outcome {
    package var reach: Checkpoint {
        switch self {
        case .success(_, _, let reach): return reach
        case .failure(_, let reach): return reach
        }
    }

    package var isSuccess: Bool {
        switch self {
        case .success: return true
        case .failure: return false
        }
    }

    package var isFailure: Bool {
        !isSuccess
    }
}
