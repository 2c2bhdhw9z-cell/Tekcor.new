import Foundation

/// When the floating bottom bar hides: near the top it always shows; scrolling down more than 6 pt hides it,
/// scrolling up more than 6 pt brings it back, smaller moves keep it as it is.
public enum ScrollHide {
    public static func next(hidden: Bool, old: Double, new: Double) -> Bool {
        if new <= 8 { return false }
        let d = new - old
        if d > 6 { return true }
        if d < -6 { return false }
        return hidden
    }
}
