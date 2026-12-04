import SwiftUI
import UIKit

// Scan unknown machine 01 (D96, the user 2026-12-04: "have the AI fill out the exercise and model … And if it looks
// wrong user can just edit it"): every scan lands here — the photo with what was read, then the machine's three answers
// (Exercise, Model, Category) filled in by the AI and editable, then the one filled command. There are no separate
// outcomes to understand any more (the matched / several / new model / generic screens and "Use generic identity" are
// gone): a catalog model is linked silently when the AI's maker + model name exactly one (`MachineDraft.CatalogLink`).
// At accessibility sizes only the command stays pinned and "Take another photo" ends the scroll content.

struct ScanResultStep: View {
    @Binding var draft: MachineDraft
    var answer: EquipmentIdentification
    var photo: UIImage?
    var gym: Gym?
    var commitTitle: String
    /// Saved but not handed back: the answers are what was saved — no edits, no other photo (codex-review-01 #2).
    var locked = false
    var exercises: [ExerciseNameOption]
    var saveFailure: String?
    var focus: FocusState<MachineDraftField?>.Binding
    var onCancel: () -> Void
    var onRetake: () -> Void
    var onCommit: () -> Void
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var arrivals = 0

    private var read: String { answer.visibleText.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(spacing: 0) {
            ScanTopBar(title: "Scan Machine", onCancel: onCancel)
            ScanPagedScroll {
                VStack(alignment: .leading, spacing: 24) {
                    ScanInlineTitle(title: "Scan Machine")
                    hero
                    duplicate
                    MachineDraftFields(draft: $draft, exercises: exercises, focus: focus, idPrefix: "scanned")
                        .disabled(locked)
                    if let saveFailure {
                        Text(saveFailure)
                            .font(look.font.subhead)
                            .foregroundStyle(look.destructive)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityIdentifier("scanSaveFailure")
                    }
                    if typeSize.isAccessibilitySize && !locked { retakeButton }
                }
                .padding(.horizontal, look.space.margin)
                .padding(.top, 6)
                .padding(.bottom, 24)
            } bar: {
                ScanBottomBar {
                    ScanPrimaryButton(commitTitle, symbol: locked ? "arrow.clockwise" : "plus", enabled: draft.canSave,
                                      action: onCommit)
                        .accessibilityIdentifier("scanUseCandidate")
                    if !typeSize.isAccessibilitySize && focus.wrappedValue == nil && !locked { retakeButton }
                }
            }
        }
        .onAppear { arrivals += 1 }
        .sensoryFeedback(read.isEmpty ? .impact(weight: .light) : .success, trigger: arrivals)
    }

    private var retakeButton: some View {
        Button("Take another photo", action: onRetake)
            .buttonStyle(.lookSecondary)
            .accessibilityIdentifier("scanRescan")
    }

    /// The photo beside what the scan read — or that it read nothing, and the fields below are for the user.
    private var hero: some View {
        let ax = typeSize.isAccessibilitySize
        let layout = ax ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
                        : AnyLayout(HStackLayout(alignment: .center, spacing: 14))
        return layout {
            ScanPhotoTile(image: photo, cornerRadius: look.radius.field)
                .frame(width: ax ? nil : 84, height: ax ? 160 : 84)
                .frame(maxWidth: ax ? .infinity : nil)
            VStack(alignment: .leading, spacing: 4) {
                Text(read.isEmpty ? "Not identified" : "Check what it read")
                    .font(look.font.navTitle)
                    .foregroundStyle(look.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text(read.isEmpty
                     ? "Fill it in below — it’s saved as \(gym?.name ?? "this gym")’s machine."
                     : "Read on the machine: \(read)")
                    .font(look.font.subhead)
                    .foregroundStyle(look.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !ax { Spacer(minLength: 0) }
        }
        .padding(look.space.panelPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .lookSurface(.panel)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("scanResultHero")
    }

    /// The catalog model this machine would be linked to is already at the gym: said, not blocked.
    @ViewBuilder private var duplicate: some View {
        if let link = draft.catalogLink, draft.linkHolds(resolvedIDs: draft.existingIDs(among: exercises)),
           let gym, let existing = ScanMachine.existing(modelID: link.modelID, at: gym) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "square.on.square")
                    .font(.system(.footnote, weight: .bold))
                    .accessibilityHidden(true)
                Text("Already at \(gym.name) as “\(existing.label)”")
                    .font(.system(.subheadline, weight: .semibold))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(look.textPrimary)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(look.surfaceRaised, in: RoundedRectangle(cornerRadius: look.radius.field, style: .continuous))
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("scanDuplicate")
        }
    }
}
