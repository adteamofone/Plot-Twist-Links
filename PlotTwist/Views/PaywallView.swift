import SwiftUI
import StoreKit

/// Plot Twist Pro paywall — shown when a free user tries to store a 6th
/// screenshot (or taps "Go unlimited"). Real StoreKit 2 purchase flow:
/// weekly / monthly / yearly auto-renewable subscriptions, one group.
///
/// Compliance notes (App Review scrutinizes weekly-subscription paywalls):
/// the price and billing period are on every row, the auto-renew terms are
/// in plain text, Restore + Terms + Privacy are visible, and "Not Now"
/// is a full-size button that dismisses straight back to the app.
struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @EnvironmentObject private var store: StoreManager

    @State private var selectedProductID: String?
    @State private var isPurchasing = false
    @State private var isRestoring = false
    @State private var purchaseError: String?
    @State private var showingPurchaseError = false
    @State private var showingNoPurchases = false

    private let benefits = [
        ("infinity", "Unlimited saves", "No cap — every screenshot stays clickable"),
        ("link", "Exact link targets", "Resolved past shorteners and pretty links"),
        ("magnifyingglass", "Search & filters", "Find any save by title, site, or URL"),
        ("star.fill", "Favorites", "Pin the ones you come back to"),
    ]

    private var selectedProduct: Product? {
        store.orderedProducts.first { $0.id == selectedProductID }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    header
                    benefitsList
                    productOptions
                    purchaseButton
                    notNowButton
                    legalRow
                    finePrint
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .task {
                await store.loadProducts()
                selectDefaultProduct()
            }
            .alert("Purchase failed", isPresented: $showingPurchaseError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(purchaseError ?? "Something went wrong.")
            }
            .alert("No purchases found", isPresented: $showingNoPurchases) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("We couldn't find any Plot Twist Pro purchases on this Apple ID.")
            }
        }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "crown.fill")
                .font(.system(size: 48))
                .foregroundStyle(.yellow)
            Text("You've used your \(Plan.freeTierMaxSaves) free saves")
                .font(.title2)
                .bold()
                .multilineTextAlignment(.center)
            Text("Plot Twist Pro makes saves unlimited.")
                .foregroundStyle(.secondary)
        }
        .padding(.top, 8)
    }

    private var benefitsList: some View {
        VStack(alignment: .leading, spacing: 14) {
            ForEach(benefits, id: \.0) { icon, title, detail in
                HStack(spacing: 12) {
                    Image(systemName: icon)
                        .foregroundStyle(.blue)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.headline)
                        Text(detail)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var productOptions: some View {
        if store.isLoadingProducts {
            ProgressView("Loading plans…")
                .padding()
        } else if let error = store.productsError {
            VStack(spacing: 12) {
                Text(error)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Try again") {
                    Task {
                        await store.loadProducts(force: true)
                        selectDefaultProduct()
                    }
                }
                .buttonStyle(.bordered)
            }
            .padding()
        } else {
            VStack(spacing: 12) {
                ForEach(store.orderedProducts) { product in
                    productRow(for: product)
                }
            }
        }
    }

    private var purchaseButton: some View {
        Button(action: buySelected) {
            Group {
                if isPurchasing {
                    ProgressView()
                } else {
                    Text(ctaTitle)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(selectedProduct == nil || isPurchasing || store.isLoadingProducts)
    }

    /// The escape hatch: full-size, plainly labeled, straight back to the app.
    private var notNowButton: some View {
        Button("Not Now") { dismiss() }
            .frame(maxWidth: .infinity)
            .controlSize(.large)
            .buttonStyle(.bordered)
    }

    private var legalRow: some View {
        HStack(spacing: 24) {
            Button(isRestoring ? "Restoring…" : "Restore purchases") {
                restorePurchases()
            }
            .disabled(isRestoring)
            Button("Terms") { openURL(StoreKitConfig.termsURL) }
            Button("Privacy") { openURL(StoreKitConfig.privacyURL) }
        }
        .font(.footnote)
    }

    private var finePrint: some View {
        Text("Payment is charged to your Apple ID at confirmation. The subscription auto-renews at the price shown unless cancelled at least 24 hours before the end of the current period. Manage or cancel anytime in Settings → your name → Subscriptions.")
            .font(.caption)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
    }

    // MARK: - Product rows

    private func productRow(for product: Product) -> some View {
        let isSelected = product.id == selectedProductID
        return Button {
            selectedProductID = product.id
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(product.displayName)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        if product.id == StoreKitConfig.yearlyID, let savings = yearlySavings() {
                            Text(savings)
                                .font(.caption)
                                .bold()
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(Color.green.opacity(0.15))
                                .foregroundStyle(.green)
                                .clipShape(Capsule())
                        }
                    }
                    Text(productSubtitle(for: product))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(product.displayPrice)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? Color.blue : Color(.secondaryLabel))
            }
            .padding()
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private func productSubtitle(for product: Product) -> String {
        guard let period = product.subscription?.subscriptionPeriod else {
            return "Auto-renews"
        }
        switch period.unit {
        case .day:
            return period.value == 1 ? "Billed daily" : "Billed every \(period.value) days"
        case .week:
            return period.value == 1 ? "Billed weekly" : "Billed every \(period.value) weeks"
        case .month:
            return period.value == 1 ? "Billed monthly" : "Billed every \(period.value) months"
        case .year:
            return period.value == 1 ? "Billed yearly — best value" : "Billed every \(period.value) years"
        @unknown default:
            return "Auto-renews"
        }
    }

    /// "Save 33%" badge on yearly, computed live from StoreKit prices
    /// (yearly vs 12 × monthly).
    private func yearlySavings() -> String? {
        guard let yearly = store.orderedProducts.first(where: { $0.id == StoreKitConfig.yearlyID }),
              let monthly = store.orderedProducts.first(where: { $0.id == StoreKitConfig.monthlyID })
        else { return nil }
        let yearlyPrice = (yearly.price as NSDecimalNumber).doubleValue
        let monthlyPrice = (monthly.price as NSDecimalNumber).doubleValue
        guard monthlyPrice > 0, yearlyPrice < monthlyPrice * 12 else { return nil }
        let pct = Int(round((1 - yearlyPrice / (monthlyPrice * 12)) * 100))
        guard pct > 0 else { return nil }
        return "Save \(pct)%"
    }

    // MARK: - Actions

    private var ctaTitle: String {
        guard let product = selectedProduct else { return "Choose a plan above" }
        return "Subscribe — \(product.displayPrice)"
    }

    private func selectDefaultProduct() {
        if selectedProductID == nil {
            // Yearly is first in display order and pre-selected.
            selectedProductID = store.orderedProducts.first?.id
        }
    }

    private func buySelected() {
        guard let product = selectedProduct else { return }
        isPurchasing = true
        Task {
            let outcome = await store.purchase(product)
            isPurchasing = false
            switch outcome {
            case .purchased:
                dismiss()
            case .cancelled, .pending:
                break
            case .failed(let message):
                purchaseError = message
                showingPurchaseError = true
            }
        }
    }

    private func restorePurchases() {
        isRestoring = true
        Task {
            await store.restore()
            isRestoring = false
            if store.isPro {
                dismiss()
            } else {
                showingNoPurchases = true
            }
        }
    }
}
