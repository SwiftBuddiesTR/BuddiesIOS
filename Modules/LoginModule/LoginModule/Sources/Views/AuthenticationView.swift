import SwiftUI
import Design
import Account
import Localization

/// Sign-in sheet. Dismisses itself once the person is signed in.
public struct AuthenticationView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = AuthenticationViewModel()
    @ObservedObject private var account = AccountService.shared

    public init() {}

    public var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                swiftBuddies

                L.signin_title
                    .font(.title2.bold())

                Group {
                    if viewModel.isSignInAvailable {
                        L.signin_message
                    } else {
                        L.signin_unavailable
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.bottom)

                Group {
                    if viewModel.isAppleSignInEnabled {
                        appleSignInButton
                    }
                    if viewModel.isGoogleSignInEnabled {
                        googleSignInButton
                    }
                }
                .clipShape(Capsule())
                .disabled(viewModel.isSigningIn)
                .overlay {
                    if viewModel.isSigningIn { ProgressView() }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L.$button_close.localized) { dismiss() }
                }
            }
            .alert(L.$alert_error_title.localized, isPresented: $viewModel.showError) {
                Button(L.$alert_button_ok.localized, role: .cancel) {}
            } message: {
                L.signin_error
            }
            .onChange(of: account.isSignedIn) { _, isSignedIn in
                if isSignedIn { dismiss() }
            }
        }
    }
}

extension AuthenticationView {
    private var swiftBuddies: some View {
        DesignAsset.LocalMedia.swiftBuddiesImage.swiftUIImage
            .resizable()
            .aspectRatio(1, contentMode: .fit)
            .frame(height: 180)
    }

    private var googleSignInButton: some View {
        Button {
            Task { await viewModel.signInWithGoogle() }
        } label: {
            L.button_sign_in_with_google
                .withLoginButtonFormatting()
        }
    }

    private var appleSignInButton: some View {
        Button {
            Task { await viewModel.signInWithApple() }
        } label: {
            SignInWithAppleButtonViewRepresentable(type: .signIn, style: colorScheme == .light ? .black : .white)
                .allowsHitTesting(false)
                .withLoginButtonFormatting()
        }
    }
}

#Preview {
    AuthenticationView()
}
