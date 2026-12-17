import SwiftUI
import RealityKit

// MARK: - 3D scéna sestavy

/// Pozadí sestavy jako 3D scéna (RealityKit): terč na skříni s drátěným pavoukem, tři šipky v trojité dvacítce
/// s letkami v barvě klubu, reflektor se stíny a lesklá podlaha s čárou odhodu. Scéna se jemně pohupuje
/// (vypnuto při Omezit pohyb). Jen dekorace – bez interakce a mimo VoiceOver.
struct FantasyArena3D: View {
    var accent: Color = Theme.brand
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        RealityView { content in
            content.camera = .virtual
            let scene = await FantasyArenaScene.make(accent: UIColor(accent), animate: !reduceMotion)
            content.add(scene)
        }
        .background(Color.black)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

@MainActor
enum FantasyArenaScene {
    /// Rozměry v metrech: terč o průměru 1 m (včetně prstence s čísly) visí nad podlahou.
    static let boardCenter: SIMD3<Float> = [0, 1.32, -0.9]

    static func make(accent: UIColor, animate: Bool) async -> Entity {
        let root = Entity()

        let camera = PerspectiveCamera()
        // Vodorovné zorné pole: terč má na úzkém i širokém displeji stejnou šířku. Kamera míří pod terč,
        // takže terč je v horní části a dolní polovinu vyplní podlaha, na které stojí karty hráčů.
        camera.camera.fieldOfViewOrientation = .horizontal
        camera.camera.fieldOfViewInDegrees = 40
        camera.look(at: [0, -0.24, -0.9], from: [0, 1.4, 2.7], relativeTo: nil)
        root.addChild(camera)

        root.addChild(await floor(accent: accent))
        root.addChild(backWall())

        // Terč, skříň a šipky tvoří jeden celek, který se pohupuje
        let rig = Entity()
        rig.position = boardCenter
        root.addChild(rig)

        rig.addChild(cabinet(accent: accent))
        rig.addChild(await board())
        for (offset, tilt) in [(SIMD2<Float>(-0.022, 0.232), SIMD2<Float>(0.10, -0.06)),
                               (SIMD2<Float>(0.018, 0.236), SIMD2<Float>(0.13, 0.07)),
                               (SIMD2<Float>(0.003, 0.004), SIMD2<Float>(0.06, 0.02))] {
            let d = dart(accent: accent)
            d.position = [offset.x, offset.y, 0.006]
            d.scale = [1.6, 1.6, 1.6]
            d.orientation = simd_quatf(angle: tilt.x, axis: [1, 0, 0]) * simd_quatf(angle: tilt.y, axis: [0, 1, 0])
            rig.addChild(d)
        }

        addLights(to: root, accent: accent)

        if animate {
            let base = rig.transform
            var from = base, to = base
            from.rotation = simd_quatf(angle: -0.07, axis: [0, 1, 0]) * simd_quatf(angle: 0.015, axis: [1, 0, 0])
            to.rotation = simd_quatf(angle: 0.07, axis: [0, 1, 0]) * simd_quatf(angle: -0.015, axis: [1, 0, 0])
            let sway = FromToByAnimation<Transform>(from: from, to: to, duration: 7, timing: .easeInOut,
                                                    bindTarget: .transform, repeatMode: .autoReverse)
            if let resource = try? AnimationResource.generate(with: sway) {
                rig.playAnimation(resource)
            }
        }
        return root
    }

    // MARK: Části scény

    /// Podlaha pódia: tmavá plocha se světelným kuželem pod hráči. Kužel je v textuře (bez závislosti na světlech),
    /// aby podlaha vypadala stejně na každém zařízení.
    private static func floor(accent: UIColor) async -> ModelEntity {
        var m = UnlitMaterial()
        if let image = FantasyStageFloor(accent: Color(accent)).render(),
           let texture = try? await TextureResource(image: image, options: .init(semantic: .color)) {
            m.color = .init(tint: .white, texture: .init(texture))
        } else {
            m.color = .init(tint: UIColor(white: 0.04, alpha: 1))
        }
        let e = ModelEntity(mesh: .generatePlane(width: 8, depth: 8), materials: [m])
        e.position = [0, 0, 0.6]
        return e
    }

    /// Tmavá zadní stěna, na které se rozlévá barevné protisvětlo.
    private static func backWall() -> ModelEntity {
        var m = PhysicallyBasedMaterial()
        m.baseColor = .init(tint: UIColor(white: 0.045, alpha: 1))
        m.roughness = 1.0
        m.specular = 0.0
        let e = ModelEntity(mesh: .generatePlane(width: 10, height: 6), materials: [m])
        e.position = [0, 3, -1.25]
        return e
    }

    /// Kulatý surround za terčem v barvě klubu s tenkou světlou hranou a černým ráfkem terče.
    private static func cabinet(accent: UIColor) -> Entity {
        let group = Entity()
        func disc(radius: Float, depth: Float, z: Float, material: some RealityKit.Material) {
            let e = ModelEntity(mesh: .generateCylinder(height: depth, radius: radius), materials: [material])
            e.orientation = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
            e.position = [0, 0, z]
            group.addChild(e)
        }
        var edge = PhysicallyBasedMaterial()
        edge.baseColor = .init(tint: accent)
        edge.roughness = 0.3
        edge.metallic = 0.4
        disc(radius: 0.65, depth: 0.04, z: -0.09, material: edge)

        var surround = PhysicallyBasedMaterial()
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        accent.getRed(&r, green: &g, blue: &b, alpha: &a)
        surround.baseColor = .init(tint: UIColor(red: r * 0.16, green: g * 0.16, blue: b * 0.16, alpha: 1))
        surround.roughness = 0.75
        disc(radius: 0.635, depth: 0.05, z: -0.06, material: surround)

        var rimMat = PhysicallyBasedMaterial()
        rimMat.baseColor = .init(tint: UIColor(white: 0.05, alpha: 1))
        rimMat.roughness = 0.5
        disc(radius: 0.515, depth: 0.06, z: -0.031, material: rimMat)
        return group
    }

    private static func board() async -> ModelEntity {
        var m = PhysicallyBasedMaterial()
        m.roughness = 0.92
        if let image = FantasyDartboardFace.render(), let texture = try? await TextureResource(image: image, options: .init(semantic: .color)) {
            m.baseColor = .init(tint: .white, texture: .init(texture))
            m.blending = .transparent(opacity: 1.0)
            m.opacityThreshold = 0.5
        } else {
            m.baseColor = .init(tint: UIColor(white: 0.15, alpha: 1))
        }
        return ModelEntity(mesh: .generatePlane(width: 1, height: 1), materials: [m])
    }

    /// Šipka podél osy +Z (hrot v počátku, letky ke kameře).
    private static func dart(accent: UIColor) -> Entity {
        let dart = Entity()
        let body = Entity()
        body.orientation = simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
        dart.addChild(body)

        func metal(_ white: CGFloat, roughness: Float) -> PhysicallyBasedMaterial {
            var m = PhysicallyBasedMaterial()
            m.baseColor = .init(tint: UIColor(white: white, alpha: 1))
            m.metallic = 0.55
            m.roughness = .init(floatLiteral: roughness)
            return m
        }
        func part(_ mesh: MeshResource, _ material: some RealityKit.Material, y: Float) {
            let e = ModelEntity(mesh: mesh, materials: [material])
            e.position = [0, y, 0]
            body.addChild(e)
        }
        part(.generateCylinder(height: 0.04, radius: 0.0028), metal(0.85, roughness: 0.25), y: 0.02)
        part(.generateCylinder(height: 0.07, radius: 0.0085), metal(0.45, roughness: 0.35), y: 0.075)
        for i in 0..<5 {
            part(.generateCylinder(height: 0.003, radius: 0.0092), metal(0.25, roughness: 0.6), y: 0.048 + Float(i) * 0.011)
        }
        var shaftMat = PhysicallyBasedMaterial()
        shaftMat.baseColor = .init(tint: UIColor(white: 0.08, alpha: 1))
        shaftMat.roughness = 0.4
        part(.generateCylinder(height: 0.07, radius: 0.0045), shaftMat, y: 0.145)

        var flightMat = PhysicallyBasedMaterial()
        flightMat.baseColor = .init(tint: accent)
        flightMat.roughness = 0.55
        flightMat.faceCulling = .none
        for angle in [Float(0), .pi / 2] {
            let flight = ModelEntity(mesh: .generateBox(width: 0.058, height: 0.075, depth: 0.0015, cornerRadius: 0.0007), materials: [flightMat])
            flight.position = [0, 0.19, 0]
            flight.orientation = simd_quatf(angle: angle, axis: [0, 1, 0])
            body.addChild(flight)
        }
        return dart
    }

    private static func addLights(to root: Entity, accent: UIColor) {
        // Hlavní reflektor na terč se stíny šipek
        let key = SpotLight()
        key.light.color = .white
        key.light.intensity = 90_000
        key.light.innerAngleInDegrees = 22
        key.light.outerAngleInDegrees = 42
        key.light.attenuationRadius = 9
        key.shadow = SpotLightComponent.Shadow()
        key.look(at: boardCenter, from: [0.35, 3.0, 1.6], relativeTo: nil)
        root.addChild(key)

        // Barevné protisvětlo v barvě klubu
        let rimLight = PointLight()
        rimLight.light.color = accent
        rimLight.light.intensity = 120_000
        rimLight.light.attenuationRadius = 2.6
        rimLight.position = [0, 1.35, -1.0]
        root.addChild(rimLight)

        let fill = DirectionalLight()
        fill.light.color = .white
        fill.light.intensity = 120
        fill.look(at: [0, 0.5, 0], from: [0, 2, 4], relativeTo: nil)
        root.addChild(fill)
    }
}

// MARK: - Textura podlahy

/// Kruhový světelný kužel na tmavé podlaze s jemným nádechem barvy klubu a prstencem na okraji kuželu.
struct FantasyStageFloor: View {
    var accent: Color

    @MainActor
    func render(size: CGFloat = 1024) -> CGImage? {
        let renderer = ImageRenderer(content: frame(width: size, height: size))
        renderer.scale = 1
        return renderer.cgImage
    }

    var body: some View {
        ZStack {
            Color(white: 0.025)
            RadialGradient(stops: [
                .init(color: Color(white: 0.30), location: 0),
                .init(color: Color(white: 0.16), location: 0.18),
                .init(color: accent.opacity(0.10), location: 0.32),
                .init(color: Color(white: 0.025).opacity(0), location: 0.5),
            ], center: .center, startRadius: 0, endRadius: 512)
            Circle()
                .strokeBorder(accent.opacity(0.35), lineWidth: 3)
                .frame(width: 340, height: 340)
                .blur(radius: 2)
        }
    }
}

// MARK: - Textura terče

/// Turnajový terč: 20 výsečí (černá a krémová), dvojité a trojité pole (červená a zelená), bull, drátěný
/// pavouk a prstenec s čísly. Kreslí se jednou do obrázku pro 3D texturu.
struct FantasyDartboardFace: View {
    static let numbers = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]

    @MainActor
    static func render(size: CGFloat = 1024) -> CGImage? {
        let renderer = ImageRenderer(content: FantasyDartboardFace().frame(width: size, height: size))
        renderer.scale = 1
        return renderer.cgImage
    }

    var body: some View {
        Canvas { ctx, size in
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let R = min(size.width, size.height) / 2
            // Poměry podle turnajového terče (vnější hrana double = 0.756 R, zbytek je prstenec s čísly)
            let doubleOut = 0.756 * R, doubleIn = 0.72 * R, trebleOut = 0.476 * R, trebleIn = 0.44 * R
            let outerBull = 0.071 * R, bull = 0.028 * R

            ctx.fill(Path(ellipseIn: CGRect(x: c.x - R, y: c.y - R, width: 2 * R, height: 2 * R)), with: .color(Color(white: 0.06)))

            let black = Color(white: 0.09), cream = Color(red: 0.93, green: 0.88, blue: 0.76)
            let red = Color(red: 0.80, green: 0.10, blue: 0.12), green = Color(red: 0.05, green: 0.50, blue: 0.26)
            func sector(_ i: Int, _ r0: CGFloat, _ r1: CGFloat) -> Path {
                let a0 = Angle.degrees(Double(i) * 18 - 99), a1 = Angle.degrees(Double(i) * 18 - 81)
                var p = Path()
                p.addArc(center: c, radius: r1, startAngle: a0, endAngle: a1, clockwise: false)
                p.addArc(center: c, radius: r0, startAngle: a1, endAngle: a0, clockwise: true)
                p.closeSubpath()
                return p
            }
            for i in 0..<20 {
                let even = i % 2 == 0
                let single = even ? black : cream, ring = even ? red : green
                ctx.fill(sector(i, outerBull, trebleIn), with: .color(single))
                ctx.fill(sector(i, trebleIn, trebleOut), with: .color(ring))
                ctx.fill(sector(i, trebleOut, doubleIn), with: .color(single))
                ctx.fill(sector(i, doubleIn, doubleOut), with: .color(ring))
            }
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - outerBull, y: c.y - outerBull, width: 2 * outerBull, height: 2 * outerBull)), with: .color(green))
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - bull, y: c.y - bull, width: 2 * bull, height: 2 * bull)), with: .color(red))

            // Drátěný pavouk
            let wire = GraphicsContext.Shading.color(Color(white: 0.78).opacity(0.75))
            for r in [doubleOut, doubleIn, trebleOut, trebleIn, outerBull, bull] {
                ctx.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: wire, lineWidth: R * 0.004)
            }
            for i in 0..<20 {
                let a = (Double(i) * 18 - 99) * .pi / 180
                var p = Path()
                p.move(to: CGPoint(x: c.x + outerBull * cos(a), y: c.y + outerBull * sin(a)))
                p.addLine(to: CGPoint(x: c.x + doubleOut * cos(a), y: c.y + doubleOut * sin(a)))
                ctx.stroke(p, with: wire, lineWidth: R * 0.004)
            }

            // Čísla
            let numberRadius = (doubleOut + R) / 2
            for (i, n) in Self.numbers.enumerated() {
                let a = (Double(i) * 18 - 90) * .pi / 180
                let point = CGPoint(x: c.x + numberRadius * cos(a), y: c.y + numberRadius * sin(a))
                ctx.draw(Text("\(n)").font(.system(size: R * 0.12, weight: .heavy, design: .rounded)).foregroundStyle(Color.white), at: point)
            }
            ctx.stroke(Path(ellipseIn: CGRect(x: c.x - R * 0.985, y: c.y - R * 0.985, width: 1.97 * R, height: 1.97 * R)),
                       with: .color(Color(white: 0.6).opacity(0.5)), lineWidth: R * 0.012)
        }
    }
}
