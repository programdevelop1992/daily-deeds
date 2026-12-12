import SwiftData
import SwiftUI

/// "A quiet moment": note a slip privately, say istighfar three times, and let the light return.
struct QuietMomentView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var note = ""
    @State private var said = 0
    @State private var eraseNote = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    ScreenHeader(eyebrow: "Only you can see this", title: "A quiet moment")

                    Text("Everyone slips. Naming it gently helps you do better tomorrow. Slips are never counted, scored or added up against your good deeds.")
                        .font(Typeface.sans(15))
                        .foregroundStyle(Palette.muted)
                        .lineSpacing(4)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .firstTextBaseline) {
                            Text("What happened?")
                                .font(Typeface.serif(18, relativeTo: .headline))
                                .foregroundStyle(Palette.ink)
                            Text("Optional, a few words is enough")
                                .font(Typeface.sans(13))
                                .foregroundStyle(Palette.muted)
                        }
                        TextField("", text: $note, axis: .vertical)
                            .lineLimit(2...4)
                            .font(Typeface.sans(15))
                            .foregroundStyle(Palette.ink)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background(Palette.field, in: RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Palette.fieldBorder, lineWidth: 1))
                            .accessibilityLabel("What happened? Optional")
                    }

                    istighfarCard

                    Toggle(isOn: $eraseNote) {
                        RowLabel(title: "Erase this note afterwards", detail: "Gone for good once you close this screen")
                    }
                    .toggleStyle(LanternToggleStyle())
                    .padding(.vertical, 8)
                    .overlay(alignment: .top) { Hairline() }
                    .overlay(alignment: .bottom) { Hairline() }

                    PrimaryButton(title: "Done", action: finish)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .scrollIndicators(.hidden)
            .background(Palette.ivory.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                        .font(Typeface.sans(15, .medium))
                        .foregroundStyle(Palette.ink)
                }
            }
        }
    }

    private var istighfarCard: some View {
        VStack(spacing: 14) {
            Text("أستغفر الله وأتوب إليه")
                .font(.system(size: 28))
                .foregroundStyle(Palette.cardText)
                .environment(\.layoutDirection, .rightToLeft)
            Text("Astaghfirullaha wa atubu ilayh")
                .font(Typeface.serifItalic(16))
                .foregroundStyle(Palette.cardSoft)
            Text("I seek Allah’s forgiveness and turn to Him in repentance.")
                .font(Typeface.sans(13))
                .foregroundStyle(Palette.cardMuted)
                .multilineTextAlignment(.center)

            HStack(spacing: 10) {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(i < said ? Palette.lanternLine : .clear)
                        .overlay(Circle().stroke(i < said ? Palette.lanternLine : Palette.cardMuted, lineWidth: 1))
                        .frame(width: 10, height: 10)
                }
            }
            .padding(.top, 4)
            .accessibilityHidden(true)

            Button {
                withAnimation(.easeInOut(duration: 0.4)) { said = min(said + 1, 3) }
            } label: {
                Text(said >= 3 ? "May Allah forgive us" : "Say it with me (\(said) of 3)")
                    .font(Typeface.sans(14, .medium))
                    .foregroundStyle(said >= 3 ? Palette.cardSoft : Palette.card)
                    .padding(.horizontal, 20)
                    .frame(minHeight: 44)
                    .background(said >= 3 ? .clear : Palette.lanternLine, in: Capsule())
                    .overlay(Capsule().stroke(Palette.lanternLine, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .disabled(said >= 3)
        }
        .padding(.vertical, 24)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity)
        .background(Palette.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func finish() {
        let record = DeedStore.record(for: .now, in: context)
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            record.noteSlip(.somethingElse)
            if !eraseNote { record.privateNotes.append(trimmed) }
        }
        if said >= 3 {
            record.seekForgiveness()
        }
        note = ""
        dismiss()
    }
}
