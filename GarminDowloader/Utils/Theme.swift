import SwiftUI

extension Color {
    static var screenBackground: Color {
        #if os(macOS)
        return Color(nsColor: .windowBackgroundColor)
        #else
        return Color(uiColor: .systemGroupedBackground)
        #endif
    }

    static var cardBackground: Color {
        #if os(macOS)
        return Color(nsColor: .controlBackgroundColor)
        #else
        return Color(uiColor: .secondarySystemGroupedBackground)
        #endif
    }
}

extension View {
    func card() -> some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        return self
            .background(Color.cardBackground, in: shape)
            .clipShape(shape)
            .overlay(shape.strokeBorder(Color.primary.opacity(0.08)))
    }
}

/// Frames a dialog the native way on each platform: a navigation bar with Cancel and the
/// confirm button on iOS, a title with a button row at the bottom on macOS.
struct SheetChrome<Content: View>: View {
    private let title: String
    private let confirmTitle: String
    private let canConfirm: Bool
    private let showsCancel: Bool
    private let onCancel: () -> Void
    private let onConfirm: () -> Void
    private let content: Content

    init(title: String,
         confirmTitle: String,
         canConfirm: Bool = true,
         showsCancel: Bool = true,
         onCancel: @escaping () -> Void = {},
         onConfirm: @escaping () -> Void,
         @ViewBuilder content: () -> Content) {
        self.title = title
        self.confirmTitle = confirmTitle
        self.canConfirm = canConfirm
        self.showsCancel = showsCancel
        self.onCancel = onCancel
        self.onConfirm = onConfirm
        self.content = content()
    }

    var body: some View {
        #if os(macOS)
        VStack(alignment: .leading, spacing: 18) {
            Text(title).font(.title2.weight(.semibold))
            content
            HStack(spacing: 10) {
                Spacer()
                if showsCancel {
                    Button("Cancel", action: onCancel)
                        .keyboardShortcut(.cancelAction)
                }
                Button(confirmTitle, action: onConfirm)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!canConfirm)
            }
        }
        .padding(24)
        .frame(width: 480)
        #else
        NavigationStack {
            ScrollView {
                content
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color.screenBackground.ignoresSafeArea())
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if showsCancel {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", action: onCancel)
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(confirmTitle, action: onConfirm)
                        .disabled(!canConfirm)
                }
            }
        }
        .presentationDetents([.medium, .large])
        #endif
    }
}
