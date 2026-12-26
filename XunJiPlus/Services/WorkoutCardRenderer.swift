import UIKit
import CoreImage

/// Renders a crisp Minimalist Monochrome + Athletic Blue shareable post-workout poster
/// using Core Graphics + Core Image (Requirement e), with dynamic text metric layout.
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

        let xunjiBlue = UIColor(red: 0.086, green: 0.467, blue: 1.0, alpha: 1.0)
        let inkDark = UIColor(red: 0.07, green: 0.08, blue: 0.11, alpha: 1.0)
        let cardSurface = UIColor(red: 0.12, green: 0.14, blue: 0.19, alpha: 1.0)

        let baseImage = renderer.image { ctx in
            let cg = ctx.cgContext
            let rect = CGRect(origin: .zero, size: size)

            // 1. Minimalist Deep Charcoal Architectural Backdrop
            let colors = [
                inkDark.cgColor,
                UIColor(red: 0.09, green: 0.11, blue: 0.16, alpha: 1).cgColor,
                UIColor(red: 0.05, green: 0.06, blue: 0.08, alpha: 1).cgColor
            ]
            if let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray, locations: [0, 0.55, 1]) {
                cg.drawLinearGradient(gradient, start: CGPoint(x: 0, y: 0), end: CGPoint(x: size.width, y: size.height), options: [])
            }

            // 2. Subtle Athletic Blue Accent Radial Light
            drawGlowCircle(cg: cg, center: CGPoint(x: 760, y: 170), radius: 340, color: xunjiBlue.withAlphaComponent(0.24))

            // 3. Hairline Border Frame
            let framePath = UIBezierPath(roundedRect: rect.insetBy(dx: 36, dy: 36), cornerRadius: 40)
            UIColor.white.withAlphaComponent(0.12).setStroke()
            framePath.lineWidth = 2.0
            framePath.stroke()

            // 4. Header Brand + Date
            let df = DateFormatter()
            df.dateFormat = "yyyy.MM.dd · HH:mm"

            drawText("训记Plus · AI 力量战报", at: CGPoint(x: 78, y: 84), font: .systemFont(ofSize: 34, weight: .heavy), color: .white)
            drawText("\(userName) 的第 \(streakDays) 天连胜打卡  |  \(df.string(from: date))", at: CGPoint(x: 78, y: 136), font: .systemFont(ofSize: 22, weight: .medium), color: UIColor.white.withAlphaComponent(0.65))

            // 5. Dynamic Hero Volume Metric (computes exact width so "KG" never collides or drifts)
            drawText("本次训练总容量", at: CGPoint(x: 78, y: 242), font: .systemFont(ofSize: 25, weight: .semibold), color: UIColor.white.withAlphaComponent(0.60))
            let volumeStr = "\(Int(totalVolumeKg))"
            let bigFont = UIFont.systemFont(ofSize: 132, weight: .black)
            let bigWidth = (volumeStr as NSString).size(withAttributes: [.font: bigFont]).width
            drawText(volumeStr, at: CGPoint(x: 74, y: 282), font: bigFont, color: .white)
            drawText("KG", at: CGPoint(x: min(74 + bigWidth + 18, 720), y: 360), font: .systemFont(ofSize: 42, weight: .heavy), color: xunjiBlue)

            // 6. Clean Stat Cards
            drawStatCard(rect: CGRect(x: 78, y: 472, width: 235, height: 148), bg: cardSurface, title: "完成组数", value: "\(setCount) 组", accent: xunjiBlue)
            drawStatCard(rect: CGRect(x: 332, y: 472, width: 235, height: 148), bg: cardSurface, title: "个人纪录", value: prCount > 0 ? "+\(prCount) PR" : "稳健推进", accent: UIColor(red: 0.98, green: 0.80, blue: 0.22, alpha: 1))
            drawStatCard(rect: CGRect(x: 586, y: 472, width: 235, height: 148), bg: cardSurface, title: "连胜打卡", value: "\(streakDays) 天", accent: UIColor(red: 0.20, green: 0.82, blue: 0.62, alpha: 1))

            // 7. Trained Muscles Chips
            drawText("今日主攻肌群", at: CGPoint(x: 78, y: 672), font: .systemFont(ofSize: 24, weight: .bold), color: UIColor.white.withAlphaComponent(0.75))
            let muscleList = muscles.isEmpty ? [.midChest, .triceps] : muscles
            var chipX: CGFloat = 78
            for muscle in muscleList.prefix(4) {
                let chipRect = CGRect(x: chipX, y: 720, width: 170, height: 56)
                let path = UIBezierPath(roundedRect: chipRect, cornerRadius: 28)
                xunjiBlue.withAlphaComponent(0.20).setFill()
                path.fill()
                xunjiBlue.withAlphaComponent(0.65).setStroke()
                path.lineWidth = 1.6
                path.stroke()

                let labelFont = UIFont.systemFont(ofSize: 23, weight: .bold)
                let textSize = (muscle.rawValue as NSString).size(withAttributes: [.font: labelFont])
                drawText(
                    muscle.rawValue,
                    at: CGPoint(x: chipRect.midX - textSize.width / 2, y: chipRect.midY - textSize.height / 2),
                    font: labelFont,
                    color: .white
                )
                chipX += 188
            }

            // 8. AI Coach Quote Box
            let quoteRect = CGRect(x: 78, y: 828, width: 744, height: 274)
            let quotePath = UIBezierPath(roundedRect: quoteRect, cornerRadius: 28)
            cardSurface.setFill()
            quotePath.fill()
            UIColor.white.withAlphaComponent(0.14).setStroke()
            quotePath.lineWidth = 1.5
            quotePath.stroke()

            drawText("AI 私教 · \(persona.rawValue) 专属评语", at: CGPoint(x: 112, y: 862), font: .systemFont(ofSize: 24, weight: .bold), color: xunjiBlue)

            let paragraph = NSMutableParagraphStyle()
            paragraph.lineSpacing = 10
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 26, weight: .medium),
                .foregroundColor: UIColor.white.withAlphaComponent(0.92),
                .paragraphStyle: paragraph
            ]
            NSString(string: coachNote).draw(in: CGRect(x: 112, y: 914, width: 676, height: 165), withAttributes: attrs)

            // 9. Footer
            drawText("Powered by 训记Plus · Zhipu GLM × Apple CoreML × Vision", at: CGPoint(x: 78, y: 1152), font: .systemFont(ofSize: 20, weight: .semibold), color: UIColor.white.withAlphaComponent(0.45))
        }

        // Apply subtle Core Image filmic vignette finish
        guard let ciImage = CIImage(image: baseImage),
              let vignette = CIFilter(name: "CIVignette") else {
            return baseImage
        }
        vignette.setValue(ciImage, forKey: kCIInputImageKey)
        vignette.setValue(0.35, forKey: kCIInputIntensityKey)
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

    private static func drawStatCard(rect: CGRect, bg: UIColor, title: String, value: String, accent: UIColor) {
        let path = UIBezierPath(roundedRect: rect, cornerRadius: 24)
        bg.setFill()
        path.fill()
        accent.withAlphaComponent(0.45).setStroke()
        path.lineWidth = 1.8
        path.stroke()

        drawText(title, at: CGPoint(x: rect.minX + 24, y: rect.minY + 26), font: .systemFont(ofSize: 21, weight: .semibold), color: UIColor.white.withAlphaComponent(0.65))
        drawText(value, at: CGPoint(x: rect.minX + 24, y: rect.minY + 74), font: .systemFont(ofSize: 36, weight: .heavy), color: accent)
    }

    private static func drawText(_ text: String, at point: CGPoint, font: UIFont, color: UIColor) {
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        NSString(string: text).draw(at: point, withAttributes: attrs)
    }
}
