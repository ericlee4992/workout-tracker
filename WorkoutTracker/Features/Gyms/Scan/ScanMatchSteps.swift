import SwiftData
import SwiftUI

// Machine updates 06 (D104): the scan's two new steps — the closest machines when the scan is not sure, and "Already at
// <gym>" when a gym's page scans a machine it has. Drawn like the scan's result page (D101): the photo small beside the
// title, plain rows, 15 pt rows and 13 pt labels.

/// The photo beside a title and a line under it: the top of both steps.
private struct ScanMatchHeader: View {
    var photo: UIImage?
    var title: String
    var detail: String
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(alignment: typeSize.isAccessibilitySize ? .top : .center, spacing: 12) {
            ScanPhotoTile(image: photo, cornerRadius: 10)
                .frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(look.font.headline)
                    .foregroundStyle(look.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Text(detail)
                    .font(look.font.footnote)
                    .foregroundStyle(look.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// One machine as the machine lists draw it (D98's text, D103's photo or symbol), a little larger: the photos are
/// what tells two similar machines apart here.
struct ScanMachineRow: View {
    var machine: MachineInstance
    var names: [UUID: String]
    var showsChevron = true
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let text = MachineRowText.make(for: machine) { names[$0] }
        HStack(alignment: typeSize.isAccessibilitySize ? .top : .center, spacing: 12) {
            MachineThumbnail(machine: machine, size: 56)
            VStack(alignment: .leading, spacing: 2) {
                Text(text.title)
                    .font(.system(.subheadline, weight: .semibold))
                    .foregroundStyle(look.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                if let subtitle = text.subtitle {
                    Text(subtitle)
                        .font(look.font.footnote)
                        .foregroundStyle(look.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(.footnote, weight: .semibold))
                    .foregroundStyle(look.textSecondary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}

/// Not sure: the closest machines (at most three), each a tap that uses it; every machine at the gym; It's new.
struct ScanChoicesStep: View {
    var photo: UIImage?
    var gymName: String
    var machines: [MachineInstance]
    var names: [UUID: String]
    /// Nil: no way to the gym's list from here.
    var onAllMachines: (() -> Void)?
    var failure: String?
    var onPick: (MachineInstance) -> Void
    var onNew: () -> Void
    var onCancel: () -> Void
    var onRetake: (() -> Void)?
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            ScanTopBar(title: "Scan Machine", onCancel: onCancel)
            ScanPagedScroll {
                VStack(alignment: .leading, spacing: 16) {
                    ScanMatchHeader(photo: photo, title: "Which machine is this?",
                                    detail: machines.isEmpty ? "Find it at \(gymName), or add it as new."
                                                             : "Pick it, or add it as new.")
                        .accessibilityIdentifier("scanChoicesHeader")
                    if let failure {
                        Text(failure)
                            .font(.system(.footnote, weight: .semibold))
                            .foregroundStyle(look.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 4)
                            .accessibilityIdentifier("scanChoiceFailure")
                    }
                    list
                    if typeSize.isAccessibilitySize, let onRetake { retake(onRetake).frame(maxWidth: .infinity) }
                }
                .padding(.horizontal, look.space.margin)
                .padding(.top, 6)
                .padding(.bottom, 24)
            } bar: {
                ScanBottomBar {
                    Button(action: onNew) {
                        Label("It’s new", systemImage: "plus")
                    }
                    .buttonStyle(.lookSecondary)
                    .accessibilityIdentifier("scanItsNew")
                    if !typeSize.isAccessibilitySize, let onRetake { retake(onRetake) }
                }
            }
        }
    }

    private var list: some View {
        VStack(spacing: 0) {
            ForEach(Array(machines.enumerated()), id: \.element.id) { index, machine in
                if index > 0 { LookDivider().padding(.leading, 82) }
                Button { onPick(machine) } label: { ScanMachineRow(machine: machine, names: names) }
                    .buttonStyle(.lookPressable)
                    .accessibilityIdentifier("scanChoice.\(machine.label)")
            }
            if let onAllMachines {
                if !machines.isEmpty { LookDivider() }
                Button(action: onAllMachines) {
                    HStack(spacing: 10) {
                        Text("All machines at \(gymName)")
                            .font(.system(.subheadline, weight: .semibold))
                            .foregroundStyle(look.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.right")
                            .font(.system(.footnote, weight: .semibold))
                            .foregroundStyle(look.textSecondary)
                            .accessibilityHidden(true)
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 48)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.lookPressable)
                .accessibilityIdentifier("scanAllMachines")
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: look.radius.panel, style: .continuous))
        .lookSurface(.panel)
    }

    private func retake(_ action: @escaping () -> Void) -> some View {
        Button(action: action) {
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
}

/// A gym's page (or Ask AI's equipment step) scanned a machine the gym has: it is shown, not added twice.
struct ScanFoundStep: View {
    var photo: UIImage?
    var gymName: String
    var machine: MachineInstance
    var names: [UUID: String]
    /// Nil: the step only says so ("Done").
    var onOpen: (() -> Void)?
    var onDone: () -> Void
    var onNotThisOne: () -> Void
    var onCancel: () -> Void
    @Environment(\.look) private var look

    var body: some View {
        VStack(spacing: 0) {
            ScanTopBar(title: "Scan Machine", onCancel: onCancel)
            ScanPagedScroll {
                VStack(alignment: .leading, spacing: 16) {
                    ScanMatchHeader(photo: photo, title: "Already at \(gymName)",
                                    detail: "This machine is in your list.")
                        .accessibilityIdentifier("scanFoundHeader")
                    ScanMachineRow(machine: machine, names: names, showsChevron: false)
                        .clipShape(RoundedRectangle(cornerRadius: look.radius.panel, style: .continuous))
                        .lookSurface(.panel)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("scanFoundMachine")
                }
                .padding(.horizontal, look.space.margin)
                .padding(.top, 6)
                .padding(.bottom, 24)
            } bar: {
                ScanBottomBar {
                    if let onOpen {
                        ScanPrimaryButton("Open Machine", symbol: "arrow.right", action: onOpen)
                            .accessibilityIdentifier("scanOpenMachine")
                    } else {
                        ScanPrimaryButton("Done", symbol: "checkmark", action: onDone)
                            .accessibilityIdentifier("scanDone")
                    }
                    Button("Not this one", action: onNotThisOne)
                        .buttonStyle(.lookSecondary)
                        .accessibilityIdentifier("scanNotThisOne")
                }
            }
        }
    }
}
