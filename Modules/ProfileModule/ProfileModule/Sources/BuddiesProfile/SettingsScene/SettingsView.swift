import SwiftUI
import Design
import Localization
import Account

public struct SettingsView: View {
    
    enum ProfileViews: String, CaseIterable {
        case about = "About"
        case editProfile = "Edit Profile"
        
        var localized: String {
            switch self {
            case .about:
                return L.$settings_about.localized
            case .editProfile:
                return L.$profile_title_edit.localized
            }
        }
    }
    
    private static let contactURL = URL(string: "https://t.me/swiftbuddies")!
    
    @StateObject private var viewModel = SettingsViewModel()
    @EnvironmentObject private var coordinator: BuddiesProfileCoordinator
    @ObservedObject private var account = AccountService.shared
    @Environment(\.dismiss) var dismiss
    @State private var showDeleteConfirmation = false
    
    public init() {}
    
    public var body: some View {
        List {
            ForEach(ProfileViews.allCases.filter { $0 != .editProfile || account.isSignedIn }, id: \.self) { selectedView in
                switch selectedView {
                case .about:
                    Button(action: {
                        coordinator.push(.about)
                    }) {
                        Text(selectedView.localized)
                    }
                    .buttonStyle(.styled(style: .inverted))

                case .editProfile:
                    Button(action: {
                        coordinator.push(.editProfile)
                    }) {
                        Text(selectedView.localized)
                    }
                    .buttonStyle(.styled(style: .secondary(color: DesignAsset.Colors.beaver.swiftUIColor)))
                }
            }
            .listRowSeparator(.hidden)
            
            Link(destination: Self.contactURL) {
                Text(L.$settings_contact.localized)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.styled(style: .ghost(color: DesignAsset.Colors.olive.swiftUIColor)))
            .listRowSeparator(.hidden)
            
            if account.isSignedIn {
                Section {
                    Button(L.$settings_sign_out.localized) {
                        Task {
                            await viewModel.signOut()
                            coordinator.popToRoot()
                        }
                    }
                    .foregroundStyle(.orange)
                    
                    Button(L.$settings_delete_account.localized, role: .destructive) {
                        showDeleteConfirmation = true
                    }
                }
                .listRowSeparator(.hidden)
            }
        }
        .listStyle(.plain)
        .navigationTitle(L.$settings_title.localized)
        .confirmationDialog(
            L.$settings_delete_account_confirm_title.localized,
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button(L.$settings_delete_account.localized, role: .destructive) {
                Task {
                    await viewModel.deleteAccount()
                    if !account.isSignedIn { coordinator.popToRoot() }
                }
            }
        } message: {
            L.settings_delete_account_confirm_message
        }
        .alert(L.$alert_error_title.localized, isPresented: $viewModel.showError) {
            Button(L.$alert_button_ok.localized, role: .cancel) {}
        } message: {
            Text(L.$alert_error_generic.localized)
        }
    }
}

#Preview {
    SettingsView()
}
