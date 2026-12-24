extension Collection where Element: Sendable, Self: Sendable {
    public func results<Value: Sendable>(
        limit: Int, of work: @escaping @Sendable (Element) async -> Value
    ) -> AsyncStream<Value> {
        AsyncStream { continuation in
            let task = Task {
                await withTaskGroup(of: Value.self) { group in
                    var remaining = makeIterator()
                    for _ in 0..<limit {
                        guard let element = remaining.next() else { break }
                        group.addTask { await work(element) }
                    }
                    while let value = await group.next() {
                        continuation.yield(value)
                        if let element = remaining.next() { group.addTask { await work(element) } }
                    }
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
