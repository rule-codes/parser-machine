import Checkpoint
public import Cursor
import Iterator
public import Machine

extension Parser.Machine {

    @frozen public struct Leaf<Input: Cursor.`Protocol` & ~Copyable, Failure: Swift::Error> {
        @usableFromInline
        package let run: (inout Input) throws(Failure) -> Machine::Machine.Value<Machine::Machine.Capture.Mode.Unchecked>

        @usableFromInline
        package init(_ run: @escaping (inout Input) throws(Failure) -> Machine::Machine.Value<Machine::Machine.Capture.Mode.Unchecked>) {
            self.run = run
        }
    }
}
