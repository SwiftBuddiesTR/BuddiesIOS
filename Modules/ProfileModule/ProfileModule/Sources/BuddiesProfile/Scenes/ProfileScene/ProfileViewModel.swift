//
//  BuddiesProfileViewModel.swift
//  Auth
//
//  Created by Fatih Özen on 31.01.2025.
//

import Foundation
import Account

@MainActor
final class BuddiesProfileViewModel: ObservableObject {
    
    @Published private(set) var profile: Profile?
    private let service: ProfileService
    private let account: AccountService
    
    init(service: ProfileService = ProfileService(), account: AccountService? = nil) {
        self.service = service
        self.account = account ?? .shared
    }
    
    func getProfile() async {
        guard let userID = account.userID else {
            profile = nil
            return
        }
        do {
            profile = try await service.profile(id: userID)
        } catch {
            debugPrint(error)
        }
    }
}
