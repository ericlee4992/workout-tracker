import SwiftUI

/// Lays its children out left to right and wraps to a new line when the
/// next one would not fit — a chip row that survives four equipment tags,
/// a five-icon strip that survives AccessibilityL (UI redesign ticket 08,
/// codex-review-08). Children keep their ideal size; nothing is truncated. A child wider than the whole line (a long
/// name a user typed, at AccessibilityL) is offered the line's width instead, so a label that can wrap does, rather
/// than running past the edge (exercise-presets 05, codex-review-05 #9).
struct WrapLayout: Layout {
    var spacing: CGFloat = 6
    var lineSpacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        return arrange(subviews, in: width).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let arrangement = arrange(subviews, in: bounds.width)
        for (index, origin) in arrangement.origins.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + origin.x, y: bounds.minY + origin.y),
                proposal: arrangement.proposals[index])
        }
    }

    private func arrange(
        _ subviews: Subviews, in width: CGFloat
    ) -> (size: CGSize, origins: [CGPoint], proposals: [ProposedViewSize]) {
        var origins: [CGPoint] = []
        var proposals: [ProposedViewSize] = []
        var x: CGFloat = 0, y: CGFloat = 0, lineHeight: CGFloat = 0, widest: CGFloat = 0
        for subview in subviews {
            var proposal = ProposedViewSize.unspecified
            var size = subview.sizeThatFits(proposal)
            if width.isFinite, size.width > width + 0.5 {
                proposal = ProposedViewSize(width: width, height: nil)
                size = subview.sizeThatFits(proposal)
            }
            proposals.append(proposal)
            // Half a point of slack: a parent that hands back the width this layout measured
            // (rounded to pixels) must get the same lines, or a line wraps that was counted as
            // one and overlaps what follows (Floodlight ticket 08, the catalog row at AX sizes).
            if x > 0, x + size.width > width + 0.5 {
                x = 0
                y += lineHeight + lineSpacing
                lineHeight = 0
            }
            origins.append(CGPoint(x: x, y: y))
            lineHeight = max(lineHeight, size.height)
            x += size.width + spacing
            widest = max(widest, x - spacing)
        }
        return (CGSize(width: widest, height: y + lineHeight), origins, proposals)
    }
}
