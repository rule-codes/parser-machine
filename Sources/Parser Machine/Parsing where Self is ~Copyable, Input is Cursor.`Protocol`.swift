import Checkpoint
public import Cursor
import Iterator
public import Machine
public import Parser

extension Parser::Parsing
where
    Self: ~Copyable,
    Input: Cursor.`Protocol`
{

    public consuming func compiled(
        using witness: Parser.Machine.Witness<Self>
    ) -> Parser.Machine.Compiled<Self> {
        Parser.Machine.Compiled(source: self, witness: witness)
    }

    public consuming func prepared(
        using witness: Parser.Machine.Witness<Self>
    ) -> Parser.Machine.Prepared<Input, Output, Failure> {
        Parser.Machine.Prepared(source: self, witness: witness)
    }

    public consuming func compiled() -> Parser.Machine.Compiled<Self> {
        compiled(using: .leaf)
    }

    public consuming func prepared() -> Parser.Machine.Prepared<Input, Output, Failure> {
        prepared(using: .leaf)
    }
}
