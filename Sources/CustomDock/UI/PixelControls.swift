import SwiftUI

/// A rectangle with its corners clipped by one pixel step.
struct PixelPlate: Shape {
    var corner: CGFloat = Tokens.Settings.border

    func path(in rect: CGRect) -> Path {
        PopupView.plate(rect, corner: corner)
    }
}

/// Lays chips out in rows, wrapping when a row is full.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(width: proposal.width ?? .infinity, subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(width: bounds.width, subviews: subviews)
        for (i, point) in result.points.enumerated() {
            subviews[i].place(at: CGPoint(x: bounds.minX + point.x, y: bounds.minY + point.y), proposal: .unspecified)
        }
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> (size: CGSize, points: [CGPoint]) {
        var points: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            points.append(CGPoint(x: x, y: y))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return (CGSize(width: widest, height: y + rowHeight), points)
    }
}

struct SettingsColors {
    var colors: ShelfColors
    var text: Color { colors.panelText.color }
    var rim: Color { colors.panelRim.color }
    var panel: Color { colors.panel.color }
    var well: Color { colors.panel.mix(colors.panelRim, 0.18).color }
}

/// A button drawn as a pixel plate. Selected chips are filled.
struct PixelChip: View {
    var title: String
    var selected = false
    var palette: SettingsColors
    var action: () -> Void

    var body: some View {
        PixelLabel(text: title, px: Tokens.Label.px, color: selected ? palette.panel : palette.text)
            .padding(.horizontal, Tokens.Settings.chipPadX)
            .padding(.vertical, Tokens.Settings.chipPadY)
            .background(PixelPlate().fill(selected ? palette.text : palette.well))
            .contentShape(Rectangle())
            .onTapGesture(perform: action)
            .accessibilityAddTraits(.isButton)
    }
}

/// One choice out of a few, shown as a row of chips instead of a dropdown.
struct ChipRow<Value: Equatable>: View {
    var options: [(String, Value)]
    var selected: Value
    var palette: SettingsColors
    var onSelect: (Value) -> Void

    var body: some View {
        FlowLayout {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                PixelChip(title: option.0, selected: option.1 == selected, palette: palette) { onSelect(option.1) }
            }
        }
    }
}

struct PixelToggle: View {
    var isOn: Bool
    var palette: SettingsColors
    var onChange: (Bool) -> Void

    var body: some View {
        ChipRow(options: [("On", true), ("Off", false)], selected: isOn, palette: palette, onSelect: onChange)
    }
}

/// Pixel text that wraps onto as many lines as it needs.
struct PixelParagraph: View {
    var text: String
    var px: CGFloat = Tokens.Settings.notePx
    var color: Color
    var width: CGFloat
    var font: PixelFont = .gummy

    private var lines: [String] {
        var lines: [String] = []
        var line = ""
        for word in font.clean(text).split(separator: " ") {
            let candidate = line.isEmpty ? String(word) : line + " " + word
            if font.width(candidate, px: px) > width, !line.isEmpty {
                lines.append(line)
                line = String(word)
            } else {
                line = candidate
            }
        }
        if !line.isEmpty { lines.append(line) }
        return lines
    }

    var body: some View {
        let lines = lines
        let lineHeight = font.lineHeight(px: px) + px * 2
        Canvas { ctx, _ in
            for (i, line) in lines.enumerated() {
                ctx.fill(font.path(line, origin: CGPoint(x: 0, y: CGFloat(i) * lineHeight), px: px), with: .color(color))
            }
        }
        .frame(width: width, height: max(1, CGFloat(lines.count) * lineHeight), alignment: .leading)
        .accessibilityLabel(text)
    }
}

/// A slider made of pixel blocks. It moves in whole steps.
struct PixelSlider: View {
    var value: Double
    var range: ClosedRange<Double>
    var step: Double
    var palette: SettingsColors
    var onChange: (Double) -> Void

    var body: some View {
        let width = Tokens.Settings.sliderWidth, height = Tokens.Settings.sliderHeight
        let b = Tokens.Settings.border
        let fraction = (value - range.lowerBound) / (range.upperBound - range.lowerBound)
        let knob: CGFloat = 12
        let x = ((width - knob) * CGFloat(fraction) / b).rounded() * b
        return ZStack(alignment: .leading) {
            PixelPlate().fill(palette.well).frame(width: width, height: height / 3)
            Rectangle().fill(palette.rim).frame(width: x + knob / 2, height: height / 3)
            PixelPlate().fill(palette.text).frame(width: knob, height: height).offset(x: x)
        }
        .frame(width: width, height: height, alignment: .leading)
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0).onChanged { drag in
            let f = min(1, max(0, Double((drag.location.x - knob / 2) / (width - knob))))
            let raw = range.lowerBound + f * (range.upperBound - range.lowerBound)
            let snapped = (raw / step).rounded() * step
            if snapped != value { onChange(min(range.upperBound, max(range.lowerBound, snapped))) }
        })
        .accessibilityValue("\(Int(value))")
    }
}
