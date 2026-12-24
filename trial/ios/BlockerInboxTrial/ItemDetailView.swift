import SwiftUI

/// One card in full, with a button for each answer.
struct ItemDetailView: View {
    let item: BlockerItem
    @Binding var answer: String?

    @State private var pendingOption: BlockerItem.Option?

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
                    StakeLabel(stake: stake)
                }
            }

            Section("答え") {
                ForEach(item.orderedOptions) { option in
                    Button {
                        pendingOption = option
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
        .sheet(item: $pendingOption) { option in
            ConfirmAnswerView(item: item, option: option) {
                answer = option.key
            }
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
}
