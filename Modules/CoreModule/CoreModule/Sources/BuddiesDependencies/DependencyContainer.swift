//
//  DependencyContainer.swift
//  SwiftBuddiesIOS
//
//  Created by dogukaan on 26.09.2024.
//

import SwiftUI
import Network
//import Core

@preconcurrency public final class DependencyContainer: DependencyContainerProtocol {
    enum Error: String, LocalizedError {
        case productNotFound
        
        var errorDescription: String { rawValue }
    }
    
    
    public static var shared: DependencyContainer = .init()
    
    let buddiesNetwork = DependencyKey<BuddiesClient>()
    
    private init() { }
    
    private var builtDependencies: [String: Any] = [:]
    
    private func register<Product>(_ value: Product) {
        // Must match `DependencyKey<Product>.name`, which is derived from the type, not the value.
        let name = DependencyKey<Product>().name
        builtDependencies[name] = value
    }
    
    public func get<Product>(_ dependencyKey: DependencyKey<Product>) throws -> Product {
        guard let product = builtDependencies[dependencyKey.name] as? Product else {
            throw Error.productNotFound
        }
        return product
    }
    
    @MainActor
    public func build() {
        // The legacy BuddiesNetwork backend is gone; Supabase handles its own session tokens.
        let accessToken: (() -> String?) = { nil }
        
        let buddiesInterceptorProvider = BuddiesInterceptorProvider(
            client: .init(
                sessionConfiguration: .default
            ),
            currentToken: accessToken
        )
        
        let buddiesChainNetworkTransport = BuddiesRequestChainNetworkTransport.getChainNetworkTransport(
            interceptorProvider: buddiesInterceptorProvider
        )
        
        let buddiesClient = BuddiesClient(
            networkTransporter: buddiesChainNetworkTransport
        )
        register(buddiesClient)
        BuddiesClient.shared = buddiesClient
    }
}
