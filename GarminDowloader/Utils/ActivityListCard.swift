import SwiftUI

struct CheckBox: View {
    let state: CheckState

    var body: some View {
        Image(systemName: symbol)
            .imageScale(.large)
            .foregroundStyle(state == .none ? Color.secondary : Color.accentColor)
            .accessibilityHidden(true)
    }

    private var symbol: String {
        switch state {
        case .none: return "square"
        case .some: return "minus.square.fill"
        case .all: return "checkmark.square.fill"
        }
    }
}

struct ActivityListCard: View {
    @ObservedObject var model: DownloadModel

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if model.results.isEmpty {
                placeholder
            } else {
                list
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .card()
    }

    private var header: some View {
        Button { model.toggleAll() } label: {
            HStack(spacing: 12) {
                CheckBox(state: model.selectionState)
                Text(headerTitle)
                    .font(.subheadline.weight(.medium))
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(model.results.isEmpty)
        .accessibilityLabel("Select all activities")
        .accessibilityValue(headerTitle)
    }

    private var headerTitle: String {
        let total = model.results.count
        if total == 0 { return "Activities" }
        if model.selection.count == total { return "All \(total) selected" }
        return "\(model.selection.count) of \(total) selected"
    }

    private var list: some View {
        List(model.results) { activity in
            ActivityRow(activity: activity,
                        selected: model.selection.contains(activity.id)) {
                model.toggle(activity.id)
            }
            .listRowInsets(EdgeInsets(top: 0, leading: 14, bottom: 0, trailing: 14))
            .listRowBackground(Color.clear)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    private var placeholder: some View {
        VStack(spacing: 10) {
            if model.isBusy {
                ProgressView()
                Text("Searching…").foregroundStyle(.secondary)
            } else {
                Image(systemName: model.searched ? "magnifyingglass" : "figure.outdoor.cycle")
                    .font(.system(size: 34))
                    .foregroundStyle(.tertiary)
                Text(model.searched ? "No matching activities" : "No activities yet")
                    .font(.headline)
                Text(model.searched ? "Try widening the filters."
                                    : "Set your filters and press Search.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .multilineTextAlignment(.center)
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ActivityRow: View {
    let activity: GarminActivity
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                CheckBox(state: selected ? .all : .none)
                VStack(alignment: .leading, spacing: 2) {
                    Text(activity.activityName ?? "Activity \(activity.activityId)")
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(distance)
                        .font(.body.monospacedDigit())
                    Text(ascent)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var subtitle: String {
        var parts: [String] = []
        if let date = activity.startDate {
            parts.append(date.formatted(date: .abbreviated, time: .shortened))
        }
        if let type = activity.activityType?.typeKey {
            parts.append(type.replacingOccurrences(of: "_", with: " ").capitalized)
        }
        return parts.joined(separator: " · ")
    }

    private var distance: String {
        guard let metres = activity.distance else { return "–" }
        return String(format: "%.1f km", metres / 1000)
    }

    private var ascent: String {
        guard let metres = activity.elevationGain else { return "" }
        return String(format: "↑ %.0f m", metres)
    }
}
