pub const ParserErrors = error {
    ParamsNotFinished,
    UnterminatedParams,
    TableNotFinished,
    UnterminatedTableValues,
    EmptyValue,
    InvalidValue,
    FileExtensionInvalid,
};

pub const TableErrors = error {
    SliceTypeMismatch,
    TableNotFound,
    ColumnNotFound,
    RowIndexOutOfRange,
};
