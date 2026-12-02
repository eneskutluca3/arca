//
//  VehiclePickerView.swift
//  Arca
//
//  H5: Araç seçme ekranı (arama + markaya göre gruplu liste).
//  3.12: en üstte "Benim araçlarım" (kullanıcının eklediği araçlar) ve "Aracımı ekle" — listede olmayan araç
//  için ölçüler elle girilir ya da kamerayla ölçülür.
//

import SwiftUI

struct VehiclePickerView: View {
    let selectedId: String?
    let onSelect: (Vehicle) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var showAdd = false
    @State private var editingVehicle: Vehicle?
    private let db = VehicleDatabase.shared
    private var userStore: UserVehicleStore { UserVehicleStore.shared }

    var body: some View {
        let results = db.search(query)
        let mine = userStore.search(query)
        List {
            Section {
                Button {
                    showAdd = true
                } label: {
                    Label("Aracımı ekle", systemImage: "plus.circle.fill")
                        .font(.body.weight(.semibold))
                }
                ForEach(mine) { v in
                    Button {
                        onSelect(v)
                        dismiss()
                    } label: {
                        row(v)
                    }
                    .foregroundStyle(.primary)
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            userStore.delete(v.id)
                        } label: {
                            Label("Sil", systemImage: "trash")
                        }
                        Button {
                            editingVehicle = v
                        } label: {
                            Label("Düzenle", systemImage: "pencil")
                        }
                        .tint(.blue)
                    }
                }
            } header: {
                Text("Benim araçlarım")
            } footer: {
                Text(mine.isEmpty ? "Aracın listede yoksa ekle: bagaj ölçülerini gir ya da kamerayla ölç."
                                  : "Düzenlemek ya da silmek için sola kaydır.")
            }

            if let err = db.loadError {
                Section {
                    Label(err, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.orange)
                }
            }
            ForEach(Array(Set(results.map(\.marka))).sorted(), id: \.self) { marka in
                Section(marka) {
                    ForEach(results.filter { $0.marka == marka }) { v in
                        Button {
                            onSelect(v)
                            dismiss()
                        } label: {
                            row(v)
                        }
                        .foregroundStyle(.primary)
                    }
                }
            }
            if results.isEmpty && mine.isEmpty && db.loadError == nil {
                Section {
                    VStack(spacing: 10) {
                        Text("\"\(query)\" bulunamadı").font(.headline)
                        Text("Aracını kendin ekleyebilirsin; bagaj ölçülerini girmen yeterli.")
                            .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        Button("Aracımı ekle") { showAdd = true }
                            .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
            }
        }
        .searchable(text: $query, prompt: "Marka, model ya da SUV, sedan…")
        .navigationTitle("Aracını seç")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAdd) {
            AddVehicleView { v in
                onSelect(v)          // yeni eklenen araç hemen seçilir
                dismiss()
            }
        }
        .sheet(item: $editingVehicle) { v in
            AddVehicleView(editing: v) { saved in
                if saved.id == selectedId { onSelect(saved) }
            }
        }
    }

    private func row(_ v: Vehicle) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(v.isUserAdded ? v.ad : v.model).font(.body.weight(.medium))
                    if v.isUserAdded {
                        Text("Benim")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.tint)
                            .padding(.horizontal, 6).padding(.vertical, 1)
                            .background(Color.accentColor.opacity(0.12), in: Capsule())
                    }
                }
                Text([v.kasaAdi, v.yillar].filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.caption).foregroundStyle(.secondary)
                Text(v.olcuMetni + (v.hacim.map { String(format: " · %.0f L", $0) } ?? ""))
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
            Spacer()
            if v.id == selectedId {
                Image(systemName: "checkmark").foregroundStyle(.tint)
            }
        }
        .contentShape(Rectangle())
    }
}
