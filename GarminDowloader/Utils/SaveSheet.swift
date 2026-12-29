import SwiftUI
import UniformTypeIdentifiers

struct SaveSheet: View {
    @ObservedObject var model: DownloadModel
    @Environment(\.dismiss) private var dismiss
    @State private var kind = SaveKind.activity
    @State private var choosingFolder = false

    var body: some View {
        SheetChrome(title: "Save Activities",
                    confirmTitle: "Save",
                    canConfirm: model.folder != nil && !model.selection.isEmpty,
                    onCancel: { dismiss() },
                    onConfirm: save) {
            VStack(alignment: .leading, spacing: 20) {
                Text("\(model.selection.count) \(model.selection.count == 1 ? "activity" : "activities") selected")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                destination
                format
            }
        }
        .fileImporter(isPresented: $choosingFolder, allowedContentTypes: [.folder]) {
            model.chooseFolder($0)
        }
    }

    private var destination: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Destination").font(.subheadline.weight(.medium))
            HStack(spacing: 12) {
                Image(systemName: "folder")
                    .font(.title2)
                    .foregroundStyle(Color.accentColor)
                VStack(alignment: .leading, spacing: 2) {
                    if let folder = model.folder {
                        Text(folder.lastPathComponent).lineLimit(1)
                        Text((folder.deletingLastPathComponent().path as NSString)
                                .abbreviatingWithTildeInPath)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    } else {
                        Text("No folder chosen").foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 8)
                Button("Choose…") { choosingFolder = true }
            }
            .padding(12)
            .card()
        }
    }

    private var format: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Save as").font(.subheadline.weight(.medium))
            Picker("Save as", selection: $kind) {
                ForEach(SaveKind.allCases) { Text($0.title).tag($0) }
            }
            .labelsHidden()
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
            Text(kind.explanation)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func save() {
        dismiss()
        model.download(as: kind)
    }
}

struct ProblemsSheet: View {
    let problems: [String]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SheetChrome(title: "Problems",
                    confirmTitle: "Done",
                    showsCancel: false,
                    onConfirm: { dismiss() }) {
            #if os(macOS)
            ScrollView { lines }
                .frame(height: 220)
            #else
            lines
            #endif
        }
    }

    private var lines: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(problems.enumerated()), id: \.offset) { _, problem in
                Text(problem)
                    .font(.footnote)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}
