import UIKit
import CoreImage

/// Renders a high-craft shareable post-workout poster using Core Graphics + Core Image (Requirement e).
enum WorkoutCardRenderer {
    static func renderPoster(
        userName: String,
        date: Date,
        totalVolumeKg: Double,
        setCount: Int,
        prCount: Int,
        muscles: [MuscleGroup],
        streakDays: Int,
        coachNote: String,
        persona: CoachPersona
    ) -> UIImage {
        let size = CGSize(width: 900, height: 1260)
        let renderer = UIGraphicsImageRenderer(size: size)

        let baseImage = renderer.image { ctx in
            let cg = ctx.cgContext
            let rect = CGRect(origin: .zero, size: size)

            // 1. Deep Obsidian Gradient Background
            let colors = [
                UIColor(red: 0.06, green: 0.08, blue: 0.14, alpha: 1).cgColor,
                UIColor(red: 0.10, green: 0.08, blue: 0.22, alpha: 1).cgColor,
                UIColor(red: 0.04, green: 0.05, blue: 0.09, alpha: 1).cgColor
            ]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 0.52, 1]) {
                cg.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: size.width, y: size.height), options: [])
            }

            // 2. Ambient Neon Orbs
            drawGlowCircle(cg: cg, center: CGPoint(x: 740, y: 200), radius: 280, color: UIColor(red: 0.20, green: 0.85, blue: 0.65, alpha: 0.28))
            drawGlowCircle(cg: cg, center: CGPoint(x: 170, y: 980), radius: 320, color: UIColor(red: 0.98, green: 0.45, blue: 0.22, alpha: 0.24))

            // 3. Border Frame
            let framePath = UIBezierPath(roundedRect: rect.insetBy(dx: 36, dy: 36), cornerRadius: 42)
            UIColor.white.withAlphaComponent(0.14).setStroke()
            framePath.lineWidth = 2.5
            framePath.stroke()

            // 4. Header Brand + Date
            let df = DateFormatter()
            df.dateFormat = "yyyy.MM.dd · HH:mm"

            drawText("训记Plus · AI 力量战报", at: CGPoint(x: 78, y: 84), font: .systemFont(ofSize: 34, weight: .heavy), color: UIColor(red: 0.28, green: 0.94, blue: 0.72, alpha: 1))
            drawText("\(userName) 的第 \(streakDays) 天连胜打卡  |  \(df.string(from: date))", at: CGPoint(x: 78, y: 136), font: .systemFont(ofSize: 22, weight: .medium), color: UIColor.white.withAlphaComponent(0.72))

            // 5. Big Hero Volume Metric
            drawText("本次训练总容量", at: CGPoint(x: 78, y: 245), font: .systemFont(ofSize: 26, weight: .semibold), color: UIColor.white.withAlphaComponent(0.65))
            drawText("\(Int(totalVolumeKg))", at: CGPoint(x: 74, y: 285), font: .systemFont(ofSize: 136, weight: .black), color: .white)
            drawText("KG", at: CGPoint(x: 520, y: 362), font: .systemFont(ofSize: 42, weight: .bold), color: UIColor(red: 0.28, green: 0.94, blue: 0.72, alpha: 1))

            // 6. Stat Pills
            drawStatCard(cg: cg, rect: CGRect(x: 78, y: 475, width: 235, height: 150), title: "完成组数", value: "\(setCount) 组", accent: UIColor(red: 0.36, green: 0.68, blue: 1.0, alpha: 1))
            drawStatCard(cg: cg, rect: CGRect(x: 332, y: 475, width: 235, height: 150), title: "新破纪录", value: prCount > 0 ? "+\(prCount) PR" : "稳健推进", accent: UIColor(red: 1.0, green: 0.62, blue: 0.24, alpha: 1))
            drawStatCard(cg: cg, rect: CGRect(x: 586, y: 475, width: 235, height: 150), title: "连胜火苗", value: "\(streakDays) 天", accent: UIColor(red: 0.98, green: 0.38, blue: 0.56, alpha: 1))

            // 7. Trained Muscles Chips
            drawText("今日主攻肌群", at: CGPoint(x: 78, y: 675), font: .systemFont(ofSize: 24, weight: .bold), color: UIColor.white.withAlphaComponent(0.75))
            let muscleList = muscles.isEmpty ? [.midLowerChest, .triceps] : muscles
            var chipX: CGFloat = 78
            for muscle in muscleList.prefix(4) {
                let chipRect = CGRect(x: chipX, y: 722, width: 170, height: 56)
                let path = UIBezierPath(roundedRect: chipRect, cornerRadius: 28)
                UIColor(red: 0.28, green: 0.94, blue: 0.72, alpha: 0.18).setFill()
                path.fill()
                UIColor(red: 0.28, green: 0.94, blue: 0.72, alpha: 0.55).setStroke()
                path.lineWidth = 1.5
                path.stroke()

                drawText(muscle.rawValue, at: CGPoint(x: chipX + 34, y: 735), font: .systemFont(ofSize: 24, weight: .bold), color: .white)
                chipX += 188
            }

            // 8. AI Coach Quote Box
            let quoteRect = CGRect(x: 78, y: 830, width: 744, height: 270)
            let quotePath = UIBezierPath(roundedRect: quoteRect, cornerRadius: 30)
            UIColor.white.withAlphaComponent(0.08).setFill()
            quotePath.fill()
            UIColor.white.withAlphaComponent(0.18).setStroke()
            quotePath.lineWidth = 1.5
            quotePath.stroke()

            drawText("AI 私教 · \(persona.rawValue) 专属评语", at: CGPoint(x: 112, y: 864), font: .systemFont(ofSize: 24, weight: .bold), color: UIColor(red: 1.0, green: 0.74, blue: 0.30, alpha: 1))

            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = 10
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 27, weight: .medium),
                .foregroundColor: UIColor.white.withAlphaComponent(0.92),
                .paragraphStyle: paragraph
            ]
            NSString(string: coachNote).draw(in: CGRect(x: 112, y: 916, width: 676, height: 165), withAttributes: attrs)

            // 9. Footer
            drawText("Powered by 训记Plus · Zhipu GLM × Apple CoreImage", at: CGPoint(x: 78, y: 1152), font: .systemFont(ofSize: 20, weight: .semibold), color: UIColor.white.withAlphaComponent(0.45))
        }

        // Apply subtle Core Image filmic vignette & vibrance finish
        guard let ciImage = CIImage(image: baseImage),
              let vignette = CIFilter(name: "CIVignette") else {
            return baseImage
        }
        vignette.setValue(ciImage, forKey: kCIInputImageKey)
        vignette.setValue(0.45, forKey: kCIInputIntensityKey)
        vignette.setValue(2.0, forKey: kCIInputRadiusKey)

        let ciContext = CIContext()
        if let output = vignette.outputImage,
           let cgOut = ciContext.createCGImage(output, from: ciImage.extent) {
            return UIImage(cgImage: cgOut)
        }
        return baseImage
    }

    private static func drawGlowCircle(cg: CGContext, center: CGPoint, radius: CGFloat, color: UIColor) {
        let colors = [color.cgColor, color.withAlphaComponent(0).cgColor] as CFArray
        if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1]) {
            cg.drawRadialGradient(grad, startCenter: center, startRadius: 0, endCenter: center, endRadius: radius, options: [])
        }
    }

    private static func drawStatCard(cg: CGContext, rect: CGRect, title: String, value: String, accent: UIColor) {
        let path = UIBezierPath(roundedRect: rect, cornerRadius: 24)
        UIColor.white.withAlphaComponent(0.08).setFill()
        path.fill()
        accent.withAlphaComponent(0.45).setStroke()
        path.lineWidth = 2
        path.stroke()

        drawText(title, at: CGPoint(x: rect.minX + 24, y: rect.minY + 28), font: .systemFont(ofSize: 21, weight: .semibold), color: UIColor.white.withAlphaComponent(0.68))
        drawText(value, at: CGPoint(x: rect.minX + 24, y: rect.minY + 74), font: .systemFont(ofSize: 38, weight: .heavy), color: accent)
    }

    private static func drawText(_ text: String, at point: CGPoint, font: UIFont, color: UIColor) {
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        NSString(string: text).draw(at: point, withAttributes: attrs)
    }
}
