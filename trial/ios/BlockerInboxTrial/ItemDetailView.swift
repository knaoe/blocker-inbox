import SwiftUI

/// One card in full, with a button for each answer.
struct ItemDetailView: View {
    let item: BlockerItem
    @Binding var answer: String?

    @State private var pendingOption: BlockerItem.Option?
    @State private var isConfirming = false

    var body: some View {
        List {
            Section {
                Text(item.title)
                    .font(.title3.bold())
                Text(item.why)
                if let blocked = item.blocked {
                    LabeledContent("止まっていること", value: blocked)
                }
                LabeledContent("依頼元", value: item.asker)
                LabeledContent("質問した時刻") {
                    Text(item.askedAt, format: .dateTime)
                }
                if let due = item.due {
                    LabeledContent("期限") {
                        Text(due, format: .dateTime)
                    }
                }
                ForEach(item.stakes ?? [], id: \.self) { stake in
                    Label(stakeLabel(stake), systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                }
            }

            Section("答え") {
                ForEach(item.orderedOptions) { option in
                    Button {
                        select(option)
                    } label: {
                        optionLabel(option)
                    }
                }
            }

            if let recommend = item.recommend {
                Section("おすすめの理由") {
                    Text(recommend.reason)
                }
            }

            if let evidence = item.evidence, !evidence.isEmpty {
                Section("資料") {
                    ForEach(evidence, id: \.self) { link in
                        Link(link.label, destination: link.url)
                    }
                }
            }
        }
        .navigationTitle("詳細")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(
            pendingOption?.label ?? "",
            isPresented: $isConfirming,
            titleVisibility: .visible,
            presenting: pendingOption
        ) { option in
            Button("この答えにする") {
                answer = option.key
            }
            Button("やめる", role: .cancel) {}
        } message: { option in
            Text(option.consequence)
        }
    }

    private func optionLabel(_ option: BlockerItem.Option) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                if item.isRecommended(option) {
                    Text("おすすめ")
                        .font(.caption.bold())
                }
                Text(option.label)
                    .font(.headline)
                Text(option.consequence)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if answer == option.key {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                    .accessibilityLabel("選んだ答え")
            }
        }
    }

    /// Items with any stake marker take a second tap, as on the inbox page.
    private func select(_ option: BlockerItem.Option) {
        if item.needsConfirmation {
            pendingOption = option
            isConfirming = true
        } else {
            answer = option.key
        }
    }

    private func stakeLabel(_ stake: String) -> String {
        switch stake {
        case "irreversible": return "取り消せない"
        case "external": return "外部に出る"
        case "money": return "お金がかかる"
        default: return stake
        }
    }
}
