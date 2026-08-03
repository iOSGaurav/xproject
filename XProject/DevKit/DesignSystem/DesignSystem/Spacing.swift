import CoreGraphics

/// The application's spacing scale.
///
/// Every gap, padding, and inset references this single scale so layout rhythm
/// stays consistent across features. Values follow a 4-point base grid.
public enum Spacing {
    public static let xxSmall: CGFloat = 2
    public static let xSmall: CGFloat = 4
    public static let small: CGFloat = 8
    public static let medium: CGFloat = 12
    public static let large: CGFloat = 16
    public static let xLarge: CGFloat = 24
    public static let xxLarge: CGFloat = 32
    public static let xxxLarge: CGFloat = 48
}

/// The application's corner-radius scale.
public enum Radius {
    public static let small: CGFloat = 6
    public static let medium: CGFloat = 10
    public static let large: CGFloat = 16
    /// Effectively fully-rounded, for pills and capsules.
    public static let pill: CGFloat = 999
}
