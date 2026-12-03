# Graph Report - youthful-cori-9c05be  (2026-12-03)

## Corpus Check
- 192 files · ~274,679 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 12 file(s) not represented in the graph (top: .plist 6, (none) 1, .entitlements 1)

## Summary
- 5790 nodes · 17539 edges · 213 communities (188 shown, 25 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1679 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `4c82c382`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- TrainingCenterView
- .live
- AppStore
- Dart
- SegmentRoseChart
- Equatable
- SetupView
- CareerStore
- .feedback
- GhostOffer
- Double
- TrainingRun
- .display
- ManualScorePad
- DartWatch
- TrainingPlayView
- Decodable
- BotPlayingStyle
- OnlineRoomView
- BoardCalibrationTests
- VisitLog
- NormPoint
- CareerOverviewView.swift
- DartiqoAccount
- MatchDetailView
- BoardTrack
- TrainingDefinition
- CareerMoneyView
- Foundation
- CameraSession
- CareerMatchResult
- SetupView.swift
- Int
- CoinTossView
- TrainingHomeView
- TrainingKind
- Aim
- SetupDraft
- LegCeremonyView
- .make
- Visit
- .award
- .multiply
- RecentGamesCard
- HeadToHeadStandingView
- OnlineMatchLink
- CareerText
- SeatDraft
- Checkout
- CareerCreateView
- FriendRecordView
- RivalRow
- HistoryView
- BotProfile
- TrainingGoal
- VoiceScoreListener
- TrainingInfoSheet
- BoardDetector
- StatsView.swift
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- CompareRow
- CareerTournamentDetail
- String
- GhostKind
- DoubleInsight
- TapOrHoldControl
- .data
- Decodable
- CareerPlayerDetail
- DecidingLegStarterView
- CelebrationFillGIF
- CheckoutStats
- MatchView
- ClassicTrainingSetupView
- CommentaryTakeRecorder
- .adoptLocalServer
- .dismiss
- HeadToHeadPregameView
- LoginView
- OnlineHomeView
- DartSample
- View
- SmoothExpand
- Bool
- ContributionGrid
- BullOffView
- LoginView.swift
- .aim
- BotChoice
- SettingsView.swift
- LiveMatchState
- ScoringSetup
- Equatable
- Avatar
- MatchLiveActivity
- OnlineHistoryRecord
- Commentator
- SwiftUI
- MatchLiveActivityWidget.swift
- MatchTabAccessory
- RivalKey
- DateRangeSheet
- ProfileBadge
- ZoomableDartboard
- CommentaryCue
- .make
- AvatarPicker
- .feedback
- Int
- CheckoutStatsView
- Match
- CodingKeys
- AverageScope
- AppIconPicker
- MakersNoteView.swift
- GameConfig
- MatchLiveActivityViews.swift
- Opening
- APIError
- .discoverLocalServer
- InactivityLockTests
- TrainingSetupView
- Probe
- BotLevel
- TrainingXPBreakdown
- CommentaryLibrary
- GameMode
- Level
- HomeView.swift
- PopGestureLock
- FriendDirectory
- LaunchView
- HistoryRowPlace
- ContentState
- .shouldPlay
- Color
- .reading
- Profile
- PlayTimeActivityCalendar
- CommentaryCueTests
- CodingKeys
- Mode
- VisitDetailView
- FriendCopy
- PlayTimeLabel
- PreviewSupport
- Theme.swift
- .tasks
- SwiftUI
- View
- MatchSettingsSheet
- Kind
- .match
- H2HOutcome
- OnlineJoinView
- QuickPlaySheet
- Status
- HistoryModeFilter
- ClipFilter
- StatsPeriod
- Kind
- ButtonStyle
- StreakSheet
- ShakeView
- FriendsView
- OnlineSession
- .data
- LogoutConfirmation
- MatchScoreBanner
- Equatable
- Level
- .format
- TouchDownControl
- CodingKeys
- .player
- ProfileView.swift
- BotPortrait
- HomeHero
- BotStatistics
- MatchDetailPage
- CalibrationDemo
- MatchLiveActivityWidget
- CodingKeys
- CodingKeys
- FriendRosterView
- RivalSummary
- BoardLens
- ProfileDotPulse
- ProfileFriendsCard
- Equatable
- MatchDisplay
- TrainingCategory
- TrainingCatalog
- ProfileCardButtonStyle
- Setting
- AvatarPicker.swift
- AnyPrimitiveButtonStyle
- CaseIterable
- TrainingLength
- TapOrHoldOverlay
- AvatarFace
- FriendsProfileEntry
- GameOutcome
- .playTime
- Kind
- MatchScoreboard
- MatchClock
- README.md

## God Nodes (most connected - your core abstractions)
1. `Dart` - 326 edges
2. `AppStore` - 297 edges
3. `MatchView` - 232 edges
4. `SetupView` - 165 edges
5. `Theme` - 85 edges
6. `OutRule` - 80 edges
7. `StoredData` - 79 edges
8. `GameConfig` - 75 edges
9. `SetupDraft` - 72 edges
10. `TrainingPlayView` - 68 edges

## Surprising Connections (you probably didn't know these)
- `Scene` --references--> `Double`  [EXTRACTED]
  DartiqoTests/BoardCalibrationTests.swift → Dartiqo/Core/Board/BoardCalibration.swift
- `DartiqoApp` --references--> `Scene`  [EXTRACTED]
  Dartiqo/App/DartiqoApp.swift → DartiqoTests/BoardCalibrationTests.swift
- `CompactScore` --references--> `String`  [EXTRACTED]
  DartiqoLiveActivity/MatchLiveActivityWidget.swift → Dartiqo/Features/Career/CareerTournamentView.swift
- `.cueHeader` --references--> `CommentaryCue`  [INFERRED]
  Dartiqo/Features/Settings/CommentaryStudioView.swift → Dartiqo/Core/Voice/CommentaryCue.swift
- `.checkoutRemaining` --references--> `TrainingProjection`  [INFERRED]
  Dartiqo/Features/Training/TrainingPlayView.swift → Dartiqo/Core/Training/TrainingModels.swift

## Import Cycles
- None detected.

## Communities (213 total, 25 thin omitted)

### Community 0 - "TrainingCenterView"
Cohesion: 0.27
Nodes (7): TrainingSuggestion, .id, TrainingCenterView, .divider, .header, .progressCard, .suggestionsSection

### Community 1 - ".live"
Cohesion: 0.09
Nodes (16): VoiceScoreMode, darts, .id, .title, total, TurnSnapshot, .dartTitle, ScoringSurface (+8 more)

### Community 2 - "AppStore"
Cohesion: 0.06
Nodes (26): AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .commentator, .currentTrainingPlan, .favoriteTrainingIDs (+18 more)

### Community 3 - "Dart"
Cohesion: 0.05
Nodes (18): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .targets, .summary (+10 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (25): triples, singles, Path, BoardFace, BoardInteractionModifier, TouchDartboard, .body, .body (+17 more)

### Community 5 - "Equatable"
Cohesion: 0.07
Nodes (48): AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare, weak (+40 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (44): PlayView, .body, SetupStep, game, opening, rules, .title, SetupView (+36 more)

### Community 7 - "CareerStore"
Cohesion: 0.06
Nodes (26): CareerMetric, .body, CareerProfileView, .body, .cost, .equipmentSection, .trophies, CareerShellView (+18 more)

### Community 8 - ".feedback"
Cohesion: 0.07
Nodes (10): MainTabView, .body, .content, ProfileZoomHost, .closeButton, .micButton, .profile, LockView (+2 more)

### Community 9 - "GhostOffer"
Cohesion: 0.10
Nodes (13): GhostMode, Row, .finishedAt, GhostStyleMemory, .checkoutRate, .confidence, .evaluationLabel, .favoriteDoubles (+5 more)

### Community 10 - "Double"
Cohesion: 0.12
Nodes (12): BoardRings, Double, Homography, LinearSolve, BoardRefiner, Crossing, Result, Run (+4 more)

### Community 11 - "TrainingRun"
Cohesion: 0.26
Nodes (5): TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult

### Community 12 - ".display"
Cohesion: 0.23
Nodes (6): FriendActionButton, .body, FriendPersonRow, .body, .avatarStack, .searchResults

### Community 13 - "ManualScorePad"
Cohesion: 0.05
Nodes (40): ClockProgressStrip, .accessibilityText, CricketMarksCard, .body, DartEditSheet, .bedName, InstantPressButton, .body (+32 more)

### Community 14 - "DartWatch"
Cohesion: 0.07
Nodes (10): BoardGrid, DartAxis, Pose, DartBlobs, Tip, DartWatch, .isHoldingDart, .isIdle (+2 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.06
Nodes (27): TargetSeriesStats, .goalReachable, .goalReached, .hitsNeeded, .left, .rate, TrainingAction, dart (+19 more)

### Community 16 - "Decodable"
Cohesion: 0.06
Nodes (45): AchievementsResponse, CareerAchievement, .id, Equipment, .id, Transaction, .id, CareerHistory (+37 more)

### Community 17 - "BotPlayingStyle"
Cohesion: 0.06
Nodes (19): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+11 more)

### Community 18 - "OnlineRoomView"
Cohesion: 0.12
Nodes (6): OnlineRoomView, .leaveAction, .leaveTitle, .lobbyChrome, .match, .title

### Community 19 - "BoardCalibrationTests"
Cohesion: 0.10
Nodes (10): BoardMapper, .isReady, .quality, CalibrationQuality, BoardLabels, BoardGeometry, .body, BoardCalibrationTests (+2 more)

### Community 20 - "VisitLog"
Cohesion: 0.10
Nodes (23): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, ThrowRow (+15 more)

### Community 21 - "NormPoint"
Cohesion: 0.08
Nodes (16): BoardAnchors, .outers, BoardCalibration, .anchors, .cameraSpace, .draft, .isCalibrated, .isCameraMapped (+8 more)

### Community 22 - "CareerOverviewView.swift"
Cohesion: 0.07
Nodes (38): NewsResponse, CareerNewsItem, CareerDateBadge, .body, CareerDateSheet, .body, .title, CareerMeter (+30 more)

### Community 23 - "DartiqoAccount"
Cohesion: 0.08
Nodes (9): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, TokenStore (+1 more)

### Community 24 - "MatchDetailView"
Cohesion: 0.14
Nodes (10): czech(), MatchDetailView, .body, .infoCard, .legList, .legs, .overview, .playerIndex (+2 more)

### Community 25 - "BoardTrack"
Cohesion: 0.07
Nodes (23): CoreGraphics, BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors (+15 more)

### Community 26 - "TrainingDefinition"
Cohesion: 0.10
Nodes (7): TrainingEngine, TrainingConfig, TrainingSession, .trainingAccuracy, .trainingPlayed, DoubleTrainingTests, TrainingEngineTests

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (30): CareerFinance, PrizeMoney, Sponsor, CareerMoneyView, .body, Flow, .id, Point (+22 more)

### Community 28 - "Foundation"
Cohesion: 0.10
Nodes (7): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, Gaussian, DartboardGeometry, DartThrowSimulator

### Community 29 - "CameraSession"
Cohesion: 0.06
Nodes (12): VisionMode, calibrate, score, .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer (+4 more)

### Community 30 - "CareerMatchResult"
Cohesion: 0.09
Nodes (16): sets, CareerMatchView, .body, CareerMatchResult, .background, .body, .currentScore, .detail (+8 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.07
Nodes (42): ClosedRange, .modeBar, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData, Pin (+34 more)

### Community 32 - "Int"
Cohesion: 0.08
Nodes (7): BoardDetailSelection, .id, MatchColors, BoardStats, .total, .matchCovers, .progressSheet

### Community 33 - "CoinTossView"
Cohesion: 0.11
Nodes (20): .currentPlayer, Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront() (+12 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.10
Nodes (19): TrainingHomeView, .body, .canAdvance, .games, .gameStep, .hasRulesStep, .headline, .isLastStep (+11 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Aim"
Cohesion: 0.08
Nodes (25): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+17 more)

### Community 37 - "SetupDraft"
Cohesion: 0.11
Nodes (17): SetupDraft, .includesMe, Theme, .body, .canAddSeat, .canContinue, .coinTossPlayers, .ghostOffer (+9 more)

### Community 38 - "LegCeremonyView"
Cohesion: 0.07
Nodes (31): CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body (+23 more)

### Community 39 - ".make"
Cohesion: 0.19
Nodes (6): PlayerLevel, .growthLabel, TrainingAchievements, .level, .levelProgress, PlayerLevelTests

### Community 40 - "Visit"
Cohesion: 0.11
Nodes (20): .inputDescription, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentState, .isGhostTurn (+12 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - ".multiply"
Cohesion: 0.06
Nodes (25): CalibrationPoints, NormPoint, .isUsable, VisionFrame, .bufferAspect, .cropsSides, .previewAspect, BoardCalibrationView (+17 more)

### Community 43 - "RecentGamesCard"
Cohesion: 0.25
Nodes (9): RecentGamesCard, .allRow, .body, .entries, Entry, .date, .id, match (+1 more)

### Community 44 - "HeadToHeadStandingView"
Cohesion: 0.07
Nodes (27): HeadToHeadStandingView, .body, .cardFill, .debutMark, .debutNote, .header, .headerStroke, .isAhead (+19 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.10
Nodes (10): .activeMatch, .botIsThrowing, .holdingBotVisit, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID (+2 more)

### Community 46 - "CareerText"
Cohesion: 0.07
Nodes (27): CalendarResponse, CareerText, CareerCalendarItem, .isMine, .month, CareerCalendarView, .body, .emptyText (+19 more)

### Community 47 - "SeatDraft"
Cohesion: 0.17
Nodes (4): GamePreset, Match, SeatDraft, .ghostSeat

### Community 48 - "Checkout"
Cohesion: 0.13
Nodes (16): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, OutRule (+8 more)

### Community 49 - "CareerCreateView"
Cohesion: 0.14
Nodes (8): CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body, .list, OpenCareer

### Community 50 - "FriendRecordView"
Cohesion: 0.18
Nodes (7): FriendCardModifier, .radius, FriendRecordView, .body, .name, .theirFirst, View

### Community 51 - "RivalRow"
Cohesion: 0.10
Nodes (26): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .standingTint (+18 more)

### Community 52 - "HistoryView"
Cohesion: 0.07
Nodes (25): czechCount(), HistoryDeleteTarget, .id, match, training, HistoryMonth, HistoryPressStyle, HistoryView (+17 more)

### Community 53 - "BotProfile"
Cohesion: 0.24
Nodes (3): BotCheckoutEngine, BotProfile, .stride

### Community 54 - "TrainingGoal"
Cohesion: 0.09
Nodes (15): TrainingCoach, TrainingPlans, TrainingGoal, average, checkouts, complete, consistency, doubles (+7 more)

### Community 55 - "VoiceScoreListener"
Cohesion: 0.05
Nodes (16): RecorderFinishProxy, VoiceScoreListener, .isListening, Phase, askingPermission, idle, listening, preparing (+8 more)

### Community 56 - "TrainingInfoSheet"
Cohesion: 0.17
Nodes (14): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingInfoSheet (+6 more)

### Community 57 - "BoardDetector"
Cohesion: 0.07
Nodes (21): CoreImage, CoreVideo, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, samples (+13 more)

### Community 58 - "StatsView.swift"
Cohesion: 0.11
Nodes (24): BarItem, .id, BarList, .body, historyDay(), .detail, MatchTotals, .average (+16 more)

### Community 59 - "HeadToHead"
Cohesion: 0.12
Nodes (16): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+8 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.10
Nodes (18): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+10 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.11
Nodes (14): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+6 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.13
Nodes (13): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+5 more)

### Community 63 - "CompareRow"
Cohesion: 0.14
Nodes (19): CompareRow, .id, .leader, .split, CompareTable, DuelCard, .body, HeatBoard (+11 more)

### Community 64 - "CareerTournamentDetail"
Cohesion: 0.12
Nodes (12): CareerTournamentDetail, Qualification, Reference, StandingRow, .id, Standings, Table, Array (+4 more)

### Community 65 - "String"
Cohesion: 0.08
Nodes (19): CareerAPI, Empty, Failure, CareerAPIError, .errorDescription, CareerDraft, .isValid, .payload (+11 more)

### Community 66 - "GhostKind"
Cohesion: 0.05
Nodes (43): GhostCategory, day, form, .id, match, record, smart, .title (+35 more)

### Community 67 - "DoubleInsight"
Cohesion: 0.12
Nodes (12): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, DoubleTrainingSetupView, .body (+4 more)

### Community 68 - "TapOrHoldControl"
Cohesion: 0.13
Nodes (5): TapOrHoldControl, Phase, dragged, held, pressing

### Community 70 - "Decodable"
Cohesion: 0.12
Nodes (40): AbilityPreview, ForecastResponse, ListResponse, MatchResponse, StateResponse, CareerCreated, CareerForecast, Outcome (+32 more)

### Community 71 - "CareerPlayerDetail"
Cohesion: 0.24
Nodes (7): CareerPlayerDetail, Attributes, Real, CareerStats, PhotoCredit, CareerPlayerView, .body

### Community 72 - "DecidingLegStarterView"
Cohesion: 0.09
Nodes (23): DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick, random (+15 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.26
Nodes (4): CelebrationFillGIF, Coordinator, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.11
Nodes (17): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+9 more)

### Community 75 - "MatchView"
Cohesion: 0.04
Nodes (31): CameraHit, MatchView, .appIsActive, .body, .botTaskKey, .ceremonyChromeGap, .clockRuns, .correctionCover (+23 more)

### Community 76 - "ClassicTrainingSetupView"
Cohesion: 0.24
Nodes (9): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, TrainingSettingCard, .body, TrainingSetupHeader (+1 more)

### Community 79 - ".dismiss"
Cohesion: 0.05
Nodes (34): Contacts, ContactsUI, DirectoryPerson, .fullName, .body, ContactPicker, Coordinator, Draft (+26 more)

### Community 80 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 81 - "LoginView"
Cohesion: 0.10
Nodes (15): segments, GoogleMark, .body, LoginView, .background, .canLogin, .divider, Field (+7 more)

### Community 82 - "OnlineHomeView"
Cohesion: 0.12
Nodes (12): OnlineLobby, OnlineHomeView, .body, .hall, .hallMenu, .lobbyList, .mine, OnlineRoute (+4 more)

### Community 83 - "DartSample"
Cohesion: 0.25
Nodes (3): DartLearning, DartSample, .cameraAccuracy

### Community 84 - "View"
Cohesion: 0.07
Nodes (29): Charts, .expanded, AppFont, .score, .header, .missing, .card, .body (+21 more)

### Community 85 - "SmoothExpand"
Cohesion: 0.16
Nodes (5): ShakeEffect, .animatableData, SmoothExpand, .body, SmoothExpandHeightKey

### Community 86 - "Bool"
Cohesion: 0.14
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 87 - "ContributionGrid"
Cohesion: 0.15
Nodes (12): MatchPoint, Components, ContributionCell, .id, ContributionGrid, ContributionWeek, Day, .id (+4 more)

### Community 88 - "BullOffView"
Cohesion: 0.17
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "LoginView.swift"
Cohesion: 0.22
Nodes (7): AuthenticationServices, FieldRow, .body, .body, ServerSheet, .body, View

### Community 91 - "BotChoice"
Cohesion: 0.09
Nodes (10): BotChoice, .isCustom, ResolvedBot, .isCustom, BotPickerTarget, FriendPickerTarget, GhostPickerTarget, .handicapCardSection (+2 more)

### Community 92 - "SettingsView.swift"
Cohesion: 0.04
Nodes (59): CalibrationPage, .body, .calibration, .mapped, .statusCard, CalibrationSettingsSection, .body, CommentatorPage (+51 more)

### Community 93 - "LiveMatchState"
Cohesion: 0.05
Nodes (22): Dartiqo, LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, Array, MatchUpload (+14 more)

### Community 95 - "Equatable"
Cohesion: 0.14
Nodes (12): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+4 more)

### Community 96 - "Avatar"
Cohesion: 0.18
Nodes (12): Avatar, .body, .header, .body, .body, .body, .playerStrip, .standingsCard (+4 more)

### Community 98 - "OnlineHistoryRecord"
Cohesion: 0.23
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 99 - "Commentator"
Cohesion: 0.11
Nodes (17): Commentator, custom, .id, system, .title, .body, CommentaryCopy, CommentaryStudioLink (+9 more)

### Community 100 - "SwiftUI"
Cohesion: 0.07
Nodes (19): AppSection, home, play, training, DartiqoPersonHit, JSONDocument, .readableContentTypes, BiometryKind (+11 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 103 - "RivalKey"
Cohesion: 0.19
Nodes (4): RivalKey, .id, .rivals, HeadToHeadTests

### Community 104 - "DateRangeSheet"
Cohesion: 0.16
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - "ProfileBadge"
Cohesion: 0.20
Nodes (12): FriendFace, .body, .tint, ProfileBadge, .body, .initials, ProfileBadgeRays, .body (+4 more)

### Community 106 - "ZoomableDartboard"
Cohesion: 0.29
Nodes (5): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls

### Community 107 - "CommentaryCue"
Cohesion: 0.08
Nodes (24): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+16 more)

### Community 108 - ".make"
Cohesion: 0.21
Nodes (6): TrainingLaunch, .id, TrainingSuggestions, TrainingSetupDestination, .body, .body

### Community 109 - "AvatarPicker"
Cohesion: 0.21
Nodes (7): AvatarOption, AvatarPicker, .body, .index, .options, .selected, .startIndex

### Community 110 - ".feedback"
Cohesion: 0.11
Nodes (17): .body, CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micCaption, .owner (+9 more)

### Community 111 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 112 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 113 - "Match"
Cohesion: 0.10
Nodes (7): Match, .dartLimitRounds, Match, .currentDarts, .liveProjection, ScoringRules, VisitOutcome

### Community 114 - "CodingKeys"
Cohesion: 0.11
Nodes (18): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+10 more)

### Community 115 - "AverageScope"
Cohesion: 0.20
Nodes (10): AverageScope, both, .detail, hidden, .id, leg, match, perLeg (+2 more)

### Community 116 - "AppIconPicker"
Cohesion: 0.19
Nodes (15): AppIconPicker, .body, .dots, .icons, .selected, .status, DartiqoIcon, .current (+7 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "GameConfig"
Cohesion: 0.09
Nodes (14): GameConfig, handicaps, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs (+6 more)

### Community 119 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 120 - "Opening"
Cohesion: 0.14
Nodes (11): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+3 more)

### Community 121 - "APIError"
Cohesion: 0.07
Nodes (25): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+17 more)

### Community 123 - "InactivityLockTests"
Cohesion: 0.11
Nodes (11): RootView, .body, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, .lockGrace, InactivityLock (+3 more)

### Community 124 - "TrainingSetupView"
Cohesion: 0.39
Nodes (3): TrainingSetupView, .cricketDefaults, .options

### Community 126 - "BotLevel"
Cohesion: 0.14
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "TrainingXPBreakdown"
Cohesion: 0.21
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 129 - "GameMode"
Cohesion: 0.09
Nodes (17): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+9 more)

### Community 130 - "Level"
Cohesion: 0.23
Nodes (4): BotDifficulty, Blend, BotThrowModel, .shownLevel

### Community 131 - "HomeView.swift"
Cohesion: 0.13
Nodes (18): AnimatedLogo, .body, FeaturePreview, .body, HomeHeroBackground, .body, HomeRow, .body (+10 more)

### Community 133 - "FriendDirectory"
Cohesion: 0.32
Nodes (3): FriendDirectory, .ready, .body

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "HistoryRowPlace"
Cohesion: 0.17
Nodes (6): HistoryCardStyle, HistoryGroupRowStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 136 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 138 - "Color"
Cohesion: 0.15
Nodes (14): DartChip, .body, .tint, HistoryHeroStyle, HistoryStatCell, .body, RateRing, .body (+6 more)

### Community 139 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.23
Nodes (7): HeatmapView, .body, PlayTimeActivityCalendar, .body, MonthGroup, .visibleHint, .yearMonthTotals

### Community 143 - "CodingKeys"
Cohesion: 0.20
Nodes (10): CodingKeys, email, first, id, last, matchCompletion, photo, profileRevision (+2 more)

### Community 144 - "Mode"
Cohesion: 0.29
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

### Community 145 - "VisitDetailView"
Cohesion: 0.21
Nodes (7): VisitDetailView, .body, .index, .player, .round, .body, VisitLogPreview

### Community 146 - "FriendCopy"
Cohesion: 0.24
Nodes (5): FriendCopy, .subtitle, .prominentInbox, .quietInbox, .rosterSubtitle

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 149 - "Theme.swift"
Cohesion: 0.20
Nodes (11): DartboardArt, .body, EmptyCard, .body, Eyebrow, .body, StatTile, .body (+3 more)

### Community 150 - ".tasks"
Cohesion: 0.21
Nodes (10): DailyChallengeSheet, .body, HomeCell, .body, HomeRing, .body, .dailyToolbarButton, .moreGroup (+2 more)

### Community 151 - "SwiftUI"
Cohesion: 0.07
Nodes (23): ActivityKit, AVFoundation, Combine, EnvironmentValues, VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable (+15 more)

### Community 152 - "View"
Cohesion: 0.09
Nodes (8): CareerSimulateSheet, .actions, .body, .header, PanelChip, LobbyPanel, TrainingStartBar, .body

### Community 154 - "MatchSettingsSheet"
Cohesion: 0.27
Nodes (5): MatchSettingsSheet, .averageSection, .extraNumbersSection, .scope, .settingsSheet

### Community 155 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 157 - "H2HOutcome"
Cohesion: 0.29
Nodes (7): H2HOutcome, draw, .id, loss, .short, .title, win

### Community 158 - "OnlineJoinView"
Cohesion: 0.22
Nodes (5): OnlineJoinView, .body, .codeField, .complete, .joinBar

### Community 159 - "QuickPlaySheet"
Cohesion: 0.21
Nodes (6): HomeActivityCard, .body, QuickPlayOption, QuickPlaySheet, .body, .options

### Community 160 - "Status"
Cohesion: 0.33
Nodes (6): Status, denied, idle, ready, requesting, unavailable

### Community 161 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 162 - "ClipFilter"
Cohesion: 0.29
Nodes (7): ClipFilter, all, .id, missing, ready, .symbol, .title

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

### Community 165 - "ButtonStyle"
Cohesion: 0.13
Nodes (9): HomePressStyle, HomeRowPressStyle, TrainingCategory, .tileColors, TrainingDaily, TrainingGameTile, .body, TrainingRowPressStyle (+1 more)

### Community 166 - "StreakSheet"
Cohesion: 0.17
Nodes (11): .dateText, .actionGrid, .streakToolbarButton, StreakSheet, .body, .days, .hero, .streak (+3 more)

### Community 167 - "ShakeView"
Cohesion: 0.21
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 168 - "FriendsView"
Cohesion: 0.27
Nodes (6): FriendInboxView, .loadingRow, .notices, FriendsView, .hub, .searchGroup

### Community 169 - "OnlineSession"
Cohesion: 0.15
Nodes (6): .invitesSection, OnlineSession, .api, OnlineLiveMatch, .body, .body

### Community 171 - "LogoutConfirmation"
Cohesion: 0.14
Nodes (7): PrimaryButton, .signedOut, AccountView, .body, LogoutConfirmation, View, .body

### Community 172 - "MatchScoreBanner"
Cohesion: 0.27
Nodes (6): HistoryTabs, .body, .detailHero, MatchScoreBanner, .body, .tint

### Community 173 - "Equatable"
Cohesion: 0.10
Nodes (7): DartiqoAPI, OnlineMatch, .isHost, .isLive, .isOpen, .isPublic, OnlineSnapshot

### Community 174 - "Level"
Cohesion: 0.22
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 175 - ".format"
Cohesion: 0.14
Nodes (20): PlayTime, .activeDays, .busiestDay, .perActiveDay, .perMatch, .total, .playTimeSoloSegments, .monthBars (+12 more)

### Community 177 - "CodingKeys"
Cohesion: 0.18
Nodes (11): CodingKeys, activeMatchId, career, finance, nextTournament, pendingDecision, player, rankings (+3 more)

### Community 178 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 179 - "ProfileView.swift"
Cohesion: 0.11
Nodes (23): Milestone, .id, MilestonesView, .body, ProfileChrome, ProfileGroup, .body, ProfileHero (+15 more)

### Community 180 - "BotPortrait"
Cohesion: 0.17
Nodes (5): BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 181 - "HomeHero"
Cohesion: 0.19
Nodes (10): CountingNumber, .animatableData, .body, HomeDots, .body, HomeHero, .body, .statsPanel (+2 more)

### Community 183 - "MatchDetailPage"
Cohesion: 0.15
Nodes (12): HistoryOrder, .id, newest, oldest, .symbol, .title, MatchDetailPage, board (+4 more)

### Community 184 - "CalibrationDemo"
Cohesion: 0.32
Nodes (3): CalibrationDemo, Frame, .isOn

### Community 185 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 186 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, doubleIn, format, legsToWin, mode, options, outRule, setsToWin (+1 more)

### Community 187 - "CodingKeys"
Cohesion: 0.13
Nodes (14): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds (+6 more)

### Community 188 - "FriendRosterView"
Cohesion: 0.31
Nodes (6): FriendBanner, .body, FriendRosterView, .body, .banners, .rosterLink

### Community 189 - "RivalSummary"
Cohesion: 0.21
Nodes (10): ProfileCardButtonStyle, ProfileHeadToHeadCard, .body, .total, ProfileStatsCard, .body, .formChart, .matchWord (+2 more)

### Community 190 - "BoardLens"
Cohesion: 0.22
Nodes (9): BoardLens, fields, heat, .id, impacts, .symbol, .title, BoardLensPicker (+1 more)

### Community 191 - "ProfileDotPulse"
Cohesion: 0.20
Nodes (5): ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile

### Community 192 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 193 - "Equatable"
Cohesion: 0.07
Nodes (26): ClockStyle, any, .id, .title, OnlineBoard, .thrownDarts, OnlineInvite, .rules (+18 more)

### Community 194 - "MatchDisplay"
Cohesion: 0.25
Nodes (7): MatchDisplay, .bestVisit, .dartCount, .first9, .lastVisit, .scope, .showsExtraNumbers

### Community 195 - "TrainingCategory"
Cohesion: 0.17
Nodes (12): TrainingCategory, accuracy, adaptive, checkout, daily, doubles, endurance, .id (+4 more)

### Community 196 - "TrainingCatalog"
Cohesion: 0.32
Nodes (6): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool

### Community 198 - "Setting"
Cohesion: 0.25
Nodes (8): Setting, accuracy, checkoutHint, darts, descent, level, rounds, target

### Community 199 - "AvatarPicker.swift"
Cohesion: 0.33
Nodes (4): AvatarArtwork, AvatarMorph, .animatableData, .body

### Community 201 - "CaseIterable"
Cohesion: 0.33
Nodes (5): EntryStyle, darts, .id, .title, total

### Community 202 - "TrainingLength"
Cohesion: 0.33
Nodes (6): TrainingLength, .id, long, medium, short, .title

### Community 205 - "AvatarFace"
Cohesion: 0.60
Nodes (3): AvatarFace, .body, .content

### Community 206 - "FriendsProfileEntry"
Cohesion: 0.50
Nodes (4): FriendsProfileEntry, .body, .incoming, .incomingLabel

### Community 207 - "GameOutcome"
Cohesion: 0.09
Nodes (24): .score, GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill (+16 more)

### Community 209 - "Kind"
Cohesion: 0.67
Nodes (3): Kind, open, visit

### Community 213 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

## Knowledge Gaps
- **1086 isolated node(s):** `.id`, `.id`, `.divider`, `darts`, `.id` (+1081 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1462 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **25 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `TrainingCenterView`, `.live`, `AppStore`, `Dart`, `SegmentRoseChart`, `Equatable`, `SetupView`, `CareerStore`, `.feedback`, `GhostOffer`, `TrainingRun`, `.display`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `Decodable`, `BotPlayingStyle`, `OnlineRoomView`, `BoardCalibrationTests`, `VisitLog`, `NormPoint`, `CareerOverviewView.swift`, `DartiqoAccount`, `MatchDetailView`, `BoardTrack`, `TrainingDefinition`, `CareerMoneyView`, `CareerMatchResult`, `SetupView.swift`, `Int`, `CoinTossView`, `TrainingHomeView`, `TrainingKind`, `Aim`, `SetupDraft`, `LegCeremonyView`, `.make`, `Visit`, `.award`, `.multiply`, `RecentGamesCard`, `HeadToHeadStandingView`, `OnlineMatchLink`, `CareerText`, `SeatDraft`, `Checkout`, `CareerCreateView`, `FriendRecordView`, `RivalRow`, `HistoryView`, `BotProfile`, `TrainingGoal`, `VoiceScoreListener`, `TrainingInfoSheet`, `StatsView.swift`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `CompareRow`, `CareerTournamentDetail`, `GhostKind`, `DoubleInsight`, `.data`, `Decodable`, `CareerPlayerDetail`, `DecidingLegStarterView`, `CelebrationFillGIF`, `CheckoutStats`, `MatchView`, `ClassicTrainingSetupView`, `CommentaryTakeRecorder`, `.adoptLocalServer`, `.dismiss`, `HeadToHeadPregameView`, `LoginView`, `OnlineHomeView`, `View`, `Bool`, `ContributionGrid`, `BullOffView`, `LoginView.swift`, `BotChoice`, `SettingsView.swift`, `LiveMatchState`, `Equatable`, `Avatar`, `MatchLiveActivity`, `OnlineHistoryRecord`, `Commentator`, `SwiftUI`, `MatchLiveActivityWidget.swift`, `MatchTabAccessory`, `RivalKey`, `DateRangeSheet`, `ProfileBadge`, `CommentaryCue`, `.make`, `AvatarPicker`, `.feedback`, `Int`, `CheckoutStatsView`, `CodingKeys`, `AverageScope`, `AppIconPicker`, `MakersNoteView.swift`, `GameConfig`, `MatchLiveActivityViews.swift`, `Opening`, `APIError`, `.discoverLocalServer`, `Probe`, `BotLevel`, `TrainingXPBreakdown`, `CommentaryLibrary`, `GameMode`, `Level`, `HomeView.swift`, `FriendDirectory`, `ContentState`, `.shouldPlay`, `Color`, `Profile`, `PlayTimeActivityCalendar`, `CommentaryCueTests`, `CodingKeys`, `Mode`, `VisitDetailView`, `FriendCopy`, `PlayTimeLabel`, `Theme.swift`, `.tasks`, `SwiftUI`, `View`, `.progressThrowCard`, `Kind`, `H2HOutcome`, `OnlineJoinView`, `QuickPlaySheet`, `HistoryModeFilter`, `ClipFilter`, `StatsPeriod`, `Kind`, `StreakSheet`, `FriendsView`, `OnlineSession`, `LogoutConfirmation`, `MatchScoreBanner`, `Equatable`, `Level`, `.format`, `CodingKeys`, `.player`, `ProfileView.swift`, `HomeHero`, `MatchDetailPage`, `CodingKeys`, `CodingKeys`, `FriendRosterView`, `RivalSummary`, `BoardLens`, `ProfileDotPulse`, `ProfileFriendsCard`, `Equatable`, `TrainingCategory`, `TrainingCatalog`, `CaseIterable`, `TrainingLength`, `FriendsProfileEntry`, `GameOutcome`, `MatchScoreboard`, `MatchClock`?**
  _High betweenness centrality (0.482) - this node is a cross-community bridge._
- **Are the 115 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 115 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.id`, `.id`, `.divider` to the rest of the system?**
  _1086 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `.live` be split into smaller, more focused modules?**
  _Cohesion score 0.09047619047619047 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `AppStore`, `Dart`, `SegmentRoseChart`, `Equatable`, `GhostOffer`, `TrainingRun`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `Decodable`, `BotPlayingStyle`, `BoardCalibrationTests`, `NormPoint`, `MatchDetailView`, `BoardTrack`, `TrainingDefinition`, `CareerMoneyView`, `Foundation`, `CameraSession`, `CareerMatchResult`, `SetupView.swift`, `Int`, `CoinTossView`, `TrainingKind`, `Aim`, `LegCeremonyView`, `.make`, `Visit`, `.award`, `.multiply`, `HeadToHeadStandingView`, `SeatDraft`, `CareerCreateView`, `BotProfile`, `BoardDetector`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `CompareRow`, `CareerTournamentDetail`, `String`, `GhostKind`, `DoubleInsight`, `Decodable`, `CareerPlayerDetail`, `CheckoutStats`, `MatchView`, `ClassicTrainingSetupView`, `HeadToHeadPregameView`, `DartSample`, `View`, `ContributionGrid`, `LoginView.swift`, `BotChoice`, `SettingsView.swift`, `LiveMatchState`, `ScoringSetup`, `Equatable`, `Avatar`, `Commentator`, `CommentaryCue`, `BotLevel`, `Level`, `LaunchView`, `Color`, `.reading`, `FriendCopy`, `.tasks`, `View`, `Level`, `.format`, `HomeHero`, `BotStatistics`, `CalibrationDemo`, `RivalSummary`, `ProfileDotPulse`, `GameOutcome`?**
  _High betweenness centrality (0.139) - this node is a cross-community bridge._
- **Are the 24 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 24 INFERRED edges - model-reasoned connections that need verification._
- **Should `AppStore` be split into smaller, more focused modules?**
  _Cohesion score 0.05811965811965812 - nodes in this community are weakly interconnected._