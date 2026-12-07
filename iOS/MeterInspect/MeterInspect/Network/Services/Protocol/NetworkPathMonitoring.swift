import Foundation

protocol NetworkPathMonitoring: AnyObject {
    func start(
        updateHandler: @escaping @Sendable (Bool) -> Void
    )
    func cancel()
}
