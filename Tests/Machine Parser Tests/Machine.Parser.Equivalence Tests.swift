import Cardinal
import Collection_Parser_Test_Support
import Machine
import Machine_Parser
import Parser_Test_Support
import Testing

extension `Machine.Parser Tests` {
    /// The machine gives what the source parser gives: `Unit` runs both directly, `Edge Case` nests deeper than the
    /// native stack would allow, `Integration` reuses a compiled program.
    @Suite struct Equivalence {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
    }
}

extension `Machine.Parser Tests`.Equivalence.Unit {
    @Test
    func `leaf - single byte parse`() throws {

        let direct = Fixture.Byte()

        let machine: Machine.Parser.Prepared<Input, UInt8, Fixture.Byte.Error> =
            Machine.Parser.build { builder in
                Machine.Parser.leaf(Fixture.Byte(), in: &builder)
            }

        var input1 = makeInput([65, 66])
        var input2 = makeInput([65, 66])

        let result1 = try direct.parse(&input1)
        let result2 = try machine.parse(&input2)

        #expect(result1 == result2)
        #expect(input1.remainingBytes() == input2.remainingBytes())
    }

    @Test
    func `map - byte to Int transformation`() throws {

        let direct = Fixture.Byte()

        let machine: Machine.Parser.Prepared<Input, Int, Fixture.Byte.Error> =
            Machine.Parser.build { builder in
                let byte = Machine.Parser.leaf(Fixture.Byte(), in: &builder)
                return byte.map({ Int($0) * 2 }, in: &builder)
            }

        var input1 = makeInput([10, 20])
        var input2 = makeInput([10, 20])

        let result1 = Int(try direct.parse(&input1)) * 2
        let result2 = try machine.parse(&input2)

        #expect(result1 == result2)
        #expect(input1.remainingBytes() == input2.remainingBytes())
    }

    @Test
    func `sequence - two sequential bytes`() throws {
        let machine: Machine.Parser.Prepared<Input, (UInt8, UInt8), Fixture.Byte.Error> =
            Machine.Parser.build { builder in
                let first = Machine.Parser.leaf(Fixture.Byte(), in: &builder)
                let second = Machine.Parser.leaf(Fixture.Byte(), in: &builder)
                return Machine.Parser.sequence(first, second, combine: { ($0, $1) }, in: &builder)
            }

        var input1 = makeInput([1, 2, 3])
        var input2 = makeInput([1, 2, 3])

        let a1 = try Fixture.Byte().parse(&input1)
        let b1 = try Fixture.Byte().parse(&input1)

        let result2 = try machine.parse(&input2)

        #expect(a1 == result2.0)
        #expect(b1 == result2.1)
        #expect(input1.remainingBytes() == input2.remainingBytes())
    }

    @Test
    func `choice - first match`() throws {
        let machine: Machine.Parser.Prepared<Input, UInt8, Fixture.Match.Error> =
            Machine.Parser.build { builder in
                let a = Machine.Parser.leaf(Fixture.Match(expected: 65), in: &builder)
                    .map({ $0 }, in: &builder)
                let b = Machine.Parser.leaf(Fixture.Match(expected: 66), in: &builder)
                    .map({ $0 }, in: &builder)
                return Machine.Parser.choice(a, b, in: &builder)
            }

        var input = makeInput([65, 99])
        let result = try machine.parse(&input)

        #expect(result == 65)
        #expect(input.remainingBytes() == [99])
    }

    @Test
    func `choice - second match`() throws {
        let machine: Machine.Parser.Prepared<Input, UInt8, Fixture.Match.Error> =
            Machine.Parser.build { builder in
                let a = Machine.Parser.leaf(Fixture.Match(expected: 65), in: &builder)
                    .map({ $0 }, in: &builder)
                let b = Machine.Parser.leaf(Fixture.Match(expected: 66), in: &builder)
                    .map({ $0 }, in: &builder)
                return Machine.Parser.choice(a, b, in: &builder)
            }

        var input = makeInput([66, 99])
        let result = try machine.parse(&input)

        #expect(result == 66)
        #expect(input.remainingBytes() == [99])
    }

    @Test
    func `choice - all fail`() {
        let machine: Machine.Parser.Prepared<Input, UInt8, Fixture.Match.Error> =
            Machine.Parser.build { builder in
                let a = Machine.Parser.leaf(Fixture.Match(expected: 65), in: &builder)
                    .map({ $0 }, in: &builder)
                let b = Machine.Parser.leaf(Fixture.Match(expected: 66), in: &builder)
                    .map({ $0 }, in: &builder)
                return Machine.Parser.choice(a, b, in: &builder)
            }

        var input = makeInput([99])
        #expect(throws: Fixture.Match.Error.self) {
            _ = try machine.parse(&input)
        }
    }

    @Test
    func `many - zero matches`() throws {
        let machine: Machine.Parser.Prepared<Input, [UInt8], Fixture.Match.Error> =
            Machine.Parser.build { builder in
                let byte = Machine.Parser.leaf(Fixture.Match(expected: 65), in: &builder)
                    .map({ $0 }, in: &builder)
                return Machine.Parser.many(byte, in: &builder)
            }

        var input = makeInput([66, 67])
        let result = try machine.parse(&input)

        #expect(result.isEmpty)
        #expect(input.remainingBytes() == [66, 67])
    }

    @Test
    func `many - multiple matches`() throws {
        let machine: Machine.Parser.Prepared<Input, [UInt8], Fixture.Match.Error> =
            Machine.Parser.build { builder in
                let byte = Machine.Parser.leaf(Fixture.Match(expected: 65), in: &builder)
                    .map({ $0 }, in: &builder)
                return Machine.Parser.many(byte, in: &builder)
            }

        var input = makeInput([65, 65, 65, 66])
        let result = try machine.parse(&input)

        #expect(result == [65, 65, 65])
        #expect(input.remainingBytes() == [66])
    }

    @Test
    func `optional - present`() throws {
        let machine: Machine.Parser.Prepared<Input, UInt8?, Fixture.Match.Error> =
            Machine.Parser.build { builder in
                let byte = Machine.Parser.leaf(Fixture.Match(expected: 65), in: &builder)
                    .map({ $0 }, in: &builder)
                return Machine.Parser.optional(byte, in: &builder)
            }

        var input = makeInput([65, 66])
        let result = try machine.parse(&input)

        #expect(result == 65)
        #expect(input.remainingBytes() == [66])
    }

    @Test
    func `optional - absent restores input`() throws {
        let machine: Machine.Parser.Prepared<Input, UInt8?, Fixture.Match.Error> =
            Machine.Parser.build { builder in
                let byte = Machine.Parser.leaf(Fixture.Match(expected: 65), in: &builder)
                    .map({ $0 }, in: &builder)
                return Machine.Parser.optional(byte, in: &builder)
            }

        var input = makeInput([66, 67])
        let result = try machine.parse(&input)

        #expect(result == nil)
        #expect(input.remainingBytes() == [66, 67])
    }

    @Test
    func `recursive - nested parentheses depth 1`() throws {
        let machine = balancedParenParser(maxDepth: 100)

        var input = makeInput("()")
        let result = try machine.parse(&input)

        #expect(result == 1)
        #expect(input.first == nil)
    }

    @Test
    func `recursive - nested parentheses depth 5`() throws {
        let machine = balancedParenParser(maxDepth: 100)

        var input = makeInput("((((()))))")
        let result = try machine.parse(&input)

        #expect(result == 5)
        #expect(input.first == nil)
    }

    @Test
    func `recursive - nested parentheses depth 100`() throws {
        let machine = balancedParenParser(maxDepth: 1000)

        var bytes: [UInt8] = []
        for _ in 0..<100 { bytes.append(UInt8(ascii: "(")) }
        for _ in 0..<100 { bytes.append(UInt8(ascii: ")")) }

        var input = makeInput(bytes)
        let result = try machine.parse(&input)

        #expect(result == 100)
        #expect(input.first == nil)
    }
}

extension `Machine.Parser Tests`.Equivalence.`Edge Case` {
    @Test
    func `recursive parser at depth 1000 without stack overflow`() throws {
        let machine = balancedParenParser(maxDepth: 2000)

        var bytes: [UInt8] = []
        for _ in 0..<1000 { bytes.append(UInt8(ascii: "(")) }
        for _ in 0..<1000 { bytes.append(UInt8(ascii: ")")) }

        var input = makeInput(bytes)
        let result = try machine.parse(&input)

        #expect(result == 1000)
        #expect(input.first == nil)
    }
}

extension `Machine.Parser Tests`.Equivalence.Integration {
    @Test
    func `compiled parses same program twice with identical results`() throws {
        let compiled = Machine.Parser.Compiled(source: Fixture.Byte(), witness: .leaf)

        var input1 = makeInput([42])
        let result1 = try compiled.parse(&input1)

        var input2 = makeInput([42])
        let result2 = try compiled.parse(&input2)

        #expect(result1 == result2)
    }

    @Test
    func `prepared from compiled yields same result`() throws {
        let compiled = Machine.Parser.Compiled(source: Fixture.Byte(), witness: .leaf)
        let prepared = compiled.prepared()

        var input1 = makeInput([99])
        let result1 = try compiled.parse(&input1)

        var input2 = makeInput([99])
        let result2 = try prepared.parse(&input2)

        #expect(result1 == result2)
    }
}

private struct OpenParen: Parsing, Sendable {
}

extension OpenParen {
    enum Error: Swift::Error, Sendable { case expected }

    func parse(_ input: inout Input) throws(Error) {
        guard input.first == UInt8(ascii: "(") else { throw .expected }

        input = input[input.index(after: input.startIndex)..<input.endIndex]
    }
}

private struct CloseParen: Parsing, Sendable {
}

extension CloseParen {
    enum Error: Swift::Error, Sendable { case expected }

    func parse(_ input: inout Input) throws(Error) {
        guard input.first == UInt8(ascii: ")") else { throw .expected }

        input = input[input.index(after: input.startIndex)..<input.endIndex]
    }
}

private enum ParenError: Swift::Error, Sendable {
    case openParen
    case closeParen
    case depthExceeded(limit: Cardinal)
}

private func balancedParenParser(
    maxDepth: Cardinal
) -> Machine.Parser.Prepared<Input, Int, ParenError> {
    Machine.Parser.recursive { builder, selfRef in
        let empty = Machine.Parser.pure(0, in: &builder)
        let open = Machine.Parser.leaf(
            OpenParen(),
            mapError: { _ in ParenError.openParen },
            in: &builder
        )
        let close = Machine.Parser.leaf(
            CloseParen(),
            mapError: { _ in ParenError.closeParen },
            in: &builder
        )
        let inner = selfRef.expression(in: &builder)

        let recursive = Machine.Parser.sequence(
            open,
            inner,
            combine: { (_: Void, depth: Int) in depth },
            in: &builder
        )
        let withClose = Machine.Parser.sequence(
            recursive,
            close,
            combine: { (depth: Int, _: Void) in depth + 1 },
            in: &builder
        )

        return Machine.Parser.choice(withClose, empty, in: &builder)
    }
    .limited(depth: maxDepth) { ParenError.depthExceeded(limit: $0) }
}
