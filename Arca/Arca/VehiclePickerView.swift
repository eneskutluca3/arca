//
//  VehiclePickerView.swift
//  Arca
//
//  H5: Veritabanından araç seçme ekranı (arama + markaya göre gruplu liste).
//

import SwiftUI

struct VehiclePickerView: View {
    let selectedId: String?
    let onSelect: (Vehicle) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    private let db = VehicleDatabase.shared

    var body: some View {
        let results = db.search(query)
        List {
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
            if results.isEmpty && db.loadError == nil {
                ContentUnavailableView.search(text: query)
            }
        }
        .searchable(text: $query, prompt: "Marka, model ya da SUV, sedan…")
        .navigationTitle("Aracını seç")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ v: Vehicle) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(v.model).font(.body.weight(.medium))
                Text("\(v.kasaAdi) · \(v.yillar)")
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
