import Foundation

/// Decides when a live page should stop painting and scripting.
///
/// WebKit treats a view as visible whenever it is in a window and not hidden.
/// Opacity and an offscreen frame do not count: the web process keeps timers and
/// requestAnimationFrame, and the GPU process keeps compositing that layer.
/// A window that is merely inactive (another app is key) stays visible too, so a
/// single animated document holds a steady share of a core after the user has
/// switched away. Audible playback, capture, and picture in picture stay live.
public struct PageActivityPolicy: Equatable {
    public var presented: Bool
    public var applicationActive: Bool
    public var windowOnScreen: Bool
    public var playingAudio: Bool
    public var capturingMedia: Bool
    public var pictureInPicture: Bool
    /// The navigation WebKit was asked for has not started. Hiding earlier drops the load.
    public var awaitingNavigationStart: Bool
    /// Selected pane or the other split pane. The host view may not have mounted yet.
    /// Hiding that document anyway marks the web process inactive, and WebKit then
    /// kills it at a much lower memory limit. A large page dies before it can paint.
    public var currentPane: Bool
    /// `_suspendPage:` can freeze this document in place.
    public var suspendsInPlace: Bool
    /// The user listed this origin. The visit clock does not suspend or hide it,
    /// including when the machine is short on memory or running hot. Critical
    /// strain is the one exception: the page is suspended in place but never hidden.
    public var resident: Bool
    /// Explicit per-tab activity takes precedence even under critical strain.
    public var keepActive: Bool
    /// Memory and thermal pressure, as observed by the store. Resident pages use
    /// it to decide whether the full exemption still applies.
    public var strain: SystemStrain
    /// How long it has been since this tab was visited. The same value covers a tab
    /// switched away, an app that left the foreground, and a window that is minimized
    /// or covered. A page the user is looking at does not consult it.
    public var visitAge: VisitAge

    /// After the user leaves, the process stays fully active this long.
    public static let liveInterval: TimeInterval = 15 * 60
    /// After this long without a visit, the view is hidden and WebKit may kill it.
    /// Between the two intervals the page is scripted, animations are paused, then suspended.
    public static let inactiveInterval: TimeInterval = 60 * 60

    public static func warmLimit(strain: SystemStrain, idle: Bool) -> Int {
        if idle { return 0 }
        switch strain {
        case .calm: return 10
        case .strained: return 3
        case .critical: return 0
        }
    }

    /// The clock behind the visit stages. The standard table matches the shipped
    /// behavior; a session can carry an override so the intervals are not hardwired.
    public struct Timing: Equatable, Codable, Sendable {
        /// Fully active this long after the last visit, at rank 0 on a calm machine.
        public var liveInterval: TimeInterval
        /// Hidden this long after the last visit, at rank 0 on a calm machine.
        public var inactiveInterval: TimeInterval
        /// Live windows for ranks 1 through 3. Nil derives them by halving, and the
        /// last step falls back to `minLive`.
        public var liveSteps: [TimeInterval]?
        /// Inactive windows for ranks 1 through 3. Nil uses the standard 40/25/15 minutes.
        public var inactiveSteps: [TimeInterval]?
        /// Strained machines never shorten a window below these.
        public var strainedLiveFloor: TimeInterval
        public var strainedInactiveFloor: TimeInterval
        /// Critical strain: the newest page gets this pair, colder pages get zero live.
        public var criticalLive: TimeInterval
        public var criticalInactive: TimeInterval
        public var criticalColdLive: TimeInterval
        public var criticalColdInactive: TimeInterval
        /// The shortest live window any rank can reach.
        public var minLive: TimeInterval
        /// A check landing exactly on a boundary waits this long instead of sticking there.
        /// Should stay well below the poll interval of the caller.
        public var boundaryGrace: TimeInterval

        public static let standard = Timing(
            liveInterval: PageActivityPolicy.liveInterval,
            inactiveInterval: PageActivityPolicy.inactiveInterval,
            liveSteps: nil, inactiveSteps: nil,
            strainedLiveFloor: 30, strainedInactiveFloor: 5 * 60,
            criticalLive: 30, criticalInactive: 5 * 60,
            criticalColdLive: 0, criticalColdInactive: 60,
            minLive: 2 * 60, boundaryGrace: 0.05)

        public init(
            liveInterval: TimeInterval, inactiveInterval: TimeInterval,
            liveSteps: [TimeInterval]? = nil, inactiveSteps: [TimeInterval]? = nil,
            strainedLiveFloor: TimeInterval = 30, strainedInactiveFloor: TimeInterval = 5 * 60,
            criticalLive: TimeInterval = 30, criticalInactive: TimeInterval = 5 * 60,
            criticalColdLive: TimeInterval = 0, criticalColdInactive: TimeInterval = 60,
            minLive: TimeInterval = 2 * 60, boundaryGrace: TimeInterval = 0.05
        ) {
            self.liveInterval = liveInterval
            self.inactiveInterval = inactiveInterval
            self.liveSteps = liveSteps
            self.inactiveSteps = inactiveSteps
            self.strainedLiveFloor = strainedLiveFloor
            self.strainedInactiveFloor = strainedInactiveFloor
            self.criticalLive = criticalLive
            self.criticalInactive = criticalInactive
            self.criticalColdLive = criticalColdLive
            self.criticalColdInactive = criticalColdInactive
            self.minLive = minLive
            self.boundaryGrace = boundaryGrace
        }
    }

    /// Calm machine, most recent page: fifteen minutes active, then suspend, hide after an hour.
    /// Older pages get a shorter pair. Strain shortens every pair again. Rank 0 is the page
    /// just left; rank 1 is the one before it when the two were used together.
    public static func budget(
        rank: Int, strain: SystemStrain, timing: Timing = .standard
    ) -> VisitBudget {
        let step = min(max(0, rank), 3)
        let standardLive: [TimeInterval] = [
            timing.liveInterval, timing.liveInterval / 2, timing.liveInterval / 4, timing.minLive]
        let standardInactive: [TimeInterval] = [timing.inactiveInterval, 40 * 60, 25 * 60, 15 * 60]
        func window(_ override: [TimeInterval]?, _ standard: [TimeInterval]) -> TimeInterval {
            guard step > 0 else { return standard[0] }
            guard let override, override.indices.contains(step - 1) else { return standard[step] }
            return override[step - 1]
        }
        var live = window(timing.liveSteps, standardLive)
        var inactive = window(timing.inactiveSteps, standardInactive)
        switch strain {
        case .calm:
            break
        case .strained:
            live = max(timing.strainedLiveFloor, live / 2)
            inactive = max(timing.strainedInactiveFloor, inactive / 2)
        case .critical:
            if step == 0 {
                live = timing.criticalLive
                inactive = timing.criticalInactive
            } else {
                live = timing.criticalColdLive
                inactive = timing.criticalColdInactive
            }
        }
        if inactive < live { inactive = live }
        return VisitBudget(live: live, inactive: inactive)
    }

    public static func visitAge(
        lastUsedAt: Date, now: Date = Date(),
        budget: VisitBudget = budget(rank: 0, strain: .calm)
    ) -> VisitAge {
        let age = now.timeIntervalSince(lastUsedAt)
        if age <= budget.live { return .recent }
        if age <= budget.inactive { return .resting }
        return .expired
    }

    /// Seconds until the stage changes. A zero wait becomes a short delay so a check
    /// that lands exactly on a boundary does not stick there. Nil once the page is expired.
    public static func timeUntilNextStage(
        since lastUsedAt: Date, now: Date = Date(),
        budget: VisitBudget = budget(rank: 0, strain: .calm),
        boundaryGrace: TimeInterval = Timing.standard.boundaryGrace
    ) -> TimeInterval? {
        let age = now.timeIntervalSince(lastUsedAt)
        if age <= budget.live {
            let remaining = budget.live - age
            return remaining > 0 ? remaining : boundaryGrace
        }
        if age <= budget.inactive {
            let remaining = budget.inactive - age
            return remaining > 0 ? remaining : boundaryGrace
        }
        return nil
    }

    /// The controller has to stay until this page is allowed to hide.
    public static func keepsDocument(
        lastUsedAt: Date, now: Date = Date(),
        budget: VisitBudget = budget(rank: 0, strain: .calm)
    ) -> Bool {
        now.timeIntervalSince(lastUsedAt) <= budget.inactive
    }

    public init(
        presented: Bool, applicationActive: Bool, windowOnScreen: Bool, playingAudio: Bool,
        capturingMedia: Bool, pictureInPicture: Bool, awaitingNavigationStart: Bool,
        currentPane: Bool = false, suspendsInPlace: Bool = false, resident: Bool = false,
        keepActive: Bool = false, strain: SystemStrain = .calm, visitAge: VisitAge = .expired
    ) {
        self.presented = presented
        self.applicationActive = applicationActive
        self.windowOnScreen = windowOnScreen
        self.playingAudio = playingAudio
        self.capturingMedia = capturingMedia
        self.pictureInPicture = pictureInPicture
        self.awaitingNavigationStart = awaitingNavigationStart
        self.currentPane = currentPane
        self.suspendsInPlace = suspendsInPlace
        self.resident = resident
        self.keepActive = keepActive
        self.strain = strain
        self.visitAge = visitAge
    }

    /// The user is in this app, the window is on screen, and this is the pane they opened.
    public var beingViewed: Bool {
        (presented || currentPane) && applicationActive && windowOnScreen
    }

    private var requiresActivity: Bool {
        keepActive || beingViewed || playingAudio || capturingMedia || pictureInPicture || awaitingNavigationStart
    }

    /// Hidden views are inactive. WebKit may kill that process. Only a visit older than
    /// an hour, and only while nobody is looking. A resident page never hides, even
    /// under critical strain: suspension keeps its document and its login state.
    public var hidesWebView: Bool {
        if requiresActivity || resident { return false }
        return visitAge == .expired
    }

    /// Resting pages are prepared with the rendering script, then animation pause, then
    /// `_suspendPage:`. Recent pages stay active. Expired pages are hidden instead.
    /// A resident page rests only under critical strain, when keeping it fully live
    /// could cost the whole app its memory; hiding is still off the table.
    public var holdsRendering: Bool {
        if requiresActivity { return false }
        if resident { return strain == .critical }
        return visitAge == .resting
    }
}

public enum VisitAge: Equatable, Sendable {
    /// Still inside this page's live window. Do not suspend.
    case recent
    /// Past the live window, not yet hideable. Script, pause animations, then suspend.
    case resting
    /// Past the inactive window. Hide the view.
    case expired
}

public enum SystemStrain: Int, Comparable, Sendable {
    case calm
    case strained
    case critical

    public static func < (lhs: SystemStrain, rhs: SystemStrain) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

public struct VisitBudget: Equatable, Sendable {
    public var live: TimeInterval
    public var inactive: TimeInterval

    public init(live: TimeInterval, inactive: TimeInterval) {
        self.live = live
        self.inactive = inactive
    }
}
