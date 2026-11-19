/// One part of the breathing session screen, explained in the help sheet (straplog-b1i).
public struct SessionHelpEntry: Sendable, Equatable, Identifiable {
    /// The part as the screen names it, e.g. `Heart`.
    public let title: String
    public let body: String

    public var id: String { title }

    public init(_ title: String, _ body: String) {
        self.title = title
        self.body = body
    }
}
