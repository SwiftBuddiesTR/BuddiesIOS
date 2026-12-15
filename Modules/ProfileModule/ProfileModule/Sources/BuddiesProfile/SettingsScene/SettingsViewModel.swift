import Foundation
import Account

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var showError = false

    private let account: AccountService

    init(account: AccountService? = nil) {
        self.account = account ?? .shared
    }

    var isSignedIn: Bool { account.isSignedIn }

    func signOut() async {
        do {
            try await account.signOut()
        } catch {
            debugPrint(error)
            showError = true
        }
    }

    func deleteAccount() async {
        do {
            try await account.deleteAccount()
        } catch {
            debugPrint(error)
            showError = true
        }
    }
}
