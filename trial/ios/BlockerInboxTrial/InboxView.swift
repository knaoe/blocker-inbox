import SwiftUI

/// The list of cards waiting for a decision.
struct InboxView: View {
    @State private var items: [BlockerItem] = []
    /// The picked option key for each item id. Kept in memory only.
    @State private var answers: [BlockerItem.ID: String] = [:]
    @State private var loadError: String?

    var body: some View {
        NavigationStack {
            List {
                if let loadError {
                    Label(loadError, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                }
                ForEach(items) { item in
                    NavigationLink(value: item) {
                        ItemCard(item: item, answer: answers[item.id])
                    }
                }
            }
            .navigationTitle("判断待ち")
            .navigationDestination(for: BlockerItem.self) { item in
                ItemDetailView(item: item, answer: $answers[item.id])
            }
        }
        .task { loadItems() }
    }

    private func loadItems() {
        do {
            items = [try ItemLoader.load()].filter { $0.status == .open }
            loadError = nil
        } catch {
            loadError = "読み込めませんでした: \(error.localizedDescription)"
        }
    }
}

private struct ItemCard: View {
    let item: BlockerItem
    let answer: String?

    private var answeredOption: BlockerItem.Option? {
        item.options.first { $0.key == answer }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let blocked = item.blocked {
                Text("止まっていること: \(blocked)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Text(item.title)
                .font(.headline)
            Text(item.why)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if let answeredOption {
                Label("回答済み: \(answeredOption.label)", systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.green)
            } else if let due = item.due {
                Label {
                    Text(due, format: .dateTime.month().day().hour().minute())
                } icon: {
                    Image(systemName: "clock")
                }
                .font(.caption)
            }
        }
        .padding(.vertical, 4)
    }
}
