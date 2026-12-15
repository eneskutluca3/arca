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
    @State private var counts: [UUID: Int] = [:]      // 16.12: her eşyadan kaç tane eklenecek (0 = seçili değil)

    init(title: String, note: String?, items: [PackItem],
         onDelete: ((PackItem) -> Void)? = nil, onAdd: @escaping ([PackItem]) -> Void) {
        self.title = title
        self.note = note
        self.onDelete = onDelete
        self.onAdd = onAdd
        _list = State(initialValue: items)
    }

    private var allSelected: Bool { !list.isEmpty && list.allSatisfy { (counts[$0.id] ?? 0) > 0 } }
    private var total: Int { counts.values.reduce(0, +) }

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
                            counts[list[i].id] = nil
                            onDelete?(list[i])
                        }
                        list.remove(atOffsets: offsets)
                    })
                } header: {
                    HStack {
                        Text("\(list.count) eşya")
                        Spacer()
                        Button(allSelected ? "Seçimi kaldır" : "Tümünü seç") {
                            if allSelected { counts = [:] } else { for it in list where (counts[it.id] ?? 0) == 0 { counts[it.id] = 1 } }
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
                    Button(total == 0 ? "Ekle" : "Ekle (\(total))") {
                        onAdd(list.flatMap { it in Array(repeating: it, count: counts[it.id] ?? 0) })
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(total == 0)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func row(_ it: PackItem) -> some View {
        let n = counts[it.id] ?? 0
        let on = n > 0
        return HStack(spacing: 12) {
            Button {
                counts[it.id] = on ? nil : 1
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: on ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(on ? Brand.accent : Color.secondary)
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
            // seçiliyse adet: − n +
            if on {
                HStack(spacing: 0) {
                    Button { counts[it.id] = n > 1 ? n - 1 : nil } label: {
                        Image(systemName: "minus").frame(width: 32, height: 30)
                    }
                    .accessibilityLabel("Bir azalt")
                    Text("\(n)")
                        .font(.body.weight(.semibold))
                        .fontDesign(.rounded)
                        .monospacedDigit()
                        .frame(minWidth: 22)
                    Button { counts[it.id] = min(n + 1, 20) } label: {
                        Image(systemName: "plus").frame(width: 32, height: 30)
                    }
                    .accessibilityLabel("Bir artır")
                }
                .buttonStyle(.borderless)
                .foregroundStyle(Brand.accent)
                .background(Color(.tertiarySystemFill), in: Capsule())
            }
        }
    }

    private static func cm(_ v: Double) -> String {
        v.rounded() == v ? String(Int(v)) : String(format: "%.1f", v).replacingOccurrences(of: ".", with: ",")
    }
}

#Preview {
    ItemPickerSheet(title: "Örnek eşyalar", note: nil, items: ItemStore.demoItems) { _ in }
}
