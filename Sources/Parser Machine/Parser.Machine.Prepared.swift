public import Cardinal
import Checkpoint
public import Cursor
import Graph
import Iterator
public import Machine
public import Parser
internal import Stack
import Tagged

extension Parser.Machine {

    /// A compiled program and the node it starts at, ready to run.
    public struct Prepared<
        Input: Cursor.`Protocol` & ~Copyable,
        Output,
        Failure: Swift::Error
    > {
        package let program: Program<Input, Failure>

        package let root: Node<Input, Failure>.ID

        let limit: Limit<Failure>?

        package init(
            program: Program<Input, Failure>,
            root: Node<Input, Failure>.ID
        ) {
            self.program = program
            self.root = root
            self.limit = nil
        }

        init(
            program: Program<Input, Failure>,
            root: Node<Input, Failure>.ID,
            limit: Limit<Failure>
        ) {
            self.program = program
            self.root = root
            self.limit = limit
        }
    }
}

extension Parser.Machine.Prepared {

    public init<P: Parser::Parsing & ~Copyable>(source: consuming P, witness: Parser.Machine.Witness<P>)
    where P.Input == Input, P.Output == Output, P.Failure == Failure {
        var builder = Parser.Machine.Builder<Input, Failure>()
        let expression = witness.compile(source, into: &builder)
        self.init(program: builder.build(), root: expression.node)
    }
}

extension Parser.Machine.Prepared where Input: ~Copyable {

    /// The same program, failing with `failure(depth)` when it would enter more than `depth` nested references and
    /// no enclosing choice, `many` or `optional` recovers.
    public func limited(
        depth: Cardinal,
        failure: @escaping (Cardinal) -> Failure
    ) -> Self {
        Self(
            program: program,
            root: root,
            limit: Parser.Machine.Limit(depth: Int(exactly: depth) ?? .max) { failure(depth) }
        )
    }
}

extension Parser.Machine.Prepared: Parser::Parsing where Input: ~Copyable {

    public func parse(_ input: inout Input) throws(Failure) -> Output {

        var current = root

        let depthEstimate = Swift.min(limit?.depth ?? 10000, 10000) * 4
        let frameCapacity: Index<Parser.Machine.Frame<Input, Failure, Never>>.Count
        do {
            frameCapacity = try Index<Parser.Machine.Frame<Input, Failure, Never>>.Count(depthEstimate)
        } catch {

            frameCapacity = .zero
        }
        var frames = Stack<Parser.Machine.Frame<Input, Failure, Never>>(minimumCapacity: frameCapacity)
        var arena = Machine::Machine.Value<Machine::Machine.Capture.Mode.Unchecked>.Arena(capacity: Cardinal(UInt(clamping: depthEstimate * 2)))

        var depth = 0
        var pending: Machine::Machine.Value<Machine::Machine.Capture.Mode.Unchecked>.Handle? = nil

        let nodeCount = program.graph.count

        func check(_ label: StaticString) {
            precondition(depth >= 0, "[\(label)] depth went negative: \(depth)")
            precondition(
                current < nodeCount,
                "[\(label)] current node out of bounds: \(current)"
            )
            if let limit {
                precondition(
                    depth - 1 <= limit.depth,
                    "[\(label)] depth exceeded limit: \(depth) > \(limit.depth)"
                )
            }
        }

        func recover(
            frames: inout Stack<Parser.Machine.Frame<Input, Failure, Never>>,
            arena: inout Machine::Machine.Value<Machine::Machine.Capture.Mode.Unchecked>.Arena,
            input: inout Input,
            depth: inout Int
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

                case .extra(let never):
                    switch never {}

                case .map, .tryMap, .flatMap, .sequence:
                    continue
                }
            }
            return .propagate
        }

        while true {
            check("loop-start")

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
                        switch recover(frames: &frames, arena: &arena, input: &input, depth: &depth) {
                        case .continue(let recovered):
                            current = recovered.retag(Parser.Machine.Node<Input, Failure>.self)
                            check("after-tryMap-recover-continue")

                        case .ready(let recoveredHandle):
                            pending = recoveredHandle
                            check("after-tryMap-recover-ready")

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
                    check("after-recursiveExit-return")
                    pending = arena.allocate(value)

                case .extra(let never):
                    switch never {}
                }

                continue
            }

            let node = program[current]

            switch node {
            case .leaf(let leaf):
                do throws(Failure) {
                    let value = try leaf.run(&input)
                    pending = arena.allocate(value)
                } catch {
                    switch recover(frames: &frames, arena: &arena, input: &input, depth: &depth) {
                    case .continue(let recovered):
                        current = recovered.retag(Parser.Machine.Node<Input, Failure>.self)
                        check("after-leaf-recover-continue")

                    case .ready(let handle):
                        pending = handle
                        check("after-leaf-recover-ready")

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
                    switch recover(frames: &frames, arena: &arena, input: &input, depth: &depth) {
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
                    check("after-ref-enter")
                }
            }
        }
    }
}
