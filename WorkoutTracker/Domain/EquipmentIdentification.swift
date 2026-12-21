import Foundation

struct EquipmentIdentification: Codable, Equatable {
    var identity: String
    var label: String
    var manufacturer: String
    var modelName: String
    var visibleText: String
    var exerciseIDs: [UUID]
    /// D96: the AI's guess at the equipment type (an `EquipmentCategory` raw value, or "unknown"). Optional: a server
    /// without it (before the deploy) still decodes.
    var equipmentType: String? = nil
    /// Machine updates 06 (D104): which of the machines sent with the scan it is (their number; 0 = none), how sure
    /// the AI is (certain / likely / none) and up to three others it could be. Absent from a server before 06 and from a
    /// scan sent without machines; read only through `MachineRecognition.Reply.read`, against the request it answers.
    var machineNumber: Int? = nil
    var matchCertainty: String? = nil
    var alternativeNumbers: [Int]? = nil
    private enum CodingKeys: String, CodingKey {
        case identity, label, manufacturer, modelName, visibleText, exerciseIDs, equipmentType
        case machineNumber, matchCertainty, alternativeNumbers
    }

    // The instructions and schema live on the server (ticket 06: `server/src/ai.ts`, scan-machine).
    func validated(allowed: Set<UUID>) throws -> Self {
        guard ["specific", "generic", "uncertain"].contains(identity), label.count <= 100,
              manufacturer.count <= 100, modelName.count <= 150, visibleText.count <= 1000,
              exerciseIDs.count <= 6, Set(exerciseIDs).count == exerciseIDs.count,
              Set(exerciseIDs).isSubset(of: allowed) else { throw TerraError.invalidResponse }
        var result = self
        // A guess that is not one of the app's types (or "unknown") is no guess.
        if let type = equipmentType, EquipmentCategory(rawValue: type) == nil { result.equipmentType = nil }
        let maker = manufacturer.trimmingCharacters(in: .whitespacesAndNewlines)
        let model = modelName.trimmingCharacters(in: .whitespacesAndNewlines)
        if identity != "specific" || maker.isEmpty || model.isEmpty || visibleText.isEmpty {
            // D96: a maker READ on the machine (with the text it was read from) is kept without a model — it prefills
            // Model ("Life Fitness"); it still claims no catalog model (resolve needs specific and both).
            let makerRead = identity != "uncertain" && !maker.isEmpty && !visibleText.isEmpty
            if !makerRead { result.manufacturer = "" }
            result.modelName = ""
            if identity == "specific" { result.identity = "generic" }
        }
        return result
    }
    static func normalized(_ value: String) -> String {
        value.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .components(separatedBy: CharacterSet.alphanumerics.inverted).filter { !$0.isEmpty }.joined(separator: " ")
    }
}

/// Exact catalog resolution is shared by proposal display and final Add. No ranked nearest-match shortcut.
enum EquipmentIdentityResolution {
    case catalog(EquipmentModel)
    case newModel(manufacturer: String, name: String)
    case ambiguous
    case generic

    static func resolve(_ proposal: EquipmentIdentification, among models: [EquipmentModel], exerciseNames: [String] = []) -> Self {
        let brand = proposal.manufacturer.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = proposal.modelName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard proposal.identity == "specific", !brand.isEmpty, !name.isEmpty,
              brand.count <= 100, name.count <= 150, !proposal.visibleText.isEmpty else { return .generic }
        // A readable movement title is not a hardware identity. Without this guard an AI
        // "specific" answer like Hack Squat/Dead Lift creates a false shared model history.
        if isMovementOnlyName(name, exerciseNames: exerciseNames) { return .generic }
        let matches = exactMatches(manufacturer: brand, modelName: name, among: models)
        if matches.count > 1 { return .ambiguous }
        if let model = matches.first { return .catalog(model) }
        return .newModel(manufacturer: brand, name: name)
    }
    /// Catalog rows whose normalized maker AND model equal the answer's — the rows an ambiguous
    /// answer names (Floodlight ticket 07 lists them; D56 still saves no model).
    static func exactMatches(manufacturer: String, modelName: String, among models: [EquipmentModel]) -> [EquipmentModel] {
        let brand = EquipmentIdentification.normalized(manufacturer)
        let name = EquipmentIdentification.normalized(modelName)
        return models.filter {
            EquipmentIdentification.normalized($0.manufacturer) == brand
            && EquipmentIdentification.normalized($0.modelName) == name
        }
    }
    static func isMovementOnlyName(_ name: String, exerciseNames: [String]) -> Bool {
        guard !exerciseNames.isEmpty, !name.contains(where: \.isNumber) else { return false }
        let decorations = ["plate loaded", "selectorized", "machine", "seated", "standing", "station", "wide", "narrow", "grip"]
        func compact(_ value: String) -> String {
            var value = EquipmentIdentification.normalized(value).replacingOccurrences(of: " ", with: "")
            for word in decorations { value = value.replacingOccurrences(of: word.replacingOccurrences(of: " ", with: ""), with: "") }
            return value
        }
        var remaining = compact(name)
        let movements = Set((exerciseNames + ["Pulldown", "Chest press", "Shoulder press"]).map(compact)).filter { !$0.isEmpty }.sorted { $0.count > $1.count }
        for movement in movements { remaining = remaining.replacingOccurrences(of: movement, with: "") }
        return remaining.isEmpty
    }

}
