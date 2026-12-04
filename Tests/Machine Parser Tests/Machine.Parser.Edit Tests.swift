import Collection_Parser_Test_Support
import Machine
import Machine_Parser
import Testing

@Suite
struct `Machine.Parser.Edit Tests` {
    @Suite struct Unit {}
    @Suite struct `Edge Case` {}
    @Suite struct Integration {}
    @Suite(.serialized) struct Performance {}
}

extension `Machine.Parser.Edit Tests`.Unit {
    @Test
    func `init stores the replaced range and the new end`() {
        let edit = Machine.Parser.Edit<Int>(replaced: 5..<10, end: 8)
        #expect(edit.start == 5)
        #expect(edit.replaced.upperBound == 10)
        #expect(edit.end == 8)
    }

    @Test
    func `insert at position replaces an empty range`() {
        let insert = Machine.Parser.Edit<Int>.insert(at: 10, length: 3)
        #expect(insert.start == 10)
        #expect(insert.replaced.upperBound == 10)
        #expect(insert.end == 13)
    }

    @Test
    func `delete from range creates edit whose new end is its start`() {
        let delete = Machine.Parser.Edit<Int>.delete(from: 10, to: 15)
        #expect(delete.start == 10)
        #expect(delete.replaced.upperBound == 15)
        #expect(delete.end == 10)
    }
}

extension `Machine.Parser.Edit Tests`.`Edge Case` {
    @Test
    func `insert with zero length is a no-op edit`() {
        let edit = Machine.Parser.Edit<Int>.insert(at: 5, length: 0)
        #expect(edit.start == 5)
        #expect(edit.replaced.upperBound == 5)
        #expect(edit.end == 5)
    }

    @Test
    func `delete from same position is a no-op edit`() {
        let edit = Machine.Parser.Edit<Int>.delete(from: 5, to: 5)
        #expect(edit.start == 5)
        #expect(edit.replaced.upperBound == 5)
        #expect(edit.end == 5)
    }
}
