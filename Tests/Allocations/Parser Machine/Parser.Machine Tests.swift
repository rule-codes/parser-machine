#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Cardinal
    import Cursor
    import Ordinal
    import Parser_Machine
    import Testing

    extension Allocations {
        @Test
        func `Parser.Machine.build(_:)`() {
            Self.record("Parser.Machine.build(_:)", expected: 6) {
                Benchmark.consume(Counted.byte)
            }
        }

        @Test
        func `Parser.Machine.recursive(_:)`() {
            Self.record("Parser.Machine.recursive(_:)", expected: 7) {
                let parser: Parser.Machine.Prepared<Counted.Input, UInt8, Counted.Byte.Error> =
                    Parser.Machine.recursive { builder, _ in
                        Parser.Machine.leaf(Counted.Byte(), in: &builder)
                    }
                Benchmark.consume(parser)
            }
        }

        @Test
        func `Parser.Machine.Reference.expression(in:)`() {
            let parser: Parser.Machine.Prepared<Counted.Input, UInt8, Counted.Byte.Error> =
                Parser.Machine.recursive { builder, reference in
                    let byte = Parser.Machine.leaf(Counted.Byte(), in: &builder)
                    Self.record("Parser.Machine.Reference.expression(in:)", expected: 0) {
                        Benchmark.consume(reference.expression(in: &builder))
                    }
                    return byte
                }
            Benchmark.consume(parser)
        }

        @Test
        func `Parser.Machine.leaf(_:in:)`() {
            Benchmark.consume(
                Counted.build { builder in
                    Self.record("Parser.Machine.leaf(_:in:)", expected: 1) {
                        Benchmark.consume(Parser.Machine.leaf(Counted.Byte(), in: &builder))
                    }
                    return Parser.Machine.leaf(Counted.Byte(), in: &builder)
                }
            )
        }

        @Test
        func `Parser.Machine.leaf(_:mapError:in:)`() {
            Benchmark.consume(
                Counted.build { builder in
                    Self.record("Parser.Machine.leaf(_:mapError:in:)", expected: 2) {
                        Benchmark.consume(Parser.Machine.leaf(Counted.Byte(), mapError: { $0 }, in: &builder))
                    }
                    return Parser.Machine.leaf(Counted.Byte(), in: &builder)
                }
            )
        }

        @Test
        func `Parser.Machine.pure(_:in:)`() {
            Benchmark.consume(
                Counted.build { builder in
                    Self.record("Parser.Machine.pure(_:in:)", expected: 4) {
                        Benchmark.consume(Parser.Machine.pure(UInt8(1), in: &builder))
                    }
                    return Parser.Machine.leaf(Counted.Byte(), in: &builder)
                }
            )
        }

        @Test
        func `Parser.Machine.sequence(_:_:combine:in:)`() {
            Benchmark.consume(
                Counted.build { builder in
                    let first = Parser.Machine.leaf(Counted.Byte(), in: &builder)
                    Self.record("Parser.Machine.sequence(_:_:combine:in:)", expected: 6) {
                        Benchmark.consume(Parser.Machine.sequence(first, first, combine: { $0 &+ $1 }, in: &builder))
                    }
                    return first
                }
            )
        }

        @Test
        func `Parser.Machine.choice(_:_:in:)`() {
            Benchmark.consume(
                Counted.build { builder in
                    let first = Parser.Machine.leaf(Counted.Byte(), in: &builder)
                    Self.record("Parser.Machine.choice(_:_:in:)", expected: 6) {
                        Benchmark.consume(Parser.Machine.choice(first, first, in: &builder))
                    }
                    return first
                }
            )
        }

        @Test
        func `Parser.Machine.many(_:in:)`() {
            Benchmark.consume(
                Counted.build { builder in
                    let first = Parser.Machine.leaf(Counted.Byte(), in: &builder)
                    Self.record("Parser.Machine.many(_:in:)", expected: 7) {
                        Benchmark.consume(Parser.Machine.many(first, in: &builder))
                    }
                    return first
                }
            )
        }

        @Test
        func `Parser.Machine.optional(_:in:)`() {
            Benchmark.consume(
                Counted.build { builder in
                    let first = Parser.Machine.leaf(Counted.Byte(), in: &builder)
                    Self.record("Parser.Machine.optional(_:in:)", expected: 10) {
                        Benchmark.consume(Parser.Machine.optional(first, in: &builder))
                    }
                    return first
                }
            )
        }

        @Test
        func `Parser.Machine.Expression.map(_:in:)`() {
            Benchmark.consume(
                Counted.build { builder in
                    let first = Parser.Machine.leaf(Counted.Byte(), in: &builder)
                    Self.record("Parser.Machine.Expression.map(_:in:)", expected: 6) {
                        Benchmark.consume(first.map({ $0 &+ 1 }, in: &builder))
                    }
                    return first
                }
            )
        }

        @Test
        func `Parser.Machine.Expression.map(throwing:in:)`() {
            Benchmark.consume(
                Counted.build { builder in
                    let first = Parser.Machine.leaf(Counted.Byte(), in: &builder)
                    Self.record("Parser.Machine.Expression.map(throwing:in:)", expected: 6) {
                        Benchmark.consume(first.map(throwing: { $0 &+ 1 }, in: &builder))
                    }
                    return first
                }
            )
        }

        @Test
        func `Parser.Machine.Expression.flatMap(_:in:)`() {
            Benchmark.consume(
                Counted.build { builder in
                    let first = Parser.Machine.leaf(Counted.Byte(), in: &builder)
                    Self.record("Parser.Machine.Expression.flatMap(_:in:)", expected: 9) {
                        Benchmark.consume(first.flatMap({ _ in first }, in: &builder))
                    }
                    return first
                }
            )
        }

        @Test
        func `Parser.Machine.Witness.init(compile:)`() {
            Self.record("Parser.Machine.Witness.init(compile:)", expected: 0) {
                Benchmark.consume(
                    Parser.Machine.Witness<Counted.Byte> { parser, builder in
                        Parser.Machine.leaf(parser, in: &builder)
                    }
                )
            }
        }

        @Test
        func `Parser.Machine.Witness.leaf`() {
            Self.record("Parser.Machine.Witness.leaf", expected: 0) {
                Benchmark.consume(Parser.Machine.Witness<Counted.Byte>.leaf)
            }
        }

        @Test
        func `Parser.Machine.Witness.compile(_:into:)`() {
            let witness = Parser.Machine.Witness<Counted.Byte>.leaf
            Benchmark.consume(
                Counted.build { builder in
                    Self.record("Parser.Machine.Witness.compile(_:into:)", expected: 1) {
                        Benchmark.consume(witness.compile(Counted.Byte(), into: &builder))
                    }
                    return Parser.Machine.leaf(Counted.Byte(), in: &builder)
                }
            )
        }

        @Test
        func `Parser.Machine.Prepared.init(source:witness:)`() {
            Self.record("Parser.Machine.Prepared.init(source:witness:)", expected: 6) {
                Benchmark.consume(Parser.Machine.Prepared(source: Counted.Byte(), witness: .leaf))
            }
        }

        @Test
        func `Parser.Machine.Prepared.parse(_:)`() {
            let parser = Counted.byte
            let source = Counted.Input([65, 66])
            Self.record("Parser.Machine.Prepared.parse(_:)", expected: 12) {
                var input = source
                Benchmark.consume(try? parser.parse(&input))
            }
        }

        @Test
        func `Parser.Machine.Prepared.limited(depth:failure:)`() {
            let parser = Counted.byte
            Self.record("Parser.Machine.Prepared.limited(depth:failure:)", expected: 1) {
                Benchmark.consume(parser.limited(depth: Cardinal(8), failure: { _ in .endOfInput }))
            }
        }

        @Test
        func `Parser.Machine.Prepared.incremental`() {
            let parser = Counted.byte
            Self.record("Parser.Machine.Prepared.incremental", expected: 0) {
                Benchmark.consume(parser.incremental)
            }
        }

        @Test
        func `Parser.Machine.Incremental.init(parser:)`() {
            let parser = Counted.byte
            Self.record("Parser.Machine.Incremental.init(parser:)", expected: 0) {
                Benchmark.consume(Parser.Machine.Incremental(parser: parser))
            }
        }

        @Test
        func `Parser.Machine.Incremental.init(parser:capacity:)`() {
            let parser = Counted.byte
            Self.record("Parser.Machine.Incremental.init(parser:capacity:)", expected: 1) {
                Benchmark.consume(Parser.Machine.Incremental(parser: parser, capacity: Cardinal(16)))
            }
        }

        @Test
        func `Parser.Machine.Incremental.callAsFunction(_:)`() {
            var incremental = Counted.byte.incremental
            let source = Counted.Input([65, 66])
            Self.record("Parser.Machine.Incremental.callAsFunction(_:)", expected: 3) {
                var input = source
                Benchmark.consume(try? incremental(&input))
            }
        }

        @Test
        func `Parser.Machine.Incremental.invalidate(_:)`() {
            var incremental = Counted.byte.incremental
            var input = Counted.Input([65, 66])
            Benchmark.consume(try? incremental(&input))
            let edit = Parser.Machine.Edit<Ordinal>.delete(from: Ordinal(0), to: Ordinal(1))
            Self.record("Parser.Machine.Incremental.invalidate(_:)", expected: 0) {
                incremental.invalidate(edit)
            }
        }

        @Test
        func `Parser.Machine.Incremental.invalidate(from:)`() {
            var incremental = Counted.byte.incremental
            var input = Counted.Input([65, 66])
            Benchmark.consume(try? incremental(&input))
            Self.record("Parser.Machine.Incremental.invalidate(from:)", expected: 0) {
                incremental.invalidate(from: Ordinal(0))
            }
        }

        @Test
        func `Parser.Machine.Incremental.clear()`() {
            var incremental = Counted.byte.incremental
            var input = Counted.Input([65, 66])
            Benchmark.consume(try? incremental(&input))
            Self.record("Parser.Machine.Incremental.clear()", expected: 0) {
                incremental.clear()
            }
        }

        @Test
        func `Parser.Machine.Incremental.count`() {
            let incremental = Counted.byte.incremental
            Self.record("Parser.Machine.Incremental.count", expected: 0) {
                Benchmark.consume(incremental.count)
            }
        }

        @Test
        func `Parser.Machine.Incremental.isEmpty`() {
            let incremental = Counted.byte.incremental
            Self.record("Parser.Machine.Incremental.isEmpty", expected: 0) {
                Benchmark.consume(incremental.isEmpty)
            }
        }

        @Test
        func `Parser.Machine.Compiled.init(source:witness:)`() {
            Self.record("Parser.Machine.Compiled.init(source:witness:)", expected: 1) {
                Benchmark.consume(Parser.Machine.Compiled(source: Counted.Byte(), witness: .leaf))
            }
        }

        @Test
        func `Parser.Machine.Compiled.parse(_:)`() {
            let compiled = Parser.Machine.Compiled(source: Counted.Byte(), witness: .leaf)
            let source = Counted.Input([65, 66])
            Self.record("Parser.Machine.Compiled.parse(_:)", expected: 12) {
                var input = source
                Benchmark.consume(try? compiled.parse(&input))
            }
        }

        @Test
        func `Parser.Machine.Compiled.prepared()`() {
            let compiled = Parser.Machine.Compiled(source: Counted.Byte(), witness: .leaf)
            Self.record("Parser.Machine.Compiled.prepared()", expected: 0) {
                Benchmark.consume(compiled.prepared())
            }
        }

        @Test
        func `Parser.Parsing.compiled()`() {
            Self.record("Parser::Parsing.compiled()", expected: 1) {
                Benchmark.consume(Counted.Byte().compiled())
            }
        }

        @Test
        func `Parser.Parsing.compiled(using:)`() {
            Self.record("Parser::Parsing.compiled(using:)", expected: 1) {
                Benchmark.consume(Counted.Byte().compiled(using: .leaf))
            }
        }

        @Test
        func `Parser.Parsing.prepared()`() {
            Self.record("Parser::Parsing.prepared()", expected: 6) {
                Benchmark.consume(Counted.Byte().prepared())
            }
        }

        @Test
        func `Parser.Parsing.prepared(using:)`() {
            Self.record("Parser::Parsing.prepared(using:)", expected: 6) {
                Benchmark.consume(Counted.Byte().prepared(using: .leaf))
            }
        }
    }

    private enum Counted {}

    extension Counted {
        struct Input: Cursor.`Protocol`, Hashable, Sendable {
            let bytes: [UInt8]
            var position: Int

            init(_ bytes: [UInt8]) {
                self.bytes = bytes
                self.position = 0
            }

            var first: UInt8? { position < bytes.count ? bytes[position] : nil }

            var isEmpty: Bool { position >= bytes.count }

            var checkpoint: Ordinal { Ordinal(UInt(position)) }

            mutating func advance() {
                position += 1
            }

            mutating func seek(to checkpoint: Ordinal) {
                position = Int(checkpoint.rawValue)
            }

            mutating func next() -> UInt8? {
                guard let element = first else { return nil }
                advance()
                return element
            }
        }

        struct Byte: Parser::Parsing, Sendable {
            enum Error: Swift::Error, Sendable {
                case endOfInput
            }

            func parse(_ input: inout Input) throws(Error) -> UInt8 {
                guard let byte = input.first else {
                    throw .endOfInput
                }
                input.advance()
                return byte
            }
        }

        static var byte: Parser.Machine.Prepared<Input, UInt8, Byte.Error> {
            Parser.Machine.build { builder in
                Parser.Machine.leaf(Byte(), in: &builder)
            }
        }

        static func build(
            _ body: (inout Parser.Machine.Builder<Input, Byte.Error>) -> Parser.Machine.Expression<Input, Byte.Error, UInt8>
        ) -> Parser.Machine.Prepared<Input, UInt8, Byte.Error> {
            Parser.Machine.build(body)
        }
    }
#endif
