import GtkKit

@MainActor
public final class KeyedSection<Key: Equatable>: Box {
    private var shown: Key?

    public init(
        _ orientation: Orientation = .vertical, spacing: Int = 0,
        key: @escaping @MainActor () -> Key,
        build: @escaping @MainActor (Key) -> [Widget]
    ) {
        super.init(orientation, spacing: spacing)
        bind { [weak self] _ in
            self?.refresh(key(), build: build)
        }
    }

    private func refresh(_ value: Key, build: @MainActor (Key) -> [Widget]) {
        if let shown, shown == value { return }
        shown = value
        removeAll()
        for child in build(value) {
            _ = append(child)
        }
    }
}
