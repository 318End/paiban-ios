//
//  paibanApp.swift
//  paiban
//
//  Created by End on 2026-04-26.
//

import SwiftUI
import SwiftData

@main
struct paibanApp: App {
    let container: ModelContainer

    init() {
        let schema = Schema([
            Appointment.self,
            AppointmentPhoto.self,
            ServicePackage.self,
            Expense.self,
            ServiceItem.self,
            Customer.self,
            Technician.self,
            AppointmentTemplate.self
        ])
        // Use a fixed store name so we can reliably delete it on migration failure
        let storeURL = URL.applicationSupportDirectory.appending(path: "paiban.store")
        let cloudKitDatabase: ModelConfiguration.CloudKitDatabase =
            (UserDefaults.standard.object(forKey: "iCloudEnabled") as? Bool ?? true) ? .automatic : .none
        let config = ModelConfiguration("paiban", schema: schema, url: storeURL, cloudKitDatabase: cloudKitDatabase)
        do {
            container = try ModelContainer(for: schema, configurations: config)
        } catch {
            // Schema changed — wipe the store and recreate fresh
            for suffix in ["", "-shm", "-wal"] {
                try? FileManager.default.removeItem(
                    at: URL(fileURLWithPath: storeURL.path + suffix)
                )
            }
            do {
                let noCloudConfig = ModelConfiguration("paiban", schema: schema, url: storeURL, cloudKitDatabase: .none)
                container = try ModelContainer(for: schema, configurations: noCloudConfig)
            } catch {
                fatalError("Failed to create ModelContainer: \(error)")
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(avatarStore)
        }
        .modelContainer(container)
    }

    @State private var avatarStore = AvatarStore()
}
