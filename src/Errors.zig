
pub const ParserErrors = error{
    ParamsNotFinished,
    UnterminatedParams,
    TableNotFinished,
    UnterminatedTableValues,
    EmptyValue,
    InvalidValue,
};