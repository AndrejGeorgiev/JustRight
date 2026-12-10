import SwiftUI

/// Draws the wave: filled curve, the green "just right" band, "now" marker and drink dots.
/// The part after "now" is drawn dashed, because it is an estimate.
struct WaveChartView: View {
    var chart: WaveChart
    var color: Color
    var showLabels: Bool = false
    var lineWidth: CGFloat = 2.5

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            let nowX = size.width * chart.now
            let bandTop = size.height * (1 - chart.rangeHigh)
            let bandBottom = size.height * (1 - chart.rangeLow)

            ZStack(alignment: .topLeading) {
                // The "just right" range: a green band with dashed edges.
                Rectangle()
                    .fill(WaveColor.green.color.opacity(0.16))
                    .frame(width: size.width, height: max(bandBottom - bandTop, 1))
                    .offset(y: bandTop)
                Path { p in
                    p.move(to: CGPoint(x: 0, y: bandTop))
                    p.addLine(to: CGPoint(x: size.width, y: bandTop))
                    p.move(to: CGPoint(x: 0, y: bandBottom))
                    p.addLine(to: CGPoint(x: size.width, y: bandBottom))
                }
                .stroke(WaveColor.green.color.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                // Filled area under the curve.
                area(in: size)
                    .fill(color.opacity(0.22))

                // Past: solid line.
                curve(in: size)
                    .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
                    .mask(alignment: .leading) {
                        Rectangle().frame(width: max(nowX, 0))
                    }

                // Future: dashed line.
                curve(in: size)
                    .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round, dash: [6, 5]))
                    .mask(alignment: .trailing) {
                        Rectangle().frame(width: max(size.width - nowX, 0))
                    }

                // "Now" marker.
                Path { p in
                    p.move(to: CGPoint(x: nowX, y: showLabels ? 16 : 0))
                    p.addLine(to: CGPoint(x: nowX, y: size.height))
                }
                .stroke(Color.white, lineWidth: 1.5)

                // Drinks as dots along the bottom.
                ForEach(Array(chart.drinks.enumerated()), id: \.offset) { _, x in
                    Circle()
                        .fill(Color.white)
                        .frame(width: 6, height: 6)
                        .position(x: size.width * x, y: size.height - 4)
                }

                // Meals as a small fork and knife along the bottom.
                ForEach(Array(chart.meals.enumerated()), id: \.offset) { _, x in
                    Image(systemName: "fork.knife")
                        .font(.system(size: showLabels ? 11 : 8, weight: .bold))
                        .foregroundStyle(Color.white)
                        .padding(showLabels ? 3 : 2)
                        .background(Theme.cardRaised, in: Circle())
                        .position(x: size.width * x, y: size.height - (showLabels ? 18 : 12))
                }

                if showLabels {
                    Text("now")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .position(x: min(max(nowX, 14), size.width - 14), y: 6)
                    Text("just right")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(WaveColor.green.color)
                        .position(x: size.width - 32, y: max((bandTop + bandBottom) / 2, 8))
                }
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Wave estimate. Solid is the past, dashed is the estimate.")
    }

    private func points(in size: CGSize) -> [CGPoint] {
        let values = chart.values
        guard values.count > 1 else {
            return [CGPoint(x: 0, y: size.height), CGPoint(x: size.width, y: size.height)]
        }
        return values.enumerated().map { i, v in
            CGPoint(
                x: size.width * Double(i) / Double(values.count - 1),
                y: size.height * (1 - v)
            )
        }
    }

    private func curve(in size: CGSize) -> Path {
        let pts = points(in: size)
        return Path { p in
            p.move(to: pts[0])
            // Smooth the line with midpoints, so it reads as a wave.
            for i in 1..<pts.count {
                let mid = CGPoint(x: (pts[i - 1].x + pts[i].x) / 2, y: (pts[i - 1].y + pts[i].y) / 2)
                p.addQuadCurve(to: mid, control: pts[i - 1])
            }
            p.addLine(to: pts[pts.count - 1])
        }
    }

    private func area(in size: CGSize) -> Path {
        var p = curve(in: size)
        p.addLine(to: CGPoint(x: size.width, y: size.height))
        p.addLine(to: CGPoint(x: 0, y: size.height))
        p.closeSubpath()
        return p
    }
}
