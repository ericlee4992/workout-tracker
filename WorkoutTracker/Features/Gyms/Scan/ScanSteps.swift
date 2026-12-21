import SwiftUI
import UIKit

// Floodlight redesign ticket 07 — the Scan Machine sheet's steps other than the result:
// sign in (ticket 06), camera (S01), identifying (S03), error (S03 failure) and Added. (The consent step, S02, was
// removed by D105: a scan goes straight to the camera.) The sheet (IdentifyEquipmentSheet) owns every piece of state;
// these only draw it and call back.

// MARK: - No key

/// Signed out nothing can be identified (ticket 06: AI needs an account, D60): signing in is the step's subject,
/// "Sign In" the one filled command, the catalog the way out.
struct ScanSignInStep: View {
    var onCancel: () -> Void
    var onSignIn: () -> Void
    var onManual: () -> Void
    /// D104: in a workout the way out is the machine list ("Pick from Machines"), elsewhere New Machine.
    var manualTitle = "Type it in instead"
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: 0) {
            ScanTopBar(title: "Scan Machine", onCancel: onCancel)
            ScanPagedScroll(centered: true) {
                VStack(spacing: 22) {
                    ScanGlyphDisc(symbol: "person.crop.circle", size: typeSize.isAccessibilitySize ? 88 : 108,
                                  glyphFont: .system(size: typeSize.isAccessibilitySize ? 34 : 42, weight: .semibold))
                    Text("Sign in to identify equipment.")
                        .font(look.font.title2)
                        .foregroundStyle(look.textPrimary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                }
                .padding(.horizontal, look.space.margin + 8)
            } bar: {
                ScanBottomBar {
                    ScanPrimaryButton("Sign In", symbol: "person.crop.circle", action: onSignIn)
                        .accessibilityIdentifier("scannerSignIn")
                    Button(manualTitle, action: onManual)
                        .buttonStyle(.lookSecondary)
                        .accessibilityIdentifier("scanManual")
                }
            }
        }
    }
}

// MARK: - Camera (S01)

/// The viewfinder, always dark: the camera fills the sheet with nothing framed or dimmed, and the
/// photo is exactly what it shows (D99), unlike Scan Food's label box. The gym chip
/// carries the gym's machine count, so the scan's target is visible before Add. Camera
/// unavailable: the stated reason, and "Choose a photo instead" becomes the filled command.
struct ScanCameraStep: View {
    var gymName: String?
    var machineCount: Int
    var started: Bool
    var notice: String?
    var captureID: UUID?
    @Binding var torch: Bool
    var onCancel: () -> Void
    var onShutter: () -> Void
    var onLibrary: () -> Void
    var onPhoto: (CapturedLabel) -> Void
    var onFailure: (UUID?, String) -> Void
    @Environment(\.look) private var look

    var body: some View {
        ScanCameraContent(step: self)
            .environment(\.look, look.darkCounterpart)
            .environment(\.colorScheme, .dark)
    }
}

private struct ScanCameraContent: View {
    var step: ScanCameraStep
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var flash = 0.0
    @State private var shutterTaps = 0

    private var availability: CaptureAvailability { CaptureAvailability.resolve() }
    private var cameraUsable: Bool { TerraAccess.fixture || availability == .camera }

    var body: some View {
        ZStack {
            if cameraUsable {
                viewfinder
            } else {
                cameraOffView
            }
            Color.white.opacity(flash).allowsHitTesting(false).ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                Spacer(minLength: 0)
                if cameraUsable {
                    if let notice = step.notice {
                        glassLine(notice).padding(.bottom, 10)
                            .accessibilityIdentifier("scanCameraNotice")
                    }
                    glassLine("Scan a machine or its label").padding(.bottom, 18)
                    controls
                        .padding(.horizontal, 30)
                        .padding(.bottom, 14)
                } else {
                    cameraOffActions
                        .padding(.horizontal, look.space.margin)
                        .padding(.bottom, 10)
                }
            }
        }
        .background(Color.black.ignoresSafeArea())
        .sensoryFeedback(.impact(weight: .medium), trigger: shutterTaps)
        .sensoryFeedback(.selection, trigger: step.torch)
    }

    private func glassLine(_ text: String) -> some View {
        Text(text)
            .font(.system(.subheadline, weight: .semibold))
            .foregroundStyle(look.onSlab)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .glassEffect(.regular.tint(.black.opacity(0.35)), in: Capsule())
            .padding(.horizontal, 24)
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    // MARK: Viewfinder

    /// Edge to edge, so nothing on the screen is outside the photo and nothing in the photo was off the screen.
    @ViewBuilder private var viewfinder: some View {
        if TerraAccess.fixture {
            ScanFixtureCamera(captureRequest: step.captureID, onPhoto: step.onPhoto).ignoresSafeArea()
        } else if step.started {
            LabelCameraView(captureRequest: step.captureID, onPhoto: step.onPhoto,
                            onFailure: step.onFailure, torchOn: step.torch)
                .ignoresSafeArea()
        }
    }

    // MARK: Camera unavailable

    private var cameraOffView: some View {
        VStack(spacing: 18) {
            Image(systemName: "video.slash.fill")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(look.onSlab)
                .frame(width: 88, height: 88)
                .background(look.onSlab.opacity(0.12), in: Circle())
                .accessibilityHidden(true)
            Text(availability == .cameraDenied ? "Camera access is off" : "No camera")
                .font(look.font.title2)
                .foregroundStyle(look.onSlab)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            if let reason = step.notice ?? availability.reason {
                Text(reason)
                    .font(look.font.subhead)
                    .foregroundStyle(look.onSlabSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("scanCameraNotice")
            }
        }
        .padding(.horizontal, 32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .offset(y: -40)
    }

    private var cameraOffActions: some View {
        VStack(spacing: 10) {
            ScanPrimaryButton("Choose a photo instead", symbol: "photo.on.rectangle", action: step.onLibrary)
                .accessibilityIdentifier("scanChoosePhoto")
            if availability.settingsCanHelp, let settings = URL(string: UIApplication.openSettingsURLString) {
                Link("Open Settings", destination: settings)
                    .buttonStyle(.lookSecondary)
            }
        }
    }

    // MARK: Chrome

    /// The gym chip sits centred between Cancel and the trailing edge; at accessibility sizes it
    /// takes its own line under Cancel, so the gym's name never truncates.
    @ViewBuilder private var topBar: some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 10) {
                cancelButton
                gymChip
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, look.space.margin)
            .padding(.top, 14)
        } else {
            ZStack {
                gymChip.padding(.horizontal, 104)
                HStack {
                    cancelButton
                    Spacer()
                }
            }
            .padding(.horizontal, look.space.margin)
            .padding(.top, 14)
        }
    }

    /// Nothing dims the picture (D99), so each white control over it carries its own shade: readable on a white wall.
    private static let shade = Color.black.opacity(0.55)

    private var cancelButton: some View {
        GlassCapsuleButton("Cancel", action: step.onCancel)
            .background(Self.shade, in: Capsule())
            .accessibilityIdentifier("scanCancel")
    }

    @ViewBuilder private var gymChip: some View {
        if let gymName = step.gymName {
            HStack(spacing: 6) {
                Image(systemName: look.gymSymbol).font(.system(.footnote, weight: .semibold))
                Text(gymName).font(.system(.subheadline, weight: .semibold)).lineLimit(1)
                Text("·").font(.system(.subheadline, weight: .semibold)).opacity(0.6)
                Text("\(step.machineCount)")
                    .font(.system(.subheadline, weight: .semibold))
                    .monospacedDigit()
            }
            .foregroundStyle(look.onSlab)
            .padding(.horizontal, 12)
            .frame(minHeight: 34)
            .glassEffect(.regular.tint(.black.opacity(0.3)), in: Capsule())
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(gymName), \(step.machineCount) \(step.machineCount == 1 ? "machine" : "machines")")
        }
    }

    private var controls: some View {
        HStack {
            ScanCameraSideButton(symbol: "photo.on.rectangle", lit: false, action: step.onLibrary)
                .accessibilityLabel("Choose a photo instead")
                .accessibilityIdentifier("scanChoosePhoto")
            Spacer()
            Button(action: shoot) { EmptyView() }
                .buttonStyle(ScanShutterStyle())
                .background(Self.shade, in: Circle())
                .disabled(step.captureID != nil)
                .accessibilityLabel("Take photo")
                .accessibilityIdentifier("scanShutter")
            Spacer()
            ScanCameraSideButton(symbol: step.torch ? "bolt.fill" : "bolt.slash", lit: step.torch) { step.torch.toggle() }
                .disabled(TerraAccess.fixture)
                .accessibilityLabel("Flash")
                .accessibilityValue(step.torch ? "On" : "Off")
        }
    }

    private func shoot() {
        shutterTaps += 1
        if !reduceMotion {
            withAnimation(.easeOut(duration: 0.07)) { flash = 0.85 }
            withAnimation(.easeIn(duration: 0.35).delay(0.08)) { flash = 0 }
        }
        step.onShutter()
    }
}

/// The two side controls share one shape: a 54 pt glass circle. Lit (the torch on) fills it.
private struct ScanCameraSideButton: View {
    var symbol: String
    var lit: Bool
    var action: () -> Void
    @Environment(\.look) private var look

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(lit ? Color.black : look.onSlab)
                .frame(width: 54, height: 54)
                .background(lit ? look.onSlab : Color.black.opacity(0.55), in: Circle())
                .glassEffect(.regular.interactive(), in: Circle())
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.plain)
    }
}

/// The shutter: a white ring around the violet disc, which presses in. Reduce Motion: an
/// opacity dip.
struct ScanShutterStyle: ButtonStyle {
    @Environment(\.look) private var look
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        ZStack {
            Circle().strokeBorder(look.onSlab, lineWidth: 4).frame(width: 82, height: 82)
            Circle()
                .fill(look.action)
                .frame(width: 64, height: 64)
                .scaleEffect(pressed && !reduceMotion ? 0.88 : 1)
                .opacity(reduceMotion && pressed ? 0.7 : (isEnabled ? 1 : 0.45))
        }
        .frame(width: 88, height: 88)
        .contentShape(Circle())
        .animation(.spring(response: 0.2, dampingFraction: 0.7), value: pressed)
    }
}

// MARK: - Identifying (S03)

/// The photo just taken is the hero, a live beam sweeps it, and the instrument says "working"
/// without pretending to know how far along a network call is.
struct ScanIdentifyingStep: View {
    var photo: UIImage?
    var onCancel: () -> Void
    var onRetake: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScanTopBar(title: "Scan Machine", onCancel: onCancel)
            ScanStepBody {
                ScanInlineTitle(title: "Scan Machine")
                ScanPhotoHero(image: photo, scanning: true, whole: true)
                ScanProgressInstrument(title: "Identifying equipment…")
            } bar: {
                ScanBottomBar {
                    Button("Take another photo", action: onRetake)
                        .buttonStyle(.lookSecondary)
                        .accessibilityIdentifier("scanRescan")
                }
            }
        }
    }
}

// MARK: - Error (S03 failure)

/// The same photo, stilled and greyed under a stamped "!", the real error in a dashed card,
/// "Take another photo" the one filled command.
struct ScanErrorStep: View {
    var photo: UIImage?
    var message: String
    var onCancel: () -> Void
    var onRetake: () -> Void
    var onManual: () -> Void
    var manualTitle = "Type it in instead"
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var failures = 0

    /// The error copy, its last clause matched to the button beside it.
    private var shownMessage: String { ScanErrorText.shown(message) }

    var body: some View {
        VStack(spacing: 0) {
            ScanTopBar(title: "Scan Machine", onCancel: onCancel)
            ScanStepBody {
                ScanInlineTitle(title: "Scan Machine")
                ScanPhotoHero(image: photo, scanning: false, failed: true, whole: true)
                errorCard
            } bar: {
                ScanBottomBar {
                    ScanPrimaryButton("Take another photo", symbol: "camera", action: onRetake)
                        .accessibilityIdentifier("scanRescan")
                    if !typeSize.isAccessibilitySize { manualButton }
                }
            } trailing: {
                // At accessibility sizes only the primary stays pinned.
                if typeSize.isAccessibilitySize { manualButton }
            }
        }
        .onAppear { failures += 1 }
        .sensoryFeedback(.error, trigger: failures)
    }

    private var manualButton: some View {
        Button(manualTitle, action: onManual)
            .buttonStyle(.lookSecondary)
            .accessibilityIdentifier("scanManual")
    }

    private var errorCard: some View {
        HStack(alignment: .center, spacing: 14) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(.title3, weight: .bold))
                .foregroundStyle(look.groundSheet)
                .frame(width: 46, height: 46)
                .background(look.textPrimary, in: Circle())
                .accessibilityHidden(true)
            Text(shownMessage)
                .font(.system(.body, weight: .semibold))
                .foregroundStyle(look.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("scanAIError")
            Spacer(minLength: 0)
        }
        .padding(look.space.panelPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(look.surfaceSheet, in: RoundedRectangle(cornerRadius: look.radius.panel, style: .continuous))
        .dashedOutline(look.textSecondary, radius: look.radius.panel, lineWidth: 1.5, dash: [6, 4])
    }
}

// MARK: - Added

/// The machine was added: the check stamps in (its ring runs out once), the new machine is shown
/// as a card with the photo it came from, and the gym's machine count ticks up, so the scan
/// visibly changed something. Reduce Motion: all of it is simply there.
struct ScanAddedStep: View {
    var machine: MachineInstance
    var photo: UIImage?
    var gymName: String
    var machineCount: Int
    var exerciseNames: [String]
    var onDone: () -> Void
    var onScanAnother: () -> Void
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var countShown: Int?

    var body: some View {
        VStack(spacing: 0) {
            ScanPagedScroll(centered: true) {
                VStack(spacing: 18) {
                    ScanOutcomeDisc(outcome: .matched, size: typeSize.isAccessibilitySize ? 72 : 88, delay: 0.1, ripple: true)
                    Text("Added to \(gymName)")
                        .font(look.font.title)
                        .foregroundStyle(look.textPrimary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    card.padding(.top, 6)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        CountUpText(Double(countShown ?? machineCount), duration: 0.5, countsFromZero: false) {
                            "\(Int($0.rounded()))"
                        }
                        .font(look.font.bigNumber)
                        .monospacedDigit()
                        .foregroundStyle(look.textPrimary)
                        Text(machineCount == 1 ? "machine" : "machines")
                            .font(look.font.subhead)
                            .foregroundStyle(look.textSecondary)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(machineCount) \(machineCount == 1 ? "machine" : "machines") at \(gymName)")
                    .onAppear {
                        guard !reduceMotion, machineCount > 0 else { return }
                        countShown = machineCount - 1
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) { countShown = machineCount }
                    }
                }
                .padding(.horizontal, look.space.margin)
                .padding(.top, 12)
            } bar: {
                ScanBottomBar {
                    ScanPrimaryButton("Done", symbol: "checkmark", action: onDone)
                        .accessibilityIdentifier("scanDone")
                    Button("Scan another machine", action: onScanAnother)
                        .buttonStyle(.lookSecondary)
                        .accessibilityIdentifier("scanAnother")
                }
            }
        }
        .padding(.top, 10)
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScanPhotoTile(image: photo, cornerRadius: 0)
                .frame(height: typeSize.isAccessibilitySize ? 150 : 176)
                .frame(maxWidth: .infinity)
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    LookIcon(LookIcon.machine, style: .headline)
                        .foregroundStyle(look.textSecondary)
                    Text(machine.label)
                        .font(look.font.cardTitle)
                        .foregroundStyle(look.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let name = machine.model?.displayName,
                   ExerciseNames.comparable(name) != ExerciseNames.comparable(machine.label) {
                    Text(name)
                        .font(look.font.subhead)
                        .foregroundStyle(look.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if !exerciseNames.isEmpty {
                    Text(exerciseNames.joined(separator: ", "))
                        .font(look.font.footnote)
                        .foregroundStyle(look.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 2)
                }
            }
            .padding(look.space.panelPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .clipShape(RoundedRectangle(cornerRadius: look.radius.panel, style: .continuous))
        .lookSurface(.panel)
        .accessibilityElement(children: .combine)
    }
}
