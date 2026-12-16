//
//  PhotoMeasureView.swift
//  Arca
//
//  A4 referanslı fotoğrafla eşya ölçümü (LiDAR / AR gerektirmeyen yedek yöntem).
//
//  Akış:  1) A4 kâğıdını kutunun ÜST yüzüne koy, fotoğrafla → kâğıdın 4 köşesi → yüzün 4 köşesi  (en × boy)
//         2) Kâğıdı ÖN (ya da yan) yüze daya, fotoğrafla → aynı işaretleme                       (yükseklik)
//            (2. adım atlanabilir; yükseklik formda elle girilir.)
//  Köşeler parmakla eklenir, sürüklenerek düzeltilir; sürüklerken büyüteç çıkar.
//

import SwiftUI
import PhotosUI
import ImageIO
import UIKit

/// Fotoğraf + kamera bilgisi (EXIF odak uzaklığı)
struct MeasurePhoto {
    let image: UIImage
    let camera: A4Measure.Camera?

    var size: SIMD2<Double> { SIMD2(Double(image.size.width), Double(image.size.height)) }

    static func from(data: Data) -> MeasurePhoto? {
        guard let img = UIImage(data: data) else { return nil }
        var cam: A4Measure.Camera?
        if let src = CGImageSourceCreateWithData(data as CFData, nil),
           let props = CGImageSourceCopyPropertiesAtIndex(src, 0, nil) as? [CFString: Any],
           let exif = props[kCGImagePropertyExifDictionary] as? [CFString: Any],
           let f35 = (exif[kCGImagePropertyExifFocalLenIn35mmFilm] as? NSNumber)?.doubleValue, f35 > 0 {
            cam = .fromEXIF(focal35mm: f35, imageSize: SIMD2(Double(img.size.width), Double(img.size.height)))
        }
        return MeasurePhoto(image: img, camera: cam)
    }

    static func from(image: UIImage, metadata: [String: Any]?) -> MeasurePhoto {
        var cam: A4Measure.Camera?
        if let exif = metadata?[kCGImagePropertyExifDictionary as String] as? [String: Any],
           let f35 = (exif[kCGImagePropertyExifFocalLenIn35mmFilm as String] as? NSNumber)?.doubleValue, f35 > 0 {
            cam = .fromEXIF(focal35mm: f35, imageSize: SIMD2(Double(image.size.width), Double(image.size.height)))
        }
        return MeasurePhoto(image: image, camera: cam)
    }
}

struct PhotoMeasureView: View {
    let onComplete: (BoxDimensions) -> Void
    let onCancel: () -> Void

    enum Face: Int { case top = 0, side = 1 }

    @State private var face: Face = .top
    @State private var photo: MeasurePhoto?
    @State private var paperPts: [CGPoint] = []
    @State private var facePts: [CGPoint] = []
    @State private var flip = false
    @State private var topSides: (a: Double, b: Double)?
    @State private var showCamera = false
    @State private var pickerItem: PhotosPickerItem?

    private var stage: String {
        if photo == nil { return "photo" }
        if paperPts.count < 4 { return "paper" }
        if facePts.count < 4 { return "face" }
        return "result"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                instruction
                if let photo {
                    PointCanvas(image: photo.image, fixed: paperPts.count == 4 ? paperPts : [],
                                points: paperPts.count < 4 ? $paperPts : $facePts,
                                color: paperPts.count < 4 ? .yellow : .cyan)
                } else {
                    photoButtons
                    Spacer()
                }
                if photo != nil { controls }
            }
            .padding()
            .navigationTitle(face == .top ? "1/2 · Üst yüz" : "2/2 · Ön yüz")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Vazgeç", action: onCancel) }
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker { img, meta in
                    setPhoto(.from(image: img, metadata: meta))
                }
                .ignoresSafeArea()
            }
            .onChange(of: pickerItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self), let p = MeasurePhoto.from(data: data) {
                        setPhoto(p)
                    }
                    pickerItem = nil
                }
            }
        }
    }

    // MARK: - Parçalar

    private var instruction: some View {
        let text: String
        switch stage {
        case "photo":
            text = face == .top
                ? "A4 kâğıdını kutunun ÜST yüzüne düz koyun. Kâğıdın ve yüzün 4 köşesi görünecek şekilde fotoğraf çekin."
                : "Şimdi A4 kâğıdını kutunun ÖN (ya da yan) yüzüne dayayın ve fotoğraf çekin."
        case "paper": text = "Kâğıdın 4 KÖŞESİNE dokunun (\(paperPts.count)/4). Noktaları sürükleyerek düzeltebilirsiniz."
        case "face": text = "Şimdi kutu yüzünün 4 KÖŞESİNE dokunun (\(facePts.count)/4)."
        default: text = "Köşeleri kontrol edin; gerekirse sürükleyin."
        }
        return Text(text)
            .font(.callout)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10))
    }

    private var photoButtons: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.viewfinder").font(.system(size: 54)).foregroundStyle(.secondary)
                .padding(.top, 30)
            Button {
                showCamera = true
            } label: {
                Label("Fotoğraf çek", systemImage: "camera.fill").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(Brand.greenDeep)                       // ana eylem düğmeleri hep su yeşili
            .foregroundStyle(Brand.onAction)
            PhotosPicker(selection: $pickerItem, matching: .images) {
                Label("Galeriden seç", systemImage: "photo.on.rectangle").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            if face == .side, let t = topSides {
                Button("Yüksekliği elle gireceğim") {
                    onComplete(A4Measure.box(top: t, side: nil))
                }
                .padding(.top, 8)
            }
            Text("İpucu: Mümkün olduğunca karşıdan çekin; kâğıt buruşuk olmasın. Ölçülen yüz ile kâğıt aynı düzlemde olmalı.")
                .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
    }

    @ViewBuilder private var controls: some View {
        if let photo, let r = currentResult(photo) {
            VStack(spacing: 6) {
                Text(String(format: "%.1f × %.1f cm", locale: .tr, max(r.sides.a, r.sides.b), min(r.sides.a, r.sides.b)))
                    .font(.title2.monospacedDigit().bold())
                if let err = r.aspectError, err > 0.10 {
                    Label(String(format: "Kâğıt oranı A4'ten %%%.0f sapıyor - kâğıt köşelerini kontrol edin.", err * 100),
                          systemImage: "exclamationmark.triangle")
                        .font(.caption).foregroundStyle(Brand.warning)
                }
                if photo.camera == nil {
                    Text("Fotoğrafta kamera bilgisi yok; kâğıt yönü tahmin edildi. Sonuç tuhafsa 'Kâğıt yönünü çevir'.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        } else if stage == "result" {
            Label("Köşeler bir dörtgen oluşturmuyor; noktaları düzeltin.", systemImage: "exclamationmark.triangle")
                .font(.caption).foregroundStyle(Brand.warning)
        }
        HStack {
            Button("Geri al") {
                if !facePts.isEmpty { facePts.removeLast() } else if !paperPts.isEmpty { paperPts.removeLast() }
            }
            .buttonStyle(.bordered)
            Button("Yeni fotoğraf") { resetFace() }
                .buttonStyle(.bordered)
            if paperPts.count == 4 {
                Button { flip.toggle() } label: { Image(systemName: "rotate.right") }
                    .buttonStyle(.bordered)
                    .accessibilityLabel("Kâğıt yönünü çevir")
            }
            Spacer()
            if let photo, let r = currentResult(photo) {
                Button(face == .top ? "İleri" : "Bitti") { advance(with: r.sides) }
                    .buttonStyle(.borderedProminent)
                    .tint(Brand.greenDeep)                       // ana eylem düğmeleri hep su yeşili
                    .foregroundStyle(Brand.onAction)
            }
        }
    }

    // MARK: - Mantık

    private func setPhoto(_ p: MeasurePhoto) {
        photo = p
        paperPts = []
        facePts = []
        flip = false
    }

    private func resetFace() {
        photo = nil
        paperPts = []
        facePts = []
        flip = false
    }

    private func currentResult(_ photo: MeasurePhoto) -> (sides: (a: Double, b: Double), aspectError: Double?)? {
        guard paperPts.count == 4, facePts.count == 4 else { return nil }
        let paper = paperPts.map { SIMD2(Double($0.x), Double($0.y)) }
        let faceQ = facePts.map { SIMD2(Double($0.x), Double($0.y)) }
        guard let H = A4Measure.paperHomography(paper, flip: flip, camera: photo.camera),
              let s = A4Measure.faceSides(H, faceQ) else { return nil }
        var err: Double?
        if let cam = photo.camera, let asp = A4Measure.paperAspect(paper, camera: cam) {
            err = A4Measure.aspectError(asp)
        }
        return (s, err)
    }

    private func advance(with sides: (a: Double, b: Double)) {
        if face == .top {
            topSides = sides
            face = .side
            resetFace()
        } else if let t = topSides {
            onComplete(A4Measure.box(top: t, side: sides))
        }
    }
}

/// Fotoğraf üstünde nokta ekleme / sürükleme (görüntü koordinatlarında saklanır) + büyüteç
struct PointCanvas: View {
    let image: UIImage
    let fixed: [CGPoint]
    @Binding var points: [CGPoint]
    let color: Color

    @State private var loupe: CGPoint?   // görünüm koordinatı

    var body: some View {
        GeometryReader { geo in
            let fit = Self.fitRect(image.size, in: geo.size)
            let toView = { (p: CGPoint) in CGPoint(x: fit.minX + p.x / image.size.width * fit.width,
                                                   y: fit.minY + p.y / image.size.height * fit.height) }
            let toImage = { (v: CGPoint) in
                CGPoint(x: min(max((v.x - fit.minX) / fit.width, 0), 1) * image.size.width,
                        y: min(max((v.y - fit.minY) / fit.height, 0), 1) * image.size.height) }

            ZStack(alignment: .topLeading) {
                Image(uiImage: image)
                    .resizable()
                    .frame(width: fit.width, height: fit.height)
                    .offset(x: fit.minX, y: fit.minY)

                polygon(fixed.map(toView), color: .yellow)
                polygon(points.map(toView), color: color)

                ForEach(points.indices, id: \.self) { i in
                    Circle()
                        .strokeBorder(color, lineWidth: 2)
                        .background(Circle().fill(color.opacity(0.25)))
                        .frame(width: 26, height: 26)
                        .position(toView(points[i]))
                        .gesture(DragGesture(minimumDistance: 0, coordinateSpace: .named("canvas"))
                            .onChanged { v in
                                points[i] = toImage(v.location)
                                loupe = v.location
                            }
                            .onEnded { _ in loupe = nil })
                }

                if let l = loupe {
                    magnifier(at: l, fit: fit)
                        .position(x: l.x < geo.size.width / 2 ? geo.size.width - 70 : 70, y: 70)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            .coordinateSpace(.named("canvas"))
            .onTapGesture(coordinateSpace: .named("canvas")) { loc in
                guard points.count < 4, fit.contains(loc) else { return }
                points.append(toImage(loc))
                if points.count == 4 { Haptics.success() } else { Haptics.point() }
            }
        }
    }

    private func polygon(_ pts: [CGPoint], color: Color) -> some View {
        Path { p in
            guard pts.count > 1 else { return }
            p.move(to: pts[0])
            pts.dropFirst().forEach { p.addLine(to: $0) }
            if pts.count == 4 { p.closeSubpath() }
        }
        .stroke(color, style: StrokeStyle(lineWidth: 2, dash: pts.count == 4 ? [] : [6, 4]))
    }

    /// Parmağın altındaki bölgeyi 3 kat büyütür (hassas köşe işaretleme için)
    private func magnifier(at l: CGPoint, fit: CGRect) -> some View {
        let zoom: CGFloat = 3, r: CGFloat = 60
        return ZStack(alignment: .topLeading) {
            Image(uiImage: image)
                .resizable()
                .frame(width: fit.width * zoom, height: fit.height * zoom)
                .offset(x: -(l.x - fit.minX) * zoom + r, y: -(l.y - fit.minY) * zoom + r)
        }
        .frame(width: 2 * r, height: 2 * r, alignment: .topLeading)
        .clipShape(Circle())
        .overlay(Circle().stroke(.white, lineWidth: 3))
        .overlay(Image(systemName: "plus").foregroundStyle(.red))
        .shadow(radius: 4)
    }

    static func fitRect(_ img: CGSize, in box: CGSize) -> CGRect {
        guard img.width > 0, img.height > 0 else { return .zero }
        let s = min(box.width / img.width, box.height / img.height)
        let w = img.width * s, h = img.height * s
        return CGRect(x: (box.width - w) / 2, y: (box.height - h) / 2, width: w, height: h)
    }
}

/// Kamera ile fotoğraf çekme (UIImagePickerController). Kamera yoksa (simülatör) galeri açılır.
struct CameraPicker: UIViewControllerRepresentable {
    let onImage: (UIImage, [String: Any]?) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let p = UIImagePickerController()
        p.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        p.delegate = context.coordinator
        return p
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    @MainActor
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }

        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage {
                parent.onImage(img, info[.mediaMetadata] as? [String: Any])
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
