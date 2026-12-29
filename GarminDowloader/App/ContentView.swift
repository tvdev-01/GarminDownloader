import SwiftUI
import Combine

struct ContentView: View {
    @StateObject private var model = DownloadModel()
    @State private var sheet: Sheet?

    private enum Sheet: String, Identifiable {
        case key, save, problems
        var id: String { rawValue }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                FilterCard(filters: $model.filters)
                    .disabled(model.isBusy)
                    .onSubmit(search)
                ActivityListCard(model: model)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 12)
            .frame(maxWidth: 760)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.screenBackground.ignoresSafeArea())
            .navigationTitle("Garmin Downloader")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { sheet = .key } label: {
                        Label("API Key", systemImage: "key")
                    }
                    .help("Change the stored Garmin API key")
                }
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { footer }
        }
        .sheet(item: $sheet) { which in
            switch which {
            case .key:
                KeyEditor(model: model, initial: model.keyForEditing)
                    .interactiveDismissDisabled(!model.hasKey)
            case .save:
                SaveSheet(model: model)
            case .problems:
                ProblemsSheet(problems: model.problems)
            }
        }
        .task {
            if !model.hasKey { sheet = .key }
        }
        .onReceive(model.$keyRejected.filter { $0 }) { _ in
            sheet = .key
        }
    }

    private var footer: some View {
        VStack(spacing: 10) {
            if model.isBusy {
                if let progress = model.progress {
                    ProgressView(value: progress)
                } else {
                    ProgressView().progressViewStyle(.linear)
                }
            }
            if !model.status.isEmpty || !model.problems.isEmpty {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text(model.status)
                        .font(.footnote)
                        .foregroundStyle(model.statusIsError ? Color.red : Color.secondary)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if !model.problems.isEmpty {
                        Button("Problems (\(model.problems.count))") { sheet = .problems }
                            .font(.footnote)
                            .buttonStyle(.borderless)
                    }
                }
            }
            HStack(spacing: 12) {
                Button {
                    if model.isBusy { model.cancel() } else { search() }
                } label: {
                    Text(model.isBusy ? "Cancel" : "Search")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button { sheet = .save } label: {
                    Text(model.selection.isEmpty ? "Save…" : "Save \(model.selection.count)…")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(model.isBusy || model.selection.isEmpty)
            }
            .controlSize(.large)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: 760)
        .frame(maxWidth: .infinity)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }

    private func search() {
        if model.hasKey {
            model.search()
        } else {
            sheet = .key
        }
    }
}
