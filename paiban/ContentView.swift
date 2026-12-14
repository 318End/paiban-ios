//
//  ContentView.swift
//  paiban
//
//  Created by End on 2026-04-26.
//

import SwiftData
import SwiftUI

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Appointment.startTime) private var appointments: [Appointment]
    @State private var selectedTab: AppTab = .today
    @State private var showQuickAdd = false
    @State private var quickAddStartTime: Date?
    @AppStorage("appLockEnabled") private var appLockEnabled = false
    @AppStorage("reminderEnabled") private var reminderEnabled = false
    @AppStorage("reminderMinutes") private var reminderMinutes = 30
    @State private var isUnlocked = false
    @Environment(\.scenePhase) private var scenePhase

    private var reminderSyncSignature: [String] {
        appointments.map {
            "\($0.id.uuidString)-\($0.startTime.timeIntervalSinceReferenceDate)-\($0.endTime.timeIntervalSinceReferenceDate)-\($0.statusRawValue)"
        }
    }

    var body: some View {
        ZStack {
            TabView(selection: $selectedTab) {
                NavigationStack {
                    DashboardView(showQuickAdd: $showQuickAdd, quickAddStartTime: $quickAddStartTime)
                        .navigationDestination(for: Appointment.self) { AppointmentDetailView(appointment: $0) }
                }
                .tabItem { Label("今日", systemImage: "calendar") }
                .tag(AppTab.today)

                NavigationStack {
                    LedgerView(showQuickAdd: $showQuickAdd)
                        .navigationDestination(for: Appointment.self) { AppointmentDetailView(appointment: $0) }
                }
                .tabItem { Label("账本", systemImage: "banknote") }
                .tag(AppTab.ledger)

                NavigationStack {
                    CustomersView(showQuickAdd: $showQuickAdd)
                        .navigationDestination(for: Customer.self) { CustomerDetailView(customer: $0) }
                        .navigationDestination(for: Appointment.self) { AppointmentDetailView(appointment: $0) }
                }
                .tabItem { Label("客户", systemImage: "person.2.fill") }
                .tag(AppTab.customers)

                SettingsView()
                    .tabItem { Label("设置", systemImage: "gearshape.fill") }
                    .tag(AppTab.settings)
            }
            .tint(.pbAccent)
            .toolbarBackground(Color.pbCard, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .sheet(isPresented: $showQuickAdd) {
                QuickAddSheet(initialStartTime: quickAddStartTime)
                    .presentationDetents([.height(640), .large])
                    .presentationCornerRadius(34)
                    .presentationDragIndicator(.hidden)
            }
            .task {
                SampleDataSeeder.seedIfNeeded(context: modelContext)
                CustomerSummaryStore.syncAll(in: modelContext)
                AppointmentReminderScheduler.sync(
                    appointments: appointments,
                    enabled: reminderEnabled,
                    reminderMinutes: reminderMinutes
                )
                WidgetSync.syncTodaySchedule(appointments: appointments)
            }

            // App Lock overlay
            if appLockEnabled && !isUnlocked {
                AppLockView {
                    withAnimation(.easeOut(duration: 0.2)) {
                        isUnlocked = true
                    }
                }
                .transition(.opacity)
                .zIndex(999)
            }
        }
        .animation(.easeOut(duration: 0.2), value: isUnlocked)
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .background && appLockEnabled {
                isUnlocked = false
            }
        }
        .onAppear {
            if !appLockEnabled { isUnlocked = true }
        }
        .onChange(of: showQuickAdd) { _, isPresented in
            if !isPresented {
                quickAddStartTime = nil
            }
        }
        .onChange(of: reminderSyncSignature) { _, _ in
            AppointmentReminderScheduler.sync(
                appointments: appointments,
                enabled: reminderEnabled,
                reminderMinutes: reminderMinutes
            )
            WidgetSync.syncTodaySchedule(appointments: appointments)
        }
        .onChange(of: reminderEnabled) { _, isEnabled in
            AppointmentReminderScheduler.sync(
                appointments: appointments,
                enabled: isEnabled,
                reminderMinutes: reminderMinutes
            )
        }
        .onChange(of: reminderMinutes) { _, minutes in
            AppointmentReminderScheduler.sync(
                appointments: appointments,
                enabled: reminderEnabled,
                reminderMinutes: minutes
            )
        }
    }
}

private enum AppTab: Hashable {
    case today
    case ledger
    case customers
    case settings
}

#if PAIBAN_ENABLE_PREVIEWS
#Preview {
    ContentView()
        .modelContainer(for: [Appointment.self, ServiceItem.self, Customer.self, Technician.self, AppointmentTemplate.self], inMemory: true)
}
#endif
