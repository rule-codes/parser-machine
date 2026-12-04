import Checkpoint
public import Cursor
import Iterator
public import Machine

extension Machine.Parser {

    public struct Leaf<Input: Cursor.`Protocol` & ~Copyable, Failure: Swift::Error> {
        @usableFromInline
        package let run: (inout Input) throws(Failure) -> Machine.Value<Machine.Capture.Mode.Unchecked>

        @usableFromInline
        package init(_ run: @escaping (inout Input) throws(Failure) -> Machine.Value<Machine.Capture.Mode.Unchecked>) {
            self.run = run
        }
    }
}
