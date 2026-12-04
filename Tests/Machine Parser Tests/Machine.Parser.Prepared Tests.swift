import Collection_Parser_Test_Support
import Machine
import Machine_Parser
import Parser_Test_Support
import Testing

@Suite
struct `Machine.Parser.Prepared Tests` {
    @Suite struct Unit {}
    @Suite struct `Edge Case` {}
    @Suite struct Integration {}
    @Suite(.serialized) struct Performance {}
}

extension `Machine.Parser.Prepared Tests`.Unit {
    @Test
    func `prepared parser eagerly compiles from source`() throws {
        let prepared = Machine.Parser.Prepared(source: Fixture.Byte(), witness: .leaf)

        var input = Input([65])
        let result = try prepared.parse(&input)
        #expect(result == 65)
    }

    @Test
    func `prepared parser parses multiple inputs`() throws {
        let prepared = Machine.Parser.Prepared(source: Fixture.Byte(), witness: .leaf)

        var input1 = Input([10])
        let result1 = try prepared.parse(&input1)

        var input2 = Input([20])
        let result2 = try prepared.parse(&input2)

        #expect(result1 == 10)
        #expect(result2 == 20)
    }
}

extension `Machine.Parser.Prepared Tests`.`Edge Case` {
    @Test
    func `prepared parser throws on empty input`() {
        let prepared = Machine.Parser.Prepared(source: Fixture.Byte(), witness: .leaf)

        var input = Input([])
        #expect(throws: Fixture.Byte.Error.self) {
            _ = try prepared.parse(&input)
        }
    }
}

extension `Machine.Parser.Prepared Tests`.Unit {
    @Test
    func `parse runs a program built with the builder`() throws {
        let parser: Machine.Parser.Prepared<Input, UInt8, Fixture.Byte.Error> =
            Machine.Parser.build { builder in
                Machine.Parser.leaf(Fixture.Byte(), in: &builder)
            }

        var input = Input([65])
        let result = try parser.parse(&input)
        #expect(result == 65)
    }
}
