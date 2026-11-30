import SceneKit
import UIKit
import simd

/// Gerçek araç gövdesi (3B model). Kaynak: Kenney "Car Kit" → suv (CC0, kenney.nl).
/// `car_suv.bin`: model, Python ile hazırlanmış yalın bir üçgen listesi (docs/3B_MODEL_KAYNAGI.md).
/// Model bagaj ölçülerine göre esnetilir: bagaj tabanı = kapı eşiği (y = 0), bagaj ağzı = arka kapak düzlemi
/// (z = D). Üst gövde (camlar + tavan) yarı saydam, bagaj kapağı yukarı kalkık → içerisi her açıdan görünür.
enum CarModel {
    struct Mesh {
        var pos: [SIMD3<Float>] = []
        var nrm: [SIMD3<Float>] = []
        var col: [SIMD3<Float>] = []
        var cat: [UInt8] = []          // üçgen başına: 0 boya, 1 kaplama/far, 2 cam
    }
    struct Model {
        var body: Mesh
        var tailgate: Mesh
        var wheel: Mesh
        var hubs: [SIMD3<Float>]
    }

    /// Modelin kendi ölçüleri (model birimi): eşik y = 0.5, tavan y = 1.3, arka kapak z = 1.15, boy 2.55
    private static let sillY: Float = 0.5
    private static let roofY: Float = 1.3
    private static let tailZ: Float = 1.15
    private static let modelLength: Float = 2.55

    static let suv: Model? = load("car_suv")

    // MARK: - Dosya okuma

    static func load(_ name: String) -> Model? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "bin"),
              let data = try? Data(contentsOf: url), data.count > 16 else { return nil }
        let bytes = [UInt8](data)
        guard bytes[0] == 65, bytes[1] == 82, bytes[2] == 67, bytes[3] == 49 else { return nil }  // "ARC1"
        var o = 4
        func u32() -> Int {
            let v = UInt32(bytes[o]) | UInt32(bytes[o + 1]) << 8 | UInt32(bytes[o + 2]) << 16 | UInt32(bytes[o + 3]) << 24
            o += 4
            return Int(v)
        }
        func f32() -> Float {
            let v = UInt32(bytes[o]) | UInt32(bytes[o + 1]) << 8 | UInt32(bytes[o + 2]) << 16 | UInt32(bytes[o + 3]) << 24
            o += 4
            return Float(bitPattern: v)
        }
        func v3() -> SIMD3<Float> {
            let x = f32(); let y = f32(); let z = f32()
            return SIMD3(x, y, z)
        }
        func mesh() -> Mesh? {
            guard o + 4 <= bytes.count else { return nil }
            let n = u32()
            guard o + n * (3 * 36 + 1) <= bytes.count else { return nil }
            var m = Mesh()
            m.pos.reserveCapacity(n * 3); m.nrm.reserveCapacity(n * 3); m.col.reserveCapacity(n * 3)
            for _ in 0..<n {
                for _ in 0..<3 {
                    m.pos.append(v3()); m.nrm.append(v3()); m.col.append(v3())
                }
                m.cat.append(bytes[o]); o += 1
            }
            return m
        }
        guard let body = mesh(), let tail = mesh(), let wheel = mesh(), o + 4 <= bytes.count else { return nil }
        let k = u32()
        guard o + k * 12 <= bytes.count else { return nil }
        var hubs: [SIMD3<Float>] = []
        for _ in 0..<k { hubs.append(v3()) }
        return Model(body: body, tailgate: tail, wheel: wheel, hubs: hubs)
    }

    // MARK: - Bagaja oturtma

    /// Kasa tipine göre görünüş ayarları (m)
    struct Style {
        var lift: Float        // bagaj tabanının yerden yüksekliği (eşik)
        var roofGap: Float     // bagaj yüksekliğinin üstünde tavana kalan pay
        var length: Float      // aracın boyu
        var paint: UIColor
    }

    static func style(for bodyType: String?) -> Style? {
        switch bodyType?.lowercased() {
        case "suv":
            // Duster'ın tanıtım rengi "Sandstone"a yakın bir bej
            return Style(lift: 0.68, roofGap: 0.14, length: 3.95,
                         paint: UIColor(red: 0.67, green: 0.61, blue: 0.50, alpha: 1))
        default:
            return nil      // şimdilik yalnız SUV modeli var; diğer kasalarda sade görünüm
        }
    }

    struct Fit {
        var W: Float, H: Float, D: Float
        var sx: Float, sLow: Float, sUp: Float, sz: Float
        var carWidth: Float { sx * 1.5 }
        var groundY: Float { -CarModel.sillY * sLow }

        init(W: Float, H: Float, D: Float, style: Style) {
            self.W = W; self.H = H; self.D = D
            sx = min(max(W + 0.6, 1.6), 1.9) / 1.5
            sLow = style.lift / CarModel.sillY
            sUp = (H + style.roofGap) / (CarModel.roofY - CarModel.sillY)
            sz = style.length / CarModel.modelLength
        }

        /// Eşiğin altı ve üstü ayrı ölçeklenir: tekerlekler/tampon gerçekçi, üst gövde bagaj yüksekliğine uyar
        func map(_ p: SIMD3<Float>) -> SIMD3<Float> {
            let dy = p.y - CarModel.sillY
            let y = dy < 0 ? dy * sLow : dy * sUp
            return SIMD3(W / 2 + p.x * sx, y, D + (p.z - CarModel.tailZ) * sz)
        }
        func mapNormal(_ n: SIMD3<Float>, at p: SIMD3<Float>) -> SIMD3<Float> {
            let sy = p.y < CarModel.sillY ? sLow : sUp
            return simd_normalize(SIMD3(n.x / sx, n.y / sy, n.z / sz))
        }
    }

    /// Araç düğümü (bagaj koordinatlarında, metre). Model yoksa ya da kasa tipi desteklenmiyorsa nil.
    static func node(W: Double, H: Double, D: Double, bodyType: String?) -> (node: SCNNode, fit: Fit)? {
        guard let model = suv, let st = style(for: bodyType) else { return nil }
        let fit = Fit(W: Float(W), H: Float(H), D: Float(D), style: st)
        let car = SCNNode()
        car.name = "car"

        let paintMat = SCNMaterial()
        paintMat.lightingModel = .physicallyBased
        paintMat.diffuse.contents = UIColor.white            // renk köşe renginden gelir
        paintMat.roughness.contents = NSNumber(value: 0.38)
        paintMat.metalness.contents = NSNumber(value: 0.15)
        paintMat.isDoubleSided = true                          // açık kapaktan iç yüzler de görünür

        let glassMat = SCNMaterial()
        glassMat.lightingModel = .physicallyBased
        glassMat.diffuse.contents = UIColor(red: 0.16, green: 0.20, blue: 0.25, alpha: 1)
        glassMat.roughness.contents = NSNumber(value: 0.08)
        glassMat.metalness.contents = NSNumber(value: 0.0)
        glassMat.transparency = 0.26
        glassMat.isDoubleSided = true
        glassMat.writesToDepthBuffer = false
        glassMat.blendMode = .alpha

        let paint = rgb(st.paint)

        // Gövde
        let body = geometry(model.body, fit: fit, paint: paint, opaque: paintMat, glass: glassMat, pivot: .zero)
        car.addChildNode(body)

        // Bagaj kapağı: üst kenarındaki menteşeden yukarı kaldırılmış
        var top: Float = -1e9
        for p in model.tailgate.pos { top = max(top, fit.map(p).y) }
        var hz: Float = 0, cnt: Float = 0
        for p in model.tailgate.pos {
            let q = fit.map(p)
            if q.y > top - 0.03 { hz += q.z; cnt += 1 }
        }
        let hinge = SIMD3<Float>(fit.W / 2, top, cnt > 0 ? hz / cnt : fit.D)
        let gate = geometry(model.tailgate, fit: fit, paint: paint, opaque: paintMat, glass: glassMat, pivot: hinge)
        gate.name = "tailgate"
        gate.position = SCNVector3(hinge.x, hinge.y, hinge.z)
        gate.eulerAngles = SCNVector3(-115 * Float.pi / 180, 0, 0)
        car.addChildNode(gate)

        // Tekerlekler (çember bozulmasın diye y ve z aynı ölçek)
        let wheelGeo = wheelGeometry(model.wheel, sx: fit.sx, s: fit.sLow, material: paintMat)
        for h in model.hubs {
            let w = SCNNode(geometry: wheelGeo)
            let c = fit.map(h)
            w.position = SCNVector3(c.x, c.y, c.z)
            if h.x > 0 { w.eulerAngles = SCNVector3(0, Float.pi, 0) }   // sağ taraf: aynalı
            car.addChildNode(w)
        }
        return (car, fit)
    }

    private static func rgb(_ c: UIColor) -> SIMD3<Float> {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        c.getRed(&r, green: &g, blue: &b, alpha: &a)
        return SIMD3(Float(r), Float(g), Float(b))
    }

    /// Üçgen listesi → SceneKit geometrisi (iki parça: opak ve cam)
    private static func geometry(_ m: Mesh, fit: Fit, paint: SIMD3<Float>,
                                 opaque: SCNMaterial, glass: SCNMaterial, pivot: SIMD3<Float>) -> SCNNode {
        var verts: [SCNVector3] = []
        var norms: [SCNVector3] = []
        var cols: [Float] = []
        var solidIdx: [UInt32] = []
        var glassIdx: [UInt32] = []
        verts.reserveCapacity(m.pos.count); norms.reserveCapacity(m.pos.count); cols.reserveCapacity(m.pos.count * 3)
        for i in 0..<m.pos.count {
            let p = fit.map(m.pos[i]) - pivot
            let n = fit.mapNormal(m.nrm[i], at: m.pos[i])
            verts.append(SCNVector3(p.x, p.y, p.z))
            norms.append(SCNVector3(n.x, n.y, n.z))
            let cat = m.cat[i / 3]
            let c = cat == 0 ? paint : m.col[i]
            cols.append(c.x); cols.append(c.y); cols.append(c.z)
            if cat == 2 { glassIdx.append(UInt32(i)) } else { solidIdx.append(UInt32(i)) }
        }
        let colData = cols.withUnsafeBufferPointer { Data(buffer: $0) }
        let colorSource = SCNGeometrySource(data: colData, semantic: .color, vectorCount: verts.count,
                                            usesFloatComponents: true, componentsPerVector: 3,
                                            bytesPerComponent: MemoryLayout<Float>.size, dataOffset: 0,
                                            dataStride: MemoryLayout<Float>.size * 3)
        let sources = [SCNGeometrySource(vertices: verts), SCNGeometrySource(normals: norms), colorSource]
        let node = SCNNode()
        if !solidIdx.isEmpty {
            let g = SCNGeometry(sources: sources, elements: [SCNGeometryElement(indices: solidIdx, primitiveType: .triangles)])
            g.materials = [opaque]
            node.addChildNode(SCNNode(geometry: g))
        }
        if !glassIdx.isEmpty {
            let g = SCNGeometry(sources: sources, elements: [SCNGeometryElement(indices: glassIdx, primitiveType: .triangles)])
            g.materials = [glass]
            let gn = SCNNode(geometry: g)
            gn.renderingOrder = 20          // eşyalardan sonra çizilsin (saydamlık doğru görünsün)
            gn.castsShadow = false
            node.addChildNode(gn)
        }
        return node
    }

    private static func wheelGeometry(_ m: Mesh, sx: Float, s: Float, material: SCNMaterial) -> SCNGeometry {
        var verts: [SCNVector3] = []
        var norms: [SCNVector3] = []
        var cols: [Float] = []
        for i in 0..<m.pos.count {
            let p = m.pos[i]
            verts.append(SCNVector3(p.x * sx, p.y * s, p.z * s))
            let n = simd_normalize(SIMD3(m.nrm[i].x / sx, m.nrm[i].y / s, m.nrm[i].z / s))
            norms.append(SCNVector3(n.x, n.y, n.z))
            cols.append(m.col[i].x); cols.append(m.col[i].y); cols.append(m.col[i].z)
        }
        let colData = cols.withUnsafeBufferPointer { Data(buffer: $0) }
        let colorSource = SCNGeometrySource(data: colData, semantic: .color, vectorCount: verts.count,
                                            usesFloatComponents: true, componentsPerVector: 3,
                                            bytesPerComponent: MemoryLayout<Float>.size, dataOffset: 0,
                                            dataStride: MemoryLayout<Float>.size * 3)
        let idx: [UInt32] = (0..<UInt32(verts.count)).map { $0 }
        let g = SCNGeometry(sources: [SCNGeometrySource(vertices: verts), SCNGeometrySource(normals: norms), colorSource],
                            elements: [SCNGeometryElement(indices: idx, primitiveType: .triangles)])
        g.materials = [material]
        return g
    }
}
