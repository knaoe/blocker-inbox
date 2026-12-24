import SwiftUI

/// Repeats what an answer does and asks for a second tap before it is recorded.
struct ConfirmAnswerView: View {
    let item: BlockerItem
    let option: BlockerItem.Option
    let onConfirm: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section(item.title) {
                    Text(option.label)
                        .font(.title3.bold())
                    Text(option.consequence)
                }

                if item.needsConfirmation {
                    Section("注意") {
                        ForEach(item.stakes ?? [], id: \.self) { stake in
                            StakeLabel(stake: stake)
                        }
                    }
                }

                Section {
                    Button("この答えにする") {
                        onConfirm()
                        dismiss()
                    }
                    .font(.headline)
                    Button("やめる") {
                        dismiss()
                    }
                    .buttonStyle(.link)
                }
            }
            .navigationTitle("答えの確認")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
    }
}

/// A marker such as "irreversible", in words.
struct StakeLabel: View {
    let stake: String

    var body: some View {
        Label(text, systemImage: "exclamationmark.triangle.fill")
            .foregroundStyle(.orange)
    }

    private var text: String {
        switch stake {
        case "irreversible": return "取り消せない"
        case "external": return "外部に出る"
        case "money": return "お金がかかる"
        default: return stake
        }
    }
}
