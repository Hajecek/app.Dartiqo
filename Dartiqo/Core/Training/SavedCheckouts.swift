import Foundation

/// Checkouty uložené z chatu („Uložit do tréninku“). Trénink je nabídne jako vlastní hru
/// v kategorii Checkouty: každé skóre na jednu návštěvu.
enum SavedCheckouts {
    static let definitionID = "saved-checkouts"
    static let limit = 12
    private static let key = "training.savedCheckouts"

    /// Uložená skóre, nejnovější první.
    static var scores: [Int] {
        get { (UserDefaults.standard.array(forKey: key) as? [Int])?.filter { (2...170).contains($0) } ?? [] }
        set { UserDefaults.standard.set(Array(newValue.prefix(limit)), forKey: key) }
    }

    static func contains(_ score: Int) -> Bool { scores.contains(score) }

    /// Uloží skóre na začátek (opakované uložení ho jen posune nahoru).
    static func save(_ score: Int) {
        guard (2...170).contains(score) else { return }
        scores = [score] + scores.filter { $0 != score }
    }

    static func remove(_ score: Int) {
        scores = scores.filter { $0 != score }
    }

    /// Hra z uložených checkoutů; bez uložených žádná.
    static var definition: TrainingDefinition? {
        let leaves = scores
        return leaves.isEmpty ? nil : definition(for: leaves)
    }

    /// Hra z daných skóre, i když už uložená nejsou (odehraná nebo rozehraná hra).
    static func definition(for leaves: [Int]) -> TrainingDefinition {
        let list = leaves.map(String.init).joined(separator: ", ")
        return TrainingDefinition(
            id: definitionID, number: 900, title: "Moje checkouty",
            summary: "Checkouty uložené z chatu.",
            rules: "\(list). Každé skóre na jednu návštěvu, zavírá se doublem.",
            category: .checkout, minutes: max(3, leaves.count), listed: .advanced,
            options: TrainingOptions(checkouts: true),
            kind: .checkoutFixed(leaves: leaves, visits: 1, need: max(1, (leaves.count + 1) / 2), doubleIn: false))
    }
}

extension TrainingSession {
    /// Hra, která se hrála. Na rozdíl od `TrainingCatalog.find` nezávisí na tom, co je zrovna v nabídce.
    var definition: TrainingDefinition? {
        if definitionID == SavedCheckouts.definitionID, case .checkoutFixed(let leaves, _, _, _) = kind {
            return SavedCheckouts.definition(for: leaves)
        }
        return TrainingCatalog.find(definitionID)
    }
}
