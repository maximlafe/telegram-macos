package func pickerHit<Node, Rect, Result>(
    visible: Rect, root: @autoclosure () -> Node, cellPrefix: String?,
    mediaKey: (Node) -> String?, frame: (Node) -> Rect, contains: (Rect) -> Bool, children: (Node) -> [Node],
    resolve: (String) -> Result?
) -> Result? {
    guard contains(visible) else { return nil }
    func visit(_ node: Node) -> Result? {
        if let key = mediaKey(node), cellPrefix.map({ key.hasPrefix($0) }) ?? true, contains(frame(node)) {
            return resolve(key)
        }
        for child in children(node) {
            if let result = visit(child) { return result }
        }
        return nil
    }
    return visit(root())
}

package struct PickerAxisLock {
    private var horizontal: Bool?

    package init() {}

    package mutating func swallows<Delta: BinaryFloatingPoint>(dx: Delta, dy: Delta, starts: Bool, ends: Bool) -> Bool {
        if starts { horizontal = nil }
        if horizontal == nil, dx != 0 || dy != 0 { horizontal = abs(dx) > abs(dy) }
        defer { if ends { horizontal = nil } }
        return horizontal == true
    }
}
