//
//  ItemListView.swift
//  Arca
//
//  Ana ekran: eşya listesi. Eşyalar kamerayla ölçülerek ya da elle eklenir.
//

import SwiftUI

struct ItemListView: View {
    @State private var store = ItemStore()
    @State private var showMeasure = false
    @State private var pendingDims: BoxDimensions?
    @State private var editing: EditTarget?

    struct EditTarget: Identifiable {
        let id = UUID()
        var item: PackItem
        var isNew: Bool
    }

    var body: some View {
        NavigationStack {
            List {
                if store.items.isEmpty {
                    ContentUnavailableView("Henüz eşya yok",
                                           systemImage: "shippingbox",
                                           description: Text("Sağ üstteki + ile kamerayla ölçün ya da elle ekleyin."))
                }

                ForEach(store.items) { it in
                    Button {
                        editing = EditTarget(item: it, isNew: false)
                    } label: {
                        row(it)
                    }
                    .tint(.primary)
                }
                .onDelete { store.delete(at: $0) }

                Section {
                    NavigationLink {
                        PlanView(plan: .demo)
                    } label: {
                        Label("3B yerleştirme planı (demo)", systemImage: "cube.transparent")
                    }
                } footer: {
                    Text("Şimdilik algoritmanın örnek çıktısı gösterilir. Servis bağlanınca planınız buradan hesaplanacak.")
                }

                if !store.items.isEmpty {
                    Section {
                        HStack {
                            Text("Toplam")
                            Spacer()
                            Text("\(store.items.count) eşya · \(String(format: "%.0f", store.totalLitre)) L")
                                .monospacedDigit()
                        }
                        .font(.headline)
                    }
                }
            }
            .navigationTitle("Eşyalarım")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    ShareLink(item: store.h1ExportURL()) {
                        Label("H1 verisi", systemImage: "square.and.arrow.up")
                    }
                    .disabled(!store.items.contains { $0.source == .ar })
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showMeasure = true
                        } label: {
                            Label("Kamerayla ölç", systemImage: "camera.viewfinder")
                        }
                        Button {
                            editing = EditTarget(item: PackItem(source: .manual), isNew: true)
                        } label: {
                            Label("Elle ekle", systemImage: "keyboard")
                        }
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .fullScreenCover(isPresented: $showMeasure, onDismiss: openFormForMeasurement) {
                MeasureView(
                    onComplete: { dims in
                        pendingDims = dims
                        showMeasure = false
                    },
                    onCancel: { showMeasure = false }
                )
            }
            .sheet(item: $editing) { target in
                ItemFormView(item: target.item, isNew: target.isNew) { saved in
                    if target.isNew { store.add(saved) } else { store.update(saved) }
                }
            }
        }
    }

    /// Ölçüm ekranı kapanınca, ölçülen değerlerle formu aç.
    private func openFormForMeasurement() {
        guard let d = pendingDims else { return }
        pendingDims = nil
        let item = PackItem(en: round1(d.en), boy: round1(d.boy), yukseklik: round1(d.yukseklik), source: .ar)
        editing = EditTarget(item: item, isNew: true)
    }

    private func round1(_ v: Float) -> Double { (Double(v) * 10).rounded() / 10 }

    private func row(_ it: PackItem) -> some View {
        HStack(spacing: 12) {
            Image(systemName: it.source == .ar ? "camera.viewfinder" : "keyboard")
                .foregroundStyle(.secondary)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 4) {
                Text(it.name).font(.body.weight(.semibold))
                Text(String(format: "%.1f × %.1f × %.1f cm", it.en, it.boy, it.yukseklik))
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
                HStack(spacing: 6) {
                    if it.agirlik > 0 { tag(String(format: "%.1f kg", it.agirlik), "scalemass") }
                    if it.kirilgan { tag("Kırılgan", "wineglass") }
                    if it.dikDurmali { tag("Dik", "arrow.up.to.line") }
                    if it.oncelikli { tag("Öncelikli", "star.fill") }
                }
            }
        }
        .padding(.vertical, 2)
    }

    private func tag(_ text: String, _ icon: String) -> some View {
        Label(text, systemImage: icon)
            .font(.caption)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(.quaternary, in: Capsule())
    }
}
