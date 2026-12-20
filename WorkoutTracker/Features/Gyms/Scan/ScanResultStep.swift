import SwiftUI
import UIKit

// Machine updates 03 (D101): redrawn to the user's drawing — a small photo beside the machine's Model, its category
// and gym; Exercises one line each; then Model and Category; "Retake photo" under the main button. The same page for
// one exercise, several (a cable station) and nothing identified, wherever the scan started.
//
// Scan unknown machine 01 (D96, the user 2026-12-04: "have the AI fill out the exercise and model … And if it looks
// wrong user can just edit it"): every scan lands here — the photo, then the machine's three answers
// (Exercise, Model, Category) filled in by the AI and editable, then the one filled command. There are no separate
// outcomes to understand any more (the matched / several / new model / generic screens and "Use generic identity" are
// gone): a catalog model is linked silently when the AI's maker + model name exactly one (`MachineDraft.CatalogLink`).
// At accessibility sizes only the command stays pinned and "Retake photo" ends the scroll content.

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

    /// The scan found nothing at all: no text, no maker, no model, no exercise. The page says so and stays empty.
    private var notIdentified: Bool {
        read.isEmpty && answer.manufacturer.trimmingCharacters(in: .whitespaces).isEmpty
            && answer.modelName.trimmingCharacters(in: .whitespaces).isEmpty && answer.exerciseIDs.isEmpty
    }

    var body: some View {
        VStack(spacing: 0) {
            ScanTopBar(title: "Scan Machine", onCancel: onCancel)
            ScanPagedScroll {
                VStack(alignment: .leading, spacing: 18) {
                    ScanInlineTitle(title: "Scan Machine")
                    hero
                    duplicate
                    MachineDraftFields(draft: $draft, exercises: exercises, focus: focus, idPrefix: "scanned",
                                       arrangement: .scan)
                        .disabled(locked)
                    if let saveFailure {
                        Text(saveFailure)
                            .font(look.font.footnote)
                            .foregroundStyle(look.destructive)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 8)
                            .accessibilityIdentifier("scanSaveFailure")
                    }
                    if typeSize.isAccessibilitySize && canRetake { retakeButton.frame(maxWidth: .infinity) }
                }
                .padding(.horizontal, look.space.margin)
                .padding(.top, 6)
                .padding(.bottom, 24)
            } bar: {
                ScanBottomBar {
                    ScanPrimaryButton(commitTitle, symbol: locked ? "arrow.clockwise" : "plus", enabled: draft.canSave,
                                      action: onCommit)
                        .accessibilityIdentifier("scanUseCandidate")
                    if !typeSize.isAccessibilitySize && canRetake { retakeButton }
                }
            }
        }
        .onAppear { arrivals += 1 }
        .sensoryFeedback(notIdentified ? .impact(weight: .light) : .success, trigger: arrivals)
    }

    /// Retake throws the answers away: never while one is being typed, nor once they are saved (codex-review-03 #4).
    private var canRetake: Bool { focus.wrappedValue == nil && !locked }

    /// "Retake photo", a quiet line under the main button (the drawing's).
    private var retakeButton: some View {
        Button(action: onRetake) {
            Label("Retake photo", systemImage: "arrow.counterclockwise")
                .font(.system(.subheadline, weight: .semibold))
                .foregroundStyle(look.textSecondary)
                .frame(minHeight: 44)
                .padding(.horizontal, 12)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("scanRescan")
    }

    /// The hero's title: the machine's Model as it now stands, so it never disagrees with the Model row; "Not
    /// identified" when the scan found nothing; "Model not read" when it saw what the machine does but not who made it.
    private var heroTitle: String {
        if notIdentified { return "Not identified" }
        return draft.trimmedModel.isEmpty ? "Model not read" : draft.trimmedModel
    }

    /// Under the title: the category picked and the gym; what to do when there is nothing to show yet.
    private var heroDetail: String {
        // Locked (saved, not handed back) there is nothing left to fill in or retake.
        if notIdentified { return locked ? (gym?.name ?? "") : "Fill it in, or retake the photo" }
        if draft.trimmedModel.isEmpty { return "Type it in below" }
        return [draft.equipmentType?.label, gym?.name].compactMap { $0 }.joined(separator: " · ")
    }

    /// The photo beside the machine as it will be saved: a small tile.
    private var hero: some View {
        let ax = typeSize.isAccessibilitySize
        // Beside the text at every size, so large text still shows the first exercises on the first screen.
        return HStack(alignment: ax ? .top : .center, spacing: 12) {
            ScanPhotoTile(image: photo, cornerRadius: 10)
                .frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 2) {
                Text(heroTitle)
                    .font(look.font.headline)
                    .foregroundStyle(look.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                if !heroDetail.isEmpty {
                    Text(heroDetail)
                        .font(look.font.footnote)
                        .foregroundStyle(look.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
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
                    .font(.system(.footnote, weight: .semibold))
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
