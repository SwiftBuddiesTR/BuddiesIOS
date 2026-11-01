//
//  BuddiesProfileModule.swift
//  SwiftBuddiesIOS
//
//  Created by dogukaan on 2.03.2025.
//

import SwiftUI

@MainActor
public class BuddiesProfileModule: @preconcurrency ProfileModuleProtocol {
    private var profileView: BuddiesProfileView!
    
    public init() {
        self.profileView = makeProfileView()
    }
    
    public func getProfileView() -> BuddiesProfileView {
        return profileView
    }
    
    private func makeProfileView() -> BuddiesProfileView {
        BuddiesProfileView(viewModel: BuddiesProfileViewModel())
    }
}
