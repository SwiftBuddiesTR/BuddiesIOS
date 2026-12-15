//
//  MapViewViewModel.swift
//  Map
//
//  Created by Oğuzhan Abuhanoğlu on 12.05.2024.
//

import Foundation
import SwiftUI
import MapKit
import CoreLocation
import Combine

@MainActor
class MapViewModel: ObservableObject {
    
    private let mapService = MapService()
    private var locationManager = LocationManager.shared
   
    
    @Published var allEvents: [EventModel] = []
    @Published var selectedEvents: [EventModel] = []
    @Published var currentEvent: EventModel? {
        didSet {
            withAnimation(.easeInOut) {
                setMapRegion(to: currentEvent)
            }
        }
    }
    @Published var categoryModalShown: Bool = false
    @Published var selectedCategory: Category?
    @Published var selectedDetent: PresentationDetent = .fraction(0.9)
    @Published var showEventListView: Bool = false
    @Published var showExplanationText: Bool = true
    @Published var showAlert: Bool = false
    
    /// Most meetups happen in Istanbul, so start there until the user's location (or an event) moves the map.
    @Published var region: MKCoordinateRegion = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 41.0082, longitude: 28.9784),
        span: MKCoordinateSpan(latitudeDelta: 0.2, longitudeDelta: 0.2)
    )
    
    @Published var categories: Categories
    @Published var lastKnownLocation: Coord?
    
    var filteredCategories: Categories {
        categories.filter { $0 != .all }
    }
    
    init() {
        self.categories = .mock
        self.selectedCategory = .all
        
        // LocationManager'ı başlat ve güncellemeleri al
        locationManager.setLocationUpdateHandler { [weak self] coordinate in
            // Konum güncellendiğinde ViewModel'deki lastKnownLocation'u güncelle
            self?.lastKnownLocation = Coord(lat: coordinate.latitude, lon: coordinate.longitude)
            self?.setMapRegion(to: self?.lastKnownLocation)
        }
        
        self.locationManager.startUpdatingLocation()
        
        setUserLocation()
    }
    
    // MARK: DATA && FILTERING
    func getAllEvents() async {
        do {
            if let fetched = try? await mapService.fetchCategories(), !fetched.isEmpty {
                categories = [.all] + fetched
            }
            allEvents = try await mapService.fetchEvents(categories: categories)
            filteredItems(items: allEvents, selectedItems: &selectedEvents)
        } catch {
            debugPrint(error)
        }
    }
    
    func filteredItems(items: [EventModel], selectedItems: inout [EventModel]) {
        if selectedCategory == nil || selectedCategory == .all {
            selectedItems = items
        } else {
            selectedItems = items.filter { $0.category.id == selectedCategory?.id }
        }
        
        if let firstItem = selectedItems.first {
            setMapRegion(to: firstItem)
        }
    }
    
    
    
    // MARK: Set map region, get user location
    func setUserLocation(errorCompletion: (() -> Void)? = nil) {
        if let location = lastKnownLocation {
            setMapRegion(to: location)
        } else {
            errorCompletion?()
        }
    }
    
    private func setMapRegion(to coord: Coord?) {
        guard let coord, currentEvent == nil else {
            return
        }
        let coordinate = CLLocationCoordinate2D(latitude: coord.lat, longitude: coord.lon)
        let span = MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.05)
        self.region = MKCoordinateRegion(center: coordinate, span: span)
    }
    
    private func setMapRegion(to item: EventModel?) {
        guard let item else {
            return
        }
        let coordinate = CLLocationCoordinate2D(latitude: item.latitude, longitude: item.longitude)
        let span = MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
        self.region = MKCoordinateRegion(center: coordinate, span: span)
    }
    
    
    func deleteEvent(_ event: EventModel) async -> Bool {
        do {
            try await mapService.deleteEvent(id: event.id)
            await afterRemoving(event)
            return true
        } catch {
            debugPrint(error)
            return false
        }
    }
    
    func reportEvent(_ event: EventModel, reason: String) async -> Bool {
        do {
            try await mapService.reportEvent(id: event.id, reason: reason)
            return true
        } catch {
            debugPrint(error)
            return false
        }
    }
    
    func blockOrganizer(of event: EventModel) async -> Bool {
        do {
            try await mapService.blockUser(id: event.ownerId)
            await afterRemoving(event)
            return true
        } catch {
            debugPrint(error)
            return false
        }
    }
    
    private func afterRemoving(_ event: EventModel) async {
        if currentEvent == event { currentEvent = nil }
        await getAllEvents()
    }
    
    func toggleEventList() {
        withAnimation(.easeInOut) {
            showEventListView.toggle()
        }
    }
    
    func stopUpdatingLocation() {
        locationManager.stopUpdatingLocation()
    }
    
    func startUpdatingLocation() {
        locationManager.startUpdatingLocation()
    }
}
