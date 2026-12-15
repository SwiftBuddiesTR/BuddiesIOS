//
//  EventDetailsView.swift
//  Map
//
//  Created by Oğuzhan Abuhanoğlu on 22.07.2024.
//

import SwiftUI
import MapKit
import Localization
import Account
import Login

struct EventDetailsView: View {
    
    var event: EventModel
    
    @EnvironmentObject private var vm: MapViewModel
    @ObservedObject private var account = AccountService.shared
    @Environment(\.dismiss) private var dismiss
    @State private var showSignIn = false
    @State private var showBlockConfirmation = false
    @State private var showDeleteConfirmation = false
    @State private var showReportSent = false
    @State private var showError = false
    @State private var showAddToCalendar = false
    
    private var isOwner: Bool {
        account.userID?.uuidString.lowercased() == event.ownerId.lowercased()
    }
    
    var body: some View {
        ScrollView {
            VStack {
                VStack(alignment: .leading, spacing: 16){
                    titleSection
                    Divider()
                    if event.aboutEvent != "" {
                        descriptionSection
                        Divider()
                    }
                    eventDates
                    Divider()
                    mapLocation
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
        
        }
        .background(.ultraThinMaterial)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                actionsMenu
            }
        }
        .sheet(isPresented: $showSignIn) {
            AuthenticationView()
        }
        .sheet(isPresented: $showAddToCalendar) {
            AddToCalendarView(event: event)
                .ignoresSafeArea()
        }
        .confirmationDialog(L.$event_block_organizer.localized, isPresented: $showBlockConfirmation, titleVisibility: .visible) {
            Button(L.$event_block_organizer.localized, role: .destructive) {
                Task {
                    if await vm.blockOrganizer(of: event) { dismiss() } else { showError = true }
                }
            }
        } message: {
            L.event_block_confirm
        }
        .confirmationDialog(L.$event_delete.localized, isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
            Button(L.$event_delete.localized, role: .destructive) {
                Task {
                    if await vm.deleteEvent(event) { dismiss() } else { showError = true }
                }
            }
        }
        .alert(L.$alert_info_title.localized, isPresented: $showReportSent) {
            Button(L.$alert_button_ok.localized, role: .cancel) {}
        } message: {
            L.event_report_sent
        }
        .alert(L.$alert_error_title.localized, isPresented: $showError) {
            Button(L.$alert_button_ok.localized, role: .cancel) {}
        } message: {
            Text(L.$alert_error_generic.localized)
        }
    }
}


#Preview {
    EventDetailsView(event: EventModel(uid: UUID().uuidString,category: .mock, name: "test", aboutEvent: "test", startDate: .now, dueDate: .now, latitude: 12, longitude: 12))
        .environmentObject(MapViewModel())
}

// MARK: COMPONENTS
extension EventDetailsView {
    
    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(event.name)
                .font(.largeTitle)
                .fontWeight(.semibold)
            Text(event.category.name)
                .font(.title3)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var descriptionSection: some View {
        VStack(alignment: .leading) {
            Text(event.aboutEvent)
        }
    }
    
    private var eventDates: some View {
        VStack(alignment: .leading, spacing: 8) {
            L.event_details_between
                .font(.title2)
                .fontWeight(.bold)
            
            Text(event.startDate.formatted(date: .abbreviated, time: .shortened))
            Text(event.dueDate.formatted(date: .abbreviated, time: .shortened))
            
            if event.dueDate > .now {
                Button {
                    showAddToCalendar = true
                } label: {
                    Label(L.$event_add_to_calendar.localized, systemImage: "calendar.badge.plus")
                }
                .buttonStyle(.bordered)
                .padding(.top, 4)
            }
        }
    }
    
    private var actionsMenu: some View {
        Menu {
            if isOwner {
                Button(role: .destructive) {
                    showDeleteConfirmation = true
                } label: {
                    Label(L.$event_delete.localized, systemImage: "trash")
                }
            } else {
                Menu {
                    reportButton(L.$event_report_reason_spam.localized, reason: "spam")
                    reportButton(L.$event_report_reason_inappropriate.localized, reason: "inappropriate")
                    reportButton(L.$event_report_reason_misleading.localized, reason: "misleading")
                } label: {
                    Label(L.$event_report.localized, systemImage: "flag")
                }
                Button(role: .destructive) {
                    requireSignIn { showBlockConfirmation = true }
                } label: {
                    Label(L.$event_block_organizer.localized, systemImage: "hand.raised")
                }
            }
        } label: {
            Image(systemName: "ellipsis.circle")
        }
    }
    
    private func reportButton(_ title: String, reason: String) -> some View {
        Button(title) {
            requireSignIn {
                Task {
                    if await vm.reportEvent(event, reason: reason) { showReportSent = true } else { showError = true }
                }
            }
        }
    }
    
    private func requireSignIn(_ action: () -> Void) {
        if account.isSignedIn {
            action()
        } else {
            showSignIn = true
        }
    }
    
    private var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: event.latitude, longitude: event.longitude)
    }
    
    private var mapLocation: some View {
        VStack(spacing: 16) {
            Map(initialPosition: .region(MKCoordinateRegion(
                center: coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
            ))) {
                Annotation(event.name, coordinate: coordinate) {
                    AnnotationView(color: Color(hex: event.category.color))
                        .shadow(radius: 10)
                }
                .annotationTitles(.hidden)
            }
            .allowsHitTesting(false)
            .aspectRatio(1, contentMode: .fit)
            .cornerRadius(30)
            .accessibilityHidden(true)
            
            if let directionsURL {
                Link(destination: directionsURL) {
                    Label(L.$event_directions.localized, systemImage: "arrow.triangle.turn.up.right.diamond.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
        }
    }
    
    /// Opens Apple Maps with directions to the event.
    private var directionsURL: URL? {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [
            URLQueryItem(name: "daddr", value: "\(event.latitude),\(event.longitude)"),
            URLQueryItem(name: "q", value: event.name)
        ]
        return components?.url
    }
    
    private func createAlert() -> Alert {
        return Alert(title: L.alert_error_title,
                     message: L.alert_error_category_empty,
                     dismissButton: .default(L.alert_button_ok))
    }
}
