//
//  ItemFormView.swift
//  Arca
//
//  Eşya ekleme / düzenleme formu. AR ölçümünden gelen değerler hazır doldurulur;
//  AR kullanılamazsa tüm ölçüler elle girilir (yedek yöntem).
//

import SwiftUI

struct ItemFormView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var item: PackItem
    private let isNew: Bool
    private let onSave: (PackItem) -> Void

    init(item: PackItem, isNew: Bool, onSave: @escaping (PackItem) -> Void) {
        _item = State(initialValue: item)
        self.isNew = isNew
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Group {
                Section("Eşya") {
                    TextField("Ad (ör. Büyük bavul)", text: $item.name)
                }
                .listRowBackground(Brand.card)

                Section {
                    numberRow("En", value: $item.en)
                    numberRow("Boy", value: $item.boy)
                    numberRow("Yükseklik", value: $item.yukseklik)
                } header: {
                    Text("Ölçüler (cm)")
                } footer: {
                    switch item.source {
                    case .ar: Text("Kamerayla ölçüldü. Gerekirse düzeltebilirsiniz.")
                    case .a4: Text("A4 kâğıdıyla fotoğraftan ölçüldü. Gerekirse düzeltebilirsiniz.")
                    case .manual: Text("Elle girildi.")
                    }
                }
                .listRowBackground(Brand.card)

                Section("Özellikler") {
                    numberRow("Ağırlık (kg)", value: $item.agirlik)
                    Toggle("Kırılgan", isOn: $item.kirilgan)
                    if item.kirilgan || PackService.looksFragile(item.name) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Üstüne konabilir").font(.subheadline)
                            Picker("Üstüne konabilir", selection: $item.ustYukEtkin) {
                                ForEach(TopLoad.allCases) { Text($0.title).tag($0) }
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                            Text(item.ustYukEtkin.explanation
                                 + (item.kirilgan ? "" : " (Adından kırılgan sayıldı.)"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                    }
                    Toggle("Dik durmalı (yatırılamaz)", isOn: $item.dikDurmali)
                    Toggle("Yumuşak (çanta vb. - üstüne kutu konmaz)", isOn: $item.yumusakMi)
                    VStack(alignment: .leading, spacing: 2) {
                        Toggle("Şekil alabilir (poşet, yorgan, mont…)", isOn: $item.sekilAlirEtkin)
                        Text("Önce sert eşyalar sığdırılır; bu eşya kalan boşluğa yassılaşarak ya da uzayarak girer, hiçbir zaman bir bavulun yerini almaz.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Toggle("Mutlaka bagaja (öncelikli)", isOn: $item.oncelikli)
                    VStack(alignment: .leading, spacing: 2) {
                        Toggle("Kapağa yakın (kolay ulaşılsın)", isOn: $item.erisimli)
                        Text("Yolda lazım olacak çanta için: önüne ve üstüne eşya konmaz, kapağı açınca hemen alınır.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .listRowBackground(Brand.card)

                if item.source.isMeasured {
                    Section {
                        optionalRow("Gerçek en", value: $item.gercekEn)
                        optionalRow("Gerçek boy", value: $item.gercekBoy)
                        optionalRow("Gerçek yükseklik", value: $item.gercekYukseklik)
                    } header: {
                        Text("H1 testi · şerit metre ölçüsü")
                    } footer: {
                        Text("İsteğe bağlı. Doldurursanız ölçüm hatası H1 tablosuna otomatik yazılır.")
                    }
                    .listRowBackground(Brand.card)
                }
                }
                .listRowBackground(Brand.card)
            }
            .brandListBackground()
            .klavyeKapatilabilir()
            .toggleStyle(SwitchToggleStyle(tint: Brand.greenDeep))
            .navigationTitle(isNew ? "Yeni eşya" : "Eşyayı düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Vazgeç") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        item.name = item.name.trimmingCharacters(in: .whitespaces)
                        onSave(item)
                        dismiss()
                    }
                    .disabled(!isValid)
                }
            }
        }
    }

    private var isValid: Bool {
        !item.name.trimmingCharacters(in: .whitespaces).isEmpty
            && item.en > 0 && item.boy > 0 && item.yukseklik > 0 && item.agirlik >= 0
    }

    private func numberRow(_ title: String, value: Binding<Double>) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", value: value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 120)
        }
    }

    private func optionalRow(_ title: String, value: Binding<Double?>) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("-", value: value, format: .number)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 120)
        }
    }
}
