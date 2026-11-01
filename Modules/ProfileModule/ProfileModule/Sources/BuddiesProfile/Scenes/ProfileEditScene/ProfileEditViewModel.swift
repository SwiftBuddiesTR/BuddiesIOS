//
//  ProfileEditViewModel.swift
//  Buddies
//
//  Created by Fatih Özen on 12.02.2025.
//

import Foundation
import Account

@MainActor
final class ProfileEditViewModel: ObservableObject {
    
    @Published var fullName: String = ""
    @Published var username: String = ""
    @Published var linkedinURL: String = ""
    @Published var githubURL: String = ""
    @Published private(set) var isSaving = false
    
    private let service: ProfileService
    private let account: AccountService
    
    init(service: ProfileService = ProfileService(), account: AccountService? = nil) {
        self.service = service
        self.account = account ?? .shared
    }
    
    func getProfileInfos() async {
        guard let userID = account.userID else { return }
        do {
            let profile = try await service.profile(id: userID)
            fullName = profile.fullName ?? ""
            username = profile.username ?? ""
            linkedinURL = profile.linkedinURL ?? ""
            githubURL = profile.githubURL ?? ""
        } catch {
            debugPrint(error)
        }
    }
    
    /// Returns whether the save succeeded. The database enforces username format, uniqueness and URL shape.
    func saveProfile() async -> Bool {
        guard let userID = account.userID else { return false }
        isSaving = true
        defer { isSaving = false }
        let update = ProfileUpdate(
            username: username.trimmed.nilIfEmpty,
            fullName: fullName.trimmed.nilIfEmpty,
            githubURL: githubURL.trimmed.nilIfEmpty,
            linkedinURL: linkedinURL.trimmed.nilIfEmpty
        )
        do {
            try await service.update(id: userID, with: update)
            return true
        } catch {
            debugPrint(error)
            return false
        }
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
