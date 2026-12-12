//
//  AddToCalendarView.swift
//  Map
//

import SwiftUI
import EventKit
import EventKitUI

/// The system "New Event" sheet, prefilled with the meetup. It runs out of process and only saves
/// when the person taps Add, so the app never needs calendar permission.
struct AddToCalendarView: UIViewControllerRepresentable {
    let event: EventModel
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator {
        Coordinator(dismiss: dismiss)
    }

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let calendarEvent = EKEvent(eventStore: store)
        calendarEvent.title = event.name
        calendarEvent.notes = event.aboutEvent.isEmpty ? nil : event.aboutEvent
        calendarEvent.startDate = event.startDate
        calendarEvent.endDate = event.dueDate

        let location = EKStructuredLocation(title: event.name)
        location.geoLocation = CLLocation(latitude: event.latitude, longitude: event.longitude)
        calendarEvent.structuredLocation = location

        let controller = EKEventEditViewController()
        controller.eventStore = store
        controller.event = calendarEvent
        controller.editViewDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ uiViewController: EKEventEditViewController, context: Context) {}

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        private let dismiss: DismissAction

        init(dismiss: DismissAction) {
            self.dismiss = dismiss
        }

        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            dismiss()
        }
    }
}
