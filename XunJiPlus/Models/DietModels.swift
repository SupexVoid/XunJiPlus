import Foundation

enum MealType: String, CaseIterable, Codable, Identifiable {
    case breakfast = "早餐"
    case lunch = "午餐"
    case dinner = "晚餐"
    case snack = "加餐"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .breakfast: return "sunrise"
        case .lunch: return "sun.max"
        case .dinner: return "moon.stars"
        case .snack: return "bolt"
        }
    }
}

struct MealLog: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var mealType: MealType
    var calories: Int
    var proteinG: Double
    var carbsG: Double
    var fatG: Double
    var timestamp: Date = Date()
    var aiComment: String = ""
    var imageSystemBadge: String = "fork.knife"
    var assetImageName: String? = nil
    var fromPhotoAI: Bool = false
}

struct NutritionTargets: Codable {
    var calories: Int = 2250
    var proteinG: Double = 145
    var carbsG: Double = 250
    var fatG: Double = 65
    var waterMl: Int = 2200

    init(calories: Int = 2250, proteinG: Double = 145, carbsG: Double = 250, fatG: Double = 65, waterMl: Int = 2200) {
        self.calories = calories
        self.proteinG = proteinG
        self.carbsG = carbsG
        self.fatG = fatG
        self.waterMl = waterMl
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        calories = try c.decodeIfPresent(Int.self, forKey: .calories) ?? 2250
        proteinG = try c.decodeIfPresent(Double.self, forKey: .proteinG) ?? 145
        carbsG = try c.decodeIfPresent(Double.self, forKey: .carbsG) ?? 250
        fatG = try c.decodeIfPresent(Double.self, forKey: .fatG) ?? 65
        waterMl = try c.decodeIfPresent(Int.self, forKey: .waterMl) ?? 2200
    }
}

struct GapFillerSuggestion: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var channel: String
    var icon: String
    var title: String
    var items: String
    var calories: Int
    var proteinG: Double
    var priceHint: String
    var reason: String
}

struct SampleFoodPhotoPreset: Identifiable {
    let id = UUID()
    let title: String
    let subtitle: String
    let assetImageName: String?
    let emoji: String
    let estimatedMeal: MealLog
}
