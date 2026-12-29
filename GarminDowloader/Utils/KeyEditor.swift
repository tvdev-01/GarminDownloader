import SwiftUI

/// Asks for the Personal API key. With a key already stored it opens with that key filled in.
struct KeyEditor: View {
    @ObservedObject var model: DownloadModel
    @Environment(\.dismiss) private var dismiss
    @State private var draft: String
    @State private var reveal = false
    @State private var failedDraft: String?

    init(model: DownloadModel, initial: String) {
        self.model = model
        _draft = State(initialValue: initial)
    }

    private var trimmed: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var saveFailed: Bool {
        failedDraft == trimmed
    }

    var body: some View {
        SheetChrome(title: "Garmin API Key",
                    confirmTitle: saveFailed ? "Continue" : "Save",
                    canConfirm: !trimmed.isEmpty,
                    showsCancel: model.hasKey,
                    onCancel: { dismiss() },
                    onConfirm: confirm) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Paste the Personal API key from your Garmin Connect account. Garmin shows it only once, so keep a copy somewhere safe.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 8) {
                    keyField
                        .textFieldStyle(.roundedBorder)
                        .font(.body.monospaced())
                        .autocorrectionDisabled()
                    #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .submitLabel(.done)
                    #endif
                        .onSubmit {
                            if !trimmed.isEmpty { confirm() }
                        }
                    Button { reveal.toggle() } label: {
                        Image(systemName: reveal ? "eye.slash" : "eye")
                            .frame(width: 24)
                    }
                    .buttonStyle(.borderless)
                    .help(reveal ? "Hide the key" : "Show the key")
                    .accessibilityLabel(reveal ? "Hide key" : "Show key")
                }

                if model.keyRejected {
                    note("Garmin rejected the last key. It may have expired, so enter a new one.",
                         color: .red)
                }
                if saveFailed {
                    note("Could not save to the Keychain. The key works until you quit the app, so keep your own copy.",
                         color: .red)
                }

                Text("Stored in this device's Keychain and sent only to Garmin.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .onDisappear { model.keyRejected = false }
    }

    @ViewBuilder
    private var keyField: some View {
        if reveal {
            TextField("Personal API key", text: $draft)
        } else {
            SecureField("Personal API key", text: $draft)
        }
    }

    private func note(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func confirm() {
        if saveFailed {
            dismiss()
            return
        }
        if model.setKey(trimmed) {
            dismiss()
        } else {
            failedDraft = trimmed
        }
    }
}
