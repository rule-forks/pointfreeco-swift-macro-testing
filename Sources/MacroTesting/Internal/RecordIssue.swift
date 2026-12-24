@_spi(Internals) import SnapshotTesting

@_spi(Internals)
public func recordIssue(
    _ message: @autoclosure () -> String,
    fileID: StaticString,
    filePath: StaticString,
    line: UInt,
    column: UInt
) {
    SnapshotTesting.recordIssue(
        message(),
        fileID: fileID,
        filePath: filePath,
        line: line,
        column: column
    )
}
