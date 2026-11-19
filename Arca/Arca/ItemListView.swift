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
    @State private var pendingSource: MeasureSource = .ar
    @State private var showPhotoMeasure = false
    @State private var editing: EditTarget?
    @AppStorage("serverAddress") private var serverAddress = ""
    @State private var showSettings = false
    @State private var planning = false
    @State private var planResult: PackPlan?
    @State private var showPlan = false
    @State private var errorMessage: String?

    struct EditTarget: Identifiable {
        let id = UUID()
        var item: PackItem
        var isNew: Bool
    }

    var body: some View {
        NavigationStack {
            List {
                if store.items.isEmpty {
                    ContentUnavailableView {
                        Label("Henüz eşya yok", systemImage: "shippingbox")
                    } description: {
                        Text("Sağ üstteki + ile kamerayla ölçün ya da elle ekleyin.")
                    } actions: {
                        Button("Örnek eşyaları ekle") { store.addDemoItems() }
                            .buttonStyle(.borderedProminent)
                    }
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
                    Button {
                        Task { await makePlan() }
                    } label: {
                        HStack {
                            Image(systemName: "shippingbox.and.arrow.backward.fill")
                            Text("Yerleştirme planı oluştur").fontWeight(.semibold)
                            Spacer()
                            if planning { ProgressView() }
                        }
                    }
                    .disabled(store.items.isEmpty || planning)

                    NavigationLink {
                        PlanView(plan: .demo)
                    } label: {
                        Label("Örnek plan (demo)", systemImage: "cube.transparent")
                    }
                } footer: {
                    Text("Bagaj: \(SettingsView.selectedTrunk().name). Değiştirmek ve servis adresini girmek için sağ üstteki ⚙︎.")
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
                    .disabled(!store.items.contains { $0.source.isMeasured })
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showMeasure = true
                        } label: {
                            Label("Kamerayla ölç", systemImage: "camera.viewfinder")
                        }
                        Button {
                            showPhotoMeasure = true
                        } label: {
                            Label("Fotoğraftan ölç (A4 kâğıdı)", systemImage: "doc.viewfinder")
                        }
                        Button {
                            editing = EditTarget(item: PackItem(source: .manual), isNew: true)
                        } label: {
                            Label("Elle ekle", systemImage: "keyboard")
                        }
                        Divider()
                        Button {
                            store.addDemoItems()
                        } label: {
                            Label("Örnek eşyaları ekle (8 eşya)", systemImage: "suitcase.rolling")
                        }
                        if !store.items.isEmpty {
                            Button(role: .destructive) {
                                store.removeAll()
                            } label: {
                                Label("Tüm eşyaları sil", systemImage: "trash")
                            }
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
                        pendingSource = .ar
                        showMeasure = false
                    },
                    onCancel: { showMeasure = false }
                )
            }
            .fullScreenCover(isPresented: $showPhotoMeasure, onDismiss: openFormForMeasurement) {
                PhotoMeasureView { dims in
                    pendingDims = dims
                    pendingSource = .a4
                    showPhotoMeasure = false
                } onCancel: {
                    showPhotoMeasure = false
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .navigationDestination(isPresented: $showPlan) {
                if let p = planResult { PlanView(plan: p) }
            }
            .alert("Plan oluşturulamadı", isPresented: Binding(get: { errorMessage != nil },
                                                               set: { if !$0 { errorMessage = nil } })) {
                Button("Ayarlar") { showSettings = true }
                Button("Tamam", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
            .sheet(item: $editing) { target in
                ItemFormView(item: target.item, isNew: target.isNew) { saved in
                    if target.isNew { store.add(saved) } else { store.update(saved) }
                }
            }
        }
    }

    /// Eşyaları servise gönderir, planı açar.
    private func makePlan() async {
        guard let svc = PackService(address: serverAddress) else {
            errorMessage = "Önce Ayarlar'dan servis adresini girin (Mac'te run_server.sh ekrana yazar)."
            return
        }
        planning = true
        defer { planning = false }
        do {
            planResult = try await svc.pack(items: store.items, trunk: SettingsView.selectedTrunk())
            showPlan = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Ölçüm ekranı kapanınca, ölçülen değerlerle formu aç.
    private func openFormForMeasurement() {
        guard let d = pendingDims else { return }
        pendingDims = nil
        let item = PackItem(en: round1(d.en), boy: round1(d.boy), yukseklik: round1(d.yukseklik), source: pendingSource)
        editing = EditTarget(item: item, isNew: true)
    }

    private func round1(_ v: Float) -> Double { (Double(v) * 10).rounded() / 10 }

    private func row(_ it: PackItem) -> some View {
        HStack(spacing: 12) {
            Image(systemName: it.source == .ar ? "camera.viewfinder" : it.source == .a4 ? "doc.viewfinder" : "keyboard")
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
                    if it.yumusakMi { tag("Yumuşak", "bag") }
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
