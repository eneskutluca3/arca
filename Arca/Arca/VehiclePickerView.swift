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
    @State private var voteMessage: String?
    private let db = VehicleDatabase.shared
    private var userStore: UserVehicleStore { UserVehicleStore.shared }
    private var community: CommunityVehicleStore { CommunityVehicleStore.shared }
    @AppStorage("serverAddress") private var serverAddress = ""

    var body: some View {
        let results = db.search(query)
        let mine = userStore.search(query)
        let shared = community.search(query)
        // Herkesle paylaşılan araçlar doğrudan ana listeye, kendi markalarının altına karışır
        let all = (results + shared).sorted { $0.model.localizedCompare($1.model) == .orderedAscending }
        List {
            Group {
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
                        .tint(Brand.accent)
                    }
                }
            } header: {
                Text("Benim araçlarım")
            } footer: {
                Text(mine.isEmpty ? "Aracın listede yoksa ekle: bagaj ölçülerini gir ya da kamerayla ölç."
                                  : "Düzenlemek ya da silmek için sola kaydır.")
            }
            .listRowBackground(Brand.card)

            if let err = db.loadError {
                Section {
                    Label(err, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(Brand.warning)
                }
                .listRowBackground(Brand.card)
            }
            ForEach(Array(Set(all.map(\.marka))).sorted(), id: \.self) { marka in
                Section(marka) {
                    ForEach(all.filter { $0.marka == marka }) { v in
                        Button {
                            onSelect(v)
                            dismiss()
                        } label: {
                            row(v)
                        }
                        .foregroundStyle(.primary)
                        .swipeActions(edge: .trailing) {
                            if v.kaynakTuru == "topluluk" {
                                Button { Task { await vote(v, confirm: true) } } label: {
                                    Label("Doğru", systemImage: "checkmark.seal")
                                }
                                .tint(Brand.success)
                                Button { Task { await vote(v, confirm: false) } } label: {
                                    Label("Yanlış", systemImage: "exclamationmark.bubble")
                                }
                                .tint(.red)
                            }
                        }
                        .contextMenu {
                            if v.kaynakTuru == "topluluk" {
                                Button { Task { await vote(v, confirm: true) } } label: {
                                    Label("Benim aracım da bu, ölçüler doğru", systemImage: "checkmark.seal")
                                }
                                Button(role: .destructive) { Task { await vote(v, confirm: false) } } label: {
                                    Label("Bu ölçüler yanlış", systemImage: "exclamationmark.bubble")
                                }
                            }
                        }
                    }
                }
                .listRowBackground(Brand.card)
            }
            if all.isEmpty && mine.isEmpty && db.loadError == nil {
                Section {
                    VStack(spacing: 10) {
                        Text("\"\(query)\" bulunamadı").font(.headline)
                        Text("Aracını kendin ekleyebilirsin; bagaj ölçülerini girmen yeterli.")
                            .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        Button("Aracımı ekle") { showAdd = true }
                            .buttonStyle(.borderedProminent)
                            .tint(Brand.greenDeep)                       // ana eylem düğmeleri hep su yeşili
                            .foregroundStyle(Brand.onAction)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .listRowBackground(Brand.card)
            }
            }
            .listRowBackground(Brand.card)
        }
        .brandListBackground()
        .searchable(text: $query, prompt: "Marka, model ya da SUV, sedan…")
        .navigationTitle("Aracını seç")
        .navigationBarTitleDisplayMode(.inline)
        .task { await community.refresh(address: serverAddress) }
        .refreshable { await community.refresh(address: serverAddress) }
        .sheet(isPresented: $showAdd) {
            AddVehicleView { v in
                onSelect(v)          // yeni eklenen araç hemen seçilir
                dismiss()
            }
        }
        .alert("Topluluk aracı", isPresented: Binding(get: { voteMessage != nil }, set: { if !$0 { voteMessage = nil } })) {
            Button("Tamam", role: .cancel) {}
        } message: {
            Text(voteMessage ?? "")
        }
        .sheet(item: $editingVehicle) { v in
            AddVehicleView(editing: v) { saved in
                if saved.id == selectedId { onSelect(saved) }
            }
        }
    }

    /// Topluluk aracına onay ya da "ölçü yanlış" bildirimi
    private func vote(_ v: Vehicle, confirm: Bool) async {
        guard let svc = PackService(address: serverAddress) else {
            voteMessage = "Sunucu adresi girilmemiş (Ayarlar)."
            return
        }
        do {
            let dto = try await svc.vote(vehicleId: v.id, confirm: confirm)
            community.apply(dto)
            if confirm {
                voteMessage = dto.durum == "dogrulandi"
                    ? "Teşekkürler! \(v.ad) artık \"Doğrulandı\"."
                    : "Teşekkürler, onayın kaydedildi."
            } else {
                await community.refresh(address: serverAddress)
                voteMessage = "Teşekkürler, bildirimin kaydedildi. Yeterince kişi bildirirse araç listeden kaldırılır."
            }
        } catch {
            voteMessage = error.localizedDescription
        }
    }

    private func badge(_ text: String, _ color: Color = .secondary) -> some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 6).padding(.vertical, 1)
            .background(color.opacity(0.12), in: Capsule())
    }

    private func row(_ v: Vehicle) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(v.isUserAdded ? v.ad : v.model).font(.body.weight(.medium))
                    if v.isUserAdded {
                        badge("Benim", Brand.accent)
                        if userStore.isShared(v.id) { badge("Paylaşıldı", Brand.success) }
                    } else if v.kaynakTuru == "topluluk" {
                        if community.isVerified(v.id) {
                            badge("Doğrulandı", Brand.success)
                        } else {
                            badge("Doğrulanmadı", Brand.warning)
                        }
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
