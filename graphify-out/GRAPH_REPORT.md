# Graph Report - home-screen-profile-redesign-87c5d7  (2026-12-02)

## Corpus Check
- 192 files · ~268,582 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 12 file(s) not represented in the graph (top: .plist 6, (none) 1, .entitlements 1)

## Summary
- 5737 nodes · 17342 edges · 198 communities (178 shown, 20 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1677 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `f2d7b326`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- .save
- MatchView
- AppStore
- Dart
- SegmentRoseChart
- TrainingModels.swift
- SetupView
- CareerStore
- NormPoint
- GhostOffer
- Double
- TrainingRun
- FriendLink
- ManualScorePad
- DartWatch
- TrainingPlayView
- Decodable
- BotPlayingStyle
- Bool
- BoardCalibrationTests
- VisitLog
- View
- CareerOverviewView.swift
- DartiqoAccount
- MatchDetailView
- BoardTrack
- TrainingSession
- CareerMoneyView
- Foundation
- CameraSession
- CareerMatchResult
- SetupView.swift
- .caption
- String
- TrainingHomeView
- TrainingKind
- TrainingLevel
- StatsView.swift
- LegCeremonyView
- .make
- Visit
- .award
- SetupDraft
- .makePacket
- HeadToHeadStandingView
- OnlineMatchLink
- CareerText
- Int
- Checkout
- CareerPlayerDetail
- CommentaryCue
- RivalRow
- HistoryView
- BotProfile
- TrainingGoal
- VoiceScoreListener
- OnlineSession
- BoardDetector
- TrainingCategory
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- PlayTime
- CareerTournamentDetail
- BoardCalibration
- GhostKind
- DoubleInsight
- TapOrHoldControl
- PushRegistrar
- .body
- TrainingDefinition
- CoinTossView
- CelebrationFillGIF
- CheckoutStats
- Int
- ClassicTrainingSetupView
- CommentaryTakeRecorder
- .data
- CareerAvatar
- HeadToHeadPregameView
- MatchScoreBanner
- Profile
- DartSample
- OnlineRules
- .dismiss
- GhostKind
- ContributionGrid
- BullOffView
- Opening
- OnlineRoomView
- BoardLens
- .shouldPlay
- LiveMatchState
- ScoringSetup
- MatchCompletionLedger
- TrainingXPBreakdown
- MatchLiveActivity
- View
- Commentator
- OptionSwitcher
- MatchLiveActivityWidget.swift
- MatchTabAccessory
- RivalKey
- DateRangeSheet
- ShakeView
- FriendRecordView
- MatchScoreline
- .body
- AvatarPicker
- .feedback
- Int
- LoginView.swift
- CodingKeys
- CaseIterable
- AppIconPicker
- MakersNoteView.swift
- HistoryResultFilter
- MatchLiveActivityViews.swift
- ButtonStyle
- GameError
- ProfileView.swift
- InactivityLockTests
- CalibrationDemo
- Probe
- ZoomableDartboard
- SettingsView.swift
- CommentaryLibrary
- GameMode
- .custom
- .tapHaptic
- PlayerStatsSheetController
- SeatDraft
- LaunchView
- HistoryRowPlace
- ContentState
- .reading
- MatchSavedSplash
- VisitDetailView
- CompareRow
- PlayTimeActivityCalendar
- GameConfig
- CodingKeys
- BotLevel
- RootView
- String
- PlayTimeLabel
- PreviewSupport
- Theme.swift
- .tasks
- SwiftUI
- CodingKeys
- TouchDownControl
- .isBust
- Kind
- JSONDocument
- Match
- HomeHero
- QuickPlaySheet
- Color
- ProfileBadge
- XCTestCase
- StatsPeriod
- HistoryModeFilter
- BiometryKind
- StreakSheet
- TouchDownCatcher
- CommentaryCueTests
- Kind
- Phase
- LogoutConfirmation
- BotStatistics
- OnlineMatch
- .chart
- BlockLabelStyle
- StoredData
- CodingKeys
- Kind
- RivalSummary
- CheckoutStatsView
- MatchLiveActivityWidget
- CodingKeys
- .match
- ProfileView.swift
- ProfileFriendsCard
- RivalRow
- HomeActivityCard
- BotPortrait
- Mode
- VoiceListenError
- .aim
- AppSection
- Status
- GameOutcome
- MatchScoreboard
- MatchClock
- README.md

## God Nodes (most connected - your core abstractions)
1. `Dart` - 324 edges
2. `AppStore` - 295 edges
3. `MatchView` - 232 edges
4. `SetupView` - 170 edges
5. `Theme` - 85 edges
6. `OutRule` - 80 edges
7. `StoredData` - 79 edges
8. `GameConfig` - 74 edges
9. `SetupDraft` - 72 edges
10. `TrainingPlayView` - 67 edges

## Surprising Connections (you probably didn't know these)
- `.modeMatches` --references--> `AppStore`  [INFERRED]
  Dartiqo/Features/Stats/StatsView.swift → Dartiqo/Data/AppStore.swift
- `.trainings` --references--> `AppStore`  [INFERRED]
  Dartiqo/Features/Stats/StatsView.swift → Dartiqo/Data/AppStore.swift
- `.playedDays` --references--> `AppStore`  [INFERRED]
  Dartiqo/Features/Profile/PlayerStatsView.swift → Dartiqo/Data/AppStore.swift
- `.recorded` --references--> `AppStore`  [INFERRED]
  Dartiqo/Features/Settings/CommentaryStudioView.swift → Dartiqo/Data/AppStore.swift
- `.saved` --references--> `AppStore`  [INFERRED]
  Dartiqo/Features/Settings/CommentaryStudioView.swift → Dartiqo/Data/AppStore.swift

## Import Cycles
- None detected.

## Communities (198 total, 20 thin omitted)

### Community 0 - ".save"
Cohesion: 0.10
Nodes (9): .commentator, .matchCompletion, .xp, Friend, MatchSync, PlayView, .body, .opponentCompletion (+1 more)

### Community 1 - "MatchView"
Cohesion: 0.05
Nodes (29): CeremonyFade, MatchView, .appIsActive, .body, .botTaskKey, .ceremonyChromeGap, .clockRuns, .correctionPresented (+21 more)

### Community 2 - "AppStore"
Cohesion: 0.07
Nodes (18): AppStore, .average, .boardCalibration, .boardMapper, .cameraAccuracy, .friends, .learnedCorrections, .matchSyncKey (+10 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (14): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .score, .targets (+6 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (25): triples, singles, Path, BoardFace, BoardInteractionModifier, TouchDartboard, .body, .body (+17 more)

### Community 5 - "TrainingModels.swift"
Cohesion: 0.06
Nodes (47): TrainingPlans, AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare (+39 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (50): PressScale, SetupView, .advanceHint, .advanceSymbol, .advanceTitle, .canAddSeat, .canAdvance, .canPlay (+42 more)

### Community 7 - "CareerStore"
Cohesion: 0.05
Nodes (31): Attributes, CareerProfileView, .body, .cost, .equipmentSection, .rivalsSection, .trophies, CareerRoute (+23 more)

### Community 8 - "NormPoint"
Cohesion: 0.06
Nodes (23): CalibrationPoints, NormPoint, .isUsable, LumaWindow, BoardCalibrationView, .autoSections, .body, .canSave (+15 more)

### Community 9 - "GhostOffer"
Cohesion: 0.08
Nodes (24): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+16 more)

### Community 10 - "Double"
Cohesion: 0.12
Nodes (11): Double, Homography, PlaneFit, BoardRefiner, Crossing, Result, Run, .mid (+3 more)

### Community 11 - "TrainingRun"
Cohesion: 0.13
Nodes (18): idealScoringDart(), TrainingDeals, Aim, anyDouble, anySingle, anyTriple, bull, .example (+10 more)

### Community 12 - "FriendLink"
Cohesion: 0.07
Nodes (37): FriendBook, FriendLink, EmptyCard, .body, Eyebrow, .body, FriendActionButton, .body (+29 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.05
Nodes (39): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, InstantPressButton (+31 more)

### Community 14 - "DartWatch"
Cohesion: 0.08
Nodes (10): BoardGrid, DartAxis, Pose, DartBlobs, Tip, DartWatch, .isHoldingDart, .isIdle (+2 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.06
Nodes (31): TrainingAction, dart, ready, ScoringSurface, board, camera, grid, .icon (+23 more)

### Community 16 - "Decodable"
Cohesion: 0.08
Nodes (55): AchievementsResponse, CalendarResponse, ListResponse, Player, Result, Side, SimLeg, SimStats (+47 more)

### Community 17 - "BotPlayingStyle"
Cohesion: 0.06
Nodes (20): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+12 more)

### Community 18 - "Bool"
Cohesion: 0.11
Nodes (7): VoiceScoreMode, darts, .id, .title, total, TurnSnapshot, .dartTitle

### Community 19 - "BoardCalibrationTests"
Cohesion: 0.07
Nodes (15): BoardMapper, .isReady, .quality, BoardRings, CalibrationQuality, LinearSolve, VisionFrame, .bufferAspect (+7 more)

### Community 20 - "VisitLog"
Cohesion: 0.11
Nodes (23): .shown, czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine (+15 more)

### Community 21 - "View"
Cohesion: 0.13
Nodes (17): BoardLensPicker, .body, HeatBoard, HistoryDetailHeader, .body, HistorySection, .body, HistoryStatCell (+9 more)

### Community 22 - "CareerOverviewView.swift"
Cohesion: 0.07
Nodes (37): NewsResponse, CareerNewsItem, .parts, CareerDateBadge, .body, CareerDateSheet, .body, CareerMeter (+29 more)

### Community 23 - "DartiqoAccount"
Cohesion: 0.07
Nodes (12): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, AccountUser (+4 more)

### Community 24 - "MatchDetailView"
Cohesion: 0.16
Nodes (10): czech(), MatchDetailView, .infoCard, .legList, .legs, .overview, .playerIndex, .playerStrip (+2 more)

### Community 25 - "BoardTrack"
Cohesion: 0.11
Nodes (18): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+10 more)

### Community 26 - "TrainingSession"
Cohesion: 0.12
Nodes (7): TrainingEngine, TrainingConfig, TrainingSession, trainingTitle(), .seriesStats, DoubleTrainingTests, TrainingEngineTests

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (29): CareerFinance, PrizeMoney, CareerMoneyView, .body, Flow, .id, Point, .id (+21 more)

### Community 28 - "Foundation"
Cohesion: 0.11
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "CameraSession"
Cohesion: 0.08
Nodes (12): VisionMode, calibrate, score, .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer (+4 more)

### Community 30 - "CareerMatchResult"
Cohesion: 0.06
Nodes (26): sets, ForecastResponse, MatchResponse, CareerForecast, CareerMatch, .finished, .isUserTurn, CareerMatchView (+18 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.08
Nodes (28): ClosedRange, BullPins, .animatableData, Pin, ChoiceCard, ChoicePill, .body, CountStepper (+20 more)

### Community 32 - ".caption"
Cohesion: 0.08
Nodes (22): .expanded, AppFont, .score, .header, .missing, MatchColors, .card, PanelChip (+14 more)

### Community 33 - "String"
Cohesion: 0.08
Nodes (27): CareerAPI, AbilityPreview, Empty, Failure, StateResponse, CareerAPIError, .errorDescription, CareerCreated (+19 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.07
Nodes (33): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingHomeView (+25 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "TrainingLevel"
Cohesion: 0.13
Nodes (16): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), resolvedLevel(), TrainingLevel, adaptive, advanced (+8 more)

### Community 37 - "StatsView.swift"
Cohesion: 0.09
Nodes (29): BarItem, .id, BarList, .body, historyDay(), HistoryOrder, .id, newest (+21 more)

### Community 38 - "LegCeremonyView"
Cohesion: 0.11
Nodes (21): LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body, .checkoutCard (+13 more)

### Community 39 - ".make"
Cohesion: 0.19
Nodes (6): PlayerLevel, .growthLabel, TrainingAchievements, .level, .levelProgress, PlayerLevelTests

### Community 40 - "Visit"
Cohesion: 0.10
Nodes (19): .inputDescription, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentPlayer, .currentState (+11 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "SetupDraft"
Cohesion: 0.20
Nodes (8): SetupDraft, .includesMe, .canContinue, .coinTossPlayers, .handicapOverview, .lineupGrid, SeatFace, .starterPicks

### Community 43 - ".makePacket"
Cohesion: 0.09
Nodes (8): CoreImage, CoreVideo, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardLabels, Vision

### Community 44 - "HeadToHeadStandingView"
Cohesion: 0.08
Nodes (25): HeadToHeadStandingView, .body, .cardFill, .debutMark, .debutNote, .header, .headerStroke, .isAhead (+17 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.10
Nodes (10): .activeMatch, .botIsThrowing, .holdingBotVisit, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID (+2 more)

### Community 46 - "CareerText"
Cohesion: 0.08
Nodes (19): CareerText, CareerCalendarView, .body, .emptyText, .emptyTitle, Filter, all, .id (+11 more)

### Community 47 - "Int"
Cohesion: 0.22
Nodes (6): Match, .summary, .playConfig, .rulesSummary, .scorePadNumbers, .config

### Community 48 - "Checkout"
Cohesion: 0.11
Nodes (11): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+3 more)

### Community 49 - "CareerPlayerDetail"
Cohesion: 0.21
Nodes (9): CareerPlayerDetail, Attributes, Real, CareerStats, PhotoCredit, CareerMetric, .body, CareerPlayerView (+1 more)

### Community 50 - "CommentaryCue"
Cohesion: 0.10
Nodes (18): ClipFilter, all, .id, missing, ready, .symbol, .title, CommentaryLibraryView (+10 more)

### Community 51 - "RivalRow"
Cohesion: 0.10
Nodes (23): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .rivals (+15 more)

### Community 52 - "HistoryView"
Cohesion: 0.09
Nodes (19): czechCount(), HistoryMonth, HistoryPressStyle, HistoryView, .archiveEmpty, .deleteAlertMessage, .deleteAlertTitle, .deleteConfirmTitle (+11 more)

### Community 54 - "TrainingGoal"
Cohesion: 0.14
Nodes (5): TrainingCoach, TrainingContext, TrainingRecommendation, .id, TrainingRNG

### Community 55 - "VoiceScoreListener"
Cohesion: 0.08
Nodes (10): RecorderFinishProxy, VoiceScoreListener, .isListening, Phase, askingPermission, idle, listening, preparing (+2 more)

### Community 56 - "OnlineSession"
Cohesion: 0.06
Nodes (22): OnlineInvite, .summary, OnlineLobby, OnlineLobbySettings, OnlineHomeView, .body, .hall, .hallMenu (+14 more)

### Community 57 - "BoardDetector"
Cohesion: 0.14
Nodes (13): BoardFrameAnalyzer, BoardDetection, .score, BoardDetector, Number, Ray, Run, .isPure (+5 more)

### Community 58 - "TrainingCategory"
Cohesion: 0.14
Nodes (13): TrainingCategory, accuracy, adaptive, checkout, daily, doubles, endurance, .id (+5 more)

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

### Community 63 - "PlayTime"
Cohesion: 0.14
Nodes (20): Charts, PlayTime, .activeDays, .busiestDay, .perActiveDay, .perMatch, .total, .playTimeSoloSegments (+12 more)

### Community 64 - "CareerTournamentDetail"
Cohesion: 0.11
Nodes (14): CareerTournamentDetail, Reference, Array, CareerMatchRow, .body, CareerTournamentView, .body, Setting (+6 more)

### Community 65 - "BoardCalibration"
Cohesion: 0.08
Nodes (16): BoardAnchors, .outers, BoardCalibration, .anchors, .cameraSpace, .draft, .isCalibrated, .isCameraMapped (+8 more)

### Community 66 - "GhostKind"
Cohesion: 0.12
Nodes (16): GhostKind, beatPB, best, .catalog, .category, .detail, .id, last (+8 more)

### Community 67 - "DoubleInsight"
Cohesion: 0.06
Nodes (31): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+23 more)

### Community 70 - ".body"
Cohesion: 0.22
Nodes (8): Ranking, .body, CareerMovement, .body, CareerRankingRow, .body, CareerRankingsView, .body

### Community 71 - "TrainingDefinition"
Cohesion: 0.18
Nodes (9): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingDefinition, TrainingOptions (+1 more)

### Community 72 - "CoinTossView"
Cohesion: 0.06
Nodes (33): DecidingLegStarterView, Choice, bull, .id, matchOpener, pick, random, .coinPlayers (+25 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.26
Nodes (4): CelebrationFillGIF, Coordinator, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.10
Nodes (17): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+9 more)

### Community 75 - "Int"
Cohesion: 0.10
Nodes (5): BoardDetailSelection, .id, BoardStats, .total, .matchCovers

### Community 76 - "ClassicTrainingSetupView"
Cohesion: 0.21
Nodes (8): ClassicTrainingSetupView, .body, .descent, ClassicTrainingSpec, TrainingSettingCard, .body, TrainingStartBar, .body

### Community 79 - "CareerAvatar"
Cohesion: 0.10
Nodes (12): CareerAvatar, .body, .hue, .initials, CareerCreateView, .body, .rangeChooser, .statsSource (+4 more)

### Community 80 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 81 - "MatchScoreBanner"
Cohesion: 0.20
Nodes (8): HistoryTabs, .body, .body, .detailHero, MatchScoreBanner, .body, .tint, outcome()

### Community 82 - "Profile"
Cohesion: 0.17
Nodes (3): Profile, .body, MatchCompletionTests

### Community 83 - "DartSample"
Cohesion: 0.24
Nodes (3): samples, DartLearning, DartSample

### Community 84 - "OnlineRules"
Cohesion: 0.11
Nodes (18): OnlineBoard, .rules, .playRules, OnlineLobbyInvite, .id, .playRules, .you, OnlinePlayer (+10 more)

### Community 85 - ".dismiss"
Cohesion: 0.05
Nodes (36): Contacts, ContactsUI, DirectoryPerson, .fullName, .toolbar, .body, ContactPicker, Coordinator (+28 more)

### Community 86 - "GhostKind"
Cohesion: 0.08
Nodes (22): GhostCategory, day, form, .id, match, record, smart, .title (+14 more)

### Community 87 - "ContributionGrid"
Cohesion: 0.15
Nodes (12): MatchPoint, Components, ContributionCell, .id, ContributionGrid, ContributionWeek, Day, .id (+4 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "Opening"
Cohesion: 0.18
Nodes (10): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+2 more)

### Community 90 - "OnlineRoomView"
Cohesion: 0.08
Nodes (14): Theme, .body, .lobbyList, LobbyPanel, OnlineLiveMatch, .body, OnlineRoomView, .body (+6 more)

### Community 91 - "BoardLens"
Cohesion: 0.29
Nodes (7): BoardLens, fields, heat, .id, impacts, .symbol, .title

### Community 93 - "LiveMatchState"
Cohesion: 0.06
Nodes (21): Dartiqo, LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, Array, MatchUpload (+13 more)

### Community 95 - "MatchCompletionLedger"
Cohesion: 0.14
Nodes (12): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+4 more)

### Community 96 - "TrainingXPBreakdown"
Cohesion: 0.17
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 98 - "View"
Cohesion: 0.13
Nodes (4): .matchCanvas, VisitHoldSummaryCard, LockView, .lockMark

### Community 99 - "Commentator"
Cohesion: 0.11
Nodes (17): Commentator, custom, .id, system, .title, .body, CommentaryCopy, CommentaryStudioLink (+9 more)

### Community 100 - "OptionSwitcher"
Cohesion: 0.27
Nodes (11): OptionSwitcher, .body, .chips, .clockGroup, .countUpGroup, .cricketScoringGroup, .inGroup, .lengthGroup (+3 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "MatchTabAccessory"
Cohesion: 0.15
Nodes (11): .body, MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup (+3 more)

### Community 103 - "RivalKey"
Cohesion: 0.20
Nodes (3): RivalKey, .id, HeadToHeadTests

### Community 104 - "DateRangeSheet"
Cohesion: 0.16
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - "ShakeView"
Cohesion: 0.23
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 106 - "FriendRecordView"
Cohesion: 0.17
Nodes (7): FriendCardModifier, .radius, FriendRecordView, .body, .name, .theirFirst, View

### Community 107 - "MatchScoreline"
Cohesion: 0.20
Nodes (8): HistoryDeleteTarget, .id, match, training, .standingsCard, MatchScoreline, .body, .order

### Community 108 - ".body"
Cohesion: 0.10
Nodes (8): SetupStep, game, opening, rules, .title, .body, .flow, .setupBar

### Community 109 - "AvatarPicker"
Cohesion: 0.14
Nodes (14): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+6 more)

### Community 110 - ".feedback"
Cohesion: 0.11
Nodes (16): CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micCaption, .owner, .phaseDetail (+8 more)

### Community 111 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 113 - "LoginView.swift"
Cohesion: 0.09
Nodes (21): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+13 more)

### Community 114 - "CodingKeys"
Cohesion: 0.11
Nodes (18): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+10 more)

### Community 115 - "CaseIterable"
Cohesion: 0.04
Nodes (45): AverageScope, both, .detail, hidden, .id, leg, match, perLeg (+37 more)

### Community 116 - "AppIconPicker"
Cohesion: 0.19
Nodes (15): AppIconPicker, .body, .dots, .icons, .selected, .status, DartiqoIcon, .current (+7 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.16
Nodes (10): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, ProfileFooter (+2 more)

### Community 118 - "HistoryResultFilter"
Cohesion: 0.14
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 119 - "MatchLiveActivityViews.swift"
Cohesion: 0.13
Nodes (22): HintRoute, .body, LiveBackground, .body, LiveBadge, .body, .style, LivePalette (+14 more)

### Community 120 - "ButtonStyle"
Cohesion: 0.13
Nodes (13): FeaturePreview, .body, HomeCell, .body, HomePressStyle, HomeRing, .body, HomeRow (+5 more)

### Community 121 - "GameError"
Cohesion: 0.29
Nodes (6): GameError, .errorDescription, finished, invalidDarts, legEnded, unfinishedVisit

### Community 122 - "ProfileView.swift"
Cohesion: 0.11
Nodes (21): AvatarPressStyle, Milestone, .id, MilestonesView, .body, ProfileCardButtonStyle, ProfileChrome, ProfileGroup (+13 more)

### Community 123 - "InactivityLockTests"
Cohesion: 0.21
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 124 - "CalibrationDemo"
Cohesion: 0.24
Nodes (4): CoreGraphics, CalibrationDemo, Frame, .isOn

### Community 125 - "Probe"
Cohesion: 0.09
Nodes (4): ServerConfig, LocalServerDiscovery, Probe, .body

### Community 126 - "ZoomableDartboard"
Cohesion: 0.27
Nodes (5): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls

### Community 127 - "SettingsView.swift"
Cohesion: 0.05
Nodes (52): CalibrationPage, .body, .calibration, .mapped, .statusCard, CalibrationSettingsSection, .body, CommentatorPage (+44 more)

### Community 128 - "CommentaryLibrary"
Cohesion: 0.11
Nodes (18): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+10 more)

### Community 129 - "GameMode"
Cohesion: 0.12
Nodes (15): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+7 more)

### Community 130 - ".custom"
Cohesion: 0.19
Nodes (4): BotDifficulty, Blend, BotThrowModel, .shownLevel

### Community 131 - ".tapHaptic"
Cohesion: 0.15
Nodes (14): AnimatedLogo, .body, HomeHeroBackground, .body, HomeView, .actionGrid, .averageText, .body (+6 more)

### Community 132 - "PlayerStatsSheetController"
Cohesion: 0.21
Nodes (4): PlayerStatsSheetController, PlayerStatsSheetLock, PopGestureLock, Controller

### Community 133 - "SeatDraft"
Cohesion: 0.11
Nodes (10): BotChoice, .isCustom, ResolvedBot, .isCustom, GamePreset, SeatDraft, .ghostSeat, BotPickerTarget (+2 more)

### Community 134 - "LaunchView"
Cohesion: 0.09
Nodes (12): .body, LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView (+4 more)

### Community 135 - "HistoryRowPlace"
Cohesion: 0.09
Nodes (14): ResultDetailCard, HistoryCardStyle, HistoryGroupRowStyle, HistoryHeroStyle, HistoryRowPlace, .isFirst, .isLast, .shape (+6 more)

### Community 136 - "ContentState"
Cohesion: 0.14
Nodes (11): ActivityKit, MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished (+3 more)

### Community 137 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 138 - "MatchSavedSplash"
Cohesion: 0.12
Nodes (10): CameraHit, MatchSavedSplash, .backdrop, .badge, .body, .meshPoints, .correctionCover, .dartEditCover (+2 more)

### Community 139 - "VisitDetailView"
Cohesion: 0.16
Nodes (9): VisitDetailView, .body, .header, .index, .player, .round, VisitLogPreview, VisitScore (+1 more)

### Community 140 - "CompareRow"
Cohesion: 0.17
Nodes (14): Avatar, .body, .winnerMark, .hero, CompareRow, .id, .leader, .split (+6 more)

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.23
Nodes (7): HeatmapView, .body, PlayTimeActivityCalendar, .body, .monthBars, MonthGroup, .visibleHint

### Community 142 - "GameConfig"
Cohesion: 0.07
Nodes (15): GameConfig, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs, .shownSets (+7 more)

### Community 143 - "CodingKeys"
Cohesion: 0.20
Nodes (10): CodingKeys, email, first, id, last, matchCompletion, photo, profileRevision (+2 more)

### Community 144 - "BotLevel"
Cohesion: 0.10
Nodes (20): BotLevel, .averageHigh, .averageLow, .averageText, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText (+12 more)

### Community 145 - "RootView"
Cohesion: 0.14
Nodes (10): EnvironmentValues, MainTabView, RootView, .content, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate (+2 more)

### Community 146 - "String"
Cohesion: 0.10
Nodes (16): VoiceScoreCommand, bust, darts, total, VoiceScoreParser, Response, OnlineHistoryRecord, Person (+8 more)

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "PreviewSupport"
Cohesion: 0.22
Nodes (6): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining

### Community 149 - "Theme.swift"
Cohesion: 0.21
Nodes (6): DartboardArt, .body, StatTile, .body, Surface, View

### Community 150 - ".tasks"
Cohesion: 0.21
Nodes (6): DailyChallengeSheet, .body, .dailyToolbarButton, TrainingDaily, TrainingDailyTask, .id

### Community 151 - "SwiftUI"
Cohesion: 0.10
Nodes (14): AVFoundation, Combine, Notification.Name, FirebaseCore, FirebaseMessaging, Foundation, ImageIO, LocalAuthentication (+6 more)

### Community 152 - "CodingKeys"
Cohesion: 0.18
Nodes (10): CodingKeys, doubleIn, format, handicaps, legsToWin, mode, options, outRule (+2 more)

### Community 155 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 156 - "JSONDocument"
Cohesion: 0.10
Nodes (9): DartiqoPersonHit, JSONDocument, .readableContentTypes, SettingsView, .accountValue, .appearanceTitle, .calibrationValue, .graceTitle (+1 more)

### Community 157 - "Match"
Cohesion: 0.25
Nodes (3): Match, .currentDarts, .liveProjection

### Community 158 - "HomeHero"
Cohesion: 0.21
Nodes (10): CountingNumber, .animatableData, .body, HomeDots, .body, HomeHero, .body, .statsPanel (+2 more)

### Community 159 - "QuickPlaySheet"
Cohesion: 0.36
Nodes (4): QuickPlayOption, QuickPlaySheet, .body, .options

### Community 160 - "Color"
Cohesion: 0.23
Nodes (8): DartChip, .body, .tint, scoreBandColor(), VisitRowView, .body, .scoreColor, .tag

### Community 161 - "ProfileBadge"
Cohesion: 0.18
Nodes (13): .portrait, FriendFace, .body, .tint, ProfileBadge, .body, .initials, ProfileBadgeRays (+5 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 165 - "BiometryKind"
Cohesion: 0.25
Nodes (8): BiometryKind, .current, deviceCode, faceID, opticID, .symbol, touchID, .unlockTitle

### Community 166 - "StreakSheet"
Cohesion: 0.16
Nodes (12): .dateText, .streakToolbarButton, StreakDay, .id, StreakSheet, .body, .days, .hero (+4 more)

### Community 167 - "TouchDownCatcher"
Cohesion: 0.24
Nodes (3): .body, TouchDownCatcher, .label

### Community 169 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

### Community 170 - "Phase"
Cohesion: 0.50
Nodes (4): Phase, dragged, held, pressing

### Community 171 - "LogoutConfirmation"
Cohesion: 0.23
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 173 - "OnlineMatch"
Cohesion: 0.07
Nodes (23): APIError, badServer, .errorDescription, network, server, unauthorized, DartiqoAPI, ProfilePhotoUpdate (+15 more)

### Community 174 - ".chart"
Cohesion: 0.13
Nodes (11): PrimaryButton, .signedOut, TrainingChartsView, .body, .points, TrainingDayPoint, .id, TrainingPlanView (+3 more)

### Community 176 - "StoredData"
Cohesion: 0.10
Nodes (10): .activeMatch, .activeTrainingSession, .currentTrainingPlan, .favoriteTrainingIDs, .housemates, .lastSetup, .matches, .profile (+2 more)

### Community 177 - "CodingKeys"
Cohesion: 0.18
Nodes (11): CodingKeys, activeMatchId, career, finance, nextTournament, pendingDecision, player, rankings (+3 more)

### Community 178 - "Kind"
Cohesion: 0.67
Nodes (3): Kind, open, visit

### Community 179 - "RivalSummary"
Cohesion: 0.40
Nodes (4): ProfileHeadToHeadCard, .body, .total, RivalSummary

### Community 184 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 185 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 187 - "CodingKeys"
Cohesion: 0.13
Nodes (14): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds (+6 more)

### Community 191 - "ProfileView.swift"
Cohesion: 0.10
Nodes (15): ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile, ProfileHeroBackground, .body, .glow (+7 more)

### Community 192 - "ProfileFriendsCard"
Cohesion: 0.33
Nodes (4): .yearMonthTotals, ProfileFriendsCard, .body, .empty

### Community 193 - "RivalRow"
Cohesion: 0.15
Nodes (13): H2HOutcome, draw, .id, loss, .short, .title, win, RivalRow (+5 more)

### Community 197 - "BotPortrait"
Cohesion: 0.29
Nodes (5): .hero, BotPortrait, .body, .corner, .info

### Community 198 - "Mode"
Cohesion: 0.29
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

### Community 200 - "VoiceListenError"
Cohesion: 0.40
Nodes (5): VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable, recordFailed

### Community 202 - "AppSection"
Cohesion: 0.40
Nodes (5): AppSection, games, home, play, training

### Community 204 - "Status"
Cohesion: 0.33
Nodes (6): Status, denied, idle, ready, requesting, unavailable

### Community 207 - "GameOutcome"
Cohesion: 0.09
Nodes (25): GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill, practice (+17 more)

### Community 213 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

## Knowledge Gaps
- **1080 isolated node(s):** `all`, `wins`, `losses`, `.id`, `.symbol` (+1075 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1467 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **20 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `.save`, `MatchView`, `AppStore`, `Dart`, `SegmentRoseChart`, `TrainingModels.swift`, `SetupView`, `CareerStore`, `NormPoint`, `GhostOffer`, `TrainingRun`, `FriendLink`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `Decodable`, `BotPlayingStyle`, `Bool`, `BoardCalibrationTests`, `VisitLog`, `View`, `CareerOverviewView.swift`, `DartiqoAccount`, `MatchDetailView`, `BoardTrack`, `TrainingSession`, `CareerMoneyView`, `CareerMatchResult`, `SetupView.swift`, `.caption`, `String`, `TrainingHomeView`, `TrainingKind`, `TrainingLevel`, `StatsView.swift`, `LegCeremonyView`, `.make`, `Visit`, `.award`, `SetupDraft`, `HeadToHeadStandingView`, `OnlineMatchLink`, `CareerText`, `Int`, `Checkout`, `CareerPlayerDetail`, `CommentaryCue`, `RivalRow`, `HistoryView`, `BotProfile`, `TrainingGoal`, `VoiceScoreListener`, `OnlineSession`, `TrainingCategory`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `PlayTime`, `CareerTournamentDetail`, `BoardCalibration`, `GhostKind`, `DoubleInsight`, `PushRegistrar`, `.body`, `TrainingDefinition`, `CoinTossView`, `CelebrationFillGIF`, `CheckoutStats`, `Int`, `ClassicTrainingSetupView`, `CommentaryTakeRecorder`, `.data`, `CareerAvatar`, `HeadToHeadPregameView`, `MatchScoreBanner`, `Profile`, `OnlineRules`, `.dismiss`, `GhostKind`, `ContributionGrid`, `BullOffView`, `Opening`, `OnlineRoomView`, `BoardLens`, `.shouldPlay`, `LiveMatchState`, `MatchCompletionLedger`, `TrainingXPBreakdown`, `MatchLiveActivity`, `View`, `Commentator`, `OptionSwitcher`, `MatchLiveActivityWidget.swift`, `MatchTabAccessory`, `RivalKey`, `DateRangeSheet`, `FriendRecordView`, `MatchScoreline`, `.body`, `AvatarPicker`, `.feedback`, `Int`, `.progressThrowCard`, `LoginView.swift`, `CodingKeys`, `CaseIterable`, `AppIconPicker`, `MakersNoteView.swift`, `HistoryResultFilter`, `MatchLiveActivityViews.swift`, `ButtonStyle`, `GameError`, `ProfileView.swift`, `Probe`, `SettingsView.swift`, `CommentaryLibrary`, `GameMode`, `.custom`, `.tapHaptic`, `SeatDraft`, `HistoryRowPlace`, `ContentState`, `VisitDetailView`, `CompareRow`, `PlayTimeActivityCalendar`, `GameConfig`, `CodingKeys`, `BotLevel`, `PlayTimeLabel`, `Theme.swift`, `.tasks`, `CodingKeys`, `Kind`, `JSONDocument`, `HomeHero`, `QuickPlaySheet`, `Color`, `ProfileBadge`, `StatsPeriod`, `HistoryModeFilter`, `BiometryKind`, `StreakSheet`, `CommentaryCueTests`, `Kind`, `OnlineMatch`, `.chart`, `StoredData`, `CodingKeys`, `RivalSummary`, `CheckoutStatsView`, `CodingKeys`, `ProfileView.swift`, `ProfileFriendsCard`, `RivalRow`, `HomeActivityCard`, `Mode`, `VoiceListenError`, `GameOutcome`, `MatchScoreboard`, `MatchClock`?**
  _High betweenness centrality (0.521) - this node is a cross-community bridge._
- **Are the 114 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 114 INFERRED edges - model-reasoned connections that need verification._
- **What connects `all`, `wins`, `losses` to the rest of the system?**
  _1080 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `.save` be split into smaller, more focused modules?**
  _Cohesion score 0.09841269841269841 - nodes in this community are weakly interconnected._
- **Why does `Dart` connect `Dart` to `MatchView`, `GameMode`, `SegmentRoseChart`, `TrainingModels.swift`, `NormPoint`, `GhostOffer`, `Double`, `TrainingRun`, `MatchSavedSplash`, `ManualScorePad`, `GameConfig`, `DartWatch`, `Decodable`, `BotPlayingStyle`, `String`, `BoardCalibrationTests`, `TrainingPlayView`, `Bool`, `VisitLog`, `View`, `.isBust`, `TrainingSession`, `Foundation`, `Match`, `Color`, `TrainingHomeView`, `TrainingLevel`, `StatsView.swift`, `Visit`, `.award`, `OnlineMatch`, `OnlineMatchLink`, `Int`, `Checkout`, `Kind`, `BotProfile`, `HeadToHead`, `VisitDetailView`, `.match`, `PlayerStatsView`, `BoardCalibration`, `PlayTimeActivityCalendar`, `.aim`, `Int`, `HeadToHeadPregameView`, `DartSample`, `OnlineRules`, `BullOffView`, `LiveMatchState`, `ScoringSetup`, `View`, `RivalKey`, `.progressThrowCard`, `CaseIterable`, `ZoomableDartboard`?**
  _High betweenness centrality (0.149) - this node is a cross-community bridge._
- **Are the 23 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 23 INFERRED edges - model-reasoned connections that need verification._
- **Should `MatchView` be split into smaller, more focused modules?**
  _Cohesion score 0.04608893216488153 - nodes in this community are weakly interconnected._