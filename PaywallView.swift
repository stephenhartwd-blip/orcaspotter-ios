import SwiftUI
import StoreKit

struct PaywallView: View {
    @EnvironmentObject var subStore: SubscriptionStore
    @Environment(\.dismiss) private var dismiss

    @State private var isPurchasing = false

    var body: some View {
        ZStack {
            // Match your existing home look
            Image("backround")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            LinearGradient(
                colors: [
                    .black.opacity(0.10),
                    .black.opacity(0.25),
                    .black.opacity(0.45)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 18) {
                // Top bar
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(10)
                            .background(.black.opacity(0.45), in: Circle())
                    }
                    .buttonStyle(.plain)

                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                // Header
                Image("orcahome")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 160)
                    .shadow(color: .black.opacity(0.35), radius: 18, x: 0, y: 10)
                    .accessibilityHidden(true)

                Text("Go Premium")
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(radius: 8)

                Text("Unlock the full Whale Tracker experience.")
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.92))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 28)

                // Feature bullets (safe to mention even if some features are coming next)
                VStack(alignment: .leading, spacing: 10) {
                    Bullet(text: "Submit sightings")
                    Bullet(text: "Community feed (photos, likes, comments)")
                    Bullet(text: "Alerts when someone likes your photo")
                }
                .padding(.horizontal, 26)

                Spacer(minLength: 0)

                // Products
                VStack(spacing: 12) {
                    if subStore.products.isEmpty {
                        Text("Loading plans…")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.85))
                            .padding(.vertical, 10)
                            .frame(maxWidth: .infinity)
                            .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 22, style: .continuous)
                                    .stroke(.white.opacity(0.14), lineWidth: 1)
                            )
                    } else {
                        ForEach(subStore.products, id: \.id) { product in
                            PlanButton(
                                title: product.displayName,
                                subtitle: product.description,
                                price: product.displayPrice,
                                isPrimary: (product.id == SubscriptionStore.ProductIDs.yearly)
                            ) {
                                Task {
                                    isPurchasing = true
                                    await subStore.purchase(product)
                                    isPurchasing = false
                                    if subStore.hasPremium { dismiss() }
                                }
                            }
                            .disabled(isPurchasing || subStore.isLoading)
                        }
                    }
                }
                .padding(.horizontal, 24)

                // Restore + status
                VStack(spacing: 10) {
                    Button {
                        Task { await subStore.restorePurchases() }
                    } label: {
                        Text("Restore Purchases")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.9))
                    }
                    .buttonStyle(.plain)

                    if let err = subStore.lastError, !err.isEmpty {
                        Text(err)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.85))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }
                }
                .padding(.bottom, 18)
            }
        }
        .task {
            // Ensure products are available when the paywall opens.
            await subStore.refresh()
        }
    }
}

private struct Bullet: View {
    let text: String
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "checkmark.seal.fill")
                .foregroundStyle(.yellow)
            Text(text)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.95))
        }
    }
}

private struct PlanButton: View {
    let title: String
    let subtitle: String
    let price: String
    let isPrimary: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(isPrimary ? Color.yellow : Color.orange)
                        .frame(width: 30, height: 30)
                    Image(systemName: isPrimary ? "star.fill" : "sparkles")
                        .foregroundStyle(.white)
                        .font(.system(size: 14, weight: .bold))
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(.white)

                    if !subtitle.isEmpty {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.85))
                            .lineLimit(1)
                    }
                }

                Spacer()

                Text(price)
                    .font(.headline.weight(.heavy))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 16)
            .background(
                LinearGradient(
                    colors: [
                        Color.white.opacity(isPrimary ? 0.22 : 0.16),
                        Color.white.opacity(isPrimary ? 0.12 : 0.08)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 24, style: .continuous)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .stroke(.white.opacity(isPrimary ? 0.22 : 0.14), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .shadow(color: .black.opacity(0.25), radius: 6, x: 0, y: 4)
    }
}

#if DEBUG
#Preview {
    PaywallView()
        .environmentObject(SubscriptionStore())
}
#endif
