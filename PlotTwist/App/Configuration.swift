import Foundation

/// StoreKit 2 product catalog.
///
/// These IDs must match the products created in App Store Connect EXACTLY —
/// a typo here means products silently won't load. See README "human-touch".
/// All three live in one subscription group ("Plot Twist Pro") so users
/// can switch tiers; there is no lifetime tier by design (see SPEC.md).
enum StoreKitConfig {
    static let weeklyID = "com.plottwist.app.pro.weekly"   // $0.99/week
    static let monthlyID = "com.plottwist.app.pro.monthly" // $2.99/month
    static let yearlyID = "com.plottwist.app.pro.yearly"   // $23.99/year

    static var allProductIDs: [String] { [weeklyID, monthlyID, yearlyID] }

    /// Paywall display order: yearly (best value, pre-selected), monthly, weekly.
    static let displayOrder = [yearlyID, monthlyID, weeklyID]

    // TODO-DOMAIN: real URLs before App Store submission — App Review
    // requires a privacy policy, and subscription paywalls must link terms.
    // Register a domain, publish both pages, and replace these placeholders.
    static let termsURL = URL(string: "https://plottwist.example/terms")!
    static let privacyURL = URL(string: "https://plottwist.example/privacy")!
}
