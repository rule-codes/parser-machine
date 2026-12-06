import Cardinal
import Machine
import Parser_Machine
import Testing

private struct OpenParen: Parsing, Sendable {
}

extension OpenParen {
    enum Error: Swift::Error, Sendable { case expected }

    func parse(_ input: inout Input) throws(Error) {
        guard input.first == UInt8(ascii: "(") else { throw .expected }

        input.advance()
    }
}

private struct CloseParen: Parsing, Sendable {
}

extension CloseParen {
    enum Error: Swift::Error, Sendable { case expected }

    func parse(_ input: inout Input) throws(Error) {
        guard input.first == UInt8(ascii: ")") else { throw .expected }

        input.advance()
    }
}

private enum ParenError: Swift::Error, Sendable {
    case openParen
    case closeParen
    case depthExceeded(limit: Cardinal)
}

private func balancedParenParser(
    maxDepth: Cardinal
) -> Parser.Machine.Prepared<Input, Int, ParenError> {
    Parser.Machine.recursive { builder, selfRef in
        let empty = Parser.Machine.pure(0, in: &builder)
        let open = Parser.Machine.leaf(
            OpenParen(),
            mapError: { _ in ParenError.openParen },
            in: &builder
        )
        let close = Parser.Machine.leaf(
            CloseParen(),
            mapError: { _ in ParenError.closeParen },
            in: &builder
        )
        let inner = selfRef.expression(in: &builder)

        let recursive = Parser.Machine.sequence(
            open,
            inner,
            combine: { (_: Void, depth: Int) in depth },
            in: &builder
        )
        let withClose = Parser.Machine.sequence(
            recursive,
            close,
            combine: { (depth: Int, _: Void) in depth + 1 },
            in: &builder
        )

        return Parser.Machine.choice(withClose, empty, in: &builder)
    }
    .limited(depth: maxDepth) { ParenError.depthExceeded(limit: $0) }
}

private struct XMLElement: Sendable, Equatable {
    var name: String
    var content: [XMLContent]
}

private enum XMLContent: Sendable, Equatable {
    case element(XMLElement)
}

private struct OpenBracket: Parsing, Sendable {
}

extension OpenBracket {
    enum Error: Swift::Error, Sendable { case expected }
    func parse(_ input: inout Input) throws(Error) {
        guard input.first == UInt8(ascii: "<") else { throw .expected }

        input.advance()
    }
}

private struct CloseBracket: Parsing, Sendable {
}

extension CloseBracket {
    enum Error: Swift::Error, Sendable { case expected }
    func parse(_ input: inout Input) throws(Error) {
        guard input.first == UInt8(ascii: ">") else { throw .expected }

        input.advance()
    }
}

private struct SlashClose: Parsing, Sendable {
}

extension SlashClose {
    enum Error: Swift::Error, Sendable { case expected }
    func parse(_ input: inout Input) throws(Error) {
        guard input.first == UInt8(ascii: "/") else { throw .expected }

        input.advance()
        guard input.first == UInt8(ascii: ">") else { throw .expected }

        input.advance()
    }
}

private struct StartTagOutput: Sendable {
    var isEmpty: Bool
}

private struct ParseOpen: Parsing, Sendable {
}

extension ParseOpen {
    enum Error: Swift::Error, Sendable { case expected }
    func parse(_ input: inout Input) throws(Error) -> StartTagOutput {
        guard input.first == UInt8(ascii: "<") else { throw .expected }

        input.advance()
        guard input.first == UInt8(ascii: "/") else {
            return StartTagOutput(isEmpty: false)
        }

        input.advance()
        guard input.first == UInt8(ascii: ">") else { throw .expected }

        input.advance()
        return StartTagOutput(isEmpty: true)
    }
}

private struct ParseClose: Parsing, Sendable {
}

extension ParseClose {
    enum Error: Swift::Error, Sendable { case expected }
    func parse(_ input: inout Input) throws(Error) {
        guard input.first == UInt8(ascii: ">") else { throw .expected }

        input.advance()
    }
}

extension `Parser.Machine Tests`.Test {
    @Suite struct Recursive {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
        @Suite(.serialized) struct Performance {}
    }
}

extension `Parser.Machine Tests`.Test.Recursive.Unit {
    @Test
    func `balanced parentheses parses three levels`() throws {
        let parser = balancedParenParser(maxDepth: 1000)

        var input = makeInput("((()))")
        let depth = try parser.parse(&input)
        #expect(depth == 3)
        #expect(input.first == nil)
    }

    @Test
    func `balanced parentheses parses 100 levels`() throws {
        let parser = balancedParenParser(maxDepth: 1000)

        var bytes: [UInt8] = []
        for _ in 0..<100 { bytes.append(UInt8(ascii: "(")) }
        for _ in 0..<100 { bytes.append(UInt8(ascii: ")")) }

        var input = makeInput(bytes)
        let depth = try parser.parse(&input)
        #expect(depth == 100)
        #expect(input.first == nil)
    }

    @Test
    func `build creates non-recursive parser`() throws {
        let parser: Parser.Machine.Prepared<Input, UInt8, Fixture.Byte.Error> =
            Parser.Machine.build { builder in
                Parser.Machine.leaf(Fixture.Byte(), in: &builder)
            }

        var input = Input([42])
        let result = try parser.parse(&input)
        #expect(result == 42)
    }
}

extension `Parser.Machine Tests`.Test.Recursive.Integration {
    @Test
    func `deep nesting 2000 levels without stack overflow`() throws {
        let parser = balancedParenParser(maxDepth: 10000)

        var bytes: [UInt8] = []
        for _ in 0..<2000 { bytes.append(UInt8(ascii: "(")) }
        for _ in 0..<2000 { bytes.append(UInt8(ascii: ")")) }

        var input = makeInput(bytes)
        let depth = try parser.parse(&input)
        #expect(depth == 2000)
        #expect(input.first == nil)
    }

    @Test
    func `deep nesting 5000 levels without stack overflow`() throws {
        let parser = balancedParenParser(maxDepth: 10000)

        var bytes: [UInt8] = []
        for _ in 0..<5000 { bytes.append(UInt8(ascii: "(")) }
        for _ in 0..<5000 { bytes.append(UInt8(ascii: ")")) }

        var input = makeInput(bytes)
        let depth = try parser.parse(&input)
        #expect(depth == 5000)
        #expect(input.first == nil)
    }

    @Test
    func `deep nesting with complex types 1000 levels`() throws {
        let parser: Parser.Machine.Prepared<Input, XMLElement, ParenError> =
            Parser.Machine.recursive { builder, selfRef in
                let open = Parser.Machine.leaf(
                    OpenBracket(),
                    mapError: { _ in ParenError.openParen },
                    in: &builder
                )
                let close = Parser.Machine.leaf(
                    CloseBracket(),
                    mapError: { _ in ParenError.closeParen },
                    in: &builder
                )
                let slashClose = Parser.Machine.leaf(
                    SlashClose(),
                    mapError: { _ in ParenError.closeParen },
                    in: &builder
                )

                let elementContent = selfRef.expression(in: &builder)
                    .map({ XMLContent.element($0) }, in: &builder)

                let content = Parser.Machine.many(elementContent, in: &builder)

                let openWithContent = Parser.Machine.sequence(
                    open,
                    content,
                    combine: { (_: Void, c: [XMLContent]) in c },
                    in: &builder
                )
                let nonEmpty = Parser.Machine.sequence(
                    openWithContent,
                    close,
                    combine: { (contents: [XMLContent], _: Void) in
                        XMLElement(name: "e", content: contents)
                    },
                    in: &builder
                )

                let emptyElement = Parser.Machine.sequence(
                    open,
                    slashClose,
                    combine: { (_: Void, _: Void) in
                        XMLElement(name: "e", content: [])
                    },
                    in: &builder
                )

                return Parser.Machine.choice(nonEmpty, emptyElement, in: &builder)
            }
            .limited(depth: 2000) { ParenError.depthExceeded(limit: $0) }

        var bytes: [UInt8] = []
        for _ in 0..<1000 { bytes.append(UInt8(ascii: "<")) }
        bytes.append(UInt8(ascii: "/"))
        bytes.append(UInt8(ascii: ">"))
        for _ in 0..<999 { bytes.append(UInt8(ascii: ">")) }

        var input = makeInput(bytes)
        let result = try parser.parse(&input)
        #expect(result.name == "e")
        #expect(input.isEmpty)
    }

    @Test
    func `deep nesting with throwing map disambiguation 50 levels`() throws {
        let parser: Parser.Machine.Prepared<Input, XMLElement, ParenError> =
            Parser.Machine.recursive { builder, selfRef in
                let startTag = Parser.Machine.leaf(
                    ParseOpen(),
                    mapError: { _ in ParenError.openParen },
                    in: &builder
                )
                let endTag = Parser.Machine.leaf(
                    ParseClose(),
                    mapError: { _ in ParenError.closeParen },
                    in: &builder
                )

                let emptyElement = startTag.map(
                    throwing: { (start: StartTagOutput) throws(ParenError) -> XMLElement in
                        guard start.isEmpty else { throw ParenError.openParen }
                        return XMLElement(name: "e", content: [])
                    },
                    in: &builder
                )

                let openTag = startTag.map(
                    throwing: { (start: StartTagOutput) throws(ParenError) -> StartTagOutput in
                        guard !start.isEmpty else { throw ParenError.closeParen }
                        return start
                    },
                    in: &builder
                )

                let elementContent = selfRef.expression(in: &builder)
                    .map({ XMLContent.element($0) }, in: &builder)

                let content = Parser.Machine.many(elementContent, in: &builder)

                let withContent = Parser.Machine.sequence(
                    openTag,
                    content,
                    combine: { (_: StartTagOutput, c: [XMLContent]) in c },
                    in: &builder
                )
                let nonEmptyElement = Parser.Machine.sequence(
                    withContent,
                    endTag,
                    combine: { (contents: [XMLContent], _: Void) in
                        XMLElement(name: "e", content: contents)
                    },
                    in: &builder
                )

                return Parser.Machine.choice(emptyElement, nonEmptyElement, in: &builder)
            }
            .limited(depth: 100) { ParenError.depthExceeded(limit: $0) }

        var bytes: [UInt8] = []
        for _ in 0..<50 { bytes.append(UInt8(ascii: "<")) }
        bytes.append(UInt8(ascii: "/"))
        bytes.append(UInt8(ascii: ">"))
        for _ in 0..<49 { bytes.append(UInt8(ascii: ">")) }

        var input = makeInput(bytes)
        let result = try parser.parse(&input)
        #expect(result.name == "e")
        #expect(input.isEmpty)
    }
}

private enum DepthError: Swift::Error, Equatable, Sendable {
    case tooDeep(limit: Cardinal)
    case openParen
}

private func unrecoverableRecursionParser(
    maxDepth: Cardinal
) -> Parser.Machine.Prepared<Input, Int, DepthError> {
    Parser.Machine.recursive { builder, selfRef in
        let open = Parser.Machine.leaf(
            OpenParen(),
            mapError: { _ in DepthError.openParen },
            in: &builder
        )
        let inner = selfRef.expression(in: &builder)
        return Parser.Machine.sequence(
            open,
            inner,
            combine: { (_: Void, value: Int) in value },
            in: &builder
        )
    }
    .limited(depth: maxDepth) { DepthError.tooDeep(limit: $0) }
}

extension `Parser.Machine Tests`.Test.Recursive.`Edge Case` {
    @Test
    func `exceeding the depth limit with no recovery throws the configured typed failure`() throws {
        let parser = unrecoverableRecursionParser(maxDepth: 4)

        var bytes: [UInt8] = []
        for _ in 0..<10 { bytes.append(UInt8(ascii: "(")) }
        var input = makeInput(bytes)

        #expect(throws: DepthError.tooDeep(limit: 4)) {
            _ = try parser.parse(&input)
        }
    }

    @Test
    func `exceeding the depth limit with no recovery throws through the incremental path`() throws {
        let parser = unrecoverableRecursionParser(maxDepth: 4)
        var ctx = parser.incremental

        var bytes: [UInt8] = []
        for _ in 0..<10 { bytes.append(UInt8(ascii: "(")) }
        var input = makeInput(bytes)

        #expect(throws: DepthError.tooDeep(limit: 4)) {
            _ = try ctx(&input)
        }
    }

    @Test
    func `input shorter than the depth limit still fails with the grammar's own error`() throws {
        let parser = unrecoverableRecursionParser(maxDepth: 100)

        var bytes: [UInt8] = []
        for _ in 0..<3 { bytes.append(UInt8(ascii: "(")) }
        var input = makeInput(bytes)

        #expect(throws: DepthError.openParen) {
            _ = try parser.parse(&input)
        }
    }
}
