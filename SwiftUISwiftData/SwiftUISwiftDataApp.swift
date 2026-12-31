//
//  SwiftUISwiftDataApp.swift
//  SwiftUISwiftData
//
//  Created by Hiromichi Sase on 2026/05/04.
//

import SwiftData
import SwiftUI

/// SwiftUISwiftDataApp is the main entry point of the application, responsible for setting up the main window and providing the model container to the views.
@main
struct SwiftUISwiftDataApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self)
    var appDelegate

    @State
    private var containerManager = ModelContainerManager()

    init() {
        UITextField.appearance().clearButtonMode = .whileEditing
    }

    var body: some Scene {
        WindowGroup {
            switch containerManager.state {
                case .ready(let container):
                    ContentView(modelContext: container.mainContext)
                        .modelContainer(container)
                case .failed(let error):
                    StoreInitializationErrorView(error: error, retry: containerManager.retry)
            }
        }
    }
}

private struct StoreInitializationErrorView: View {
    let error: any Error
    let retry: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: "externaldrive.badge.exclamationmark")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
                Text("Unable to Open Data")
                    .font(.headline)
                Text("Check available storage and try again. To avoid losing data, do not delete or reinstall the app.")
                    .multilineTextAlignment(.center)
                Text(error.localizedDescription)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                Button("Try Again", action: retry)
                    .buttonStyle(.borderedProminent)
            }
            .padding()
            .frame(maxWidth: .infinity)
        }
    }
}

#Preview("Store initialization failure") {
    StoreInitializationErrorView(
        error: NSError(
            domain: "Preview",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: "Simulated store initialization failure"]
        ),
        retry: {}
    )
}
