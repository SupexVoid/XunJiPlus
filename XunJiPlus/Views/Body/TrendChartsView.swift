import SwiftUI

/// Custom Core Graphics / SwiftUI Canvas Smooth Line Chart (Requirement e).
struct SmoothTrendChart: View {
    let title: String
    let subtitle: String
    let unit: String
    let values: [Double]
    let labels: [String]
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                if let latest = values.last {
                    Text("\(String(format: "%.1f", latest)) \(unit)")
                        .font(.system(size: 20, weight: .black, design: .rounded))
                        .foregroundStyle(accentColor)
                }
            }

            GeometryReader { geo in
                Canvas { ctx, size in
                    guard values.count >= 2 else { return }
                    let minVal = (values.min() ?? 0) - 0.6
                    let maxVal = (values.max() ?? 1) + 0.6
                    let span = max(maxVal - minVal, 0.5)

                    let padX: CGFloat = 10
                    let padY: CGFloat = 14
                    let drawW = size.width - padX * 2
                    let drawH = size.height - padY * 2

                    // Subtle horizontal grid lines
                    for step in 0...2 {
                        let y = padY + drawH * CGFloat(step) / 2.0
                        var grid = Path()
                        grid.move(to: CGPoint(x: padX, y: y))
                        grid.addLine(to: CGPoint(x: size.width - padX, y: y))
                        ctx.stroke(grid, with: .color(Color.white.opacity(0.08)), style: StrokeStyle(lineWidth: 1, dash: [3, 4]))
                    }

                    let points: [CGPoint] = values.enumerated().map { idx, val in
                        let x = padX + drawW * CGFloat(idx) / CGFloat(values.count - 1)
                        let normY = (val - minVal) / span
                        let y = padY + drawH * (1.0 - CGFloat(normY))
                        return CGPoint(x: x, y: y)
                    }

                    var linePath = Path()
                    linePath.move(to: points[0])
                    for i in 1..<points.count {
                        let midX = (points[i - 1].x + points[i].x) / 2
                        linePath.addCurve(
                            to: points[i],
                            control1: CGPoint(x: midX, y: points[i - 1].y),
                            control2: CGPoint(x: midX, y: points[i].y)
                        )
                    }

                    // Area gradient fill
                    var areaPath = linePath
                    areaPath.addLine(to: CGPoint(x: points.last!.x, y: size.height - padY))
                    areaPath.addLine(to: CGPoint(x: points.first!.x, y: size.height - padY))
                    areaPath.closeSubpath()

                    ctx.fill(
                        areaPath,
                        with: .linearGradient(
                            Gradient(colors: [accentColor.opacity(0.32), accentColor.opacity(0.0)]),
                            startPoint: CGPoint(x: 0, y: padY),
                            endPoint: CGPoint(x: 0, y: size.height)
                        )
                    )

                    ctx.stroke(linePath, with: .color(accentColor), style: StrokeStyle(lineWidth: 2.8, lineCap: .round, lineJoin: .round))

                    // Data dots
                    for (idx, pt) in points.enumerated() {
                        let isLast = idx == points.count - 1
                        let r: CGFloat = isLast ? 5.0 : 3.2
                        let circle = Path(ellipseIn: CGRect(x: pt.x - r, y: pt.y - r, width: r * 2, height: r * 2))
                        ctx.fill(circle, with: .color(isLast ? .white : accentColor))
                        if isLast {
                            ctx.stroke(circle, with: .color(accentColor), lineWidth: 2.5)
                        }
                    }
                }
            }
            .frame(height: 118)

            HStack {
                if let first = labels.first {
                    Text(first).font(.caption2).foregroundStyle(AppTheme.textSecondary)
                }
                Spacer()
                if labels.count > 2 {
                    Text(labels[labels.count / 2]).font(.caption2).foregroundStyle(AppTheme.textSecondary)
                    Spacer()
                }
                if let last = labels.last {
                    Text(last).font(.caption2).foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
        .glassCard()
    }
}
