//
//  File.swift
//  SwiftBuddiesMain
//
//  Created by dogukaan on 16.12.2024.
//  Copyright © 2024 SwiftBuddies. All rights reserved.
//

import SwiftUI
import BuddiesNetwork
import Network

@MainActor
public struct GitHubContributorsModule: @preconcurrency ContributorsModuleProtocol {
    private var contributorsView: GitHubContributorsView!
    /// Shared by the list and detail screens so they use one session and one response cache.
    private let client: BuddiesClient
    
    public init(sessionConfiguration: URLSessionConfiguration = .default) {
        self.client = Self.makeNetworkClient(sessionConfiguration: sessionConfiguration)
        self.contributorsView = GitHubContributorsView(
            viewModel: GitHubContributorsViewModel(client: client)
        )
    }
    
    public func getContributorsView() -> GitHubContributorsView {
        return contributorsView
    }
    
    func makeDetailView(for contributor: Contributor) -> ContributorDetailView {
        ContributorDetailView(contributor: contributor, client: client)
    }
    
    private static func makeNetworkClient(sessionConfiguration: URLSessionConfiguration) -> BuddiesClient {
        let interceptorProvider = GitHubInterceptorProvider(
            client: URLSessionClient(sessionConfiguration: sessionConfiguration)
        )
        
        return BuddiesClient(
            networkTransporter: BuddiesRequestChainNetworkTransport.getChainNetworkTransport(
                interceptorProvider: interceptorProvider
            )
        )
    }
}
