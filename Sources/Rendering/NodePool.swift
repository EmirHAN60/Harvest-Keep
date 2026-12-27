import SpriteKit

/// Keeps nodes that left the screen for the next time something like them is needed.
/// They stay in the scene, hidden, so long runs neither allocate nor rebuild the node tree all the time.
@MainActor
final class NodePool<Node: SKNode> {
    private var idle: [String: [Node]] = [:]
    private var count = 0
    private let limit: Int

    /// Nodes above `limit` are thrown away instead.
    init(limit: Int) {
        self.limit = limit
    }

    /// A hidden node that was given back under this key, or nil.
    func take(_ key: String) -> Node? {
        guard let node = idle[key]?.popLast() else { return nil }
        count -= 1
        node.isHidden = false
        return node
    }

    func give(_ node: Node, key: String) {
        guard count < limit else { return node.removeFromParent() }
        node.isHidden = true
        idle[key, default: []].append(node)
        count += 1
    }

    /// Throws away everything, for example when all looks change.
    func empty() {
        for node in idle.values.joined() { node.removeFromParent() }
        idle = [:]
        count = 0
    }
}
