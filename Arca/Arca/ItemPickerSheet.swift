//
//  ItemPickerSheet.swift
//  Arca
//
//  Hazır eşya listesinden (örnek eşyalar, ölçtüğüm eşyalar) istenenleri seçip eklemek için (14.12).
//  Önceden hepsi tek seferde ekleniyordu; artık kullanıcı birkaçını işaretleyip ekleyebilir.
//

import SwiftUI

struct ItemPickerSheet: View {
    let title: String
    let note: String?
    let items: [PackItem]
    var onAdd: ([PackItem]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selected: Set<Int> = []

    private var allSelected: Bool { selected.count == items.count }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(items.indices, id: \.self) { i in
                        row(i)
                    }
                } header: {
                    HStack {
                        Text("\(items.count) eşya")
                        Spacer()
                        Button(allSelected ? "Seçimi kaldır" : "Tümünü seç") {
                            selected = allSelected ? [] : Set(items.indices)
                        }
                        .font(.footnote.weight(.semibold))
                        .textCase(nil)
                    }
                } footer: {
                    if let note { Text(note) }
                }
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(selected.isEmpty ? "Ekle" : "Ekle (\(selected.count))") {
                        onAdd(selected.sorted().map { items[$0] })
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(selected.isEmpty)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func row(_ i: Int) -> some View {
        let it = items[i]
        let on = selected.contains(i)
        return Button {
            if on { selected.remove(i) } else { selected.insert(i) }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(on ? Color.accentColor : Color.secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(it.name)
                        .foregroundStyle(.primary)
                    Text("\(Self.cm(it.en)) × \(Self.cm(it.boy)) × \(Self.cm(it.yukseklik)) cm · \(Self.cm(it.agirlik)) kg")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private static func cm(_ v: Double) -> String {
        v.rounded() == v ? String(Int(v)) : String(format: "%.1f", v).replacingOccurrences(of: ".", with: ",")
    }
}

#Preview {
    ItemPickerSheet(title: "Örnek eşyalar", note: nil, items: ItemStore.demoItems) { _ in }
}
