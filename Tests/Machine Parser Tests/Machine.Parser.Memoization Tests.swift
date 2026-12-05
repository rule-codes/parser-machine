import Parser_Collection_Test_Support
import Machine
import Machine_Parser
import Testing

private enum TestFailure: Swift::Error, Sendable {
    case sample
}

@Suite
struct `Machine.Parser.Memoization Tests` {
    @Suite struct Unit {}
    @Suite struct `Edge Case` {}
    @Suite struct Integration {}
    @Suite(.serialized) struct Performance {}
}

extension `Machine.Parser.Memoization Tests`.Unit {
    @Test
    func `new table is empty`() {
        let table = Machine.Parser.Memoization<Int, TestFailure>()
        #expect(table.isEmpty)
        #expect(table.count == 0)
    }

    @Test
    func `new table with capacity is empty`() {
        let table = Machine.Parser.Memoization<Int, TestFailure>(capacity: 100)
        #expect(table.isEmpty)
        #expect(table.count == 0)
    }

    @Test
    func `store and lookup returns entry`() {
        var table = Machine.Parser.Memoization<Int, TestFailure>()
        let entry = Machine.Parser.Outcome<Int, TestFailure>.failure(TestFailure.sample, reach: 0)

        table.store(entry, at: 0, node: 1)
        let result = table.lookup(at: 0, node: 1)
        #expect(result != nil)
    }

    @Test
    func `count reflects stored entries`() {
        var table = Machine.Parser.Memoization<Int, TestFailure>()

        table.store(.failure(TestFailure.sample, reach: 0), at: 0, node: 1)
        table.store(.failure(TestFailure.sample, reach: 1), at: 1, node: 1)
        #expect(table.count == 2)
    }

    @Test
    func `clear removes all entries`() {
        var table = Machine.Parser.Memoization<Int, TestFailure>()
        table.store(.failure(TestFailure.sample, reach: 0), at: 0, node: 1)
        #expect(!table.isEmpty)

        table.clear()
        #expect(table.isEmpty)
        #expect(table.count == 0)
    }
}

extension `Machine.Parser.Memoization Tests`.`Edge Case` {
    @Test
    func `lookup for missing key returns nil`() {
        let table = Machine.Parser.Memoization<Int, TestFailure>()
        #expect(table.lookup(at: 0, node: 1) == nil)
    }

    @Test
    func `store overwrites existing entry for same key`() {
        var table = Machine.Parser.Memoization<Int, TestFailure>()

        table.store(.failure(TestFailure.sample, reach: 0), at: 0, node: 1)
        #expect(table.lookup(at: 0, node: 1)?.isFailure == true)

        let value = Machine.Value<Machine.Capture.Mode.Unchecked>.make(42)
        table.store(.success(output: value, end: 1, reach: 1), at: 0, node: 1)
        #expect(table.lookup(at: 0, node: 1)?.isSuccess == true)
        #expect(table.count == 1)
    }

    @Test
    func `invalidate from position removes entries at or after`() {
        var table = Machine.Parser.Memoization<Int, TestFailure>()

        table.store(.failure(TestFailure.sample, reach: 0), at: 0, node: 1)
        table.store(.failure(TestFailure.sample, reach: 5), at: 5, node: 1)
        table.store(.failure(TestFailure.sample, reach: 10), at: 10, node: 1)
        #expect(table.count == 3)

        table.invalidate(from: 5)
        #expect(table.count == 1)
        #expect(table.lookup(at: 0, node: 1) != nil)
        #expect(table.lookup(at: 5, node: 1) == nil)
        #expect(table.lookup(at: 10, node: 1) == nil)
    }

    @Test
    func `invalidate with edit removes overlapping entries`() {
        var table = Machine.Parser.Memoization<Int, TestFailure>()

        table.store(.failure(TestFailure.sample, reach: 0), at: 0, node: 1)
        table.store(.failure(TestFailure.sample, reach: 5), at: 5, node: 1)
        table.store(.failure(TestFailure.sample, reach: 15), at: 15, node: 1)
        #expect(table.count == 3)

        let edit = Machine.Parser.Edit<Int>(replaced: 5..<10, end: 8)
        table.invalidate(edit)

        #expect(table.lookup(at: 0, node: 1) != nil)
        #expect(table.lookup(at: 5, node: 1) == nil)
    }

    @Test
    func `invalidate removes a failure that started before the edit but read across it`() {
        var table = Machine.Parser.Memoization<Int, TestFailure>()
        table.store(.failure(TestFailure.sample, reach: 7), at: 0, node: 1)

        table.invalidate(.init(replaced: 5..<6, end: 6))
        #expect(table.lookup(at: 0, node: 1) == nil)
    }
}
