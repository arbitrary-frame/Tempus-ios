//
//  FlowLayout.swift
//  Tempus
//
//  Created by Ronak Pattani on 09/10/2025.
//

import SwiftUI

/// A layout that arranges its children in a flowing manner, wrapping to new rows as needed
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        // With no width proposed (e.g. during measurement passes in animations), lay out
        // on a single line rather than wrapping at a tiny default width, which made
        // the height balloon and then snap back.
        let result = FlowResult(
            in: proposal.width ?? .infinity,
            subviews: subviews,
            spacing: spacing
        )
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(
            in: bounds.width,
            subviews: subviews,
            spacing: spacing
        )
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + result.frames[index].minX, y: bounds.minY + result.frames[index].minY), proposal: .unspecified)
        }
    }

    struct FlowResult {
        var frames: [CGRect] = []
        var size: CGSize = .zero

        init(in maxWidth: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var currentX: CGFloat = 0
            var currentY: CGFloat = 0
            var lineHeight: CGFloat = 0
            var widestLine: CGFloat = 0

            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)

                if currentX + size.width > maxWidth && currentX > 0 {
                    // Move to next line
                    currentX = 0
                    currentY += lineHeight + spacing
                    lineHeight = 0
                }

                frames.append(CGRect(x: currentX, y: currentY, width: size.width, height: size.height))
                lineHeight = max(lineHeight, size.height)
                widestLine = max(widestLine, currentX + size.width)
                currentX += size.width + spacing
            }

            // Fill the proposed width when there is one; otherwise report what was used
            let width = maxWidth.isFinite ? maxWidth : widestLine
            self.size = CGSize(width: width, height: currentY + lineHeight)
        }
    }
}
