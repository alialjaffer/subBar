extension Collection where Element: Sendable, Self: Sendable {
    public func forEachResult<Value: Sendable>(
        limit: Int, isolation: isolated (any Actor)? = #isolation,
        of work: @escaping @Sendable (Element) async -> Value, handle: (Value) -> Void
    ) async {
        await withTaskGroup(of: Value.self) { group in
            var remaining = makeIterator()
            for _ in 0..<limit {
                guard let element = remaining.next() else { break }
                group.addTask { await work(element) }
            }
            while let value = await group.next() {
                handle(value)
                if let element = remaining.next() { group.addTask { await work(element) } }
            }
        }
    }
}
