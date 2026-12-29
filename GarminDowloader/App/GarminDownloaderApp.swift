import SwiftUI

@main
struct GarminDownloaderApp: App {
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
