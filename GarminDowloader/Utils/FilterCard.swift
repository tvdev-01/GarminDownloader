import SwiftUI

struct FilterCard: View {
    @Binding var filters: FilterSettings
    @FocusState private var focus: Field?

    private enum Field: Hashable {
        case minDistance, maxDistance, minAscent, maxAscent
    }

    var body: some View {
        VStack(spacing: 0) {
            row("line.3.horizontal.decrease.circle", "Activity type") {
                Picker("Activity type", selection: $filters.type) {
                    ForEach(FilterSettings.types, id: \.tag) { Text($0.label).tag($0.tag) }
                }
                .labelsHidden()
                .pickerStyle(.menu)
            }
            Divider()
            ViewThatFits(in: .horizontal) {
                row("calendar", "Start / End Dates") {
                    HStack(spacing: 6) {
                        OptionalDateField(date: $filters.startDate)
                        Text("–").foregroundStyle(.secondary)
                        OptionalDateField(date: $filters.endDate)
                    }
                }
                VStack(spacing: 0) {
                    row("calendar", "Start date") {
                        OptionalDateField(date: $filters.startDate)
                    }
                    Divider()
                    row("calendar", "End date") {
                        OptionalDateField(date: $filters.endDate)
                    }
                }
            }
            Divider()
            row("arrow.left.and.right", "Distance") {
                range(low: $filters.minKm, high: $filters.maxKm,
                      lowField: .minDistance, highField: .maxDistance, unit: "km")
            }
            Divider()
            row("arrow.up.right", "Ascent") {
                range(low: $filters.minAscent, high: $filters.maxAscent,
                      lowField: .minAscent, highField: .maxAscent, unit: "m")
            }
        }
        .padding(.horizontal, 14)
        .card()
        #if os(iOS)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focus = nil }
            }
        }
        #endif
    }

    private func row<Control: View>(_ icon: String, _ title: String,
                                    @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 22)
            Text(title)
            Spacer(minLength: 8)
            control()
        }
        .padding(.vertical, 10)
    }

    private func range(low: Binding<String>, high: Binding<String>,
                       lowField: Field, highField: Field, unit: String) -> some View {
        HStack(spacing: 6) {
            field("Min", low, lowField)
            Text("–").foregroundStyle(.secondary)
            field("Max", high, highField)
            Text(unit)
                .foregroundStyle(.secondary)
                .frame(width: 22, alignment: .leading)
        }
    }

    private func field(_ prompt: String, _ text: Binding<String>, _ id: Field) -> some View {
        TextField("", text: text, prompt: Text(prompt))
            .labelsHidden()
            .multilineTextAlignment(.trailing)
            .textFieldStyle(.roundedBorder)
            .frame(minWidth: 52, maxWidth: 72)
            .focused($focus, equals: id)
        #if os(iOS)
            .keyboardType(.decimalPad)
        #endif
    }
}

/// A date that can also be empty, meaning no limit.
private struct OptionalDateField: View {
    @Binding var date: Date?

    var body: some View {
        if let current = date {
            HStack(spacing: 6) {
                DatePicker("", selection: Binding(get: { current }, set: { date = $0 }),
                           displayedComponents: .date)
                    .labelsHidden()
                    .datePickerStyle(.compact)
                Button { date = nil } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Clear date")
            }
        } else {
            Button("Any") { date = Date() }
                .buttonStyle(.bordered)
        }
    }
}
