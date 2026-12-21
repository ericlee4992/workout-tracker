import SwiftData
import SwiftUI

@main
struct WorkoutTrackerApp: App {
    /// Nutrition N1: the on-disk SwiftData store, opened behind the safety copy (UI tests receive a disposable
    /// container). Its container is nil only while a failed copy waits for the user (`SafetyCopyFailedView`).
    @State private var store: StoreGate
    /// The open store. Read only inside the main UI, which exists only once the gate has opened it.
    private var modelContainer: ModelContainer {
        guard let container = store.container else { preconditionFailure("the store is not open yet") }
        return container
    }

    init() {
        if WorkoutTrackerStore.isUITestReset {
            UserDefaults.standard.removeObject(forKey: TerraAccess.photoConsentKey)
            UserDefaults.standard.removeObject(forKey: TerraAccess.routineConsentKey)
            UserDefaults.standard.removeObject(forKey: TerraAccess.machineListConsentKey)
            // D104's returning user: agreed to the photo before 06, not yet to the machine list.
            if ProcessInfo.processInfo.arguments.contains("-uiTestPhotoConsentGiven") {
                UserDefaults.standard.set(true, forKey: TerraAccess.photoConsentKey)
            }
            // Per-device facts outside the store start fresh too (ticket 09).
            ExportRecord.clear()
            // Public beta ticket 14: What's New starts unseen (it shows in a test only when asked for).
            UserDefaults.standard.removeObject(forKey: WhatsNew.lastSeenKey)
            // Public beta ticket 16: the Progress tab's pins too, unless a test relaunches to check they persist.
            if !ProcessInfo.processInfo.arguments.contains("-uiTestKeepPins") {
                UserDefaults.standard.removeObject(forKey: ProgressPinStore.key)
                // Soft redesign S5: My split and Today's "Not today" choice, the same kind of view preference.
                UserDefaults.standard.removeObject(forKey: MySplitStore.key)
                UserDefaults.standard.removeObject(forKey: UpNextOverride.key)
            }
            // Public beta ticket 02: a welcome test starts unanswered only when it says so, so a relaunch can
            // check that an answered welcome stays away.
            if ProcessInfo.processInfo.arguments.contains("-uiTestOnboardingFresh") {
                UserDefaults.standard.removeObject(forKey: OnboardingCoordinator.welcomeSeenKey)
            }
        } else {
            // Public beta ticket 06: AI runs on the server; a key saved by an older build is removed.
            LegacyOpenAIKey.purge()
        }
        _store = State(initialValue: StoreGate.forThisLaunch(prepare: Self.prepare))
    }

    /// Everything that runs once the store is open, before any screen reads it: at launch, or when the user chooses
    /// Try Again / Continue Without a Copy after a failed safety copy.
    private static func prepare(_ modelContainer: ModelContainer) {
        // +15s / Skip / Pause pressed on the Lock Screen card land here (ticket 11). Installed
        // before anything else can run: a command can be what launched the app.
        WorkoutActivityCommands.shared.install(container: modelContainer)
        // Versioned idempotent catalog seeding on every launch (D24). A
        // failure must not block launch — the catalog reconciles next run.
        do {
            let catalog = try SeedCatalog.bundled()
            try CatalogSeeder.reconcile(catalog, in: modelContainer.mainContext)
        } catch {
            assertionFailure("Catalog seeding failed: \(error)")
        }
        // Machine updates 05 (D103): a machine photo emptied by Replace or Remove whose deletion never got saved (a
        // failed save, the app stopped between the two saves) — no bytes, no machine — goes now. Never a row with bytes.
        do { try MachinePhotos(context: modelContainer.mainContext).sweepEmptyOrphans() }
        catch { assertionFailure("Machine photo sweep failed: \(error)") }
        if TerraAccess.fixture, ProcessInfo.processInfo.arguments.contains("-uiTestTerraAmbiguous") {
            let duplicate = EquipmentModel(manufacturer: "Life Fitness", modelName: "Insignia Series Chest Press", exerciseIDs: [])
            modelContainer.mainContext.insert(duplicate)
            try? modelContainer.mainContext.save()
        }
        // A few weeks of history for one exercise, under a launch argument.
        // The simulator has no past, so a progress chart with a real series
        // cannot otherwise be tested or screenshotted (see ChartFixture).
        if ChartFixture.isEnabled {
            do {
                try ChartFixture.seed(in: modelContainer.mainContext)
            } catch {
                assertionFailure("Chart fixture seeding failed: \(error)")
            }
        }
        // One six-exercise template with a superset, for the template detail's
        // captures (see TemplateFixture).
        if TemplateFixture.isEnabled {
            do {
                try TemplateFixture.seed(in: modelContainer.mainContext)
            } catch {
                assertionFailure("Template fixture seeding failed: \(error)")
            }
        }
        // A gym, three templates and two weeks of workouts for the redesign's captures
        // (see DesignSampleFixture).
        if DesignSampleFixture.isEnabled {
            do {
                try DesignSampleFixture.seed(in: modelContainer.mainContext)
                // Soft redesign S5: `-uiTestNoTemplates` — the sample's workouts without its templates (someone who
                // logs without templates: Today's last workout + Repeat). UI-test stores only (`isEnabled`).
                if ProcessInfo.processInfo.arguments.contains("-uiTestNoTemplates") {
                    for template in try modelContainer.mainContext.fetch(FetchDescriptor<WorkoutTemplate>()) {
                        modelContainer.mainContext.delete(template)
                    }
                    try modelContainer.mainContext.save()
                }
            }
            catch { assertionFailure("Design sample fixture failed: \(error)") }
            // Machine updates 05 (D103): drawn photos on two of the sample's machines, for captures of lists with photos.
            if MachinePhotoFixture.designIsEnabled {
                do { try MachinePhotoFixture.seedDesignPhotos(in: modelContainer.mainContext) }
                catch { assertionFailure("Machine photo fixture failed: \(error)") }
            }
        }
        // P1's heavy store: months of history and a long live workout (see PerfFixture).
        if PerfFixture.isEnabled {
            do { try PerfFixture.seed(in: modelContainer.mainContext) }
            catch { assertionFailure("Perf fixture failed: \(error)") }
        }
        // The Progress captures' cardio and pins (public beta ticket 16).
        if DesignSampleFixture.progressIsEnabled {
            do {
                try DesignSampleFixture.seedProgress(in: modelContainer.mainContext)
                // `-uiTestProgressNoPins`: the data without the pins (a test that adds from empty).
                let arguments = ProcessInfo.processInfo.arguments
                if !arguments.contains("-uiTestKeepPins") && !arguments.contains("-uiTestProgressNoPins") {
                    let exercises = try modelContainer.mainContext.fetch(FetchDescriptor<Exercise>())
                    ProgressPinStore.save(DesignSampleFixture.progressPins(exercises: exercises))
                }
            } catch { assertionFailure("Progress fixture failed: \(error)") }
        }
        // One hour-long workout with a heart-rate series, for the same reason
        // (see HeartRateHistoryFixture).
        if HeartRateHistoryFixture.isEnabled {
            do {
                try HeartRateHistoryFixture.seed(in: modelContainer.mainContext)
            } catch {
                assertionFailure("Heart-rate history fixture seeding failed: \(error)")
            }
        }
        if CardioRouteFixture.isEnabled {
            do { try CardioRouteFixture.seed(in: modelContainer.mainContext) }
            catch { assertionFailure("Cardio route fixture failed: \(error)") }
        }
        if CardioIndoorFixture.isEnabled {
            do { try CardioIndoorFixture.seed(in: modelContainer.mainContext) }
            catch { assertionFailure("Indoor cardio fixture failed: \(error)") }
        }
        // The cardio area's capture states (Floodlight ticket 12; see CardioDesignFixture).
        if CardioDesignFixture.isEnabled {
            do { try CardioDesignFixture.seed(in: modelContainer.mainContext) }
            catch { assertionFailure("Cardio design fixture failed: \(error)") }
        }
        // The Settings captures (see DesignSampleFixture.seedSettings): photo and routine
        // permissions on, model details off.
        if DesignSampleFixture.settingsIsEnabled {
            do { try DesignSampleFixture.seedSettings(in: modelContainer.mainContext) }
            catch { assertionFailure("Settings fixture failed: \(error)") }
            UserDefaults.standard.set(true, forKey: TerraAccess.photoConsentKey)
            UserDefaults.standard.set(true, forKey: TerraAccess.routineConsentKey)
        }
        // Nutrition N3's captures: Personal details filled, so a goal exists.
        if DesignSampleFixture.personalDetailsIsEnabled {
            do { try DesignSampleFixture.seedPersonalDetails(in: modelContainer.mainContext) }
            catch { assertionFailure("Personal details fixture failed: \(error)") }
        }
        // Nutrition N4's Log food tests and captures: the user's foods and meals.
        if FoodSampleFixture.isEnabled {
            do { try FoodSampleFixture.seed(in: modelContainer.mainContext) }
            catch { assertionFailure("Food sample fixture failed: \(error)") }
        }
        // Nutrition N5's Today captures: today's and this week's food.
        if FoodSampleFixture.diaryIsEnabled {
            do { try FoodSampleFixture.seedDiary(in: modelContainer.mainContext) }
            catch { assertionFailure("Food diary fixture failed: \(error)") }
        }
        // Nutrition N10's Progress captures: weight history and the body and food charts pinned.
        if FoodSampleFixture.chartsIsEnabled {
            do { try FoodSampleFixture.seedCharts(in: modelContainer.mainContext) }
            catch { assertionFailure("Nutrition charts fixture failed: \(error)") }
        }
        // First-launch unit preference: derive from the locale measurement
        // system (US → lb, else kg). Idempotent; never blocks launch.
        do {
            try AppPreferences.ensureUnitPreference(in: modelContainer.mainContext)
        } catch {
            assertionFailure("Unit-preference bootstrap failed: \(error)")
        }
    }

    /// First launch and the guided tour (public beta ticket 02).
    @State private var onboarding = OnboardingCoordinator()
    /// Public beta ticket 03: the signed-in state (signed out unless a session is in the keychain).
    @State private var account = AccountStore.forThisApp()
    /// The tour's stand-in: no server, so the tour never shows the tester's own account (it runs on sample data).
    @State private var tourAccount = AccountStore(client: nil)
    /// Public beta ticket 14: the notes shown after an update, and the build they belong to (saved as seen on dismissal).
    @State private var whatsNew: WhatsNewEntry?
    /// N9b (D74): Apple Health's read and saved parts, following the user's own store (never the tour's world).
    @State private var health = HealthSync.forThisLaunch()
    @Environment(\.scenePhase) private var scenePhase
    @State private var whatsNewShown: Int?

    var body: some Scene {
        WindowGroup {
            if let container = store.container {
                mainApp
                    .modelContainer(container)
                    .environment(store)
                    // N1: "Data restored", once, after a restore at this launch.
                    .alert(SafetyCopyCopy.restoredTitle, isPresented: Binding(
                        get: { store.restoredThisLaunch != nil },
                        set: { if !$0 { store.restoredThisLaunch = nil } })) {
                        Button("OK") {}
                    } message: {
                        Text(SafetyCopyCopy.restoredMessage(store.restoredThisLaunch?.date ?? .now))
                    }
            } else {
                // N1: the copy before a format change failed; the store stays closed until the user chooses.
                if let blocked = store.restoreBlocked {
                    // N1: a restore's swap that could not be undone — the store must not open half-swapped.
                    SafetyCopyFailedView(title: SafetyCopyCopy.blockedTitle, lines: SafetyCopyCopy.blockedLines,
                                         reason: blocked, onTryAgain: { store.tryAgain() }, onContinue: nil)
                        .lookLayer()
                } else {
                    SafetyCopyFailedView(reason: store.copyFailure ?? "",
                                         onTryAgain: { store.tryAgain() },
                                         onContinue: { store.continueWithoutCopy() })
                        .lookLayer()
                }
            }
        }
    }

    /// The app itself, once the store is open.
    private var mainApp: some View {
            Group {
                // Ticket 11, test-only: the Live Activity's views for captures.
                if let state = ActivityGallery.requestedState {
                    ActivityGalleryView(name: state)
                } else if let tour = onboarding.tour, let sample = onboarding.sampleContainer {
                    // The guided tour (ticket 02): the real screens on the in-memory sample world. A new identity,
                    // so the user's own RootView state is rebuilt on their store when the tour ends.
                    // The app underneath is inert for the whole tour, whether or not the current highlight has
                    // reported its position (codex-review-02 #1, #4): any activation could open a workout and reach
                    // HealthKit, the Live Activity or notifications. No touch reaches it, and every SwiftUI control in
                    // it is disabled, so VoiceOver and a keyboard can focus but not activate them (verified in the
                    // accessibility tree; `.accessibilityHidden` does not reach the UIKit-backed tab view, so it is
                    // not relied on). The tab bar ignores `.disabled`; RootView snaps any tab change back.
                    ZStack {
                        RootView()
                            .modelContainer(sample)
                            .disabled(true)
                            .allowsHitTesting(false)
                        TourOverlay()
                    }
                    .environment(tour)
                    .environment(tourAccount)
                    .id(ObjectIdentifier(sample))
                } else {
                    RootView()
                        .onAppear {
                            onboarding.evaluateFirstLaunch(in: modelContainer.mainContext)
                            evaluateWhatsNew()
                        }
                        .sheet(item: $whatsNew, onDismiss: {
                            if let build = whatsNewShown { WhatsNew.markSeen(build) }
                            whatsNewShown = nil
                        }) { WhatsNewSheet(entry: $0) }
                        // N13 (D84): the welcome page, then the required goal setup, in one cover.
                        .fullScreenCover(isPresented: $onboarding.showsWelcome) {
                            FirstLaunchView(welcome: WelcomeView(onStart: { onboarding.beginSetup(in: modelContainer.mainContext) },
                                        showsSignIn: account.isAvailable,
                                        signedInName: ProfileSample.welcomeSignedInName
                                            ?? (account.isSignedIn ? account.profile?.displayName ?? AccountDisplayCopy.unnamed : nil),
                                        signInFailure: account.signInFailure,
                                        signingIn: account.signingIn,
                                        onAppleRequest: account.prepare,
                                        onAppleCompletion: { result in Task { await account.complete(result) } },
                                        onGoogle: GoogleSignIn.isAvailable ? { Task { await account.signInWithGoogle() } } : nil))
                        }
                        .environment(account)
                        .environment(health)
                        // A stored session is checked and its profile fetched once per launch.
                        .task { await account.refresh() }
                        // N9b: a pass now and after every save; again when the app comes back (Health may have new
                        // weights, and a pass may have failed meanwhile).
                        .task { health.attach(modelContainer.mainContext) }
                        .onChange(of: scenePhase) { _, phase in
                            if phase == .active { health.scheduleSync(after: .zero) }
                        }
                }
            }
                // N1: a restore chosen in Settings waits for the next launch; nothing more is logged meanwhile. A
                // full-screen presentation, so the app underneath (the UIKit tab bar too) is out of reach for touch
                // and VoiceOver (codex-review-n1 #3). On this view, not the one with the "Data restored" alert: a
                // constant-bound cover there dismissed that alert at launch (the N1 rehearsal).
                .fullScreenCover(item: Binding(get: { store.pendingRestore }, set: { _ in })) { copy in
                    SafetyRestorePendingView(copy: copy, cancelFailure: store.cancelFailure) { store.cancelRestore() }
                        .lookLayer()
                        .interactiveDismissDisabled()
                }
                // Settings → Appearance (System / Light / Dark) picks the scheme and the
                // Floodlight token set (D54 reopened by the Floodlight redesign).
                .environment(onboarding)
                .lookLayer()
    }

    /// Public beta ticket 14: decided once per appearance of the user's own app (not the tour's world). A fresh
    /// install — the welcome page's own rule: never answered, no workout — starts at this build and sees nothing; an
    /// update sees the newest notes it has not seen, unless a workout is in progress (then the next launch shows them).
    private func evaluateWhatsNew() {
        guard whatsNew == nil else { return }
        if WorkoutTrackerStore.isUITestReset {
            guard ProcessInfo.processInfo.arguments.contains(WhatsNew.uiTestArgument) else { return }
            whatsNew = WhatsNew.latest
            whatsNewShown = whatsNew?.build
            return
        }
        let context = modelContainer.mainContext
        // Fail closed: both counts or no decision — nothing shown, nothing recorded (codex-review-14 #1).
        let workouts: Int, unfinished: Int
        do {
            workouts = try context.fetchCount(FetchDescriptor<Workout>())
            unfinished = try context.fetchCount(FetchDescriptor<Workout>(predicate: #Predicate { $0.finishedAt == nil }))
        } catch { return }
        let decision = WhatsNew.decide(
            currentBuild: WhatsNew.currentBuild, lastSeen: WhatsNew.lastSeen(),
            welcomeUnanswered: OnboardingCoordinator.shouldShowWelcome(
                seen: UserDefaults.standard.bool(forKey: OnboardingCoordinator.welcomeSeenKey),
                hasWorkouts: workouts > 0, isUITestReset: false, uiTestRequested: false),
            workoutInProgress: unfinished > 0)
        if let build = decision.recordNow { WhatsNew.markSeen(build) }
        whatsNew = decision.show
        whatsNewShown = decision.show?.build
    }
}
