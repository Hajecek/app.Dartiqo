import CoreML
import CoreVideo
import Foundation

/// Neuronová síť z balíčku aplikace: čtvercový barevný obraz dovnitř (nebo víc obrazů stejné velikosti),
/// mřížka jistot (`heat`) a posunů (`offset`) ven. Načte se až při prvním výpočtu, mimo hlavní vlákno.
///
/// Core ML si samo vybírá, kde síť poběží (procesor, grafika, neuronový čip). Rychlá cesta ale umí vrátit
/// nesmysly, a to bez chyby: v simulátoru vychází samé nuly. Proto se síť při načtení spustí na zkušebním
/// obrazu dvakrát, na procesoru a na rychlé cestě, a rychlá se použije jen tehdy, když vyjde stejně.
nonisolated final class VisionNetwork: @unchecked Sendable {
    struct Output: Equatable, Sendable {
        var heat: [Float]
        var offset: [Float]
    }

    private let url: URL?
    private let side: Int
    /// Jména obrazových vstupů sítě, v pořadí, v jakém se předávají do `run`.
    private let inputs: [String]
    /// Hlídá síť a výpočet (běží vždy jen jeden).
    private let lock = NSLock()
    /// Hlídá `failed`, aby se na dotaz z obrazovky nečekalo na konec výpočtu.
    private let state = NSLock()
    private var model: MLModel?
    private var loaded = false
    private var failed = false

    /// - Parameters:
    ///   - side: strana vstupního obrazu v pixelech.
    ///   - inputs: jména obrazových vstupů sítě.
    init(named name: String, side: Int, inputs: [String] = ["image"], bundle: Bundle = .main) {
        url = bundle.url(forResource: name, withExtension: "mlmodelc")
        self.side = side
        self.inputs = inputs
    }

    /// Síť je v aplikaci a nic neukázalo, že by nešla spustit.
    var isAvailable: Bool {
        guard url != nil else { return false }
        state.lock()
        defer { state.unlock() }
        return !failed
    }

    /// Načte síť předem, aby první výpočet nečekal. Trvá i vteřinu, volat mimo hlavní vlákno.
    func prepare() {
        lock.lock()
        defer { lock.unlock() }
        _ = ready()
    }

    /// Výstup sítě pro obraz BGRA o straně `side`. Nil, když síť v aplikaci není nebo výpočet selhal.
    func run(_ image: CVPixelBuffer) -> Output? {
        run([image])
    }

    /// Výstup sítě s více vstupy: obrazy v pořadí `inputs`.
    func run(_ images: [CVPixelBuffer]) -> Output? {
        guard images.count == inputs.count else { return nil }
        lock.lock()
        defer { lock.unlock() }
        guard let model = ready() else { return nil }
        return Self.run(model, images: Dictionary(uniqueKeysWithValues: zip(inputs, images)))
    }

    private func ready() -> MLModel? {
        if !loaded {
            loaded = true
            model = url.flatMap { Self.load($0, side: side, inputs: inputs) }
            if model == nil {
                state.lock()
                failed = true
                state.unlock()
            }
        }
        return model
    }

    /// Síť na rychlé cestě, pokud na ní počítá totéž co na procesoru. Jinak síť na procesoru.
    static func load(_ url: URL, side: Int, inputs: [String] = ["image"]) -> MLModel? {
        // Každý vstup dostane jiný zkušební obraz: síť na dvojici snímků by na dvou stejných neměla co hledat.
        var images: [String: CVPixelBuffer] = [:]
        for (index, name) in inputs.enumerated() {
            guard let image = probe(side: side, variant: index) else { return nil }
            images[name] = image
        }
        guard let careful = model(url, units: .cpuOnly), let expected = run(careful, images: images) else { return nil }
        guard let fast = model(url, units: .all), let got = run(fast, images: images), agree(expected, got) else { return careful }
        return fast
    }

    private static func model(_ url: URL, units: MLComputeUnits) -> MLModel? {
        let configuration = MLModelConfiguration()
        configuration.computeUnits = units
        return try? MLModel(contentsOf: url, configuration: configuration)
    }

    static func run(_ model: MLModel, image: CVPixelBuffer) -> Output? {
        run(model, images: ["image": image])
    }

    static func run(_ model: MLModel, images: [String: CVPixelBuffer]) -> Output? {
        guard let input = try? MLDictionaryFeatureProvider(dictionary: images.mapValues { MLFeatureValue(pixelBuffer: $0) }),
              let output = try? model.prediction(from: input),
              let heat = output.featureValue(for: "heat")?.multiArrayValue,
              let offset = output.featureValue(for: "offset")?.multiArrayValue else { return nil }
        return Output(heat: MLShapedArray<Float>(converting: heat).scalars, offset: MLShapedArray<Float>(converting: offset).scalars)
    }

    /// Dva výstupy se liší jen zaokrouhlením: stejný tvar, samá čísla a průměrný rozdíl pod `tolerance`.
    static func agree(_ a: Output, _ b: Output, tolerance: Float = 0.02) -> Bool {
        func close(_ x: [Float], _ y: [Float]) -> Bool {
            guard x.count == y.count, !x.isEmpty else { return false }
            var total: Float = 0
            for index in x.indices { total += abs(x[index] - y[index]) }
            // Nečíselný výsledek porovnáním neprojde.
            return total / Float(x.count) < tolerance
        }
        return close(a.heat, b.heat) && close(a.offset, b.offset)
    }

    /// Zkušební obraz: barevné pruhy a kruhy, na kterých síť dá všude jiný posun. Každá `variant` je jiná.
    static func probe(side: Int, variant: Int = 0) -> CVPixelBuffer? {
        guard side > 0, let buffer = FrameWarp.empty(size: side) else { return nil }
        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
        guard let base = CVPixelBufferGetBaseAddress(buffer)?.assumingMemoryBound(to: UInt8.self) else { return nil }
        let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
        let middle = side / 2 + variant * side / 7
        for row in 0..<side {
            for column in 0..<side {
                let dx = column - middle, dy = row - middle + variant * 11
                let ring = (dx * dx + dy * dy) / (side * 3)
                let pixel = base + row * rowBytes + column * 4
                pixel[0] = UInt8((column * 5 + ring * 40) & 255)
                pixel[1] = UInt8((row * 3 + column / 7 * 60) & 255)
                pixel[2] = UInt8((ring * 90 + row / 9 * 70) & 255)
                pixel[3] = 255
            }
        }
        return buffer
    }
}
