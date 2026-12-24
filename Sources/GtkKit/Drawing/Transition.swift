import CGtk

public enum SlideDirection: Sendable {
    case left
    case right
    case up
    case down

    var stackTransition: GtkStackTransitionType {
        switch self {
        case .left: return GTK_STACK_TRANSITION_TYPE_SLIDE_LEFT
        case .right: return GTK_STACK_TRANSITION_TYPE_SLIDE_RIGHT
        case .up: return GTK_STACK_TRANSITION_TYPE_SLIDE_UP
        case .down: return GTK_STACK_TRANSITION_TYPE_SLIDE_DOWN
        }
    }
}

public enum TransitionEffect: Sendable {
    case crossfade
    case slide(SlideDirection)
}

@MainActor
public final class Transition: Widget {
    private let stack: OpaquePointer
    private var children: [Widget]

    public init(_ children: [Widget], effect: TransitionEffect = .crossfade, selected: Int = 0, duration: UInt32 = 200) {
        self.children = children
        let stackWidget = gtk_stack_new()!
        self.stack = OpaquePointer(stackWidget)
        super.init(stackWidget)
        gtk_stack_set_transition_duration(stack, duration)
        switch effect {
        case .crossfade:
            gtk_stack_set_transition_type(stack, GTK_STACK_TRANSITION_TYPE_CROSSFADE)
        case .slide(let direction):
            gtk_stack_set_transition_type(stack, direction.stackTransition)
        }
        for (index, child) in children.enumerated() {
            adopt(child)
            gtk_stack_add_named(stack, child.pointer, String(index))
        }
        gtk_stack_set_visible_child_name(stack, name(for: selected))
    }

    public convenience init(_ child: Widget, effect: TransitionEffect = .crossfade, duration: UInt32 = 200) {
        self.init([child], effect: effect, selected: 0, duration: duration)
    }

    public var selectedIndex: Int {
        get {
            guard let raw = gtk_stack_get_visible_child_name(stack) else { return 0 }
            return Int(String(cString: raw)) ?? 0
        }
        set {
            select(newValue)
        }
    }

    public func select(_ index: Int) {
        gtk_stack_set_visible_child_name(stack, name(for: index))
    }

    public func setChildren(_ newChildren: [Widget], selected: Int = 0) {
        for child in children {
            gtk_stack_remove(stack, child.pointer)
            disown(child)
        }
        children = newChildren
        for (index, child) in newChildren.enumerated() {
            adopt(child)
            gtk_stack_add_named(stack, child.pointer, String(index))
        }
        select(selected)
    }

    private func name(for index: Int) -> String {
        let clamped = max(0, min(index, children.count - 1))
        return String(clamped)
    }
}
