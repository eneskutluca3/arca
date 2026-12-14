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
    var onDelete: ((PackItem) -> Void)? = nil     // verilirse sola kaydırıp silinebilir (kayıtlı eşyalar)
    var onAdd: ([PackItem]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var list: [PackItem]
    @State private var selected: Set<UUID> = []

    init(title: String, note: String?, items: [PackItem],
         onDelete: ((PackItem) -> Void)? = nil, onAdd: @escaping ([PackItem]) -> Void) {
        self.title = title
        self.note = note
        self.onDelete = onDelete
        self.onAdd = onAdd
        _list = State(initialValue: items)
    }

    private var allSelected: Bool { !list.isEmpty && selected.count == list.count }

    var body: some View {
        NavigationStack {
            List {
                Group {
                Section {
                    if list.isEmpty {
                        Text("Henüz kayıtlı eşya yok. Kamerayla ölçtüğün eşyalar burada birikir.")
                            .foregroundStyle(.secondary)
                    }
                    ForEach(list) { it in
                        row(it)
                    }
                    .onDelete(perform: onDelete == nil ? nil : { offsets in
                        for i in offsets {
                            selected.remove(list[i].id)
                            onDelete?(list[i])
                        }
                        list.remove(atOffsets: offsets)
                    })
                } header: {
                    HStack {
                        Text("\(list.count) eşya")
                        Spacer()
                        Button(allSelected ? "Seçimi kaldır" : "Tümünü seç") {
                            selected = allSelected ? [] : Set(list.map(\.id))
                        }
                        .font(.footnote.weight(.semibold))
                        .textCase(nil)
                    }
                } footer: {
                    if let note { Text(note) }
                }
                .listRowBackground(Brand.card)
                }
                .listRowBackground(Brand.card)
            }
            .brandListBackground()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(selected.isEmpty ? "Ekle" : "Ekle (\(selected.count))") {
                        onAdd(list.filter { selected.contains($0.id) })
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

    private func row(_ it: PackItem) -> some View {
        let on = selected.contains(it.id)
        return Button {
            if on { selected.remove(it.id) } else { selected.insert(it.id) }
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
