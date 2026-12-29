import GitCore

struct PartialPick {
    var diff: FileDiff
    var excluded: Set<Int>
}
