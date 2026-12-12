import SwiftData
import SwiftUI

struct AddDeedView: View {
    var backTitle = "Today"

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Deed.sortOrder) private var allDeeds: [Deed]

    @State private var name = ""
    @State private var kind: DeedKind = .family
    @State private var frequency: DeedFrequency = .everyDay
    @State private var remind = true
    @FocusState private var nameFocused: Bool

    private var canSave: Bool { !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        ScreenScroll {
            BackButton(title: backTitle) { dismiss() }
            ScreenHeader(eyebrow: "Your own deed", title: "Add a deed")

            VStack(alignment: .leading, spacing: 8) {
                SectionLabel("Name")
                TextField("Visit a neighbour", text: $name)
                    .focused($nameFocused)
                    .font(Typeface.sans(16))
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 50)
                    .background(Palette.field, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.fieldBorder, lineWidth: 1))
                    .submitLabel(.done)
                    .accessibilityLabel("Name")
            }

            VStack(alignment: .leading, spacing: 10) {
                SectionLabel("Kind of deed")
                FlowLayout(spacing: 8) {
                    ForEach(DeedKind.userChoices) { option in
                        ChoiceChip(title: option.rawValue, isOn: kind == option) { kind = option }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                SectionLabel("How often")
                FlowLayout(spacing: 8) {
                    ForEach(DeedFrequency.allCases) { option in
                        ChoiceChip(title: option.rawValue, isOn: frequency == option) { frequency = option }
                    }
                }
            }

            Toggle(isOn: $remind) {
                RowLabel(title: "Gentle reminder", detail: "After Asr")
            }
            .toggleStyle(LanternToggleStyle())
            .padding(.vertical, 10)
            .overlay(alignment: .top) { Hairline() }
            .overlay(alignment: .bottom) { Hairline() }

            PrimaryButton(title: "Save deed", action: save)
                .opacity(canSave ? 1 : 0.4)
                .disabled(!canSave)
        }
        .onAppear { nameFocused = true }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let order = (allDeeds.map(\.sortOrder).max() ?? 0) + 1
        let deed = Deed(
            name: trimmed,
            kind: kind,
            frequency: frequency,
            sortOrder: order,
            remindAfterAsr: remind,
            onceDay: frequency == .justOnce ? DeedStore.startOfDay() : nil
        )
        context.insert(deed)
        try? context.save()
        if remind, frequency != .justOnce {
            Task { await Reminders.scheduleDeedReminder(for: deed.key, name: deed.name) }
        }
        dismiss()
    }
}
