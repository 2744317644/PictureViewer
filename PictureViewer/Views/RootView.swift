import SwiftUI

struct RootView: View {
    @StateObject private var library = LibraryStore()

    var body: some View {
        ZStack {
            HomeView(library: library)
                .accessibilityIdentifier("home-screen")

            if library.isReaderPresented, !library.images.isEmpty {
                ReaderView(library: library)
                    .id(library.sessionID)
                    .transition(.opacity)
                    .zIndex(2)
            }
        }
        .preferredColorScheme(.dark)
        .tint(AppTheme.accent)
        .animation(.easeInOut(duration: 0.22), value: library.isReaderPresented)
        .task {
            library.prepareDebugDemoIfRequested()
        }
        .alert(item: $library.alert) { alert in
            Alert(
                title: Text(alert.title),
                message: Text(alert.message),
                dismissButton: .default(Text("好"))
            )
        }
    }
}

enum AppTheme {
    static let accent = Color(red: 0.43, green: 0.73, blue: 0.98)
    static let accentWarm = Color(red: 1.0, green: 0.73, blue: 0.45)
    static let background = Color(red: 0.027, green: 0.031, blue: 0.055)
}
