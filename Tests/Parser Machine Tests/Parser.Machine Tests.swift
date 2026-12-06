import Machine
import Parser_Machine
import Testing

enum `Parser.Machine Tests` {}

extension `Parser.Machine Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
        @Suite(.serialized) struct Performance {}
    }
}

extension `Parser.Machine Tests`.Test.Unit {
    @Test
    func `pure always succeeds with given value`() throws {
        let parser: Parser.Machine.Prepared<Input, Int, Fixture.Byte.Error> =
            Parser.Machine.build { builder in
                Parser.Machine.pure(42, in: &builder)
            }

        var input = Input([1, 2, 3])
        let result = try parser.parse(&input)
        #expect(result == 42)
        #expect(input.remainingBytes() == [1, 2, 3])
    }

    @Test
    func `leaf wraps parser as machine node`() throws {
        let parser: Parser.Machine.Prepared<Input, UInt8, Fixture.Byte.Error> =
            Parser.Machine.build { builder in
                Parser.Machine.leaf(Fixture.Byte(), in: &builder)
            }

        var input = Input([65, 66, 67])
        let result = try parser.parse(&input)
        #expect(result == 65)
        #expect(input.remainingBytes() == [66, 67])
    }

    @Test
    func `map transforms output`() throws {
        let parser: Parser.Machine.Prepared<Input, Int, Fixture.Byte.Error> =
            Parser.Machine.build { builder in
                let byte = Parser.Machine.leaf(Fixture.Byte(), in: &builder)
                return byte.map({ Int($0) * 2 }, in: &builder)
            }

        var input = Input([10])
        let result = try parser.parse(&input)
        #expect(result == 20)
    }

    @Test
    func `sequence combines two parsers`() throws {
        let parser: Parser.Machine.Prepared<Input, (UInt8, UInt8), Fixture.Byte.Error> =
            Parser.Machine.build { builder in
                let first = Parser.Machine.leaf(Fixture.Byte(), in: &builder)
                let second = Parser.Machine.leaf(Fixture.Byte(), in: &builder)
                return Parser.Machine.sequence(first, second, combine: { ($0, $1) }, in: &builder)
            }

        var input = Input([1, 2, 3])
        let result = try parser.parse(&input)
        #expect(result.0 == 1)
        #expect(result.1 == 2)
        #expect(input.remainingBytes() == [3])
    }

    @Test
    func `choice selects first matching alternative`() throws {
        let parser: Parser.Machine.Prepared<Input, UInt8, Fixture.Match.Error> =
            Parser.Machine.build { builder in
                let a = Parser.Machine.leaf(Fixture.Match(expected: 65), in: &builder)
                    .map({ $0 }, in: &builder)
                let b = Parser.Machine.leaf(Fixture.Match(expected: 66), in: &builder)
                    .map({ $0 }, in: &builder)
                return Parser.Machine.choice(a, b, in: &builder)
            }

        var input = Input([65])
        let result = try parser.parse(&input)
        #expect(result == 65)
    }

    @Test
    func `choice falls through to second alternative`() throws {
        let parser: Parser.Machine.Prepared<Input, UInt8, Fixture.Match.Error> =
            Parser.Machine.build { builder in
                let a = Parser.Machine.leaf(Fixture.Match(expected: 65), in: &builder)
                    .map({ $0 }, in: &builder)
                let b = Parser.Machine.leaf(Fixture.Match(expected: 66), in: &builder)
                    .map({ $0 }, in: &builder)
                return Parser.Machine.choice(a, b, in: &builder)
            }

        var input = Input([66])
        let result = try parser.parse(&input)
        #expect(result == 66)
    }

    @Test
    func `many collects zero or more occurrences`() throws {
        let parser: Parser.Machine.Prepared<Input, [UInt8], Fixture.Match.Error> =
            Parser.Machine.build { builder in
                let byte = Parser.Machine.leaf(Fixture.Match(expected: 65), in: &builder)
                    .map({ $0 }, in: &builder)
                return Parser.Machine.many(byte, in: &builder)
            }

        var input = Input([65, 65, 65, 66])
        let result = try parser.parse(&input)
        #expect(result == [65, 65, 65])
        #expect(input.remainingBytes() == [66])
    }

    @Test
    func `optional returns value on success`() throws {
        let parser: Parser.Machine.Prepared<Input, UInt8?, Fixture.Match.Error> =
            Parser.Machine.build { builder in
                let byte = Parser.Machine.leaf(Fixture.Match(expected: 65), in: &builder)
                    .map({ $0 }, in: &builder)
                return Parser.Machine.optional(byte, in: &builder)
            }

        var input = Input([65, 66])
        let result = try parser.parse(&input)
        #expect(result == 65)
        #expect(input.remainingBytes() == [66])
    }
}

extension `Parser.Machine Tests`.Test.`Edge Case` {
    @Test
    func `many returns empty array when no matches`() throws {
        let parser: Parser.Machine.Prepared<Input, [UInt8], Fixture.Match.Error> =
            Parser.Machine.build { builder in
                let byte = Parser.Machine.leaf(Fixture.Match(expected: 0xFF), in: &builder)
                    .map({ $0 }, in: &builder)
                return Parser.Machine.many(byte, in: &builder)
            }

        var input = Input([1, 2, 3])
        let result = try parser.parse(&input)
        #expect(result.isEmpty)
        #expect(input.remainingBytes() == [1, 2, 3])
    }

    @Test
    func `optional returns nil and restores input on failure`() throws {
        let parser: Parser.Machine.Prepared<Input, UInt8?, Fixture.Match.Error> =
            Parser.Machine.build { builder in
                let byte = Parser.Machine.leaf(Fixture.Match(expected: 65), in: &builder)
                    .map({ $0 }, in: &builder)
                return Parser.Machine.optional(byte, in: &builder)
            }

        var input = Input([66, 67])
        let result = try parser.parse(&input)
        #expect(result == nil)
        #expect(input.remainingBytes() == [66, 67])
    }

    @Test
    func `choice throws when all alternatives fail`() throws {
        let parser: Parser.Machine.Prepared<Input, UInt8, Fixture.Match.Error> =
            Parser.Machine.build { builder in
                let a = Parser.Machine.leaf(Fixture.Match(expected: 65), in: &builder)
                    .map({ $0 }, in: &builder)
                let b = Parser.Machine.leaf(Fixture.Match(expected: 66), in: &builder)
                    .map({ $0 }, in: &builder)
                return Parser.Machine.choice(a, b, in: &builder)
            }

        var input = Input([67])
        #expect(throws: Fixture.Match.Error.self) {
            _ = try parser.parse(&input)
        }
    }

    @Test
    func `many terminates when child succeeds without consuming input via pure`() throws {
        let parser: Parser.Machine.Prepared<Input, [Int], Fixture.Byte.Error> =
            Parser.Machine.build { builder in
                let p = Parser.Machine.pure(1, in: &builder)
                return Parser.Machine.many(p, in: &builder)
            }

        var input = Input([65, 66, 67])
        let result = try parser.parse(&input)
        #expect(result == [1])
        #expect(input.remainingBytes() == [65, 66, 67])
    }

    @Test
    func `many terminates when child succeeds without consuming input via optional`() throws {
        let parser: Parser.Machine.Prepared<Input, [UInt8?], Fixture.Match.Error> =
            Parser.Machine.build { builder in
                let neverMatches = Parser.Machine.leaf(Fixture.Match(expected: 0xFF), in: &builder)
                    .map({ $0 }, in: &builder)
                let opt = Parser.Machine.optional(neverMatches, in: &builder)
                return Parser.Machine.many(opt, in: &builder)
            }

        var input = Input([1, 2, 3])
        let result = try parser.parse(&input)
        #expect(result == [nil])
        #expect(input.remainingBytes() == [1, 2, 3])
    }
}
