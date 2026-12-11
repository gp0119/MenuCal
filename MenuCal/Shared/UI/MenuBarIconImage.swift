//
//  MenuBarIconImage.swift
//  MenuCal
//
//  Created by gp on 2026/6/8.
//

import AppKit
import CoreText

// Handcrafted macOS menu bar calendar icons rendered as template images so they
// automatically tint with light/dark menu bars and desktop wallpaper vibrancy.
// Cached per glyph (only changes daily) and per rendered segment list.
@MainActor
enum MenuBarIconImage {
    private struct SymbolKey: Hashable {
        let name: String
        let pointSize: CGFloat
    }

    private struct LabelCacheKey: Hashable {
        let segments: [MenuBarSegment]
        let fontPointSize: CGFloat
    }

    private enum DrawPiece {
        case text(NSAttributedString, NSSize)
        case image(NSImage, NSSize)

        var size: NSSize {
            switch self {
            case .text(_, let size), .image(_, let size):
                return size
            }
        }
    }

    private static var glyphCache: [MenuBarCalendarGlyph: NSImage] = [:]
    private static var symbolCache: [SymbolKey: NSImage] = [:]
    private static var labelCache: [LabelCacheKey: NSImage] = [:]

    /// Default menu bar font using monospaced digits so time ticks don't cause
    /// horizontal jitter in the status bar.
    static let defaultFont: NSFont = .monospacedDigitSystemFont(ofSize: 13.5, weight: .regular)

    /// Renders the whole menu bar label (icon + text) into a single template image.
    /// `NSStatusItem` renders a SwiftUI `Text` label via its plain string title and
    /// drops inline image attachments, so the icon must be baked into the image.
    static func label(_ segments: [MenuBarSegment], font: NSFont? = nil) -> NSImage {
        let font = font ?? defaultFont
        let cacheKey = LabelCacheKey(segments: segments, fontPointSize: font.pointSize)
        if let cached = labelCache[cacheKey] {
            return cached
        }

        let spacing: CGFloat = 5
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: NSColor.black,
        ]

        var pieces: [DrawPiece] = []
        pieces.reserveCapacity(segments.count)
        for segment in segments {
            switch segment.kind {
            case .text(let value):
                let attributed = NSAttributedString(string: value, attributes: attributes)
                let measured = attributed.size()
                let size = NSSize(width: ceil(measured.width), height: ceil(measured.height))
                pieces.append(.text(attributed, size))
            case .calendarGlyph(let glyph):
                let img = glyphImage(for: glyph)
                pieces.append(.image(img, img.size))
            case .icon(let systemName):
                if let img = symbol(systemName, pointSize: 15.5) {
                    pieces.append(.image(img, img.size))
                }
            }
        }

        guard !pieces.isEmpty else {
            return glyphImage(
                for: MenuBarCalendarGlyph(variant: .minimalCalendar, headerText: nil, bodyText: "")
            )
        }

        let maxHeight = pieces.reduce(CGFloat(18)) { max($0, $1.size.height) }
        let height = ceil(maxHeight)
        let totalWidth = pieces.reduce(CGFloat(0)) { $0 + $1.size.width }
            + spacing * CGFloat(max(0, pieces.count - 1))
        let width = ceil(totalWidth)

        let image = NSImage(
            size: NSSize(width: max(width, 1), height: max(height, 1)),
            flipped: false
        ) { _ in
            var x: CGFloat = 0
            for piece in pieces {
                let size = piece.size
                switch piece {
                case .text(let attributed, _):
                    let y = ((height - size.height) / 2).rounded()
                    attributed.draw(at: NSPoint(x: x, y: y))
                case .image(let img, _):
                    let y = ((height - size.height) / 2).rounded()
                    img.draw(in: NSRect(x: x, y: y, width: size.width, height: size.height))
                }
                x += size.width + spacing
            }
            return true
        }
        image.isTemplate = true

        // Keep cache tiny (menu bar + settings preview) to avoid unbounded memory growth.
        if labelCache.count >= 12 {
            labelCache.removeAll(keepingCapacity: true)
        }
        labelCache[cacheKey] = image
        return image
    }

    private static func symbol(_ name: String, pointSize: CGFloat) -> NSImage? {
        let key = SymbolKey(name: name, pointSize: pointSize)
        if let cached = symbolCache[key] {
            return cached
        }
        let config = NSImage.SymbolConfiguration(pointSize: pointSize, weight: .regular)
        guard let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?
            .withSymbolConfiguration(config)
        else {
            return nil
        }
        image.isTemplate = true
        if symbolCache.count >= 64 {
            symbolCache.removeAll(keepingCapacity: true)
        }
        symbolCache[key] = image
        return image
    }

    static func glyphImage(for glyph: MenuBarCalendarGlyph) -> NSImage {
        if let cached = glyphCache[glyph] { return cached }
        let image = draw(glyph: glyph)
        if glyphCache.count >= 64 {
            glyphCache.removeAll(keepingCapacity: true)
        }
        glyphCache[glyph] = image
        return image
    }

    // MARK: - Handcrafted Icon Renderers

    private static func draw(glyph: MenuBarCalendarGlyph) -> NSImage {
        switch glyph.variant {
        case .minimalCalendar:
            return drawMinimalCalendar()
        case .outlinedDay:
            return drawOutlinedDay(glyph.bodyText)
        case .solidDay:
            return drawSolidDay(glyph.bodyText)
        case .splitCard:
            return drawSplitCard(header: glyph.headerText ?? "", body: glyph.bodyText)
        }
    }

    /// 1. 简约日历：顶部双装订环 + 实心顶栏 + 极简日历点阵（含一个高亮圆角方块）
    private static func drawMinimalCalendar() -> NSImage {
        let size = NSSize(width: 17, height: 17)
        let image = NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let cardRect = CGRect(x: 1, y: 1, width: 15, height: 13.5)
            let cornerRadius: CGFloat = 3.2
            let strokeWidth: CGFloat = 1.25
            let headerHeight: CGFloat = 3.5

            drawCalendarCardBase(
                in: ctx,
                cardRect: cardRect,
                cornerRadius: cornerRadius,
                strokeWidth: strokeWidth,
                headerHeight: headerHeight,
                drawBinderRings: true
            )

            // Minimalist 3x2 date dots inside the lower calendar area
            let contentMinY = cardRect.minY + strokeWidth
            let contentMaxY = cardRect.maxY - headerHeight
            let contentRect = CGRect(
                x: cardRect.minX + strokeWidth,
                y: contentMinY,
                width: cardRect.width - strokeWidth * 2,
                height: contentMaxY - contentMinY
            )

            ctx.setFillColor(NSColor.black.cgColor)
            let cols = 3
            let rows = 2
            let hStep: CGFloat = 3.5
            let vStep: CGFloat = 3.1
            let startX = contentRect.midX - hStep
            let startY = contentRect.midY + vStep / 2

            for row in 0..<rows {
                for col in 0..<cols {
                    let cx = startX + CGFloat(col) * hStep
                    let cy = startY - CGFloat(row) * vStep
                    if row == 0 && col == 1 {
                        // Accent rounded square for "today"
                        let r = CGRect(x: cx - 1.25, y: cy - 1.25, width: 2.5, height: 2.5)
                        let path = CGPath(roundedRect: r, cornerWidth: 0.7, cornerHeight: 0.7, transform: nil)
                        ctx.addPath(path)
                        ctx.fillPath()
                    } else {
                        let r = CGRect(x: cx - 0.9, y: cy - 0.9, width: 1.8, height: 1.8)
                        ctx.fillEllipse(in: r)
                    }
                }
            }

            return true
        }
        image.isTemplate = true
        return image
    }

    /// 2. 线框日期：顶部双装订环 + 实心顶栏 + 居中粗圆体日期数字
    private static func drawOutlinedDay(_ dayText: String) -> NSImage {
        let size = NSSize(width: 18, height: 17)
        let image = NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let cardRect = CGRect(x: 1, y: 0.75, width: 16, height: 14)
            let cornerRadius: CGFloat = 3.3
            let strokeWidth: CGFloat = 1.25
            let headerHeight: CGFloat = 3.6

            drawCalendarCardBase(
                in: ctx,
                cardRect: cardRect,
                cornerRadius: cornerRadius,
                strokeWidth: strokeWidth,
                headerHeight: headerHeight,
                drawBinderRings: true
            )

            let bodyRect = CGRect(
                x: cardRect.minX + strokeWidth,
                y: cardRect.minY + strokeWidth,
                width: cardRect.width - strokeWidth * 2,
                height: cardRect.height - headerHeight - strokeWidth
            )

            let fontSize: CGFloat = dayText.count > 1 ? 8.8 : 10.0
            let font = roundedDigitFont(size: fontSize, weight: .bold)
            drawOpticallyCenteredText(
                dayText,
                font: font,
                color: .black,
                in: bodyRect,
                yOffset: 0.05,
                context: ctx
            )
            return true
        }
        image.isTemplate = true
        return image
    }

    /// 3. 实心日期：圆润实心日历徽章 + 顶部镂空页眉横线 + 镂空粗圆体日期数字
    private static func drawSolidDay(_ dayText: String) -> NSImage {
        let size = NSSize(width: 18, height: 17)
        let image = NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let cardRect = CGRect(x: 0.75, y: 1, width: 16.5, height: 15)
            let outerPath = CGPath(roundedRect: cardRect, cornerWidth: 3.8, cornerHeight: 3.8, transform: nil)

            ctx.setFillColor(NSColor.black.cgColor)
            ctx.addPath(outerPath)
            ctx.fillPath()

            // Punch out subtle calendar header bar & crisp date numeral
            ctx.saveGState()
            ctx.setBlendMode(.destinationOut)

            let notchWidth: CGFloat = 8.6
            let notchHeight: CGFloat = 1.3
            let notchRect = CGRect(
                x: cardRect.midX - notchWidth / 2,
                y: cardRect.maxY - 3.3,
                width: notchWidth,
                height: notchHeight
            )
            let notchPath = CGPath(
                roundedRect: notchRect,
                cornerWidth: notchHeight / 2,
                cornerHeight: notchHeight / 2,
                transform: nil
            )
            ctx.setFillColor(NSColor.white.cgColor)
            ctx.addPath(notchPath)
            ctx.fillPath()

            let bodyRect = CGRect(
                x: cardRect.minX + 1.5,
                y: cardRect.minY + 1.4,
                width: cardRect.width - 3,
                height: notchRect.minY - cardRect.minY - 1.6
            )
            let fontSize: CGFloat = dayText.count > 1 ? 9.2 : 10.4
            let font = roundedDigitFont(size: fontSize, weight: .bold)
            drawOpticallyCenteredText(
                dayText,
                font: font,
                color: .white,
                in: bodyRect,
                yOffset: 0,
                context: ctx
            )

            ctx.restoreGState()
            return true
        }
        image.isTemplate = true
        return image
    }

    /// 4 & 5. 月日卡片 / 星期卡片：实心顶栏（镂空月份/星期）+ 通透线框下区（粗圆体日期）
    private static func drawSplitCard(header: String, body: String) -> NSImage {
        let size = NSSize(width: 21, height: 17.5)
        let image = NSImage(size: size, flipped: false) { _ in
            guard let ctx = NSGraphicsContext.current?.cgContext else { return false }
            let cardRect = CGRect(x: 0.75, y: 0.75, width: 19.5, height: 16)
            let cornerRadius: CGFloat = 3.5
            let strokeWidth: CGFloat = 1.2
            let headerHeight: CGFloat = 6.9

            drawCalendarCardBase(
                in: ctx,
                cardRect: cardRect,
                cornerRadius: cornerRadius,
                strokeWidth: strokeWidth,
                headerHeight: headerHeight,
                drawBinderRings: false
            )

            // Knocked-out header text ("12月" / "周五") inside the solid top band
            let headerRect = CGRect(
                x: cardRect.minX + 1.5,
                y: cardRect.maxY - headerHeight,
                width: cardRect.width - 3,
                height: headerHeight
            )
            ctx.saveGState()
            ctx.setBlendMode(.destinationOut)
            let headerFontSize: CGFloat = header.count >= 3 ? 5.9 : 6.1
            let headerFont = NSFont.systemFont(ofSize: headerFontSize, weight: .bold)
            drawOpticallyCenteredText(
                header,
                font: headerFont,
                color: .white,
                in: headerRect,
                yOffset: -0.05,
                context: ctx
            )
            ctx.restoreGState()

            // Crisp bold day numeral in the open lower body
            let bodyRect = CGRect(
                x: cardRect.minX + strokeWidth,
                y: cardRect.minY + strokeWidth,
                width: cardRect.width - strokeWidth * 2,
                height: cardRect.height - headerHeight - strokeWidth
            )
            let bodyFontSize: CGFloat = body.count > 1 ? 8.4 : 9.1
            let bodyFont = roundedDigitFont(size: bodyFontSize, weight: .bold)
            drawOpticallyCenteredText(
                body,
                font: bodyFont,
                color: .black,
                in: bodyRect,
                yOffset: 0.05,
                context: ctx
            )

            return true
        }
        image.isTemplate = true
        return image
    }

    // MARK: - CoreGraphics Primitives

    private static func drawCalendarCardBase(
        in ctx: CGContext,
        cardRect: CGRect,
        cornerRadius: CGFloat,
        strokeWidth: CGFloat,
        headerHeight: CGFloat,
        drawBinderRings: Bool
    ) {
        let strokeRect = cardRect.insetBy(dx: strokeWidth / 2, dy: strokeWidth / 2)
        let innerRadius = max(1, cornerRadius - strokeWidth / 2)
        let outerClipPath = CGPath(
            roundedRect: cardRect,
            cornerWidth: cornerRadius,
            cornerHeight: cornerRadius,
            transform: nil
        )

        // Solid filled header band clipped to the outer rounded card shape
        ctx.saveGState()
        ctx.addPath(outerClipPath)
        ctx.clip()
        ctx.setFillColor(NSColor.black.cgColor)
        ctx.fill(CGRect(
            x: cardRect.minX,
            y: cardRect.maxY - headerHeight,
            width: cardRect.width,
            height: headerHeight
        ))
        ctx.restoreGState()

        // Crisp continuous outer frame stroke
        let strokePath = CGPath(
            roundedRect: strokeRect,
            cornerWidth: innerRadius,
            cornerHeight: innerRadius,
            transform: nil
        )
        ctx.setStrokeColor(NSColor.black.cgColor)
        ctx.setLineWidth(strokeWidth)
        ctx.addPath(strokePath)
        ctx.strokePath()

        if drawBinderRings {
            let ringWidth: CGFloat = 1.65
            let ringHeight: CGFloat = 3.2
            let ringOffsetX: CGFloat = cardRect.width * 0.25
            let ringY = cardRect.maxY - 1.6
            let leftRing = CGRect(
                x: cardRect.midX - ringOffsetX - ringWidth / 2,
                y: ringY,
                width: ringWidth,
                height: ringHeight
            )
            let rightRing = CGRect(
                x: cardRect.midX + ringOffsetX - ringWidth / 2,
                y: ringY,
                width: ringWidth,
                height: ringHeight
            )

            // Punch tiny clean gap around ring bottoms inside the header for crisp silhouette
            ctx.setFillColor(NSColor.black.cgColor)
            for ring in [leftRing, rightRing] {
                let path = CGPath(
                    roundedRect: ring,
                    cornerWidth: ringWidth / 2,
                    cornerHeight: ringWidth / 2,
                    transform: nil
                )
                ctx.addPath(path)
                ctx.fillPath()
            }
        }
    }

    /// Returns a crisp SF Pro Rounded font with monospaced digits for calendar numerals.
    private static func roundedDigitFont(size: CGFloat, weight: NSFont.Weight) -> NSFont {
        let base = NSFont.monospacedDigitSystemFont(ofSize: size, weight: weight)
        if let roundedDescriptor = base.fontDescriptor.withDesign(.rounded),
           let roundedFont = NSFont(descriptor: roundedDescriptor, size: size)
        {
            return roundedFont
        }
        return base
    }

    /// Centers text optically inside `rect` using its actual CoreText glyph ink bounds
    /// rather than line height (which shifts ascender-only digits like "11" upward).
    private static func drawOpticallyCenteredText(
        _ string: String,
        font: NSFont,
        color: NSColor,
        in rect: CGRect,
        yOffset: CGFloat,
        context ctx: CGContext
    ) {
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
        ]
        let attributed = NSAttributedString(string: string, attributes: attributes)
        let line = CTLineCreateWithAttributedString(attributed)
        let glyphBounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)

        let originX = rect.midX - glyphBounds.midX
        let originY = rect.midY - glyphBounds.midY + yOffset

        ctx.saveGState()
        ctx.textMatrix = .identity
        ctx.textPosition = CGPoint(x: originX, y: originY)
        CTLineDraw(line, ctx)
        ctx.restoreGState()
    }
}
