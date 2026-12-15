import SwiftUI
import Onboarding

/// Onboarding once, then the tabs. No login wall: browsing is open to everyone and
/// sign-in is requested only for actions that need an account.
struct RootView: View {
    @AppStorage("isSplashScreenViewed") var isOnboardingScreenViewed : Bool = false

    var body: some View {
        if isOnboardingScreenViewed {
            TabFlowView()
        } else {
            OnboardingBuilder.build()
        }
    }
}

#Preview {
    RootView()
}
