public import Cardinal
import Checkpoint
public import Cursor
import Graph
import Iterator
public import Machine
internal import Stack
import Tagged

extension Parser.Machine {

    /// A prepared program that remembers the outcome of every node it ran, by position, across calls.
    public struct Incremental<
        Input: Cursor.`Protocol` & ~Copyable,
        Output,
        Failure: Swift::Error
    > where Input.Checkpoint: Hashable & Comparable {
        package let parser: Prepared<Input, Output, Failure>

        package var memoization: Memoization<Input.Checkpoint, Failure>

        public init(parser: Prepared<Input, Output, Failure>) {
            self.parser = parser
            self.memoization = .init()
        }

        public init(parser: Prepared<Input, Output, Failure>, capacity: Cardinal) {
            self.parser = parser
            self.memoization = .init(capacity: capacity)
        }
    }
}

extension Parser.Machine.Prepared where Input: ~Copyable, Input.Checkpoint: Hashable & Comparable {

    public var incremental: Parser.Machine.Incremental<Input, Output, Failure> {
        Parser.Machine.Incremental(parser: self)
    }
}

extension Parser.Machine.Incremental where Input: ~Copyable {

    public mutating func invalidate(_ edit: Parser.Machine.Edit<Input.Checkpoint>) {
        memoization.invalidate(edit)
    }

    public mutating func invalidate(from position: Input.Checkpoint) {
        memoization.invalidate(from: position)
    }

    public var count: Int {
        memoization.count
    }

    public var isEmpty: Bool {
        memoization.isEmpty
    }

    public mutating func clear() {
        memoization.clear()
    }
}

extension Parser.Machine.Incremental where Input: ~Copyable {

    public mutating func callAsFunction(_ input: inout Input) throws(Failure) -> Output {

        let program = parser.program
        let root = parser.root
        let limit = parser.limit

        var current = root

        let depthEstimate = Swift.min(limit?.depth ?? 10000, 10000) * 4
        let frameCapacity: Index<Parser.Machine.Frame<Input, Failure, Parser.Machine.Scope<Input.Checkpoint>>>.Count
        do {
            frameCapacity = try Index<Parser.Machine.Frame<Input, Failure, Parser.Machine.Scope<Input.Checkpoint>>>.Count(depthEstimate)
        } catch {

            frameCapacity = .zero
        }
        var frames = Stack<Parser.Machine.Frame<Input, Failure, Parser.Machine.Scope<Input.Checkpoint>>>(minimumCapacity: frameCapacity)
        var arena = Machine::Machine.Value<Machine::Machine.Capture.Mode.Unchecked>.Arena(capacity: Cardinal(UInt(clamping: depthEstimate * 2)))

        var depth = 0
        var pending: Machine::Machine.Value<Machine::Machine.Capture.Mode.Unchecked>.Handle? = nil
        var reach = input.checkpoint
        var enclosing: [Input.Checkpoint] = []
        enclosing.reserveCapacity(depthEstimate)

        func observe(_ position: Input.Checkpoint) {
            reach = max(reach, position)
        }

        func close() -> Input.Checkpoint {
            let scopeReach = reach
            reach = max(enclosing.removeLast(), scopeReach)
            return scopeReach
        }

        /// Unwinds to the nearest recovery point, storing `failure`, when there is one, for every node it leaves.
        func recover(
            storing failure: Failure?,
            frames: inout Stack<Parser.Machine.Frame<Input, Failure, Parser.Machine.Scope<Input.Checkpoint>>>,
            arena: inout Machine::Machine.Value<Machine::Machine.Capture.Mode.Unchecked>.Arena,
            input: inout Input,
            depth: inout Int,
            memoization: inout Parser.Machine.Memoization<Input.Checkpoint, Failure>
        ) -> Parser.Machine.Recovery {
            while let frame = frames.pop() {
                switch consume frame {
                case .oneOf(let alternatives, let index, let savedCheckpoint):
                    if index < alternatives.count {
                        input.seek(to: savedCheckpoint)
                        frames.push(
                            .oneOf(
                                alternatives: alternatives,
                                index: index + 1,
                                savedCheckpoint: savedCheckpoint
                            )
                        )
                        return .continue(alternatives[index].retag(Parser.Machine.Recovery.self))
                    }

                case .many(_, let savedCheckpoint, let resultHandles, let finalize):
                    input.seek(to: savedCheckpoint)
                    var results: [Machine::Machine.Value<Machine::Machine.Capture.Mode.Unchecked>] = []
                    results.reserveCapacity(resultHandles.count)
                    for handle in resultHandles {
                        results.append(arena.release(handle))
                    }
                    let finalValue = finalize.finalize(using: program.captures, results)
                    return .ready(arena.allocate(finalValue))

                case .optional(let savedCheckpoint, _, let noneHandle):
                    input.seek(to: savedCheckpoint)
                    return .ready(noneHandle)

                case .fold(_, let savedCheckpoint, let accHandle, _):
                    input.seek(to: savedCheckpoint)
                    return .ready(accHandle)

                case .recursiveExit:
                    depth -= 1

                case .extra(let scope):

                    let scopeReach = close()
                    if let failure {
                        memoization.store(.failure(failure, reach: scopeReach), at: scope.start, node: scope.node)
                    }

                case .map, .tryMap, .flatMap, .sequence:
                    continue
                }
            }
            return .propagate
        }

        while true {
            if let handle = pending {
                pending = nil
                let value = arena.release(handle)

                guard let frame = frames.pop() else {
                    return value[as: Output.self]
                }

                switch consume frame {
                case .map(let transform):
                    let transformed = transform.apply(using: program.captures, value)
                    pending = arena.allocate(transformed)

                case .tryMap(let transform):
                    do throws(Failure) {
                        let transformed = try transform.apply(using: program.captures, value)
                        pending = arena.allocate(transformed)
                    } catch {
                        switch recover(
                            storing: error,
                            frames: &frames,
                            arena: &arena,
                            input: &input,
                            depth: &depth,
                            memoization: &memoization
                        ) {
                        case .continue(let recovered):
                            current = recovered.retag(Parser.Machine.Node<Input, Failure>.self)

                        case .ready(let recoveredHandle):
                            pending = recoveredHandle

                        case .propagate:
                            throw error
                        }
                    }

                case .flatMap(let next):
                    let erasedID = next.next(using: program.captures, value)
                    current = erasedID.retag(Parser.Machine.Node<Input, Failure>.self)

                case .sequence(.second(let b, let combine)):
                    let firstHandle = arena.allocate(value)
                    frames.push(.sequence(.combine(firstHandle: firstHandle, combine: combine)))
                    current = b

                case .sequence(.combine(let firstHandle, let combine)):
                    let first = arena.release(firstHandle)
                    let combined = combine.combine(using: program.captures, first, value)
                    pending = arena.allocate(combined)

                case .oneOf:
                    pending = arena.allocate(value)

                case .many(let child, let priorCheckpoint, var resultHandles, let finalize):
                    let handle = arena.allocate(value)
                    resultHandles.append(handle)
                    let checkpoint = input.checkpoint
                    if checkpoint == priorCheckpoint {

                        var results: [Machine::Machine.Value<Machine::Machine.Capture.Mode.Unchecked>] = []
                        results.reserveCapacity(resultHandles.count)
                        for resultHandle in resultHandles {
                            results.append(arena.release(resultHandle))
                        }
                        let finalValue = finalize.finalize(using: program.captures, results)
                        pending = arena.allocate(finalValue)
                    } else {
                        frames.push(
                            .many(
                                child: child,
                                savedCheckpoint: checkpoint,
                                resultHandles: resultHandles,
                                finalize: finalize
                            )
                        )
                        current = child
                    }

                case .fold(let child, let priorCheckpoint, let accHandle, let combine):
                    let acc = arena.release(accHandle)
                    let newAcc = combine.combine(using: program.captures, acc, value)
                    let checkpoint = input.checkpoint
                    if checkpoint == priorCheckpoint {

                        pending = arena.allocate(newAcc)
                    } else {
                        frames.push(
                            .fold(
                                child: child,
                                savedCheckpoint: checkpoint,
                                accumulatorHandle: arena.allocate(newAcc),
                                combine: combine
                            )
                        )
                        current = child
                    }

                case .optional(_, let wrapSome, let noneHandle):
                    _ = arena.release(noneHandle)
                    let wrapped = wrapSome.apply(using: program.captures, value)
                    pending = arena.allocate(wrapped)

                case .recursiveExit:
                    depth -= 1
                    pending = arena.allocate(value)

                case .extra(let scope):

                    observe(input.checkpoint)
                    let outcome = Parser.Machine.Outcome<Input.Checkpoint, Failure>.success(
                        output: value,
                        end: input.checkpoint,
                        reach: close()
                    )
                    memoization.store(outcome, at: scope.start, node: scope.node)
                    pending = arena.allocate(value)
                }

                continue
            }

            if let cached = memoization.lookup(at: input.checkpoint, node: current.underlying) {
                observe(cached.reach)
                switch cached {
                case .success(let output, let endPosition, _):

                    input.seek(to: endPosition)
                    pending = arena.allocate(output)
                    continue

                case .failure(let failure, _):

                    switch recover(
                        storing: failure,
                        frames: &frames,
                        arena: &arena,
                        input: &input,
                        depth: &depth,
                        memoization: &memoization
                    ) {
                    case .continue(let recovered):
                        current = recovered.retag(Parser.Machine.Node<Input, Failure>.self)
                        continue

                    case .ready(let handle):
                        pending = handle
                        continue

                    case .propagate:
                        throw failure
                    }
                }
            }

            frames.push(.extra(Parser.Machine.Scope(node: current.underlying, start: input.checkpoint)))
            enclosing.append(reach)
            reach = input.checkpoint

            let node = program[current]

            switch node {
            case .leaf(let leaf):
                do throws(Failure) {
                    let value = try leaf.run(&input)
                    observe(input.checkpoint)
                    pending = arena.allocate(value)
                } catch {
                    observe(input.checkpoint)
                    switch recover(
                        storing: error,
                        frames: &frames,
                        arena: &arena,
                        input: &input,
                        depth: &depth,
                        memoization: &memoization
                    ) {
                    case .continue(let recovered):
                        current = recovered.retag(Parser.Machine.Node<Input, Failure>.self)

                    case .ready(let handle):
                        pending = handle

                    case .propagate:
                        throw error
                    }
                }

            case .pure(let value):
                pending = arena.allocate(value)

            case .map(let child, let transform):
                frames.push(.map(transform: transform))
                current = child

            case .tryMap(let child, let transform):
                frames.push(.tryMap(transform: transform))
                current = child

            case .flatMap(let child, let next):
                frames.push(.flatMap(next: next))
                current = child

            case .sequence(let a, let b, let combine):
                frames.push(.sequence(.second(b: b, combine: combine)))
                current = a

            case .oneOf(let alternatives):
                let checkpoint = input.checkpoint
                if alternatives.count > 1 {
                    frames.push(
                        .oneOf(
                            alternatives: alternatives,
                            index: 1,
                            savedCheckpoint: checkpoint
                        )
                    )
                }
                current = alternatives[0]

            case .many(let child, let finalize):
                let checkpoint = input.checkpoint
                frames.push(
                    .many(
                        child: child,
                        savedCheckpoint: checkpoint,
                        resultHandles: [],
                        finalize: finalize
                    )
                )
                current = child

            case .fold(let child, let initial, let combine):
                let checkpoint = input.checkpoint
                frames.push(
                    .fold(
                        child: child,
                        savedCheckpoint: checkpoint,
                        accumulatorHandle: arena.allocate(initial),
                        combine: combine
                    )
                )
                current = child

            case .optional(let child, let wrapSome, let noneValue):
                let checkpoint = input.checkpoint
                let noneHandle = arena.allocate(noneValue)
                frames.push(
                    .optional(
                        savedCheckpoint: checkpoint,
                        wrapSome: wrapSome,
                        noneHandle: noneHandle
                    )
                )
                current = child

            case .ref, .hole:
                let target: Parser.Machine.Node<Input, Failure>.ID = if case .ref(let id) = node { id } else { root }
                if let limit, depth >= limit.depth {
                    switch recover(
                        storing: nil,
                        frames: &frames,
                        arena: &arena,
                        input: &input,
                        depth: &depth,
                        memoization: &memoization
                    ) {
                    case .continue(let recovered):
                        current = recovered.retag(Parser.Machine.Node<Input, Failure>.self)

                    case .ready(let handle):
                        pending = handle

                    case .propagate:
                        throw limit.failure()
                    }
                } else {
                    depth += 1
                    frames.push(.recursiveExit)
                    current = target
                }
            }
        }
    }
}
