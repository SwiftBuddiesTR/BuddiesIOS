import SwiftUI
import Design
import Localization
import Account
import Login

public struct BuddiesProfileView: View {
    
    @ObservedObject private var viewModel: BuddiesProfileViewModel
    @ObservedObject private var account = AccountService.shared
    @EnvironmentObject private var coordinator: BuddiesProfileCoordinator
    @State private var showSignIn = false
    
    init(viewModel: BuddiesProfileViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        Group {
            if account.isSignedIn {
                signedInContent
            } else {
                guestContent
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationTitle(L.$profile_title.localized)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    coordinator.push(.settings)
                } label: {
                    Image(systemName: "gearshape")
                        .foregroundStyle(Color.dynamicColor)
                }
            }
        }
        .sheet(isPresented: $showSignIn) {
            AuthenticationView()
        }
        .task(id: account.userID) {
            await viewModel.getProfile()
        }
        .onAppear {
            // Pick up edits made on the Edit Profile screen.
            Task { await viewModel.getProfile() }
        }
    }
    
    private var guestContent: some View {
        ContentUnavailableView {
            Label(L.$profile_guest_title.localized, systemImage: "person.crop.circle.badge.questionmark")
        } description: {
            if account.isSignInAvailable {
                L.signin_message
            } else {
                L.signin_unavailable
            }
        } actions: {
            if account.isSignInAvailable {
                Button(L.$button_sign_in.localized) {
                    showSignIn = true
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
            }
        }
    }
    
    @ViewBuilder
    private var signedInContent: some View {
        if let profile = viewModel.profile {
            ScrollView {
                VStack(spacing: 16) {
                    avatar(profile)
                    
                    VStack(spacing: 4) {
                        Text(profile.fullName ?? profile.username ?? "")
                            .font(.title2.bold())
                            .foregroundColor(Color.dynamicColor)
                        if let username = profile.username {
                            Text("@\(username)")
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    HStack(spacing: 20) {
                        if let url = URL(string: profile.linkedinURL ?? "") {
                            Link(destination: url) {
                                Label(L.$profile_field_linkedin.localized, systemImage: "link")
                            }
                        }
                        if let url = URL(string: profile.githubURL ?? "") {
                            Link(destination: url) {
                                Label(L.$profile_field_github.localized, systemImage: "chevron.left.forwardslash.chevron.right")
                            }
                        }
                    }
                    .font(.subheadline)
                    
                    Button(L.$profile_title_edit.localized) {
                        coordinator.push(.editProfile)
                    }
                    .buttonStyle(.bordered)
                    .tint(.orange)
                }
                .frame(maxWidth: .infinity)
                .padding()
            }
        } else {
            VStack {
                ProgressView()
                Text(L.$common_loading.localized)
                    .font(.title3)
                    .foregroundColor(Color.dynamicColor)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    
    private func avatar(_ profile: Profile) -> some View {
        AsyncImage(url: profile.avatarURL) { image in
            image
                .resizable()
                .aspectRatio(contentMode: .fill)
        } placeholder: {
            Image(systemName: "person.crop.circle.fill")
                .resizable()
                .foregroundStyle(.gray.opacity(0.3))
        }
        .frame(width: 100, height: 100)
        .clipShape(Circle())
    }
}
