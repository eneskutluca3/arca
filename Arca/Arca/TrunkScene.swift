//
//  TrunkScene.swift
//  Arca
//
//  3B bagaj sahnesi: gerçekçi bagaj (halı taban, duvarlar, arka koltuk, eşik, davlumbaz kaplamaları),
//  türüne göre çizilen eşyalar (bavul, koli, çanta), hedef "hayaleti" ve yükleme animasyonu.
//
//  Animasyon gerçek yükleme hareketini gösterir: eşya kaldırılır, ağızdan düz itilir, yerine bırakılır.
//  Algoritmadaki "yükleme sırası" kuralı bu yolun hep açık olmasını garanti eder.
//

import SceneKit
import UIKit

enum ItemKind {
    case suitcase, box, backpack, laptopBag, duffel, plasticBag, bag, generic

    /// Kumaş/yumuşak gövdeli türler (köşeleri yuvarlak çizilir)
    var isSoft: Bool { [.backpack, .laptopBag, .duffel, .plasticBag, .bag].contains(self) }

    static func from(name: String) -> ItemKind {
        let n = name.lowercased(with: Locale(identifier: "tr_TR"))
        if n.contains("bavul") || n.contains("valiz") { return .suitcase }
        if n.contains("koli") || n.contains("kutu") || n.contains("kasa") || n.contains("su (") { return .box }
        if n.contains("sırt") { return .backpack }
        if n.contains("laptop") || n.contains("bilgisayar") { return .laptopBag }
        if n.contains("spor") || n.contains("seyahat") || n.contains("duffel") { return .duffel }
        if n.contains("poşet") || n.contains("torba") { return .plasticBag }
        if n.contains("çanta") || n.contains("yorgan") || n.contains("bez") { return .bag }
        return .generic
    }
}

enum TrunkSceneBuilder {

    /// Uyumlu, yumuşak tonlar (açık arka planda net görünür)
    static let palette: [UIColor] = [
        UIColor(red: 0.36, green: 0.55, blue: 0.94, alpha: 1),   // mavi
        UIColor(red: 0.95, green: 0.62, blue: 0.33, alpha: 1),   // turuncu
        UIColor(red: 0.38, green: 0.76, blue: 0.62, alpha: 1),   // nane
        UIColor(red: 0.66, green: 0.50, blue: 0.90, alpha: 1),   // mor
        UIColor(red: 0.94, green: 0.47, blue: 0.54, alpha: 1),   // pembe
        UIColor(red: 0.33, green: 0.72, blue: 0.82, alpha: 1),   // camgöbeği
        UIColor(red: 0.90, green: 0.76, blue: 0.30, alpha: 1),   // sarı
        UIColor(red: 0.52, green: 0.60, blue: 0.70, alpha: 1),   // arduvaz
        UIColor(red: 0.52, green: 0.74, blue: 0.40, alpha: 1),   // yeşil
        UIColor(red: 0.85, green: 0.55, blue: 0.75, alpha: 1),   // eflatun
    ]

    /// Rengi koyulaştır (f = 0…1: koyulaştırma oranı) — kenar çizgileri için
    static func shade(_ c: UIColor, _ f: CGFloat) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        c.getRed(&r, green: &g, blue: &b, alpha: &a)
        return UIColor(red: r * (1 - f), green: g * (1 - f), blue: b * (1 - f), alpha: 1)
    }

    /// Plan noktası (cm) → SceneKit (m)
    static func v(_ x: Double, _ y: Double, _ z: Double) -> SCNVector3 {
        SCNVector3(Float(x / 100), Float(z / 100), Float(y / 100))
    }

    static func center(_ b: PlannedBox) -> SCNVector3 {
        v(b.x + b.dx / 2, b.y + b.dy / 2, b.z + b.dz / 2)
    }

    private static func material(_ color: UIColor, roughness: Double = 0.6, metalness: Double = 0,
                                 transparency: CGFloat = 1) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = color
        m.roughness.contents = NSNumber(value: roughness)
        m.metalness.contents = NSNumber(value: metalness)
        m.transparency = transparency
        if transparency < 1 { m.isDoubleSided = true }
        return m
    }

    private static func box(_ w: Double, _ h: Double, _ l: Double, chamfer: Double = 0,
                            _ m: SCNMaterial) -> SCNNode {
        // w, h, l metre; SCNBox: width = x, height = y, length = z
        let g = SCNBox(width: w, height: h, length: l, chamferRadius: chamfer)
        g.materials = [m]
        return SCNNode(geometry: g)
    }

    // MARK: - Sahne
    //
    // Tasarım (30.11): açık renkli, sade "ürün görseli" görünümü. Bagaj "kesit" olarak gösterilir — yan
    // duvar levhası YOK (içeriyi kapatıyordu); sınır ince kenar çizgileri ve tabandaki yan şeritlerle belli
    // olur. Koltuk sırtı tabana yapışık ve DİK: bagajla koltuk arasında boşluk görünmez. Eşyaların kenarları
    // koyu ince çizgiyle çizilir (teknik çizim gibi net). Tabanda 10 cm'lik ızgara ölçek verir. Işık: ortam + anahtar (gölgeli) + dolgu ışığı ve
    // yansımalar için yumuşak bir ortam görüntüsü (fiziksel tabanlı malzemeler daha gerçekçi görünür).

    static func makeScene(_ plan: PackPlan) -> (SCNScene, SCNNode) {
        let scene = SCNScene()
        let root = scene.rootNode
        let t = plan.trunk
        let W: Double = t.W / 100
        let D: Double = t.D / 100
        let H: Double = t.H / 100
        let (w, h, d) = (Float(W), Float(H), Float(D))

        scene.lightingEnvironment.contents = environmentImage()
        scene.lightingEnvironment.intensity = 1.0

        // MARK: Bagaj "vitrini" (2.12): koyu kumaş dokulu tepsi, alçak kenarlar, metal eşik, çok hafif cam hacim,
        // ince vurgu çizgileri ve ölçü etiketleri. Sahne bir ürün fotoğrafı gibi: açık arka plan, yumuşak gölge.
        let accent = UIColor(red: 0.22, green: 0.50, blue: 0.96, alpha: 1)

        // Halı taban: üst yüzü y = 0
        let floorT: Double = 0.04
        let carpet = SCNMaterial()
        carpet.lightingModel = .physicallyBased
        carpet.diffuse.contents = UIColor(red: 0.20, green: 0.21, blue: 0.235, alpha: 1)
        carpet.diffuse.wrapS = .repeat
        carpet.diffuse.wrapT = .repeat
        carpet.diffuse.mipFilter = .linear
        carpet.diffuse.contentsTransform = SCNMatrix4MakeScale(Float(W * 5), Float(D * 5), 1)
        carpet.roughness.contents = NSNumber(value: 1.0)
        let floor = box(W + 0.06, floorT, D + 0.06, chamfer: 0.016, carpet)
        floor.position = SCNVector3(w / 2, Float(-floorT / 2), d / 2)
        root.addChildNode(floor)

        // Ölçek ızgarası (10 cm): koyu halı üzerinde çok silik açık çizgiler
        let gridMat = SCNMaterial()
        gridMat.lightingModel = .constant
        gridMat.diffuse.contents = UIColor(white: 1, alpha: 0.07)
        gridMat.writesToDepthBuffer = false
        var gx: Double = 0.1
        while gx < W - 0.01 {
            let line = box(0.002, 0.001, D, gridMat)
            line.position = SCNVector3(Float(gx), 0.001, d / 2)
            line.castsShadow = false
            root.addChildNode(line)
            gx += 0.1
        }
        var gz: Double = 0.1
        while gz < D - 0.01 {
            let line = box(W, 0.001, 0.002, gridMat)
            line.position = SCNVector3(w / 2, 0.001, Float(gz))
            line.castsShadow = false
            root.addChildNode(line)
            gz += 0.1
        }

        // Alçak yan kenarlar (tepsi gibi) ve ağızda fırçalanmış metal eşik
        let trim: SCNMaterial = material(UIColor(red: 0.27, green: 0.28, blue: 0.31, alpha: 1), roughness: 0.55)
        let rimH: Double = 0.035
        for x in [Double(-0.015), W + 0.015] {
            let rim = box(0.03, rimH, D + 0.06, chamfer: 0.012, trim)
            rim.position = SCNVector3(Float(x), Float(rimH / 2), d / 2)
            root.addChildNode(rim)
        }
        let metal: SCNMaterial = material(UIColor(white: 0.80, alpha: 1), roughness: 0.28, metalness: 0.9)
        let sill = box(W + 0.06, 0.014, 0.05, chamfer: 0.006, metal)
        sill.position = SCNVector3(w / 2, 0.007, Float(D + 0.03))
        root.addChildNode(sill)

        // Arka duvar ve bagajın üstü, kasa tipine göre (3.12): her araçta bagaj aynı kapanmıyor.
        //   sedan (lid)   → koltuk görünmez: halı kaplı ara duvar + kapalı bagaj kapağı
        //   raf (shelf)   → koltuk sırtı raf hizasında, başlıklar rafın üstünde; ince bagaj rafı
        //   station (cover) → sarmal bagaj örtüsü (kaset + örtü)
        //   açık (open)   → raf yok, yükseklik ağza kadar: koltuk sırtı bagajdan alçak, üstü kabine açık
        let top: String = t.top ?? "shelf"
        switch top {
        case "lid":
            root.addChildNode(bulkhead(width: W, height: H))
        case "open":
            root.addChildNode(seatBack(width: W, seatHeight: min(H * 1.06, 0.64)))
        default:
            root.addChildNode(seatBack(width: W, seatHeight: H * 1.06))
        }
        if let lid = trunkTop(top, W: W, D: D, H: H) { root.addChildNode(lid) }

        // Bagaj hacmi: yanlarda neredeyse görünmez cam + vurgu renginde ince çerçeve ve köşe noktaları
        let glass = SCNMaterial()
        glass.lightingModel = .constant
        glass.diffuse.contents = accent.withAlphaComponent(0.045)
        glass.isDoubleSided = true
        glass.writesToDepthBuffer = false
        for x in [Double(0), W] {
            let pane = box(0.001, H, D, glass)
            pane.position = SCNVector3(Float(x), h / 2, d / 2)
            pane.castsShadow = false
            pane.renderingOrder = 5
            root.addChildNode(pane)
        }
        let edgeMat = SCNMaterial()
        edgeMat.lightingModel = .constant
        edgeMat.diffuse.contents = accent.withAlphaComponent(0.55)
        edgeMat.writesToDepthBuffer = false
        func rod(_ a: SCNVector3, _ b: SCNVector3) {
            let dx: Float = b.x - a.x
            let dy: Float = b.y - a.y
            let dz: Float = b.z - a.z
            let len: Double = Double(sqrt(dx * dx + dy * dy + dz * dz))
            let r: Double = 0.003
            let n = box(abs(dx) > 0 ? len : r, abs(dy) > 0 ? len : r, abs(dz) > 0 ? len : r, edgeMat)
            n.position = SCNVector3((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2)
            n.castsShadow = false
            n.renderingOrder = 6
            root.addChildNode(n)
        }
        rod(SCNVector3(0, h, 0), SCNVector3(w, h, 0))
        rod(SCNVector3(0, h, d), SCNVector3(w, h, d))
        rod(SCNVector3(0, h, 0), SCNVector3(0, h, d))
        rod(SCNVector3(w, h, 0), SCNVector3(w, h, d))
        rod(SCNVector3(0, 0, d), SCNVector3(0, h, d))
        rod(SCNVector3(w, 0, d), SCNVector3(w, h, d))
        let dotGeo = SCNSphere(radius: 0.007)
        dotGeo.materials = [edgeMat]
        for (x, z) in [(Float(0), Float(0)), (w, Float(0)), (Float(0), d), (w, d)] {
            let dot = SCNNode(geometry: dotGeo)
            dot.position = SCNVector3(x, h, z)
            dot.castsShadow = false
            dot.renderingOrder = 6
            root.addChildNode(dot)
        }

        // Ölçü etiketleri: genişlik (ağız önünde), derinlik (sağ yanda), yükseklik (sağ arka köşede)
        root.addChildNode(dimensionLabel(String(format: "%.0f cm", t.W), at: SCNVector3(w / 2, 0.02, d + 0.13)))
        root.addChildNode(dimensionLabel(String(format: "%.0f cm", t.D), at: SCNVector3(w + 0.13, 0.02, d / 2)))
        root.addChildNode(dimensionLabel(String(format: "%.0f cm", t.H), at: SCNVector3(-0.06, h / 2, d + 0.02)))

        // Davlumbaz kaplamaları (yuvarlatılmış)
        for o in t.obstacles {
            let r: Double = min(o.dx, o.dz) / 100 * 0.45
            let n = box(o.dx / 100, o.dz / 100, o.dy / 100, chamfer: r, trim)
            n.position = v(o.x + o.dx / 2, o.y + o.dy / 2, o.z + o.dz / 2)
            root.addChildNode(n)
        }

        // Eşyalar + her eşyanın hedef "hayaleti" (nereye gideceğini önceden gösteren saydam kutu)
        for b in plan.boxes {
            let color = palette[(b.step - 1) % palette.count]
            let n = itemNode(b, color: color)
            n.name = "item-\(b.step)"
            n.position = center(b)
            n.isHidden = true
            root.addChildNode(n)

            let gm = SCNMaterial()
            gm.lightingModel = .constant
            gm.diffuse.contents = color.withAlphaComponent(0.25)
            gm.isDoubleSided = true
            gm.writesToDepthBuffer = false
            let ghost = box(b.dx / 100 - 0.004, b.dz / 100 - 0.004, b.dy / 100 - 0.004, chamfer: 0.004, gm)
            ghost.name = "ghost-\(b.step)"
            ghost.position = center(b)
            ghost.castsShadow = false
            ghost.isHidden = true
            ghost.renderingOrder = 10
            root.addChildNode(ghost)
        }

        // Zemin: tepsinin altında yumuşak temas gölgesi + ışığın düşürdüğü gölge (yalnız gölgeyi çizen düzlem)
        let contact = SCNPlane(width: W + 0.9, height: D + 0.9)
        let cm = SCNMaterial()
        cm.lightingModel = .constant
        cm.diffuse.contents = contactShadowImage()
        cm.writesToDepthBuffer = false
        contact.materials = [cm]
        let contactNode = SCNNode(geometry: contact)
        contactNode.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        contactNode.position = SCNVector3(w / 2, Float(-floorT - 0.002), d / 2)
        contactNode.castsShadow = false
        root.addChildNode(contactNode)

        let ground = SCNPlane(width: 8, height: 8)
        let gmat = SCNMaterial()
        gmat.lightingModel = .shadowOnly
        ground.materials = [gmat]
        let groundNode = SCNNode(geometry: ground)
        groundNode.eulerAngles = SCNVector3(-Float.pi / 2, 0, 0)
        groundNode.position = SCNVector3(w / 2, Float(-floorT - 0.001), d / 2)
        root.addChildNode(groundNode)

        // Işıklar
        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 520
        ambient.light?.color = UIColor(red: 0.96, green: 0.97, blue: 1.0, alpha: 1)
        root.addChildNode(ambient)

        let key = SCNNode()
        key.light = SCNLight()
        key.light?.type = .directional
        key.light?.intensity = 950
        key.light?.castsShadow = true
        // Not: çok örnekli yumuşak gölge (shadowSampleCount 16) yüzeylerde karıncalı desen bırakıyordu →
        // tek örnek + büyük gölge haritası (keskin ama temiz); yumuşaklığı tabandaki temas gölgesi veriyor.
        key.light?.shadowMode = .forward
        key.light?.shadowSampleCount = 1
        key.light?.shadowRadius = 2
        key.light?.shadowMapSize = CGSize(width: 2048, height: 2048)
        key.light?.orthographicScale = 1.6
        key.light?.shadowColor = UIColor(white: 0, alpha: 0.28)
        key.eulerAngles = SCNVector3(-1.05, 0.45, 0)
        root.addChildNode(key)

        let fill = SCNNode()
        fill.light = SCNLight()
        fill.light?.type = .directional
        fill.light?.intensity = 380
        fill.light?.castsShadow = false
        fill.eulerAngles = SCNVector3(-0.5, -2.4, 0)
        root.addChildNode(fill)

        // Kamera: aracın arkasından, sağ-üst çaprazdan (3/4 görünüm) — hem derinlik hem katlar görünür
        let cam = SCNNode()
        cam.camera = SCNCamera()
        // dikey telefonda yanlar kesilmesin: görüş açısı yataya göre (bagaj + ölçü etiketleri ekrana sığar)
        cam.camera?.projectionDirection = .horizontal
        cam.camera?.fieldOfView = 42
        cam.camera?.zNear = 0.01
        // bagaj ekranı doldursun: uzaklık bagajın en büyük boyutuna göre
        let span: Float = Float(max(W, D, H))
        cam.position = SCNVector3(w * 0.5 + span * 0.55, h * 0.5 + span * 1.05, d + span * 1.25)
        cam.look(at: SCNVector3(w / 2, h * 0.30, d * 0.48))
        root.addChildNode(cam)

        return (scene, cam)
    }

    /// Sedan: arka koltuk bagajdan görünmez; halı kaplı ara duvar ve üstte koltuk yatırma kolları.
    private static func bulkhead(width W: Double, height H: Double) -> SCNNode {
        let node = SCNNode()
        let felt = material(UIColor(red: 0.24, green: 0.25, blue: 0.28, alpha: 1), roughness: 1)
        let wall = box(W + 0.06, H, 0.05, chamfer: 0.01, felt)
        wall.position = SCNVector3(Float(W / 2), Float(H / 2), -0.025)
        node.addChildNode(wall)
        let seamMat = material(UIColor(red: 0.18, green: 0.19, blue: 0.21, alpha: 1), roughness: 1)
        let seam = box(W, 0.004, 0.004, seamMat)
        seam.position = SCNVector3(Float(W / 2), Float(H * 0.55), 0.0005)
        seam.castsShadow = false
        node.addChildNode(seam)
        let chrome = material(UIColor(white: 0.82, alpha: 1), roughness: 0.2, metalness: 0.95)
        for fx in [0.2, 0.8] {   // koltuk yatırma kolları
            let lever = box(0.06, 0.014, 0.02, chamfer: 0.006, chrome)
            lever.position = SCNVector3(Float(W * fx), Float(H - 0.035), 0.01)
            node.addChildNode(lever)
        }
        return node
    }

    /// Bagajın üstü: kapak (sedan), bagaj rafı, sarmal örtü ya da hiçbiri (açık). Saydam çizilir ki içi görünsün;
    /// kenarları opak, böylece "eşyalar bu yüksekliğin altında kalır" sınırı okunur.
    private static func trunkTop(_ style: String, W: Double, D: Double, H: Double) -> SCNNode? {
        guard style != "open" else { return nil }
        let node = SCNNode()
        let sheet = SCNMaterial()
        sheet.lightingModel = .constant
        sheet.isDoubleSided = true
        sheet.writesToDepthBuffer = false
        let edgeMat = material(UIColor(red: 0.22, green: 0.23, blue: 0.26, alpha: 1), roughness: 0.6)
        func add(_ n: SCNNode) { n.castsShadow = false; node.addChildNode(n) }
        switch style {
        case "lid":
            // kapalı bagaj kapağı: koyu, hafif saydam; çevresinde kalın kapak kenarı
            sheet.diffuse.contents = UIColor(white: 1, alpha: 0.10)
            let plate = box(W + 0.06, 0.006, D + 0.06, sheet)
            plate.position = SCNVector3(Float(W / 2), Float(H + 0.003), Float(D / 2))
            plate.renderingOrder = 6
            add(plate)
            for x in [Double(-0.015), W + 0.015] {
                let lip = box(0.03, 0.03, D + 0.06, chamfer: 0.01, edgeMat)
                lip.position = SCNVector3(Float(x), Float(H + 0.015), Float(D / 2))
                add(lip)
            }
            let front = box(W + 0.06, 0.03, 0.03, chamfer: 0.01, edgeMat)
            front.position = SCNVector3(Float(W / 2), Float(H + 0.015), Float(D + 0.015))
            add(front)
        case "cover":
            // sarmal bagaj örtüsü: koltuk sırtında kaset, ağız tarafında tutamak çubuğu, aradaki örtü
            sheet.diffuse.contents = UIColor(white: 1, alpha: 0.16)
            let cloth = box(W, 0.003, D * 0.96, sheet)
            cloth.position = SCNVector3(Float(W / 2), Float(H + 0.0015), Float(D * 0.48))
            cloth.renderingOrder = 6
            add(cloth)
            let cassette = SCNNode(geometry: SCNCapsule(capRadius: 0.028, height: W + 0.04))
            cassette.geometry?.materials = [edgeMat]
            cassette.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
            cassette.position = SCNVector3(Float(W / 2), Float(H + 0.02), 0.03)
            add(cassette)
            let bar = box(W, 0.012, 0.03, chamfer: 0.005, edgeMat)
            bar.position = SCNVector3(Float(W / 2), Float(H + 0.006), Float(D * 0.96))
            add(bar)
            for x in [Double(0.006), W - 0.006] {   // yan raylar: örtü bunlara takılı
                let rail = box(0.012, 0.012, D * 0.96, chamfer: 0.004, edgeMat)
                rail.position = SCNVector3(Float(x), Float(H + 0.006), Float(D * 0.48))
                add(rail)
            }
        default:
            // bagaj rafı (pandizot): ince, hafif saydam levha; ön kenarı opak
            sheet.diffuse.contents = UIColor(white: 1, alpha: 0.15)
            let plate = box(W, 0.012, D, sheet)
            plate.position = SCNVector3(Float(W / 2), Float(H + 0.006), Float(D / 2))
            plate.renderingOrder = 6
            add(plate)
            let edge = box(W, 0.014, 0.022, chamfer: 0.005, edgeMat)
            edge.position = SCNVector3(Float(W / 2), Float(H + 0.007), Float(D - 0.011))
            add(edge)
        }
        return node
    }

    /// Arka koltuk sırtı + başlıklar: bagaj tabanının başında, DİK (bagajın arka duvarı).
    private static func seatBack(width W: Double, seatHeight seatH: Double) -> SCNNode {
        let seat = SCNNode()
        let thickness: Double = 0.13
        func fabric(_ c: UIColor) -> SCNMaterial {
            let m = SCNMaterial()
            m.lightingModel = .physicallyBased
            m.diffuse.contents = c
            m.diffuse.wrapS = .repeat
            m.diffuse.wrapT = .repeat
            m.diffuse.mipFilter = .linear
            m.diffuse.contentsTransform = SCNMatrix4MakeScale(3, 3, 1)
            m.roughness.contents = NSNumber(value: 0.95)
            return m
        }
        let frameMat = fabric(UIColor(red: 0.25, green: 0.26, blue: 0.29, alpha: 1))
        let cushionMat = fabric(UIColor(red: 0.36, green: 0.37, blue: 0.41, alpha: 1))
        let seam = material(UIColor(red: 0.18, green: 0.19, blue: 0.21, alpha: 1), roughness: 1)
        let chrome = material(UIColor(white: 0.82, alpha: 1), roughness: 0.2, metalness: 0.95)

        // Tek parça arka sıra, 3 oturma yeri (her araçta doğal durur, simetrik): yanlar biraz geniş, orta dar;
        // her yerde başlık var, ortadaki daha küçük ve alçak.
        let full: Double = W + 0.06
        let frame = box(full, seatH, thickness, chamfer: 0.05, frameMat)
        frame.position = SCNVector3(0, Float(seatH / 2), Float(-thickness / 2 - 0.012))
        seat.addChildNode(frame)
        let fracs: [Double] = [0.36, 0.28, 0.36]
        var left: Double = -full / 2
        for (k, f) in fracs.enumerated() {
            let sw: Double = full * f
            let sx: Double = left + sw / 2
            left += sw
            let middle: Bool = k == 1
            let cush = box(sw - 0.035, seatH - 0.07, 0.05, chamfer: 0.024, cushionMat)
            cush.position = SCNVector3(Float(sx), Float(seatH / 2 - 0.005), -0.026)
            seat.addChildNode(cush)
            let stitch = box(0.004, seatH - 0.16, 0.004, seam)
            stitch.position = SCNVector3(Float(sx), Float(seatH / 2 - 0.005), -0.0008)
            stitch.castsShadow = false
            seat.addChildNode(stitch)
            let rw: Double = middle ? min(0.17, sw * 0.6) : min(0.24, sw * 0.62)
            let rh: Double = middle ? 0.11 : 0.15
            let lift: Double = middle ? 0.075 : 0.10
            let rest = box(rw, rh, 0.10, chamfer: middle ? 0.04 : 0.05, cushionMat)
            rest.position = SCNVector3(Float(sx), Float(seatH + lift), Float(-thickness / 2 - 0.01))
            seat.addChildNode(rest)
            for px in [rw * -0.28, rw * 0.28] {
                let post = SCNNode(geometry: SCNCylinder(radius: 0.0055, height: 0.05))
                post.geometry?.materials = [chrome]
                post.position = SCNVector3(Float(sx + px), Float(seatH + 0.012), Float(-thickness / 2 - 0.01))
                seat.addChildNode(post)
            }
        }
        seat.position = SCNVector3(Float(W / 2), 0, 0)
        return seat
    }

    /// Kumaş/halı dokusu: taban renginde ince, düzensiz lif lekeleri (her seferinde aynı desen)
    private static func fabricTexture(_ base: UIColor) -> UIImage {
        let size = CGSize(width: 128, height: 128)
        var seed: UInt32 = 12345
        func rnd() -> CGFloat {
            seed = seed &* 1664525 &+ 1013904223
            return CGFloat(seed >> 8) / CGFloat(1 << 24)
        }
        return UIGraphicsImageRenderer(size: size).image { ctx in
            base.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            for _ in 0..<1400 {
                let light: Bool = rnd() > 0.5
                let a: CGFloat = 0.004 + rnd() * 0.008
                (light ? UIColor(white: 1, alpha: a) : UIColor(white: 0, alpha: a)).setFill()
                ctx.fill(CGRect(x: rnd() * size.width, y: rnd() * size.height, width: 1 + rnd() * 2, height: 1))
            }
        }
    }

    /// Temas gölgesi: ortası koyu, kenarlara doğru kaybolan yumuşak leke
    private static func contactShadowImage() -> UIImage {
        let size = CGSize(width: 256, height: 256)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let colors: [CGColor] = [UIColor(white: 0, alpha: 0.30).cgColor, UIColor(white: 0, alpha: 0.12).cgColor,
                                     UIColor(white: 0, alpha: 0).cgColor]
            let locations: [CGFloat] = [0, 0.45, 1]
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: locations) {
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                ctx.cgContext.drawRadialGradient(g, startCenter: c, startRadius: 0, endCenter: c,
                                                 endRadius: size.width / 2, options: [])
            }
        }
    }

    /// Ölçü etiketi: küçük, gri, hep kameraya dönük yazı
    private static func dimensionLabel(_ text: String, at p: SCNVector3) -> SCNNode {
        let t = SCNText(string: text, extrusionDepth: 0)
        t.font = UIFont.systemFont(ofSize: 10, weight: .semibold)
        t.flatness = 0.05
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = UIColor(red: 0.30, green: 0.34, blue: 0.42, alpha: 0.9)
        t.materials = [m]
        let n = SCNNode(geometry: t)
        let (mn, mx) = n.boundingBox
        n.pivot = SCNMatrix4MakeTranslation((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, 0)
        n.scale = SCNVector3(0.0032, 0.0032, 0.0032)
        n.position = p
        n.constraints = [SCNBillboardConstraint()]
        n.castsShadow = false
        return n
    }

    /// Yumuşak bir stüdyo ortamı: üstte açık, ortada gri, altta koyu (yansımalar için)
    private static func environmentImage() -> UIImage {
        let size = CGSize(width: 256, height: 128)
        let renderer = UIGraphicsImageRenderer(size: size)
        return renderer.image { ctx in
            let top: CGColor = UIColor(white: 0.95, alpha: 1).cgColor
            let mid: CGColor = UIColor(white: 0.42, alpha: 1).cgColor
            let bottom: CGColor = UIColor(white: 0.10, alpha: 1).cgColor
            let locations: [CGFloat] = [0, 0.5, 1]
            if let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                  colors: [top, mid, bottom] as CFArray, locations: locations) {
                ctx.cgContext.drawLinearGradient(g, start: CGPoint(x: 0, y: 0),
                                                 end: CGPoint(x: 0, y: size.height), options: [])
            }
        }
    }

    // MARK: - Eşya modeli

    static func itemNode(_ b: PlannedBox, color: UIColor) -> SCNNode {
        let gap = 0.006
        let w = b.dx / 100 - gap, h = b.dz / 100 - gap, l = b.dy / 100 - gap
        let minDim = min(w, h, l)
        let kind = ItemKind.from(name: b.name)
        let container = SCNNode()
        // Renkli çerçeve yalnız "tutarken dikkat" işaretlerinde: kırılgan → kırmızı, dik durmalı → mavi
        let fragileRed = UIColor(red: 0.90, green: 0.20, blue: 0.20, alpha: 1)
        let uprightBlue = UIColor(red: 0.16, green: 0.45, blue: 0.95, alpha: 1)
        let handleColor: UIColor? = b.fragile == true ? fragileRed : (b.upright == true ? uprightBlue : nil)
        func edgeColor(_ c: UIColor) -> UIColor { handleColor ?? c }

        // Eksenler: 0 = x (en), 1 = y (yükseklik), 2 = z (derinlik; + bagaj ağzı). Eşya hangi yönde konursa konsun
        // ayrıntılar gerçek eşyaya göre yerleşir: t = en ince eksen, L = en uzun, M = ortanca.
        let dims: [Double] = [w, h, l]
        let order: [Int] = [0, 1, 2].sorted { dims[$0] < dims[$1] }
        let t: Int = order[0], M: Int = order[1], L: Int = order[2]
        let dark: SCNMaterial = material(UIColor(white: 0.13, alpha: 1), roughness: 0.6)
        let metalPart: SCNMaterial = material(UIColor(white: 0.78, alpha: 1), roughness: 0.25, metalness: 0.9)
        func part(_ size: [Double], _ pos: [Double], _ m: SCNMaterial, chamfer: Double = 0.002) {
            let n = box(size[0], size[1], size[2], chamfer: chamfer, m)
            n.position = SCNVector3(Float(pos[0]), Float(pos[1]), Float(pos[2]))
            n.castsShadow = false
            container.addChildNode(n)
        }
        func axes(_ vt: Double, _ vM: Double, _ vL: Double) -> [Double] {
            var a: [Double] = [0, 0, 0]
            a[t] = vt; a[M] = vM; a[L] = vL
            return a
        }

        let main: SCNNode
        switch kind {
        case .suitcase:
            // sert kabuk; ortasında fermuar kuşağı, bir ucunda taşıma sapı, öbür ucunda tekerlekler
            main = box(w, h, l, chamfer: min(0.012, minDim * 0.12), material(color, roughness: 0.35, metalness: 0.05))
            addEdges(to: container, w, h, l, color: edgeColor(shade(color, 0.32)))
            part(axes(0.006, dims[M] + 0.002, dims[L] + 0.002), [0, 0, 0], dark)
            // çekme kolu (içeride, kapalı): üst uçta gömülü tutamak, arka yüzde kolun yuvası.
            // Tekerlek ve kol eşyanın ölçüsünün İÇİNDE kalır (bavul ölçüsü tekerlekle birlikte alınır), komşuya girmez.
            let gripM: Double = min(0.16, dims[M] * 0.5)
            part(axes(0.022, gripM, 0.012), axes(-dims[t] * 0.18, 0, dims[L] / 2 + 0.001), dark, chamfer: 0.005)
            part(axes(0.004, gripM, dims[L] * 0.78), axes(-(dims[t] / 2 + 0.0015), 0, 0),
                 material(shade(color, 0.2), roughness: 0.5), chamfer: 0.002)
            // yan taşıma sapı
            part(axes(0.012, 0.016, min(0.12, dims[L] * 0.25)), axes(0, dims[M] / 2 + 0.004, dims[L] * 0.1), dark,
                 chamfer: 0.005)
            // alt uçta 4 döner tekerlek: gövdeye gömülü yuva + teker
            let wheelR: Double = min(0.022, dims[t] * 0.16)
            for sm in [-1.0, 1.0] {
                for st in [-1.0, 1.0] {
                    let base = axes(st * (dims[t] / 2 - wheelR - 0.008), sm * (dims[M] / 2 - wheelR - 0.012), 0)
                    var hp = base
                    hp[L] = -(dims[L] / 2 - 0.005)
                    part(axes(wheelR * 1.6, wheelR * 1.6, 0.012), hp, dark, chamfer: 0.004)
                    let wheel = SCNNode(geometry: SCNCylinder(radius: wheelR, height: wheelR * 0.8))
                    wheel.geometry?.materials = [material(UIColor(white: 0.08, alpha: 1), roughness: 0.7)]
                    // dingil M ekseni boyunca
                    if M == 0 { wheel.eulerAngles = SCNVector3(0, 0, Float.pi / 2) }
                    if M == 2 { wheel.eulerAngles = SCNVector3(Float.pi / 2, 0, 0) }
                    var p = base
                    p[L] = -(dims[L] / 2 - wheelR * 0.45)   // yarısından azı dışarıda: görünür ama komşuya girmez
                    wheel.position = SCNVector3(Float(p[0]), Float(p[1]), Float(p[2]))
                    wheel.castsShadow = false
                    container.addChildNode(wheel)
                }
            }
        case .box:
            let cardboard = UIColor(red: 0.86, green: 0.72, blue: 0.54, alpha: 1)
            main = box(w, h, l, chamfer: 0.003, material(cardboard, roughness: 0.95))
            addEdges(to: container, w, h, l, color: edgeColor(shade(cardboard, 0.45)))
            // bant: üstte, eşyanın renginde (listeyle eşleşsin)
            let tape = box(w * 0.98, 0.003, min(l * 0.2, 0.06), material(color, roughness: 0.4))
            tape.position = SCNVector3(0, Float(h / 2 + 0.0015), 0)
            container.addChildNode(tape)
        case .backpack:
            // yuvarlak gövde; önde ayrı cep, arkada iki omuz askısı, tepede tutma halkası
            main = box(w, h, l, chamfer: minDim * 0.35, material(color, roughness: 0.9))
            let pt: Double = min(0.05, dims[t] * 0.3)
            part(axes(pt, dims[M] * 0.7, dims[L] * 0.5), axes(dims[t] / 2 - pt / 2 + 0.006, 0, -dims[L] * 0.15),
                 material(shade(color, 0.12), roughness: 0.9), chamfer: pt * 0.45)
            for sm in [-1.0, 1.0] {
                part(axes(0.01, 0.035, dims[L] * 0.72), axes(-(dims[t] / 2) + 0.002, sm * dims[M] * 0.22, 0), dark,
                     chamfer: 0.004)
            }
            part(axes(0.015, 0.06, 0.012), axes(0, 0, dims[L] / 2 + 0.002), dark, chamfer: 0.005)
        case .laptopBag:
            // ince, düz çanta; ön yüzde kapak + metal toka, üst kenarda iki kısa sap
            main = box(w, h, l, chamfer: minDim * 0.3, material(color, roughness: 0.75))
            let flapM: Double = dims[M] * 0.55
            part(axes(0.004, flapM, dims[L] * 0.96), axes(dims[t] / 2 + 0.001, dims[M] / 2 - flapM / 2, 0),
                 material(shade(color, 0.18), roughness: 0.75))
            part(axes(0.005, 0.016, 0.03), axes(dims[t] / 2 + 0.004, dims[M] / 2 - flapM, 0), metalPart)
            for st in [-1.0, 1.0] {
                part(axes(0.008, 0.014, min(0.12, dims[L] * 0.3)), axes(st * dims[t] * 0.22, dims[M] / 2 + 0.003, 0),
                     dark, chamfer: 0.004)
            }
        case .duffel:
            // spor çantası: boydan boya fermuar, üstte iki taşıma sapı
            main = box(w, h, l, chamfer: minDim * 0.4, material(color, roughness: 0.85))
            let up: Int = L == 1 ? M : 1            // "üst" yüz: mümkünse yukarı bakan yüz
            let other: Int = [0, 1, 2].first { $0 != up && $0 != L } ?? 0
            var zs: [Double] = [0, 0, 0]; zs[up] = 0.004; zs[L] = dims[L] * 0.8; zs[other] = 0.008
            var zp: [Double] = [0, 0, 0]; zp[up] = dims[up] / 2 + 0.001
            part(zs, zp, dark)
            // iki taşıma sapı fermuarın iki yanında, çantanın BOYUNCA uzanır (gerçek spor çantası gibi)
            for so in [-1.0, 1.0] {
                var hs: [Double] = [0, 0, 0]; hs[up] = 0.012; hs[L] = dims[L] * 0.42; hs[other] = 0.022
                var hp: [Double] = [0, 0, 0]; hp[up] = dims[up] / 2 + 0.006; hp[other] = so * dims[other] * 0.2
                part(hs, hp, dark, chamfer: 0.005)
                for sl in [-1.0, 1.0] {   // sapın gövdeye dikildiği uçlar
                    var ts: [Double] = [0, 0, 0]; ts[up] = 0.006; ts[L] = 0.05; ts[other] = 0.03
                    var tp: [Double] = [0, 0, 0]; tp[up] = dims[up] / 2 + 0.002; tp[other] = so * dims[other] * 0.2
                    tp[L] = sl * dims[L] * 0.23
                    part(ts, tp, material(shade(color, 0.25), roughness: 0.85), chamfer: 0.003)
                }
            }
        case .plasticBag:
            // Market poşeti (3.12, Enes'in istediği gibi): altı oval, yanları şişkin, ağzı toplanmış gövde; ağzın iki
            // ucundan çıkan ince, yassı, delikli saplar ("atlet" poşet). Gövde önden görünüşün eğrilerle çizilip
            // yuvarlak pahla kalınlaştırılmasıyla oluşur (sandık gibi düz kenar yok). Ölçüler cm'de
            // çizilip 0,01 ile ölçeklenir (SCNShape'in eğri inceliği cm'de anlamlı). Hepsi eşyanın ölçüsü içinde.
            let nylon = material(color, roughness: 0.32)
            let wide: Bool = w >= l                       // poşetin geniş yüzü en uzun yatay eksene bakar
            let Wc: Double = (wide ? w : l) * 100
            let Dc: Double = (wide ? l : w) * 100
            let Hc: Double = h * 100
            let handleH: Double = min(Hc * 0.3, 12)
            let bodyH: Double = Hc - handleH
            let frame = SCNNode()
            if !wide { frame.eulerAngles = SCNVector3(0, Float.pi / 2, 0) }
            container.addChildNode(frame)
            let puffy = UIBezierPath()
            puffy.move(to: CGPoint(x: 0, y: 1))
            puffy.addQuadCurve(to: CGPoint(x: 1, y: 0), controlPoint: CGPoint(x: 1, y: 1))
            // gövde (önden görünüş): altı OVAL, yanları şişkin, yukarı doğru daralıp ağızda toplanır
            let neck: Double = Wc * 0.30            // ağzın yarı genişliği
            let bh2: Double = bodyH / 2
            let bodyPath = UIBezierPath()
            bodyPath.move(to: CGPoint(x: -neck, y: bh2))
            bodyPath.addCurve(to: CGPoint(x: -Wc / 2, y: -bodyH * 0.05),               // omuzdan en geniş yere
                              controlPoint1: CGPoint(x: -Wc * 0.42, y: bh2 * 0.95),
                              controlPoint2: CGPoint(x: -Wc / 2, y: bh2 * 0.45))
            bodyPath.addCurve(to: CGPoint(x: 0, y: -bh2),                                // oval alt
                              controlPoint1: CGPoint(x: -Wc / 2, y: -bh2 * 0.85),
                              controlPoint2: CGPoint(x: -Wc * 0.30, y: -bh2))
            bodyPath.addCurve(to: CGPoint(x: Wc / 2, y: -bodyH * 0.05),
                              controlPoint1: CGPoint(x: Wc * 0.30, y: -bh2),
                              controlPoint2: CGPoint(x: Wc / 2, y: -bh2 * 0.85))
            bodyPath.addCurve(to: CGPoint(x: neck, y: bh2),
                              controlPoint1: CGPoint(x: Wc / 2, y: bh2 * 0.45),
                              controlPoint2: CGPoint(x: Wc * 0.42, y: bh2 * 0.95))
            bodyPath.addQuadCurve(to: CGPoint(x: -neck, y: bh2),                         // toplanmış ağız (hafif çukur)
                                  controlPoint: CGPoint(x: 0, y: bh2 - min(3, bodyH * 0.08)))
            bodyPath.close()
            bodyPath.flatness = 0.2
            let bodyShape = SCNShape(path: bodyPath, extrusionDepth: Dc)
            bodyShape.chamferMode = .both
            bodyShape.chamferRadius = min(Dc * 0.45, bodyH * 0.22, Wc * 0.2)
            bodyShape.chamferProfile = puffy
            bodyShape.materials = [nylon]
            main = SCNNode(geometry: bodyShape)
            main.scale = SCNVector3(0.01, 0.01, 0.01)
            main.position = SCNVector3(0, Float(-h / 2 + bodyH / 200), 0)
            if !wide { main.eulerAngles = SCNVector3(0, Float.pi / 2, 0) }
            // saplar: üstü yarım daire, ortası delik; alt ucu gövdenin içine biraz girer
            let hw: Double = Wc * 0.24
            let band: Double = max(1.2, hw * 0.17)
            let ringH: Double = handleH + 3
            let handleMat = material(shade(color, 0.06), roughness: 0.32)
            for side in [-1.0, 1.0] {
                let outer = UIBezierPath(roundedRect: CGRect(x: -hw / 2, y: -ringH / 2, width: hw, height: ringH),
                                         byRoundingCorners: [.topLeft, .topRight],
                                         cornerRadii: CGSize(width: hw / 2, height: hw / 2))
                let innerW: Double = hw - 2 * band
                let inner = UIBezierPath(roundedRect: CGRect(x: -innerW / 2, y: -ringH / 2 + 3.5, width: innerW,
                                                             height: ringH - band - 3.5),
                                         byRoundingCorners: [.topLeft, .topRight],
                                         cornerRadii: CGSize(width: innerW / 2, height: innerW / 2))
                outer.append(inner)
                outer.usesEvenOddFillRule = true
                outer.flatness = 0.15
                let hs = SCNShape(path: outer, extrusionDepth: 0.7)
                hs.chamferRadius = 0.25
                hs.materials = [handleMat]
                let hn = SCNNode(geometry: hs)
                hn.scale = SCNVector3(0.01, 0.01, 0.01)
                // saplar ağzın iki ucundan çıkar, hafif dışa açılır
                hn.position = SCNVector3(Float(side * (neck - hw / 2) / 100), Float(h / 2 - ringH / 200), 0)
                hn.eulerAngles = SCNVector3(0, 0, Float(-side * 0.12))
                hn.castsShadow = false
                frame.addChildNode(hn)
            }
        case .bag:
            // yorgan, bez torba vb.: sade yumuşak gövde
            main = box(w, h, l, chamfer: minDim * 0.35, material(color, roughness: 0.95))
        case .generic:
            main = box(w, h, l, chamfer: min(0.008, minDim * 0.1), material(color, roughness: 0.6))
            addEdges(to: container, w, h, l, color: edgeColor(shade(color, 0.32)))
        }
        main.name = "main"
        container.addChildNode(main)

        // Çantada normalde kenar çizgisi yok; kırılgan / dik durmalıysa renkli çerçeve eklenir.
        if let hc = handleColor, kind.isSoft {
            addEdges(to: container, w, h, l, color: hc)
        }

        // Sıra numarası rozeti (hep kameraya bakar)
        let badge = SCNNode()
        let disc = SCNPlane(width: 0.07, height: 0.07)
        disc.cornerRadius = 0.035
        disc.materials = [{ let m = SCNMaterial(); m.diffuse.contents = color; m.lightingModel = .constant; return m }()]
        badge.addChildNode(SCNNode(geometry: disc))
        let num = SCNText(string: "\(b.step)", extrusionDepth: 0)
        num.font = UIFont.systemFont(ofSize: 10, weight: .bold)
        num.flatness = 0.1
        num.materials = [{ let m = SCNMaterial(); m.diffuse.contents = UIColor.white; m.lightingModel = .constant; return m }()]
        let nn = SCNNode(geometry: num)
        let (a, c) = nn.boundingBox
        nn.pivot = SCNMatrix4MakeTranslation((a.x + c.x) / 2, (a.y + c.y) / 2, 0)
        nn.scale = SCNVector3(0.0045, 0.0045, 0.0045)
        nn.position = SCNVector3(0, 0, 0.001)
        badge.addChildNode(nn)
        // İşaret rozetleri (kırılgan, dik, ağır, bastırarak, yumuşak, öncelikli): sıra numarasının sağında yan yana
        for (k, mark) in b.marks.enumerated() {
            let icon = SCNPlane(width: 0.066, height: 0.066)
            let im = SCNMaterial()
            im.diffuse.contents = markIcon(mark)
            im.lightingModel = .constant
            im.isDoubleSided = true
            icon.materials = [im]
            let iconNode = SCNNode(geometry: icon)
            iconNode.position = SCNVector3(Float(0.075 * Double(k + 1)), 0, 0)
            badge.addChildNode(iconNode)
        }
        badge.position = SCNVector3(0, Float(h / 2 + 0.05), 0)
        badge.constraints = [SCNBillboardConstraint()]
        badge.name = "badge"
        container.addChildNode(badge)

        return container
    }

    // MARK: - Dokunulan eşyanın ad balonu

    /// Seçili eşyanın üstünde ad + ölçü + işaretler balonu (her açıdan okunur, eşyaların önünde çizilir).
    /// step nil → balon kaldırılır. Eşya da kısa bir "zıplama" ile seçildiğini gösterir.
    static func showPickLabel(scene: SCNScene, plan: PackPlan, step: Int?) {
        let root = scene.rootNode
        root.childNode(withName: "pick-label", recursively: false)?.removeFromParentNode()
        guard let step, let b = plan.boxes.first(where: { $0.step == step }) else { return }
        if let item = root.childNode(withName: "item-\(step)", recursively: false) {
            item.runAction(.sequence([.scale(to: 1.05, duration: 0.09), .scale(to: 1.0, duration: 0.16)]))
        }
        let img = pickLabelImage(b, color: palette[(b.step - 1) % palette.count])
        let height: CGFloat = 0.09
        let plane = SCNPlane(width: height * img.size.width / img.size.height, height: height)
        let m = SCNMaterial()
        m.diffuse.contents = img
        m.lightingModel = .constant
        m.isDoubleSided = true
        m.readsFromDepthBuffer = false
        m.writesToDepthBuffer = false
        plane.materials = [m]
        let n = SCNNode(geometry: plane)
        n.name = "pick-label"
        n.renderingOrder = 100
        n.castsShadow = false
        let c = center(b)
        n.position = SCNVector3(c.x, c.y + Float(b.dz / 200) + 0.14, c.z)
        n.constraints = [SCNBillboardConstraint()]
        n.opacity = 0
        root.addChildNode(n)
        n.runAction(.fadeIn(duration: 0.15))
    }

    private static func pickLabelImage(_ b: PlannedBox, color: UIColor) -> UIImage {
        let title = "\(b.step). \(b.name)"
        var sub = String(format: "%.0f × %.0f × %.0f cm", b.dx, b.dy, b.dz)
        let marks = b.marks.map(\.short)
        if !marks.isEmpty { sub += "  ·  " + marks.joined(separator: ", ") }
        let tAttr: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 34, weight: .bold),
                                                     .foregroundColor: UIColor(white: 0.1, alpha: 1)]
        let sAttr: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 25, weight: .medium),
                                                     .foregroundColor: UIColor(white: 0.38, alpha: 1)]
        let ts = (title as NSString).size(withAttributes: tAttr)
        let ss = (sub as NSString).size(withAttributes: sAttr)
        let pad: CGFloat = 24, dot: CGFloat = 16, tip: CGFloat = 16
        let bw: CGFloat = max(ts.width + dot + 12, ss.width) + pad * 2
        let bh: CGFloat = ts.height + ss.height + 6 + pad * 1.4
        let size = CGSize(width: bw, height: bh + tip)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let body = UIBezierPath(roundedRect: CGRect(x: 0, y: 0, width: bw, height: bh), cornerRadius: 22)
            let arrow = UIBezierPath()
            arrow.move(to: CGPoint(x: bw / 2 - tip, y: bh - 1))
            arrow.addLine(to: CGPoint(x: bw / 2, y: bh + tip))
            arrow.addLine(to: CGPoint(x: bw / 2 + tip, y: bh - 1))
            arrow.close()
            UIColor(white: 1, alpha: 0.97).setFill()
            body.fill()
            arrow.fill()
            UIColor(white: 0, alpha: 0.10).setStroke()
            body.lineWidth = 2
            body.stroke()
            color.setFill()
            let ty: CGFloat = pad * 0.7
            UIBezierPath(ovalIn: CGRect(x: pad, y: ty + (ts.height - dot) / 2, width: dot, height: dot)).fill()
            (title as NSString).draw(at: CGPoint(x: pad + dot + 12, y: ty), withAttributes: tAttr)
            (sub as NSString).draw(at: CGPoint(x: pad, y: ty + ts.height + 6), withAttributes: sAttr)
            _ = ctx
        }
    }

    /// İşaret rozeti: renkli daire, ortasında beyaz simge
    static func markIcon(_ mark: ItemMark) -> UIImage {
        let size = CGSize(width: 128, height: 128)
        let (r, g, b) = mark.rgb
        return UIGraphicsImageRenderer(size: size).image { _ in
            UIColor(red: r, green: g, blue: b, alpha: 1).setFill()
            UIBezierPath(ovalIn: CGRect(origin: .zero, size: size)).fill()
            let cfg = UIImage.SymbolConfiguration(pointSize: 62, weight: .bold)
            if let sym = UIImage(systemName: mark.symbol, withConfiguration: cfg)?
                .withTintColor(.white, renderingMode: .alwaysOriginal) {
                let rect = CGRect(x: (size.width - sym.size.width) / 2, y: (size.height - sym.size.height) / 2,
                                  width: sym.size.width, height: sym.size.height)
                sym.draw(in: rect)
            }
        }
    }

    /// Kutunun 12 kenarına ince koyu çizgi (eşyalar birbirinden net ayrılsın)
    private static func addEdges(to node: SCNNode, _ w: Double, _ h: Double, _ l: Double, color: UIColor) {
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = color
        let r: Double = 0.0022
        let hx: Float = Float(w / 2), hy: Float = Float(h / 2), hz: Float = Float(l / 2)
        for sy in [Float(-1), 1] {
            for sz in [Float(-1), 1] {
                let e = box(w, r, r, m); e.position = SCNVector3(0, sy * hy, sz * hz); e.castsShadow = false
                node.addChildNode(e)
            }
        }
        for sx in [Float(-1), 1] {
            for sz in [Float(-1), 1] {
                let e = box(r, h, r, m); e.position = SCNVector3(sx * hx, 0, sz * hz); e.castsShadow = false
                node.addChildNode(e)
            }
        }
        for sx in [Float(-1), 1] {
            for sy in [Float(-1), 1] {
                let e = box(r, r, l, m); e.position = SCNVector3(sx * hx, sy * hy, 0); e.castsShadow = false
                node.addChildNode(e)
            }
        }
    }

    // MARK: - Adım gösterimi ve animasyon

    /// Adım değişimi: bir sonraki eşya yüklenir (enter) ya da son eşya geri çıkarılır (exit).
    enum StepAnimation: Equatable {
        case enter(Int)
        case exit(Int)
    }

    /// Bir eşyanın yüklenme animasyonunun süresi (s). Oynatma bu süreye göre ilerler.
    static func enterDuration(speed: Double) -> Double { 1.25 / speed }
    /// Eşyanın yerine oturduğu an (s) — titreşim bu anda verilir.
    static func landTime(speed: Double) -> Double { 1.08 / speed }

    /// `upTo` adımına kadar olan eşyaları gösterir.
    ///
    /// YÜKLEME HAREKETİ (gerçekte bir insanın yaptığı gibi):
    ///   0. Hedef: eşyanın gideceği yerde saydam bir "hayalet" belirir.
    ///   1. Kaldırma: eşya bagajın arkasında, yerden biraz yüksekte belirir; hafif öne eğik
    ///      tutularak bagaj ağzının hizasına kaldırılır.
    ///   2. İtme: ağızdan düz içeri, yerinin birkaç cm üstünden itilir; bu sırada eğim düzelir.
    ///      (Algoritmadaki "yükleme sırası" kuralı bu yolun hep açık olmasını garanti eder.)
    ///   3. Bırakma: yerine indirilir, küçük bir "oturma" esnemesi yapar; hayalet kaybolur.
    /// Geri adımda (exit) aynı yol tersinden izlenir: eşya kaldırılır, dışarı çekilir, kaybolur.
    static func show(scene: SCNScene, plan: PackPlan, upTo: Int, animation: StepAnimation?, speed: Double = 1) {
        let D = plan.trunk.D / 100
        let H = plan.trunk.H / 100
        let k = 1 / max(speed, 0.1)
        for b in plan.boxes {
            guard let n = scene.rootNode.childNode(withName: "item-\(b.step)", recursively: false) else { continue }
            let ghost = scene.rootNode.childNode(withName: "ghost-\(b.step)", recursively: false)
            let final = center(b)
            n.removeAllActions()
            ghost?.removeAllActions()
            ghost?.isHidden = true
            n.eulerAngles = SCNVector3(0, 0, 0)
            n.scale = SCNVector3(1, 1, 1)
            n.opacity = 1

            let current = (b.step == upTo)
            if let main = n.childNode(withName: "main", recursively: false) {
                main.geometry?.firstMaterial?.emission.contents = current ? UIColor(white: 0.12, alpha: 1) : UIColor.black
            }
            n.childNode(withName: "badge", recursively: false)?.isHidden = !current

            // yol noktaları (tipler açıkça yazıldı: derleyici hızlı denetlesin)
            let roomAbove: Double = H - (b.z + b.dz) / 100
            let lift: Float = Float(min(0.04, max(0.0, roomAbove)))                 // tavana/rafa çarpmasın
            let mouthZ: Float = Float(D + b.dy / 200 + 0.06)                        // ağzın hemen dışı
            let groundZ: Float = Float(D + b.dy / 200 + 0.45)                       // arabanın arkası
            let groundY: Float = max(Float(b.dz / 200 + 0.02), final.y - Float(0.25))
            let liftedY: Float = final.y + lift
            let carried = SCNVector3(final.x, liftedY, final.z)                     // yerinin hemen üstü
            let mouth = SCNVector3(final.x, liftedY, mouthZ)
            let ground = SCNVector3(final.x, groundY, groundZ)
            let tilt: CGFloat = -0.14                                               // taşırken öne eğik (~8°)

            if case .exit(let s)? = animation, s == b.step {
                n.isHidden = false
                n.position = final
                n.runAction(exitAction(final: final, carried: carried, mouth: mouth, ground: ground, tilt: tilt, k: k))
                continue
            }
            if b.step > upTo {
                n.isHidden = true
                n.position = final
                continue
            }
            n.isHidden = false
            guard case .enter(let s)? = animation, s == b.step else {
                n.position = final
                continue
            }
            // 0. hedef hayaleti
            if let g = ghost {
                g.opacity = 0
                g.isHidden = false
                g.runAction(ghostAction(k: k))
            }
            // 1–3. kaldır → it → bırak → otur
            n.position = ground
            n.opacity = 0
            n.eulerAngles = SCNVector3(Float(tilt), 0, 0)
            n.runAction(enterAction(final: final, carried: carried, mouth: mouth, k: k))
        }
    }

    // MARK: - Hareket parçaları (her biri ayrı, açık tipli: Swift derleyicisi uzun zincirlerde yavaşlıyor)

    private static func ghostAction(k: Double) -> SCNAction {
        let show: SCNAction = SCNAction.fadeOpacity(to: CGFloat(1), duration: 0.2 * k)
        let hold: SCNAction = SCNAction.wait(duration: 0.85 * k)
        let fade: SCNAction = SCNAction.fadeOut(duration: 0.25 * k)
        let hide: SCNAction = SCNAction.hide()
        return SCNAction.sequence([show, hold, fade, hide])
    }

    private static func enterAction(final: SCNVector3, carried: SCNVector3, mouth: SCNVector3, k: Double) -> SCNAction {
        let appear: SCNAction = SCNAction.fadeIn(duration: 0.15 * k)
        let toMouth: SCNAction = SCNAction.move(to: mouth, duration: 0.35 * k)
        let raise: SCNAction = SCNAction.group([appear, toMouth])
        raise.timingMode = .easeOut
        let slide: SCNAction = SCNAction.move(to: carried, duration: 0.55 * k)
        let level: SCNAction = SCNAction.rotateTo(x: CGFloat(0), y: CGFloat(0), z: CGFloat(0), duration: 0.55 * k)
        let push: SCNAction = SCNAction.group([slide, level])
        push.timingMode = .easeInEaseOut
        let drop: SCNAction = SCNAction.move(to: final, duration: 0.18 * k)
        drop.timingMode = .easeIn
        let settleDown: SCNAction = SCNAction.scale(to: CGFloat(0.97), duration: 0.07 * k)
        let settleUp: SCNAction = SCNAction.scale(to: CGFloat(1.0), duration: 0.1 * k)
        settleUp.timingMode = .easeOut
        return SCNAction.sequence([raise, push, drop, settleDown, settleUp])
    }

    private static func exitAction(final: SCNVector3, carried: SCNVector3, mouth: SCNVector3, ground: SCNVector3,
                                   tilt: CGFloat, k: Double) -> SCNAction {
        let up: SCNAction = SCNAction.move(to: carried, duration: 0.18 * k)
        up.timingMode = .easeOut
        let slide: SCNAction = SCNAction.move(to: mouth, duration: 0.5 * k)
        let lean: SCNAction = SCNAction.rotateTo(x: tilt, y: CGFloat(0), z: CGFloat(0), duration: 0.5 * k)
        let out: SCNAction = SCNAction.group([slide, lean])
        out.timingMode = .easeInEaseOut
        let down: SCNAction = SCNAction.move(to: ground, duration: 0.3 * k)
        let fade: SCNAction = SCNAction.fadeOut(duration: 0.3 * k)
        let away: SCNAction = SCNAction.group([down, fade])
        // sahneyi bir sonraki gösterim için eski hâline getir
        let hide: SCNAction = SCNAction.hide()
        let back: SCNAction = SCNAction.move(to: final, duration: 0)
        let opaque: SCNAction = SCNAction.fadeIn(duration: 0)
        let straight: SCNAction = SCNAction.rotateTo(x: CGFloat(0), y: CGFloat(0), z: CGFloat(0), duration: 0)
        return SCNAction.sequence([up, out, away, hide, back, opaque, straight])
    }
}
