//
//  GarminDownloaderApp.swift
//  GarminDownloader
//
//  Michael Costello 30/12/2026.
//

import SwiftUI

@main
struct GarminDownloaderApp: App {

    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            ContentView()
            #if os(macOS)
                .frame(minWidth: 560, minHeight: 640)
            #endif
        }
        #if os(macOS)
        .defaultSize(width: 680, height: 800)
        #endif
    }

}

class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
