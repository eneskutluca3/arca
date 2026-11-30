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
    case suitcase, box, bag, generic

    static func from(name: String) -> ItemKind {
        let n = name.lowercased(with: Locale(identifier: "tr_TR"))
        if n.contains("bavul") || n.contains("valiz") { return .suitcase }
        if n.contains("koli") || n.contains("kutu") || n.contains("kasa") || n.contains("su (") { return .box }
        if n.contains("çanta") || n.contains("torba") || n.contains("poşet") || n.contains("yorgan")
            || n.contains("bez") { return .bag }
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

        // Taban (halı): bagaj tabanı + koltuğun altına biraz uzanır; üst yüzü y = 0
        let carpet: UIColor = UIColor(red: 0.80, green: 0.81, blue: 0.83, alpha: 1)
        let floorLen: Double = D + 0.16
        let floor = box(W + 0.05, 0.03, floorLen, chamfer: 0.012, material(carpet, roughness: 1))
        floor.position = SCNVector3(w / 2, -0.015, Float(D - floorLen / 2 + 0.02))
        root.addChildNode(floor)

        // Ölçek ızgarası: her 10 cm'de bir ince çizgi
        let gridMat = SCNMaterial()
        gridMat.lightingModel = .constant
        gridMat.diffuse.contents = UIColor(white: 0, alpha: 0.09)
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

        // Yan şeritler (bagajın sağ/sol sınırı, alçak plastik kaplama gibi)
        let trim: SCNMaterial = material(UIColor(white: 0.66, alpha: 1), roughness: 0.7)
        for x in [Double(-0.012), W + 0.012] {
            let lip = box(0.024, 0.05, D, chamfer: 0.008, trim)
            lip.position = SCNVector3(Float(x), 0.025, d / 2)
            root.addChildNode(lip)
        }

        // Arka koltuk sırtı: alt ön kenarı bagaj tabanının başında (z = 0), üstü yolcu tarafına yatık
        root.addChildNode(seatBack(width: W, height: H))

        // Aracın arka gövdesi (kasa tipine göre), bagaj kapağı açık
        let body = CarBodyBuilder.make(t)
        root.addChildNode(body.node)

        // Bagaj sınırı: raf hizasında çerçeve + ağız köşelerinde dikey çizgiler (yalnız çizgi, levha yok)
        let edgeMat = SCNMaterial()
        edgeMat.lightingModel = .constant
        edgeMat.diffuse.contents = UIColor(white: 0.15, alpha: 0.28)
        edgeMat.writesToDepthBuffer = false
        func rod(_ a: SCNVector3, _ b: SCNVector3) {
            let dx: Float = b.x - a.x
            let dy: Float = b.y - a.y
            let dz: Float = b.z - a.z
            let len: Double = Double(sqrt(dx * dx + dy * dy + dz * dz))
            let r: Double = 0.0025
            let n = box(abs(dx) > 0 ? len : r, abs(dy) > 0 ? len : r, abs(dz) > 0 ? len : r, edgeMat)
            n.position = SCNVector3((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2)
            n.castsShadow = false
            root.addChildNode(n)
        }
        rod(SCNVector3(0, h, 0), SCNVector3(w, h, 0))
        rod(SCNVector3(0, h, d), SCNVector3(w, h, d))
        rod(SCNVector3(0, h, 0), SCNVector3(0, h, d))
        rod(SCNVector3(w, h, 0), SCNVector3(w, h, d))
        rod(SCNVector3(0, 0, d), SCNVector3(0, h, d))
        rod(SCNVector3(w, 0, d), SCNVector3(w, h, d))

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

        // Zemin gölgesi: aracın altında yumuşak gölge (yalnız gölgeyi çizen görünmez zemin)
        let ground = SCNFloor()
        ground.reflectivity = 0
        let gmat = SCNMaterial()
        gmat.lightingModel = .shadowOnly
        ground.materials = [gmat]
        let groundNode = SCNNode(geometry: ground)
        groundNode.position = SCNVector3(0, Float(body.groundY), 0)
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
        key.light?.shadowMode = .deferred
        key.light?.shadowSampleCount = 16
        key.light?.shadowRadius = 6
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
        cam.camera?.fieldOfView = 40
        cam.camera?.zNear = 0.01
        // bagaj ekranı doldursun: uzaklık bagajın en büyük boyutuna göre
        let span: Float = Float(max(W, D, H))
        cam.position = SCNVector3(w * 0.5 + span * 0.85, h * 0.5 + span * 1.0, d + span * 1.75)
        cam.look(at: SCNVector3(w / 2, h * 0.22, d * 0.45))
        root.addChildNode(cam)

        return (scene, cam)
    }

    /// Arka koltuk sırtı + iki başlık: bagaj tabanının başında, DİK (bagajın arka duvarı).
    private static func seatBack(width W: Double, height H: Double) -> SCNNode {
        let seat = SCNNode()
        let thickness: Double = 0.13
        let seatH: Double = H * 1.12
        let fabric: SCNMaterial = material(UIColor(red: 0.42, green: 0.44, blue: 0.48, alpha: 1), roughness: 1)
        let slab = box(W + 0.04, seatH, thickness, chamfer: 0.04, fabric)
        slab.position = SCNVector3(0, Float(seatH / 2), Float(-thickness / 2))
        seat.addChildNode(slab)
        for side in [Double(-1), 1] {
            let rest = box(0.24, 0.17, 0.11, chamfer: 0.05, fabric)
            rest.position = SCNVector3(Float(side * W * 0.27), Float(seatH + 0.10), Float(-thickness / 2))
            seat.addChildNode(rest)
            let post = box(0.012, 0.06, 0.012, material(UIColor(white: 0.6, alpha: 1), roughness: 0.3, metalness: 0.8))
            post.position = SCNVector3(Float(side * W * 0.27), Float(seatH + 0.005), Float(-thickness / 2))
            seat.addChildNode(post)
        }
        seat.position = SCNVector3(Float(W / 2), 0, 0)
        return seat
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

        let main: SCNNode
        switch kind {
        case .suitcase:
            main = box(w, h, l, chamfer: min(0.012, minDim * 0.12), material(color, roughness: 0.35, metalness: 0.05))
            addEdges(to: container, w, h, l, color: shade(color, 0.45))
            // kulp: üst yüzde
            let handle = box(min(w * 0.4, 0.16), 0.022, min(l * 0.25, 0.03), chamfer: 0.008,
                             material(UIColor(white: 0.12, alpha: 1), roughness: 0.4))
            handle.position = SCNVector3(0, Float(h / 2 + 0.011), 0)
            container.addChildNode(handle)
            // fermuar çizgisi: gövdenin ortasında ince koyu kuşak
            let zip = box(w + 0.002, 0.006, l + 0.002, chamfer: 0.002, material(UIColor(white: 0.1, alpha: 1)))
            container.addChildNode(zip)
        case .box:
            let cardboard = UIColor(red: 0.86, green: 0.72, blue: 0.54, alpha: 1)
            main = box(w, h, l, chamfer: 0.003, material(cardboard, roughness: 0.95))
            addEdges(to: container, w, h, l, color: shade(cardboard, 0.45))
            // bant: üstte, eşyanın renginde (listeyle eşleşsin)
            let tape = box(w * 0.98, 0.003, min(l * 0.2, 0.06), material(color, roughness: 0.4))
            tape.position = SCNVector3(0, Float(h / 2 + 0.0015), 0)
            container.addChildNode(tape)
        case .bag:
            main = box(w, h, l, chamfer: minDim * 0.35, material(color, roughness: 0.95))
            // kayış: üstten boydan boya koyu bant (çanta olduğu bir bakışta anlaşılsın)
            let strap = box(min(w * 0.14, 0.05), 0.006, l * 0.92, chamfer: 0.002,
                            material(UIColor(white: 0.12, alpha: 1), roughness: 0.8))
            strap.position = SCNVector3(0, Float(h / 2 + 0.002), 0)
            container.addChildNode(strap)
        case .generic:
            main = box(w, h, l, chamfer: min(0.008, minDim * 0.1), material(color, roughness: 0.6))
            addEdges(to: container, w, h, l, color: shade(color, 0.45))
        }
        main.name = "main"
        container.addChildNode(main)

        // Sıkıştırılarak konan yumuşak eşya: üstünde aşağı ok ("bastır")
        if b.squeezed == true {
            let arrow = SCNText(string: "⬇︎", extrusionDepth: 0.5)
            arrow.font = UIFont.systemFont(ofSize: 10, weight: .bold)
            arrow.flatness = 0.1
            arrow.materials = [material(.white, roughness: 0.4)]
            let an = SCNNode(geometry: arrow)
            let (amn, amx) = an.boundingBox
            an.pivot = SCNMatrix4MakeTranslation((amn.x + amx.x) / 2, (amn.y + amx.y) / 2, 0)
            let sc: Float = 0.006
            an.scale = SCNVector3(sc, sc, sc)
            an.position = SCNVector3(0, Float(h / 2 + 0.045), 0)
            an.constraints = [SCNBillboardConstraint()]
            container.addChildNode(an)
        }

        // Kırılgan uyarısı: ağız tarafındaki yüzde kırmızı şerit + yazı
        if b.fragile == true {
            let stripe = box(w * 0.9, min(h * 0.22, 0.06), 0.002, material(.systemRed, roughness: 0.5))
            stripe.position = SCNVector3(0, 0, Float(l / 2 + 0.002))
            container.addChildNode(stripe)
            let text = SCNText(string: "KIRILIR", extrusionDepth: 0.2)
            text.font = UIFont.systemFont(ofSize: 10, weight: .heavy)
            text.flatness = 0.1
            text.materials = [material(.white, roughness: 0.5)]
            let tn = SCNNode(geometry: text)
            let (mn, mx) = tn.boundingBox
            tn.pivot = SCNMatrix4MakeTranslation((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, 0)
            let s = Float(min(w * 0.8, 0.25)) / max(mx.x - mn.x, 1)
            tn.scale = SCNVector3(s, s, s)
            tn.position = SCNVector3(0, 0, Float(l / 2 + 0.004))
            container.addChildNode(tn)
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
        badge.position = SCNVector3(0, Float(h / 2 + 0.05), 0)
        badge.constraints = [SCNBillboardConstraint()]
        badge.name = "badge"
        container.addChildNode(badge)

        return container
    }

    /// Kutunun 12 kenarına ince koyu çizgi (eşyalar birbirinden net ayrılsın)
    private static func addEdges(to node: SCNNode, _ w: Double, _ h: Double, _ l: Double, color: UIColor) {
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = color
        let r: Double = 0.0028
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


// MARK: - Aracın arka gövdesi

/// Aracın arka bölümü: yan gövde, tampon, stoplar, arka tekerlekler, camlar ve AÇIK bagaj kapağı.
/// Marka tasarımı birebir çizilmez; kasa tipine göre (hatchback / SUV / station / sedan) genel bir biçim
/// kullanılır. Bagajın kendisi (taban, koltuk, ölçüler) veritabanındaki gerçek ölçülerdir.
/// Camlar ve tavan yarı saydamdır: hangi açıdan bakılırsa bakılsın eşyalar görünür.
enum CarBodyBuilder {

    struct Result {
        let node: SCNNode
        let groundY: Double      // yol seviyesi (bagaj tabanı = 0)
    }

    private static func mat(_ c: UIColor, rough: Double, metal: Double = 0, alpha: CGFloat = 1) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = c
        m.roughness.contents = NSNumber(value: rough)
        m.metalness.contents = NSNumber(value: metal)
        if alpha < 1 {
            m.transparency = alpha
            m.isDoubleSided = true
            m.writesToDepthBuffer = false
        }
        return m
    }

    private static func block(_ w: Double, _ h: Double, _ l: Double, _ chamfer: Double, _ m: SCNMaterial) -> SCNNode {
        let g = SCNBox(width: w, height: h, length: l, chamferRadius: chamfer)
        g.materials = [m]
        return SCNNode(geometry: g)
    }

    static func make(_ t: TrunkShape) -> Result {
        let type: String = (t.bodyType ?? "hatchback").lowercased()
        let sedan: Bool = type.contains("sedan")
        let suv: Bool = type.contains("suv")
        let W: Double = t.W / 100
        let D: Double = t.D / 100
        let H: Double = t.H / 100

        let carWidth: Double = suv ? 1.84 : 1.78
        let side: Double = max(0.28, (carWidth - W) / 2)          // bagaj yan duvarından araç dışına
        let groundY: Double = suv ? -0.74 : -0.60                  // bagaj tabanından yola
        let wheelR: Double = suv ? 0.36 : 0.32
        let rearZ: Double = D + 0.07                               // arka yüz
        let frontZ: Double = -1.15                                 // kabinin bir kısmı görünsün
        let beltY: Double = sedan ? H + 0.03 : H * 0.55            // gövdenin cam başlangıcı
        let roofY: Double = sedan ? H + 0.50 : H + 0.12            // tavan
        let xL: Double = -side
        let xR: Double = W + side
        let midX: Double = W / 2
        let fullW: Double = W + 2 * side

        let paint = mat(UIColor(red: 0.62, green: 0.66, blue: 0.72, alpha: 1), rough: 0.28, metal: 0.55)
        let plastic = mat(UIColor(white: 0.16, alpha: 1), rough: 0.6)
        let glass = mat(UIColor(red: 0.20, green: 0.26, blue: 0.32, alpha: 1), rough: 0.05, metal: 0.2, alpha: 0.18)
        let rubber = mat(UIColor(white: 0.08, alpha: 1), rough: 0.9)
        let rim = mat(UIColor(white: 0.80, alpha: 1), rough: 0.25, metal: 0.9)
        let lamp = mat(UIColor(red: 0.85, green: 0.10, blue: 0.12, alpha: 1), rough: 0.2)
        lamp.emission.contents = UIColor(red: 0.45, green: 0.02, blue: 0.04, alpha: 1)

        let root = SCNNode()
        let lowY: Double = groundY + 0.20                          // gövdenin alt kenarı

        // Yan gövde (sol / sağ). Bagaja bakan iç yüz boya değil, iç kaplama rengindedir.
        // SCNBox yüz sırası: ön(+z), sağ(+x), arka(−z), sol(−x), üst(+y), alt(−y)
        let lining = mat(UIColor(white: 0.62, alpha: 1), rough: 0.9)
        for (x0, x1) in [(xL, 0.0), (W, xR)] {
            let g = SCNBox(width: x1 - x0, height: beltY - lowY, length: rearZ - frontZ, chamferRadius: 0.04)
            let inner: Int = x0 < 0 ? 1 : 3
            var faces: [SCNMaterial] = [paint, paint, paint, paint, paint, paint]
            faces[inner] = lining
            faces[4] = lining
            g.materials = faces
            let s = SCNNode(geometry: g)
            s.position = SCNVector3(Float((x0 + x1) / 2), Float((beltY + lowY) / 2), Float((rearZ + frontZ) / 2))
            root.addChildNode(s)
        }
        // Tabanın altındaki arka panel (tampon üstü)
        let apron = block(fullW, -lowY - 0.02, 0.14, 0.04, paint)
        apron.position = SCNVector3(Float(midX), Float(lowY / 2 - 0.01), Float(D + 0.0))
        root.addChildNode(apron)
        // Tampon
        let bumper = block(fullW + 0.03, 0.20, 0.20, 0.08, plastic)
        bumper.position = SCNVector3(Float(midX), Float(lowY + 0.10), Float(rearZ + 0.02))
        root.addChildNode(bumper)
        // Bagaj eşiği (yükleme kenarı)
        let sill = block(W + 0.04, 0.03, 0.10, 0.012, plastic)
        sill.position = SCNVector3(Float(midX), -0.012, Float(D + 0.04))
        root.addChildNode(sill)
        // Stoplar
        for x in [xL + 0.09, xR - 0.09] {
            let l = block(0.14, 0.13, 0.05, 0.02, lamp)
            l.position = SCNVector3(Float(x), Float(beltY - 0.11), Float(rearZ + 0.005))
            root.addChildNode(l)
        }
        // Arka tekerlekler (aks arka koltuğun hemen altında)
        for x in [xL + 0.12, xR - 0.12] {
            let tyre = SCNNode(geometry: SCNCylinder(radius: wheelR, height: 0.22))
            tyre.geometry?.materials = [rubber]
            tyre.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
            tyre.position = SCNVector3(Float(x + (x < 0 ? -0.03 : 0.03)), Float(groundY + wheelR), -0.05)
            root.addChildNode(tyre)
            let hub = SCNNode(geometry: SCNCylinder(radius: wheelR * 0.58, height: 0.225))
            hub.geometry?.materials = [rim]
            hub.eulerAngles = SCNVector3(0, 0, Float.pi / 2)
            hub.position = tyre.position
            root.addChildNode(hub)
        }

        if sedan {
            // Sedan: kabin camı ve tavan bagajın önünde; bagaj kapağı arkadan menteşeli, yukarı açık
            let roof = block(fullW - 0.16, 0.04, 1.0, 0.02, glass)
            roof.position = SCNVector3(Float(midX), Float(roofY), Float(-0.55))
            root.addChildNode(roof)
            let rearGlass = block(fullW - 0.20, 0.02, 0.62, 0.01, glass)
            rearGlass.position = SCNVector3(Float(midX), Float((roofY + beltY) / 2), Float(-0.05 + 0.0))
            rearGlass.eulerAngles = SCNVector3(Float(0.80), 0, 0)
            root.addChildNode(rearGlass)
            // bagaj kapağı: menteşe camın dibinde; kapak 65° yukarı açık
            let hinge = SCNNode()
            hinge.position = SCNVector3(Float(midX), Float(beltY), Float(0.12))
            let lidLen: Double = rearZ - 0.12
            let lid = block(fullW - 0.10, 0.05, lidLen, 0.03, paint)
            lid.position = SCNVector3(0, 0, Float(lidLen / 2))
            hinge.addChildNode(lid)
            hinge.eulerAngles = SCNVector3(Float(-1.13), 0, 0)
            root.addChildNode(hinge)
        } else {
            // Hatchback / SUV / station: yan camlar, tavan, arka direkler ve tavandan açılan bagaj kapağı
            for x in [xL + 0.03, xR - 0.03] {
                let win = block(0.02, roofY - beltY, rearZ - 0.14 - frontZ, 0.01, glass)
                win.position = SCNVector3(Float(x), Float((roofY + beltY) / 2), Float((rearZ - 0.14 + frontZ) / 2))
                root.addChildNode(win)
                let pillar = block(0.09, roofY - beltY, 0.12, 0.03, paint)
                pillar.position = SCNVector3(Float(x + (x < 0 ? 0.03 : -0.03)), Float((roofY + beltY) / 2),
                                             Float(rearZ - 0.08))
                root.addChildNode(pillar)
            }
            let roof = block(fullW - 0.10, 0.05, rearZ - frontZ - 0.06, 0.025, glass)
            roof.position = SCNVector3(Float(midX), Float(roofY), Float((rearZ - 0.06 + frontZ) / 2))
            root.addChildNode(roof)
            let spoiler = block(fullW - 0.24, 0.05, 0.12, 0.02, paint)       // tavanın arka kenarı
            spoiler.position = SCNVector3(Float(midX), Float(roofY), Float(rearZ - 0.06))
            root.addChildNode(spoiler)

            // Bagaj kapağı: menteşe tavanın arka kenarında; kapak ~70° yukarı-geriye açık
            let hinge = SCNNode()
            hinge.position = SCNVector3(Float(midX), Float(roofY), Float(rearZ - 0.05))
            let gateLen: Double = roofY - lowY - 0.15
            let gateW: Double = fullW - 0.22
            let glassLen: Double = gateLen * 0.48
            let gGlass = block(gateW - 0.12, 0.02, glassLen, 0.01, glass)
            gGlass.position = SCNVector3(0, 0, Float(glassLen / 2 + 0.04))
            let gFrame = block(gateW, 0.06, gateLen - glassLen, 0.03, paint)
            gFrame.position = SCNVector3(0, 0, Float(glassLen + (gateLen - glassLen) / 2))
            let gLamp = block(gateW * 0.9, 0.02, 0.04, 0.01, lamp)
            gLamp.position = SCNVector3(0, Float(-0.035), Float(glassLen + 0.06))
            let gate = SCNNode()
            gate.addChildNode(gGlass)
            gate.addChildNode(gFrame)
            gate.addChildNode(gLamp)
            hinge.addChildNode(gate)
            // kapak yerel +z yönünde uzanır; x ekseni çevresinde −70° döndürülünce yukarı-geriye bakar
            hinge.eulerAngles = SCNVector3(Float(-1.22), 0, 0)
            root.addChildNode(hinge)
        }
        return Result(node: root, groundY: groundY)
    }
}

