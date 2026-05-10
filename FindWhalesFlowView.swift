import SwiftUI

/// Entry point after tapping "Find Whales".
///
/// - Grandfathered or subscribed: goes straight to the map.
/// - New users: runs the forced onboarding flow (how it works → Apple sign-in → username → paywall).
struct FindWhalesFlowView: View {
    @EnvironmentObject var subStore: SubscriptionStore

    var body: some View {
        Group {
            if subStore.isCheckingAccess {
                ZStack {
                    Image("backround")
                        .resizable()
                        .scaledToFill()
                        .ignoresSafeArea()

                    ProgressView("Loading…")
                        .tint(.white)
                        .foregroundStyle(.white)
                        .padding(16)
                        .background(.black.opacity(0.35), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                }
            } else if subStore.hasMapAccess {
                MapPage()
            } else {
                OnboardingFlowView()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}
