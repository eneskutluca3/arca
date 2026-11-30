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
        if n.contains("koli") || n.contains("kutu") { return .box }
        if n.contains("çanta") || n.contains("torba") || n.contains("poşet") { return .bag }
        return .generic
    }
}

enum TrunkSceneBuilder {

    static let palette: [UIColor] = [.systemBlue, .systemOrange, .systemGreen, .systemPurple,
                                     .systemTeal, .systemPink, .systemIndigo, .systemMint,
                                     .systemBrown, .systemCyan]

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

    static func makeScene(_ plan: PackPlan) -> (SCNScene, SCNNode) {
        let scene = SCNScene()
        let root = scene.rootNode
        let t = plan.trunk
        let W = t.W / 100, D = t.D / 100, H = t.H / 100

        // Arka koltuk sırtlığı: üst kısmı BAGAJA doğru yatık (gerçekte koltuk yolcu için geriye yatar).
        // Alt ucu, üst ucu bagaj alanına taşmayacak kadar geride durur.
        let seatAngle = 0.20                                   // radyan (~11°)
        let seatH = H * 1.15
        let seatBack = 0.05 + seatH * sin(seatAngle)            // alt ucun bagaj başlangıcına uzaklığı (m)

        // Halı taban (koltuğun dibine kadar uzanır)
        let floorL = D + seatBack + 0.02
        let floor = box(W + 0.04, 0.012, floorL, material(UIColor(white: 0.20, alpha: 1), roughness: 1))
        floor.position = SCNVector3(Float(W / 2), -0.006, Float(D - floorL / 2 + 0.01))
        root.addChildNode(floor)

        // Yan duvarlar: çok saydam (görüşü kapatmasın), sınır kenar çizgileriyle belli olur
        let wallMat = material(UIColor(white: 0.55, alpha: 1), roughness: 0.9, transparency: 0.05)
        for x in [-0.01, W + 0.01] {
            let wall = box(0.02, H, D, wallMat)
            wall.position = SCNVector3(Float(x), Float(H / 2), Float(D / 2))
            root.addChildNode(wall)
        }

        let seat = box(W + 0.04, seatH, 0.10, chamfer: 0.03, material(UIColor(white: 0.14, alpha: 1), roughness: 1))
        seat.pivot = SCNMatrix4MakeTranslation(0, Float(-seatH / 2), 0.05)   // dönme ekseni: alt-ön kenar
        seat.position = SCNVector3(Float(W / 2), 0, Float(-seatBack))
        seat.eulerAngles.x = Float(seatAngle)                    // pozitif: üst kısım +z'ye (bagaja) yatar
        root.addChildNode(seat)

        // Bagaj eşiği / tampon (ağız tarafı)
        let sill = box(W + 0.06, 0.10, 0.06, chamfer: 0.02, material(UIColor(white: 0.08, alpha: 1), roughness: 0.5))
        sill.position = SCNVector3(Float(W / 2), -0.04, Float(D + 0.035))
        root.addChildNode(sill)

        // Bagaj sınırı: yalnızca ince çerçeve çizgileri (raf hizası + dikey köşeler) — üstü açık kalır
        let edgeMat = material(UIColor(white: 0.85, alpha: 1), roughness: 0.5, transparency: 0.55)
        let r = 0.003
        func rod(_ a: SCNVector3, _ b: SCNVector3) {
            let dx = b.x - a.x, dy = b.y - a.y, dz = b.z - a.z
            let len = Double(sqrt(dx * dx + dy * dy + dz * dz))
            let n = box(abs(dx) > 0 ? len : r, abs(dy) > 0 ? len : r, abs(dz) > 0 ? len : r, edgeMat)
            n.position = SCNVector3((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2)
            n.castsShadow = false
            root.addChildNode(n)
        }
        let (w, h, d) = (Float(W), Float(H), Float(D))
        rod(SCNVector3(0, h, 0), SCNVector3(w, h, 0))          // raf hizası: arka kenar
        rod(SCNVector3(0, h, d), SCNVector3(w, h, d))          // raf hizası: ağız kenarı
        rod(SCNVector3(0, h, 0), SCNVector3(0, h, d))          // raf hizası: sol
        rod(SCNVector3(w, h, 0), SCNVector3(w, h, d))          // raf hizası: sağ
        for x in [Float(0), w] {
            rod(SCNVector3(x, 0, d), SCNVector3(x, h, d))      // ağız tarafı dikey köşeler
            rod(SCNVector3(x, 0, 0), SCNVector3(x, h, 0))      // arka dikey köşeler
        }

        // Davlumbaz kaplamaları (yuvarlatılmış)
        for o in t.obstacles {
            let r = min(o.dx, o.dz) / 100 * 0.45
            let n = box(o.dx / 100, o.dz / 100, o.dy / 100, chamfer: r,
                        material(UIColor(white: 0.30, alpha: 1), roughness: 0.8))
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
            gm.diffuse.contents = color
            gm.transparency = 0.22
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

        // Işıklar
        let ambient = SCNNode()
        ambient.light = SCNLight()
        ambient.light?.type = .ambient
        ambient.light?.intensity = 450
        root.addChildNode(ambient)

        let sun = SCNNode()
        sun.light = SCNLight()
        sun.light?.type = .directional
        sun.light?.intensity = 1100
        sun.light?.castsShadow = true
        sun.light?.shadowMode = .deferred
        sun.light?.shadowSampleCount = 8
        sun.light?.shadowRadius = 4
        sun.light?.shadowColor = UIColor(white: 0, alpha: 0.55)
        sun.eulerAngles = SCNVector3(-1.0, 0.35, 0)
        root.addChildNode(sun)

        // Kamera: bagaj ağzının önünden, yukarıdan
        let cam = SCNNode()
        cam.camera = SCNCamera()
        cam.camera?.fieldOfView = 48
        cam.camera?.zNear = 0.01
        cam.position = SCNVector3(Float(W / 2), Float(H * 2.0), Float(D * 2.5))
        cam.look(at: SCNVector3(Float(W / 2), Float(H * 0.25), Float(D * 0.45)))
        root.addChildNode(cam)

        return (scene, cam)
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
            main = box(w, h, l, chamfer: min(0.025, minDim * 0.2), material(color, roughness: 0.3, metalness: 0.15))
            // kulp: üst yüzde
            let handle = box(min(w * 0.4, 0.16), 0.022, min(l * 0.25, 0.03), chamfer: 0.008,
                             material(UIColor(white: 0.12, alpha: 1), roughness: 0.4))
            handle.position = SCNVector3(0, Float(h / 2 + 0.011), 0)
            container.addChildNode(handle)
            // fermuar çizgisi: gövdenin ortasında ince koyu kuşak
            let zip = box(w + 0.002, 0.006, l + 0.002, chamfer: 0.002, material(UIColor(white: 0.1, alpha: 1)))
            container.addChildNode(zip)
        case .box:
            let cardboard = UIColor(red: 0.78, green: 0.62, blue: 0.43, alpha: 1)
            main = box(w, h, l, chamfer: 0.004, material(cardboard, roughness: 0.95))
            // bant: üstte, eşyanın renginde (listeyle eşleşsin)
            let tape = box(w * 0.98, 0.003, min(l * 0.2, 0.06), material(color, roughness: 0.4))
            tape.position = SCNVector3(0, Float(h / 2 + 0.0015), 0)
            container.addChildNode(tape)
        case .bag:
            main = box(w, h, l, chamfer: minDim * 0.35, material(color, roughness: 0.95))
        case .generic:
            main = box(w, h, l, chamfer: min(0.012, minDim * 0.15), material(color, roughness: 0.6))
        }
        main.name = "main"
        container.addChildNode(main)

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
                main.geometry?.firstMaterial?.emission.contents = current ? UIColor(white: 0.18, alpha: 1) : UIColor.black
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
