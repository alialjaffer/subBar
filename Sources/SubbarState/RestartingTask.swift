@MainActor
final class RestartingTask<Input: Equatable> {
    private var input: Input?
    private var task: Task<Void, Never>?
    private let work: @MainActor (Input) async -> Void

    init(_ work: @escaping @MainActor (Input) async -> Void) {
        self.work = work
    }

    func run(with newInput: Input) {
        guard newInput != input else { return }
        input = newInput
        task?.cancel()
        task = Task { [work] in await work(newInput) }
    }
}
