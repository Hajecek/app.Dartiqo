# Graph Report - youthful-cori-9c05be  (2026-12-03)

## Corpus Check
- 192 files · ~274,571 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 12 file(s) not represented in the graph (top: .plist 6, (none) 1, .entitlements 1)

## Summary
- 5790 nodes · 17537 edges · 212 communities (184 shown, 28 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1678 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `2e92bb68`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- TrainingCenterView
- .live
- AppStore
- Dart
- SegmentRoseChart
- TrainingModels.swift
- SetupView
- CareerStore
- BoardCalibrationView
- GhostOffer
- Double
- TrainingRun
- FriendDirectory
- ManualScorePad
- DartWatch
- TrainingPlayView
- Decodable
- BotPlayingStyle
- OnlineRoomView
- Scene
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
- .makePacket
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
- ClockStyle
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
- Dartiqo
- DecidingLegStarterView
- CelebrationFillGIF
- CheckoutStats
- MatchView
- ClassicTrainingSetupView
- CommentaryTakeRecorder
- NormPoint
- Coordinator
- HeadToHeadPregameView
- LoginView
- OnlineHomeView
- DartSample
- View
- FriendEditView
- Bool
- ContributionGrid
- BullOffView
- Avatar
- Foundation
- BotChoice
- SettingsView.swift
- LiveMatchState
- ScoringSetup
- Equatable
- View
- MatchLiveActivity
- DirectoryPerson
- Commentator
- SwiftUI
- MatchLiveActivityWidget.swift
- MatchTabAccessory
- RivalKey
- DateRangeSheet
- ProfileBadge
- ZoomableDartboard
- CommentaryCue
- MatchUpload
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
- ScoreEntryError
- ProfileView
- InactivityLockTests
- TrainingSetupView
- Probe
- BotLevel
- TrainingXPBreakdown
- CommentaryLibrary
- GameMode
- Level
- LobbyCard
- PopGestureLock
- CommentaryLibraryView
- LaunchView
- HistoryRowPlace
- ContentState
- XCTestCase
- Color
- .reading
- Profile
- PlayTimeActivityCalendar
- CodingKeys
- CodingKeys
- Mode
- VisitDetailView
- String
- PlayTimeLabel
- PreviewSupport
- Theme.swift
- .tasks
- UIKit
- FriendPickerSheet
- .progressThrowCard
- .isBust
- Kind
- .match
- H2HOutcome
- HomeView.swift
- QuickPlaySheet
- Status
- HistoryModeFilter
- ClipFilter
- StatsPeriod
- Kind
- ButtonStyle
- StreakSheet
- ShakeView
- CareerRankingPage
- OnlineSession
- .data
- LogoutConfirmation
- MatchScoreBanner
- Equatable
- .chart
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
- ProfileSummary
- CodingKeys
- TouchDownCatcher
- RivalSummary
- VoiceScoreListener.swift
- ProfileDotPulse
- ProfileFriendsCard
- Equatable
- TrainingCategory
- .parse
- ProfileCardButtonStyle
- GameError
- VoiceScoreCommand
- Phase
- HomeActivityCard
- PlayerStatsSheetController
- MatchSync.swift
- Phase
- GameOutcome
- Field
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
- `CompactScore` --references--> `String`  [EXTRACTED]
  DartiqoLiveActivity/MatchLiveActivityWidget.swift → Dartiqo/Features/Career/CareerTournamentView.swift
- `.cueHeader` --references--> `CommentaryCue`  [INFERRED]
  Dartiqo/Features/Settings/CommentaryStudioView.swift → Dartiqo/Core/Voice/CommentaryCue.swift
- `.checkoutRemaining` --references--> `TrainingProjection`  [INFERRED]
  Dartiqo/Features/Training/TrainingPlayView.swift → Dartiqo/Core/Training/TrainingModels.swift
- `MatchActivityAttributes` --references--> `String`  [EXTRACTED]
  DartiqoLiveActivity/MatchLiveActivityViews.swift → Dartiqo/Features/Career/CareerTournamentView.swift

## Import Cycles
- None detected.

## Communities (212 total, 28 thin omitted)

### Community 0 - "TrainingCenterView"
Cohesion: 0.14
Nodes (13): TrainingLaunch, .id, TrainingSuggestion, .id, TrainingSuggestions, TrainingSetupDestination, .body, TrainingCenterView (+5 more)

### Community 1 - ".live"
Cohesion: 0.13
Nodes (5): VoiceScoreMode, darts, .id, .title, total

### Community 2 - "AppStore"
Cohesion: 0.05
Nodes (29): TrainingPlan, AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .commentator, .currentTrainingPlan (+21 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (12): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .targets, .thrownDarts (+4 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (24): triples, singles, Path, BoardFace, BoardInteractionModifier, TouchDartboard, .body, RGB (+16 more)

### Community 5 - "TrainingModels.swift"
Cohesion: 0.05
Nodes (34): AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare, weak (+26 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (42): SetupStep, game, opening, rules, .title, SetupView, .advanceHint, .advanceSymbol (+34 more)

### Community 7 - "CareerStore"
Cohesion: 0.06
Nodes (25): CareerMetric, .body, CareerProfileView, .body, .cost, .equipmentSection, .trophies, CareerShellView (+17 more)

### Community 8 - "BoardCalibrationView"
Cohesion: 0.10
Nodes (15): BoardCalibrationView, .autoSections, .body, .canSave, .help, .manualSections, .menu, Mode (+7 more)

### Community 9 - "GhostOffer"
Cohesion: 0.09
Nodes (17): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+9 more)

### Community 10 - "Double"
Cohesion: 0.11
Nodes (12): BoardRings, Double, Homography, LinearSolve, BoardRefiner, Crossing, Result, Run (+4 more)

### Community 11 - "TrainingRun"
Cohesion: 0.26
Nodes (5): TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult

### Community 12 - "FriendDirectory"
Cohesion: 0.08
Nodes (31): FriendLink, FriendActionButton, .body, FriendBanner, .body, FriendCopy, FriendDirectory, .ready (+23 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (37): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, InstantPressButton (+29 more)

### Community 14 - "DartWatch"
Cohesion: 0.07
Nodes (12): BoardGrid, DartAxis, Pose, DartBlobs, Tip, DartWatch, .isHoldingDart, .isIdle (+4 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.06
Nodes (30): TrainingAction, dart, ready, ScoringSurface, board, camera, grid, .icon (+22 more)

### Community 16 - "Decodable"
Cohesion: 0.06
Nodes (46): AchievementsResponse, CalendarResponse, CareerAchievement, .id, CareerCalendarItem, .isMine, .month, Equipment (+38 more)

### Community 17 - "BotPlayingStyle"
Cohesion: 0.06
Nodes (19): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+11 more)

### Community 18 - "OnlineRoomView"
Cohesion: 0.10
Nodes (10): LobbyPanel, OnlineLiveMatch, .body, OnlineRoomView, .body, .leaveAction, .leaveTitle, .lobbyChrome (+2 more)

### Community 20 - "VisitLog"
Cohesion: 0.10
Nodes (25): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, Kind (+17 more)

### Community 21 - "NormPoint"
Cohesion: 0.09
Nodes (13): BoardCalibration, .cameraSpace, .draft, .isCalibrated, .isCameraMapped, .tiltRatio, CameraHitChips, .body (+5 more)

### Community 22 - "CareerOverviewView.swift"
Cohesion: 0.07
Nodes (36): NewsResponse, CareerNewsItem, .parts, CareerDateBadge, .body, CareerDateSheet, .body, CareerMeter (+28 more)

### Community 23 - "DartiqoAccount"
Cohesion: 0.07
Nodes (9): .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, ServerConfig, TokenStore (+1 more)

### Community 24 - "MatchDetailView"
Cohesion: 0.15
Nodes (11): czech(), MatchDetailView, .body, .infoCard, .legList, .legs, .overview, .playerIndex (+3 more)

### Community 25 - "BoardTrack"
Cohesion: 0.12
Nodes (17): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+9 more)

### Community 26 - "TrainingDefinition"
Cohesion: 0.08
Nodes (15): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingEngine, TrainingConfig (+7 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (30): CareerFinance, PrizeMoney, Sponsor, CareerMoneyView, .body, Flow, .id, Point (+22 more)

### Community 28 - "Foundation"
Cohesion: 0.17
Nodes (4): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart

### Community 29 - "CameraSession"
Cohesion: 0.07
Nodes (12): VisionMode, calibrate, score, .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer (+4 more)

### Community 30 - "CareerMatchResult"
Cohesion: 0.07
Nodes (22): sets, MatchResponse, CareerMatch, .finished, .isUserTurn, CareerMatchView, .body, CareerMatchResult (+14 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.05
Nodes (52): ClosedRange, .modeBar, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData, .body (+44 more)

### Community 32 - "Int"
Cohesion: 0.10
Nodes (6): BoardDetailSelection, .id, .scoreboard, BoardStats, .total, .matchCovers

### Community 33 - ".makePacket"
Cohesion: 0.09
Nodes (9): CoreImage, CoreVideo, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardLabels (+1 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.07
Nodes (31): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingHomeView (+23 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Aim"
Cohesion: 0.09
Nodes (26): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+18 more)

### Community 37 - "SetupDraft"
Cohesion: 0.13
Nodes (16): ResolvedBot, .isCustom, GamePreset, SetupDraft, .includesMe, .canAddSeat, .canContinue, .coinTossPlayers (+8 more)

### Community 38 - "LegCeremonyView"
Cohesion: 0.07
Nodes (30): CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body (+22 more)

### Community 39 - ".make"
Cohesion: 0.24
Nodes (5): PlayerLevel, .growthLabel, .level, .levelProgress, PlayerLevelTests

### Community 40 - "Visit"
Cohesion: 0.11
Nodes (20): .inputDescription, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentState, .isGhostTurn (+12 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - ".multiply"
Cohesion: 0.10
Nodes (9): CalibrationPoints, PlaneFit, BoardVision, VisionFrame, .bufferAspect, .cropsSides, .previewAspect, CalibrationPointEditor (+1 more)

### Community 43 - "RecentGamesCard"
Cohesion: 0.11
Nodes (17): HistoryDeleteTarget, .id, match, training, .detailHero, MatchTotals, .average, outcome() (+9 more)

### Community 44 - "HeadToHeadStandingView"
Cohesion: 0.08
Nodes (27): HeadToHeadStandingView, .body, .cardFill, .debutMark, .debutNote, .header, .headerStroke, .isAhead (+19 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.05
Nodes (30): .currentPlayer, .activeMatch, .botIsThrowing, .holdingBotVisit, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer (+22 more)

### Community 46 - "CareerText"
Cohesion: 0.06
Nodes (25): CareerText, CareerCalendarView, .body, .emptyText, .emptyTitle, Filter, all, .id (+17 more)

### Community 47 - "SeatDraft"
Cohesion: 0.15
Nodes (8): Match, SeatDraft, .ghostSeat, .summary, .playConfig, .rulesSummary, .scorePadNumbers, .config

### Community 48 - "Checkout"
Cohesion: 0.14
Nodes (10): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, straight (+2 more)

### Community 49 - "CareerCreateView"
Cohesion: 0.14
Nodes (8): CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body, .list, OpenCareer

### Community 50 - "FriendRecordView"
Cohesion: 0.17
Nodes (7): FriendCardModifier, .radius, FriendRecordView, .body, .name, .theirFirst, View

### Community 51 - "RivalRow"
Cohesion: 0.09
Nodes (27): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .rivals, .standingTint (+19 more)

### Community 52 - "HistoryView"
Cohesion: 0.10
Nodes (19): czechCount(), HistoryMonth, HistoryPressStyle, HistoryView, .archiveEmpty, .deleteAlertMessage, .deleteAlertTitle, .deleteConfirmTitle (+11 more)

### Community 53 - "BotProfile"
Cohesion: 0.21
Nodes (10): BotCheckoutEngine, BotProfile, OutRule, .detail, double, .id, master, .shortTitle (+2 more)

### Community 54 - "TrainingGoal"
Cohesion: 0.09
Nodes (15): TrainingCoach, TrainingPlans, TrainingGoal, average, checkouts, complete, consistency, doubles (+7 more)

### Community 55 - "VoiceScoreListener"
Cohesion: 0.10
Nodes (3): RecorderFinishProxy, VoiceScoreListener, .isListening

### Community 56 - "ClockStyle"
Cohesion: 0.15
Nodes (11): ClockStyle, any, .id, .title, .config, RuleMenuRow, .lengthRules, .limitRules (+3 more)

### Community 57 - "BoardDetector"
Cohesion: 0.18
Nodes (11): BoardDetection, .score, BoardDetector, Number, Ray, Run, .isPure, .isRed (+3 more)

### Community 58 - "StatsView.swift"
Cohesion: 0.09
Nodes (33): TrainingSession, .trainingAccuracy, .trainingPlayed, BoardLens, fields, heat, .id, impacts (+25 more)

### Community 59 - "HeadToHead"
Cohesion: 0.12
Nodes (15): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+7 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.11
Nodes (17): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+9 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.10
Nodes (16): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+8 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.12
Nodes (14): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, MatchPoint, .winRate, .won (+6 more)

### Community 63 - "CompareRow"
Cohesion: 0.24
Nodes (10): CompareRow, .id, .leader, .split, CompareTable, .body, DuelCard, .body (+2 more)

### Community 64 - "CareerTournamentDetail"
Cohesion: 0.13
Nodes (11): CareerTournamentDetail, Reference, StandingRow, .id, Standings, Table, Array, CareerMatchRow (+3 more)

### Community 65 - "String"
Cohesion: 0.08
Nodes (15): CareerAPI, Empty, Failure, CareerDraft, .isValid, .payload, OnlineHistoryRecord, Person (+7 more)

### Community 66 - "GhostKind"
Cohesion: 0.05
Nodes (38): GhostCategory, day, form, .id, match, record, smart, .title (+30 more)

### Community 67 - "DoubleInsight"
Cohesion: 0.09
Nodes (16): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+8 more)

### Community 70 - "Decodable"
Cohesion: 0.13
Nodes (38): AbilityPreview, ForecastResponse, ListResponse, StateResponse, CareerAPIError, .errorDescription, CareerCreated, CareerForecast (+30 more)

### Community 71 - "Dartiqo"
Cohesion: 0.15
Nodes (4): Dartiqo, DartiqoTests, Testing, XCTest

### Community 72 - "DecidingLegStarterView"
Cohesion: 0.06
Nodes (34): Theme, .body, .body, .body, DecidingLegStarterView, .body, Choice, bull (+26 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (6): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body, ImageIO

### Community 74 - "CheckoutStats"
Cohesion: 0.11
Nodes (17): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+9 more)

### Community 75 - "MatchView"
Cohesion: 0.04
Nodes (31): CameraHit, MatchView, .appIsActive, .body, .botTaskKey, .ceremonyChromeGap, .clockRuns, .correctionCover (+23 more)

### Community 76 - "ClassicTrainingSetupView"
Cohesion: 0.12
Nodes (20): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, Setting, accuracy, checkoutHint (+12 more)

### Community 78 - "NormPoint"
Cohesion: 0.10
Nodes (14): BoardAnchors, .outers, .anchors, BoardMapper, .isReady, .quality, CalibrationQuality, NormPoint (+6 more)

### Community 79 - "Coordinator"
Cohesion: 0.18
Nodes (4): ContactPicker, Coordinator, Draft, ImportedContact

### Community 80 - "HeadToHeadPregameView"
Cohesion: 0.11
Nodes (13): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .duration, .isDebut, .leadTint (+5 more)

### Community 81 - "LoginView"
Cohesion: 0.08
Nodes (22): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+14 more)

### Community 82 - "OnlineHomeView"
Cohesion: 0.12
Nodes (11): OnlineHomeView, .body, .hall, .hallMenu, .lobbyList, .mine, OnlineRoute, create (+3 more)

### Community 83 - "DartSample"
Cohesion: 0.29
Nodes (3): DartLearning, DartSample, .cameraAccuracy

### Community 84 - "View"
Cohesion: 0.06
Nodes (24): .expanded, AppFont, .score, .header, .missing, MatchColors, .card, PanelChip (+16 more)

### Community 85 - "FriendEditView"
Cohesion: 0.13
Nodes (13): Contacts, ContactsUI, fetchedAvatar(), FriendCreateView, .body, .canSave, Field, email (+5 more)

### Community 86 - "Bool"
Cohesion: 0.14
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 87 - "ContributionGrid"
Cohesion: 0.13
Nodes (17): PlayTime, .activeDays, .busiestDay, Components, ContributionCell, .id, ContributionGrid, ContributionWeek (+9 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "Avatar"
Cohesion: 0.18
Nodes (7): Avatar, .body, .hubHero, .debutLayout, .faces, .boardsCard, .body

### Community 90 - "Foundation"
Cohesion: 0.08
Nodes (9): Gaussian, BotTargetSelector, DartboardGeometry, DartThrowSimulator, Match, .currentDarts, .liveProjection, Foundation (+1 more)

### Community 91 - "BotChoice"
Cohesion: 0.19
Nodes (5): BotChoice, .isCustom, BotPickerTarget, FriendPickerTarget, .rosterStep

### Community 92 - "SettingsView.swift"
Cohesion: 0.05
Nodes (52): CalibrationPage, .body, .calibration, .mapped, .statusCard, CalibrationSettingsSection, .body, CommentatorPage (+44 more)

### Community 93 - "LiveMatchState"
Cohesion: 0.20
Nodes (6): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, LiveMatchStateTests

### Community 95 - "Equatable"
Cohesion: 0.14
Nodes (10): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+2 more)

### Community 96 - "View"
Cohesion: 0.13
Nodes (17): HistoryDetailHeader, .body, HistorySection, .body, HistoryStatCell, .body, .body, MatchScoreline (+9 more)

### Community 98 - "DirectoryPerson"
Cohesion: 0.24
Nodes (6): DirectoryPerson, .fullName, FriendFindView, .body, .localHits, .ready

### Community 99 - "Commentator"
Cohesion: 0.10
Nodes (19): Commentator, custom, .id, system, .title, .body, CommentaryCopy, CommentaryStudioLink (+11 more)

### Community 100 - "SwiftUI"
Cohesion: 0.04
Nodes (38): DartiqoApp, EnvironmentValues, MainTabView, .body, RootView, .body, .content, .contentReady (+30 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 103 - "RivalKey"
Cohesion: 0.19
Nodes (3): RivalKey, .id, HeadToHeadTests

### Community 104 - "DateRangeSheet"
Cohesion: 0.16
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - "ProfileBadge"
Cohesion: 0.26
Nodes (9): ProfileBadge, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body, ProfilePhoto (+1 more)

### Community 106 - "ZoomableDartboard"
Cohesion: 0.29
Nodes (5): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls

### Community 107 - "CommentaryCue"
Cohesion: 0.09
Nodes (17): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+9 more)

### Community 108 - "MatchUpload"
Cohesion: 0.38
Nodes (9): MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap, PlayerLine (+1 more)

### Community 109 - "AvatarPicker"
Cohesion: 0.13
Nodes (15): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+7 more)

### Community 110 - ".feedback"
Cohesion: 0.07
Nodes (22): .body, CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micButton, .micCaption (+14 more)

### Community 111 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 112 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 114 - "CodingKeys"
Cohesion: 0.11
Nodes (18): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+10 more)

### Community 115 - "AverageScope"
Cohesion: 0.08
Nodes (22): AverageScope, both, .detail, hidden, .id, leg, match, perLeg (+14 more)

### Community 116 - "AppIconPicker"
Cohesion: 0.19
Nodes (15): AppIconPicker, .body, .dots, .icons, .selected, .status, DartiqoIcon, .current (+7 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "GameConfig"
Cohesion: 0.06
Nodes (23): GameConfig, CodingKeys, doubleIn, format, handicaps, legsToWin, mode, options (+15 more)

### Community 119 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 120 - "Opening"
Cohesion: 0.14
Nodes (11): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+3 more)

### Community 121 - "ScoreEntryError"
Cohesion: 0.29
Nodes (7): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust

### Community 122 - "ProfileView"
Cohesion: 0.28
Nodes (5): ProfileHero, .memberSince, ProfileRows, ProfileView, .body

### Community 123 - "InactivityLockTests"
Cohesion: 0.21
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 124 - "TrainingSetupView"
Cohesion: 0.33
Nodes (4): TrainingSetupView, .cricketDefaults, .ghost, .options

### Community 125 - "Probe"
Cohesion: 0.12
Nodes (3): LocalServerDiscovery, Probe, Network

### Community 126 - "BotLevel"
Cohesion: 0.14
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "TrainingXPBreakdown"
Cohesion: 0.16
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 129 - "GameMode"
Cohesion: 0.15
Nodes (11): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+3 more)

### Community 130 - "Level"
Cohesion: 0.13
Nodes (12): .averageText, .tuning, BotDifficulty, Blend, Level, .horizontalDispersion, .id, .singleSigma (+4 more)

### Community 131 - "LobbyCard"
Cohesion: 0.23
Nodes (7): AnimatedLogo, .body, HomeHeroBackground, .body, .wideCards, LobbyCard, .body

### Community 133 - "CommentaryLibraryView"
Cohesion: 0.13
Nodes (9): CommentaryLibraryView, .owner, .progressCard, .progressFraction, .progressTitle, .progressValue, .recorded, .recordedCount (+1 more)

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "HistoryRowPlace"
Cohesion: 0.15
Nodes (7): HistoryCardStyle, HistoryGroupRowStyle, HistoryHeroStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 136 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 138 - "Color"
Cohesion: 0.16
Nodes (12): BarItem, .id, BarList, .body, DartChip, .body, .tint, scoreBandColor() (+4 more)

### Community 139 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.24
Nodes (8): .lineupGrid, PlayTimeActivityCalendar, .body, .monthBars, MonthGroup, .stride, .visibleHint, .yearMonthTotals

### Community 142 - "CodingKeys"
Cohesion: 0.29
Nodes (6): CodingKeys, invites, lobbies, lobbyInvites, match, message

### Community 143 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, email, id, last, matchCompletion, photo, profileRevision, username (+1 more)

### Community 144 - "Mode"
Cohesion: 0.29
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

### Community 145 - "VisitDetailView"
Cohesion: 0.16
Nodes (9): VisitDetailView, .body, .header, .index, .player, .round, VisitLogPreview, VisitScore (+1 more)

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 149 - "Theme.swift"
Cohesion: 0.13
Nodes (11): DartboardArt, .body, EmptyCard, .body, Eyebrow, .body, StatTile, .body (+3 more)

### Community 150 - ".tasks"
Cohesion: 0.27
Nodes (5): DailyChallengeSheet, .body, .dailyToolbarButton, TrainingDailyTask, .id

### Community 151 - "UIKit"
Cohesion: 0.14
Nodes (9): ActivityKit, Combine, Notification.Name, TrainingColors, .resultXPBanner, FirebaseCore, FirebaseMessaging, UIKit (+1 more)

### Community 152 - "FriendPickerSheet"
Cohesion: 0.19
Nodes (9): .toolbar, .body, .actions, .asPicked, FriendPickerSheet, .body, .full, PickedFriend (+1 more)

### Community 155 - "Kind"
Cohesion: 0.13
Nodes (14): EntryStyle, darts, .id, .title, total, Kind, .detail, friends (+6 more)

### Community 157 - "H2HOutcome"
Cohesion: 0.29
Nodes (7): H2HOutcome, draw, .id, loss, .short, .title, win

### Community 158 - "HomeView.swift"
Cohesion: 0.13
Nodes (18): FeaturePreview, .body, HomeCell, .body, HomePressStyle, HomeRing, .body, HomeRow (+10 more)

### Community 159 - "QuickPlaySheet"
Cohesion: 0.36
Nodes (4): QuickPlayOption, QuickPlaySheet, .body, .options

### Community 160 - "Status"
Cohesion: 0.33
Nodes (6): Status, denied, idle, ready, requesting, unavailable

### Community 161 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 162 - "ClipFilter"
Cohesion: 0.15
Nodes (11): samples, ClipFilter, all, .id, missing, ready, .symbol, .title (+3 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

### Community 165 - "ButtonStyle"
Cohesion: 0.18
Nodes (7): TrainingCategory, .tileColors, TrainingDaily, TrainingGameTile, .body, TrainingRowPressStyle, TrainingTilePressStyle

### Community 166 - "StreakSheet"
Cohesion: 0.16
Nodes (13): .dateText, .actionGrid, .streakToolbarButton, StreakDay, .id, StreakSheet, .body, .days (+5 more)

### Community 167 - "ShakeView"
Cohesion: 0.25
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 168 - "CareerRankingPage"
Cohesion: 0.24
Nodes (9): CareerRankingPage, Rule, Standing, CareerMovement, .body, CareerRankingRow, .body, CareerRankingsView (+1 more)

### Community 169 - "OnlineSession"
Cohesion: 0.11
Nodes (8): .invitesSection, OnlineJoinView, .body, .codeField, .complete, .joinBar, OnlineSession, .api

### Community 171 - "LogoutConfirmation"
Cohesion: 0.23
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 172 - "MatchScoreBanner"
Cohesion: 0.29
Nodes (5): HistoryTabs, .body, MatchScoreBanner, .body, .tint

### Community 173 - "Equatable"
Cohesion: 0.06
Nodes (24): APIError, badServer, .errorDescription, network, server, unauthorized, DartiqoAPI, ProfilePhotoUpdate (+16 more)

### Community 174 - ".chart"
Cohesion: 0.43
Nodes (5): TrainingChartsView, .body, .points, TrainingDayPoint, .id

### Community 175 - ".format"
Cohesion: 0.11
Nodes (17): Charts, BlockLabelStyle, HeatmapView, .body, .playTime, PlayTimeCard, .body, PlayTimeDetailView (+9 more)

### Community 177 - "CodingKeys"
Cohesion: 0.18
Nodes (11): CodingKeys, activeMatchId, career, finance, nextTournament, pendingDecision, player, rankings (+3 more)

### Community 178 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 179 - "ProfileView.swift"
Cohesion: 0.15
Nodes (16): FriendFace, .body, .tint, ProfileChrome, ProfileDotGrid, .body, ProfileDotTile, ProfileHeroBackground (+8 more)

### Community 180 - "BotPortrait"
Cohesion: 0.17
Nodes (6): .levelScrubber, BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 181 - "HomeHero"
Cohesion: 0.21
Nodes (10): CountingNumber, .animatableData, .body, HomeDots, .body, HomeHero, .body, .statsPanel (+2 more)

### Community 183 - "MatchDetailPage"
Cohesion: 0.15
Nodes (12): HistoryOrder, .id, newest, oldest, .symbol, .title, MatchDetailPage, board (+4 more)

### Community 184 - "CalibrationDemo"
Cohesion: 0.24
Nodes (4): CoreGraphics, CalibrationDemo, Frame, .isOn

### Community 185 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 186 - "ProfileSummary"
Cohesion: 0.18
Nodes (13): TrainingAchievements, Milestone, .id, MilestonesView, .body, ProfileGroup, .body, .body (+5 more)

### Community 187 - "CodingKeys"
Cohesion: 0.25
Nodes (8): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds

### Community 188 - "TouchDownCatcher"
Cohesion: 0.24
Nodes (3): .body, TouchDownCatcher, .label

### Community 189 - "RivalSummary"
Cohesion: 0.40
Nodes (4): ProfileHeadToHeadCard, .body, .total, RivalSummary

### Community 190 - "VoiceScoreListener.swift"
Cohesion: 0.22
Nodes (7): AVFoundation, VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable, recordFailed, Speech

### Community 192 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 193 - "Equatable"
Cohesion: 0.07
Nodes (38): MatchCompletionSnapshot, .decided, AccountUser, .fullName, AccountXP, Response, FriendBook, FriendRecord (+30 more)

### Community 195 - "TrainingCategory"
Cohesion: 0.17
Nodes (12): TrainingCategory, accuracy, adaptive, checkout, daily, doubles, endurance, .id (+4 more)

### Community 197 - "ProfileCardButtonStyle"
Cohesion: 0.25
Nodes (4): AvatarPressStyle, ProfileCardButtonStyle, .body, ProfileRowButtonStyle

### Community 198 - "GameError"
Cohesion: 0.29
Nodes (6): GameError, .errorDescription, finished, invalidDarts, legEnded, unfinishedVisit

### Community 199 - "VoiceScoreCommand"
Cohesion: 0.29
Nodes (4): VoiceScoreCommand, bust, darts, total

### Community 200 - "Phase"
Cohesion: 0.29
Nodes (7): Phase, askingPermission, idle, listening, preparing, recognizing, unavailable

### Community 206 - "Phase"
Cohesion: 0.50
Nodes (4): Phase, dragged, held, pressing

### Community 207 - "GameOutcome"
Cohesion: 0.10
Nodes (23): .score, GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill (+15 more)

### Community 208 - "Field"
Cohesion: 0.50
Nodes (4): Field, email, name, username

### Community 213 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

## Knowledge Gaps
- **1086 isolated node(s):** `.dartLimitRounds`, `.id`, `.id`, `.divider`, `darts` (+1081 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1462 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **28 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `TrainingCenterView`, `.live`, `AppStore`, `Dart`, `SegmentRoseChart`, `TrainingModels.swift`, `SetupView`, `CareerStore`, `BoardCalibrationView`, `GhostOffer`, `TrainingRun`, `FriendDirectory`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `Decodable`, `BotPlayingStyle`, `OnlineRoomView`, `VisitLog`, `NormPoint`, `CareerOverviewView.swift`, `DartiqoAccount`, `MatchDetailView`, `BoardTrack`, `TrainingDefinition`, `CareerMoneyView`, `CareerMatchResult`, `SetupView.swift`, `Int`, `TrainingHomeView`, `TrainingKind`, `Aim`, `SetupDraft`, `LegCeremonyView`, `.make`, `Visit`, `.award`, `RecentGamesCard`, `HeadToHeadStandingView`, `OnlineMatchLink`, `CareerText`, `SeatDraft`, `Checkout`, `CareerCreateView`, `FriendRecordView`, `RivalRow`, `HistoryView`, `BotProfile`, `TrainingGoal`, `VoiceScoreListener`, `ClockStyle`, `StatsView.swift`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `CompareRow`, `CareerTournamentDetail`, `GhostKind`, `DoubleInsight`, `.data`, `Decodable`, `DecidingLegStarterView`, `CelebrationFillGIF`, `CheckoutStats`, `MatchView`, `ClassicTrainingSetupView`, `CommentaryTakeRecorder`, `NormPoint`, `Coordinator`, `HeadToHeadPregameView`, `LoginView`, `OnlineHomeView`, `View`, `FriendEditView`, `Bool`, `ContributionGrid`, `BullOffView`, `Avatar`, `BotChoice`, `SettingsView.swift`, `LiveMatchState`, `Equatable`, `View`, `MatchLiveActivity`, `DirectoryPerson`, `Commentator`, `SwiftUI`, `MatchLiveActivityWidget.swift`, `MatchTabAccessory`, `RivalKey`, `DateRangeSheet`, `ProfileBadge`, `CommentaryCue`, `MatchUpload`, `AvatarPicker`, `.feedback`, `Int`, `CheckoutStatsView`, `CodingKeys`, `AverageScope`, `AppIconPicker`, `MakersNoteView.swift`, `GameConfig`, `MatchLiveActivityViews.swift`, `Opening`, `ScoreEntryError`, `ProfileView`, `TrainingSetupView`, `Probe`, `BotLevel`, `TrainingXPBreakdown`, `CommentaryLibrary`, `GameMode`, `Level`, `LobbyCard`, `CommentaryLibraryView`, `ContentState`, `Color`, `Profile`, `PlayTimeActivityCalendar`, `CodingKeys`, `CodingKeys`, `Mode`, `VisitDetailView`, `String`, `PlayTimeLabel`, `Theme.swift`, `.tasks`, `FriendPickerSheet`, `.progressThrowCard`, `Kind`, `H2HOutcome`, `HomeView.swift`, `QuickPlaySheet`, `HistoryModeFilter`, `ClipFilter`, `StatsPeriod`, `Kind`, `StreakSheet`, `CareerRankingPage`, `OnlineSession`, `.data`, `MatchScoreBanner`, `Equatable`, `.chart`, `.format`, `CodingKeys`, `.player`, `ProfileView.swift`, `HomeHero`, `MatchDetailPage`, `ProfileSummary`, `CodingKeys`, `RivalSummary`, `VoiceScoreListener.swift`, `ProfileFriendsCard`, `Equatable`, `.commitRecording`, `TrainingCategory`, `.parse`, `GameError`, `VoiceScoreCommand`, `Phase`, `HomeActivityCard`, `.init`, `GameOutcome`, `MatchScoreboard`, `MatchClock`?**
  _High betweenness centrality (0.497) - this node is a cross-community bridge._
- **Are the 115 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 115 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.dartLimitRounds`, `.id`, `.id` to the rest of the system?**
  _1086 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `TrainingCenterView` be split into smaller, more focused modules?**
  _Cohesion score 0.13666666666666666 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `AppStore`, `Dart`, `SegmentRoseChart`, `TrainingModels.swift`, `BoardCalibrationView`, `GhostOffer`, `TrainingRun`, `FriendDirectory`, `ManualScorePad`, `DartWatch`, `Decodable`, `BotPlayingStyle`, `Scene`, `NormPoint`, `MatchDetailView`, `BoardTrack`, `TrainingDefinition`, `CareerMoneyView`, `Foundation`, `CameraSession`, `CareerMatchResult`, `SetupView.swift`, `Int`, `.makePacket`, `TrainingKind`, `Aim`, `SetupDraft`, `LegCeremonyView`, `.make`, `Visit`, `.award`, `.multiply`, `HeadToHeadStandingView`, `OnlineMatchLink`, `SeatDraft`, `CareerCreateView`, `BotProfile`, `BoardDetector`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `CompareRow`, `CareerTournamentDetail`, `DoubleInsight`, `Decodable`, `CheckoutStats`, `MatchView`, `ClassicTrainingSetupView`, `NormPoint`, `HeadToHeadPregameView`, `LoginView`, `DartSample`, `View`, `Foundation`, `BotChoice`, `SettingsView.swift`, `LiveMatchState`, `ScoringSetup`, `Equatable`, `View`, `Commentator`, `MatchUpload`, `BotLevel`, `Level`, `CommentaryLibraryView`, `LaunchView`, `.reading`, `HomeView.swift`, `CareerRankingPage`, `.chart`, `.format`, `HomeHero`, `BotStatistics`, `CalibrationDemo`, `ProfileSummary`, `ProfileDotPulse`, `Equatable`, `GameOutcome`?**
  _High betweenness centrality (0.141) - this node is a cross-community bridge._
- **Are the 24 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 24 INFERRED edges - model-reasoned connections that need verification._
- **Should `.live` be split into smaller, more focused modules?**
  _Cohesion score 0.12698412698412698 - nodes in this community are weakly interconnected._