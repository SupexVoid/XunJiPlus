import Foundation

enum MealType: String, CaseIterable, Codable, Identifiable {
    case breakfast = "早餐"
    case lunch = "午餐"
    case dinner = "晚餐"
    case snack = "加餐/练后"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch: return "sun.max.fill"
        case .dinner: return "moon.stars.fill"
        case .snack: return "bolt.fill"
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
    var fromPhotoAI: Bool = false
}

struct NutritionTargets: Codable {
    var calories: Int = 2250
    var proteinG: Double = 145
    var carbsG: Double = 250
    var fatG: Double = 65
}

struct GapFillerSuggestion: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var channel: String       // 大学食堂版 / 便利店版 / 外卖版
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
    let emoji: String
    let accentHex: String
    let estimatedMeal: MealLog
}
