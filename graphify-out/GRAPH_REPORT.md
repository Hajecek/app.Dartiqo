# Graph Report - home-screen-profile-redesign-87c5d7  (2026-12-02)

## Corpus Check
- 192 files · ~268,885 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 12 file(s) not represented in the graph (top: .plist 6, (none) 1, .entitlements 1)

## Summary
- 5739 nodes · 17362 edges · 208 communities (181 shown, 27 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1678 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `b8d559a6`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- TrainingCenterView
- MatchView
- AppStore
- Dart
- SegmentRoseChart
- Identifiable
- SetupView
- CareerStore
- NormPoint
- GhostOffer
- Double
- TrainingRun
- FriendLink
- ManualScorePad
- DartWatch
- ScoringSurface
- Int
- BotPlayingStyle
- Bool
- BoardCalibrationTests
- VisitLog
- View
- CareerOverviewView.swift
- DartiqoAccount
- MatchDetailView
- BoardTrack
- TrainingPlayView
- CareerMoneyView
- Foundation
- CameraSession
- CareerMatchResult
- SetupView.swift
- View
- String
- TrainingHomeView
- TrainingKind
- Aim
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
- BotChoice
- CommentaryCue
- RivalRow
- HistoryView
- BotProfile
- TrainingGoal
- VoiceScoreListener
- OnlineSession
- BoardDetector
- Theme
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
- Decodable
- Dartiqo
- DecidingLegStarterView
- CelebrationFillGIF
- CheckoutStats
- Int
- ClassicTrainingSetupView
- CommentaryTakeRecorder
- .data
- Coordinator
- HeadToHeadPregameView
- MatchScoreBanner
- Profile
- DartSample
- OnlineRules
- FriendEditView
- GhostKind
- ContributionGrid
- BullOffView
- Opening
- OnlineRoomView
- .adoptLocalServer
- .shouldPlay
- LiveMatchState
- ScoringSetup
- MatchCompletionLedger
- TrainingXPBreakdown
- MatchLiveActivity
- DirectoryPerson
- Commentator
- ThrowRow
- MatchLiveActivityWidget.swift
- MatchTabAccessory
- RivalKey
- DateRangeSheet
- MatchUpload
- FriendRecordView
- Avatar
- .body
- AvatarPicker
- .feedback
- Int
- ProfileZoomPlacement
- LoginView.swift
- CodingKeys
- AverageScope
- AppIconPicker
- MakersNoteView.swift
- HistoryResultFilter
- MatchLiveActivityViews.swift
- HomeView.swift
- ScoreEntryError
- ProfileSummary
- InactivityLockTests
- TrainingSetupView
- Probe
- ZoomableDartboard
- SettingsView.swift
- CommentaryLibrary
- GameMode
- .custom
- LobbyCard
- PlayerStatsSheetController
- Bool
- LaunchView
- HistoryRowPlace
- ContentState
- .reading
- OnlineHistoryRecord
- VisitDetailView
- CompareRow
- PlayTimeActivityCalendar
- GameConfig
- CodingKeys
- BotLevel
- RootView
- VoiceScoreParser
- PlayTimeLabel
- PreviewSupport
- Theme.swift
- .tasks
- SwiftUI
- FriendPickerSheet
- TouchDownControl
- Match
- Kind
- SwiftUI
- TrainingInfoSheet
- HomeHero
- QuickPlaySheet
- Color
- ProfileBadge
- XCTestCase
- StatsPeriod
- HistoryModeFilter
- ButtonStyle
- StreakSheet
- TapOrHoldOverlay
- CommentaryCue
- OnlineJoinView
- Phase
- LogoutConfirmation
- BotStatistics
- Equatable
- .chart
- BlockLabelStyle
- MatchDetailPage
- CodingKeys
- .player
- RivalSummary
- SettingsView
- Level
- MatchSettingsSheet
- .parse
- ProfileView
- MatchLiveActivityWidget
- GhostCategory
- CodingKeys
- MatchDisplay
- ProfileCardButtonStyle
- ProfileDotPulse
- ProfileView.swift
- ProfileFriendsCard
- OnlineMatchDecodeTests
- TrainingClipPlayer
- CaseIterable
- Phase
- BotPortrait
- Mode
- Setting
- .aim
- MatchOptions.swift
- VoiceScoreCommand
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
- `.body` --calls--> `MatchView`  [INFERRED]
  Dartiqo/Features/Online/OnlineRoomView.swift → Dartiqo/Features/Match/MatchView.swift
- `Scene` --references--> `Double`  [EXTRACTED]
  DartiqoTests/BoardCalibrationTests.swift → Dartiqo/Core/Board/BoardCalibration.swift
- `CompactScore` --references--> `String`  [EXTRACTED]
  DartiqoLiveActivity/MatchLiveActivityWidget.swift → Dartiqo/Features/Career/CareerTournamentView.swift
- `.checkoutRemaining` --references--> `TrainingProjection`  [INFERRED]
  Dartiqo/Features/Training/TrainingPlayView.swift → Dartiqo/Core/Training/TrainingModels.swift
- `MatchActivityAttributes` --references--> `String`  [EXTRACTED]
  DartiqoLiveActivity/MatchLiveActivityViews.swift → Dartiqo/Features/Career/CareerTournamentView.swift

## Import Cycles
- None detected.

## Communities (208 total, 27 thin omitted)

### Community 0 - "TrainingCenterView"
Cohesion: 0.14
Nodes (13): TrainingLaunch, .id, TrainingSuggestion, .id, TrainingSuggestions, TrainingSetupDestination, .body, TrainingCenterView (+5 more)

### Community 1 - "MatchView"
Cohesion: 0.04
Nodes (31): Transaction, .id, CameraHit, MatchView, .appIsActive, .body, .botTaskKey, .ceremonyChromeGap (+23 more)

### Community 2 - "AppStore"
Cohesion: 0.05
Nodes (35): .body, AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .commentator, .currentTrainingPlan (+27 more)

### Community 3 - "Dart"
Cohesion: 0.05
Nodes (13): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .score, .targets (+5 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (25): triples, singles, Path, .body, BoardFace, BoardInteractionModifier, TouchDartboard, .body (+17 more)

### Community 5 - "Identifiable"
Cohesion: 0.05
Nodes (51): H2HFormPoint, TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingPlans (+43 more)

### Community 6 - "SetupView"
Cohesion: 0.05
Nodes (48): OptionSwitcher, .body, .chips, SetupView, .advanceHint, .advanceSymbol, .advanceTitle, .canAdvance (+40 more)

### Community 7 - "CareerStore"
Cohesion: 0.05
Nodes (32): CareerMetric, .body, CareerProfileView, .body, .cost, .equipmentSection, .rivalsSection, .trophies (+24 more)

### Community 8 - "NormPoint"
Cohesion: 0.05
Nodes (28): CalibrationPoints, NormPoint, .isUsable, LumaWindow, VisionFrame, .bufferAspect, .cropsSides, .previewAspect (+20 more)

### Community 9 - "GhostOffer"
Cohesion: 0.08
Nodes (26): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+18 more)

### Community 10 - "Double"
Cohesion: 0.22
Nodes (7): BoardRefiner, Crossing, Result, Run, .mid, .thickness, Sampler

### Community 11 - "TrainingRun"
Cohesion: 0.17
Nodes (15): idealScoringDart(), TrainingAssignment, TrainingFeedback, advance, bust, checkout, halved, hit (+7 more)

### Community 12 - "FriendLink"
Cohesion: 0.08
Nodes (24): Eyebrow, .body, FriendActionButton, .body, FriendCopy, FriendDirectory, .ready, FriendInboxView (+16 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (41): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .body (+33 more)

### Community 14 - "DartWatch"
Cohesion: 0.08
Nodes (10): BoardGrid, DartAxis, Pose, DartBlobs, Tip, DartWatch, .isHoldingDart, .isIdle (+2 more)

### Community 15 - "ScoringSurface"
Cohesion: 0.20
Nodes (9): ScoringSurface, board, camera, grid, .icon, .id, .title, total (+1 more)

### Community 16 - "Int"
Cohesion: 0.07
Nodes (34): Equipment, .id, CareerHistory, Rival, .id, CareerPlayerDetail, Attributes, Real (+26 more)

### Community 17 - "BotPlayingStyle"
Cohesion: 0.06
Nodes (20): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+12 more)

### Community 18 - "Bool"
Cohesion: 0.08
Nodes (8): VoiceScoreMode, darts, .id, .title, total, .dartEditCover, TurnSnapshot, .dartTitle

### Community 19 - "BoardCalibrationTests"
Cohesion: 0.08
Nodes (9): BoardMapper, .isReady, BoardLabels, BoardVision, BoardGeometry, .body, BoardCalibrationTests, Scene (+1 more)

### Community 20 - "VisitLog"
Cohesion: 0.14
Nodes (13): LegSheet, .id, ThrowLine, Kind, open, visit, VisitLog, .body (+5 more)

### Community 21 - "View"
Cohesion: 0.13
Nodes (16): HistoryDetailHeader, .body, HistorySection, .body, HistoryStatCell, .body, HistoryTabs, .body (+8 more)

### Community 22 - "CareerOverviewView.swift"
Cohesion: 0.07
Nodes (35): NewsResponse, CareerNewsItem, CareerDateBadge, .body, CareerDateSheet, .body, CareerMeter, .body (+27 more)

### Community 23 - "DartiqoAccount"
Cohesion: 0.08
Nodes (8): DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, TokenStore, MatchSync, .signedOut

### Community 24 - "MatchDetailView"
Cohesion: 0.13
Nodes (14): PrimaryButton, BarItem, .id, BarList, .body, czech(), MatchDetailView, .body (+6 more)

### Community 25 - "BoardTrack"
Cohesion: 0.12
Nodes (17): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+9 more)

### Community 26 - "TrainingPlayView"
Cohesion: 0.05
Nodes (28): TrainingEngine, TrainingAction, dart, ready, TrainingConfig, TrainingResult, TrainingSession, ScoringTotal (+20 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (31): Charts, CareerFinance, PrizeMoney, Sponsor, CareerMoneyView, .body, Flow, .id (+23 more)

### Community 28 - "Foundation"
Cohesion: 0.11
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "CameraSession"
Cohesion: 0.07
Nodes (15): .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer, CameraSession, .maxZoom, Status (+7 more)

### Community 30 - "CareerMatchResult"
Cohesion: 0.07
Nodes (21): sets, ForecastResponse, CareerForecast, CareerMatchView, .body, CareerMatchResult, .background, .body (+13 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.08
Nodes (31): ClosedRange, BullPins, .animatableData, .body, Pin, ChoiceCard, ChoicePill, .body (+23 more)

### Community 32 - "View"
Cohesion: 0.06
Nodes (26): .expanded, AppFont, .score, .header, .missing, .card, BoardStats, .total (+18 more)

### Community 33 - "String"
Cohesion: 0.06
Nodes (30): CareerAPI, AchievementsResponse, Empty, Failure, ListResponse, CareerAPIError, .errorDescription, CareerDraft (+22 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.11
Nodes (18): TrainingHomeView, .body, .canAdvance, .games, .gameStep, .hasRulesStep, .headline, .isLastStep (+10 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Aim"
Cohesion: 0.10
Nodes (25): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), resolvedLevel(), TrainingDeals, Aim, anyDouble (+17 more)

### Community 37 - "StatsView.swift"
Cohesion: 0.09
Nodes (30): BoardLens, fields, heat, .id, impacts, .symbol, .title, BoardLensPicker (+22 more)

### Community 38 - "LegCeremonyView"
Cohesion: 0.07
Nodes (31): CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body (+23 more)

### Community 39 - ".make"
Cohesion: 0.24
Nodes (5): PlayerLevel, .growthLabel, .level, .levelProgress, PlayerLevelTests

### Community 40 - "Visit"
Cohesion: 0.10
Nodes (21): .inputDescription, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentPlayer, .currentState (+13 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "SetupDraft"
Cohesion: 0.12
Nodes (16): ResolvedBot, .isCustom, GamePreset, SetupDraft, .includesMe, .canAddSeat, .canContinue, .coinTossPlayers (+8 more)

### Community 43 - ".makePacket"
Cohesion: 0.13
Nodes (11): CoreImage, CoreVideo, ChromaPlane, FrameSnapshot, LumaGrid, VisionMode, calibrate, score (+3 more)

### Community 44 - "HeadToHeadStandingView"
Cohesion: 0.07
Nodes (24): HeadToHeadStandingView, .body, .cardFill, .debutMark, .debutNote, .header, .headerStroke, .isAhead (+16 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.06
Nodes (29): .activeMatch, .botIsThrowing, .holdingBotVisit, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID (+21 more)

### Community 46 - "CareerText"
Cohesion: 0.09
Nodes (17): CalendarResponse, CareerText, CareerCalendarItem, .isMine, .month, CareerCalendarView, .body, .emptyText (+9 more)

### Community 47 - "Int"
Cohesion: 0.17
Nodes (6): Match, .summary, .playConfig, .rulesSummary, .scorePadNumbers, .config

### Community 48 - "Checkout"
Cohesion: 0.17
Nodes (8): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, straight

### Community 49 - "BotChoice"
Cohesion: 0.14
Nodes (7): BotChoice, .isCustom, BotPickerTarget, FriendPickerTarget, .handicapCardSection, .openSeatTile, .rosterStep

### Community 50 - "CommentaryCue"
Cohesion: 0.08
Nodes (21): ClipFilter, all, .id, missing, ready, .symbol, .title, CommentaryLibraryView (+13 more)

### Community 51 - "RivalRow"
Cohesion: 0.09
Nodes (28): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .rivals (+20 more)

### Community 52 - "HistoryView"
Cohesion: 0.08
Nodes (23): CompareTable, czechCount(), HistoryDeleteTarget, .id, match, training, HistoryMonth, HistoryPressStyle (+15 more)

### Community 54 - "TrainingGoal"
Cohesion: 0.16
Nodes (4): TrainingCoach, TrainingRecommendation, .id, TrainingRNG

### Community 55 - "VoiceScoreListener"
Cohesion: 0.10
Nodes (3): RecorderFinishProxy, VoiceScoreListener, .isListening

### Community 56 - "OnlineSession"
Cohesion: 0.05
Nodes (31): DartiqoAPI, OnlineBoard, OnlineFailure, .errorDescription, OnlineInvite, .summary, OnlineLobby, OnlineLobbySettings (+23 more)

### Community 57 - "BoardDetector"
Cohesion: 0.08
Nodes (18): BoardFrameAnalyzer, Double, Homography, LinearSolve, BoardDetection, .score, BoardDetector, Number (+10 more)

### Community 58 - "Theme"
Cohesion: 0.11
Nodes (16): .body, Theme, .body, .body, .body, SetupStep, game, opening (+8 more)

### Community 59 - "HeadToHead"
Cohesion: 0.09
Nodes (22): H2HOutcome, draw, .id, loss, .short, .title, win, H2HSide (+14 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.13
Nodes (13): BotPickerSheet, .adaptiveGuide, .averageText, .checkoutText, .confirmedChoice, .customDials, .heroSubtitle, .heroTitle (+5 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.12
Nodes (13): .body, .actions, .confirmBar, .dismissDrag, ProfileZoom, .fullRect, Source, card (+5 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.13
Nodes (12): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+4 more)

### Community 63 - "PlayTime"
Cohesion: 0.15
Nodes (18): PlayTime, .activeDays, .busiestDay, .perActiveDay, .perMatch, .total, PlayTimeCard, .body (+10 more)

### Community 64 - "CareerTournamentDetail"
Cohesion: 0.12
Nodes (12): CareerTournamentDetail, Qualification, Reference, CareerAvatar, .body, .hue, .initials, Array (+4 more)

### Community 65 - "BoardCalibration"
Cohesion: 0.07
Nodes (19): BoardAnchors, .outers, BoardCalibration, .anchors, .cameraSpace, .draft, .isCalibrated, .isCameraMapped (+11 more)

### Community 66 - "GhostKind"
Cohesion: 0.12
Nodes (16): GhostKind, beatPB, best, .catalog, .category, .detail, .id, last (+8 more)

### Community 67 - "DoubleInsight"
Cohesion: 0.09
Nodes (18): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+10 more)

### Community 70 - "Decodable"
Cohesion: 0.10
Nodes (45): AbilityPreview, MatchResponse, StateResponse, CareerCreated, Outcome, .isWin, CareerMatch, .finished (+37 more)

### Community 71 - "Dartiqo"
Cohesion: 0.16
Nodes (4): Dartiqo, DartiqoTests, Testing, XCTest

### Community 72 - "DecidingLegStarterView"
Cohesion: 0.11
Nodes (15): DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick, random (+7 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.17
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebrationOverlay, .body, ImageIO

### Community 74 - "CheckoutStats"
Cohesion: 0.08
Nodes (21): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+13 more)

### Community 75 - "Int"
Cohesion: 0.09
Nodes (5): BoardDetailSelection, .id, MatchColors, .matchCovers, .progressSheet

### Community 76 - "ClassicTrainingSetupView"
Cohesion: 0.19
Nodes (9): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, TrainingSettingCard, .body, TrainingStartBar (+1 more)

### Community 79 - "Coordinator"
Cohesion: 0.18
Nodes (4): ContactPicker, Coordinator, Draft, ImportedContact

### Community 80 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 81 - "MatchScoreBanner"
Cohesion: 0.43
Nodes (5): .detailHero, MatchScoreBanner, .body, .tint, outcome()

### Community 83 - "DartSample"
Cohesion: 0.11
Nodes (8): CoreGraphics, DartLearning, DartSample, .cameraAccuracy, CalibrationDemo, Frame, .isOn, simd

### Community 84 - "OnlineRules"
Cohesion: 0.13
Nodes (16): ClockStyle, any, .id, .title, .rules, .playRules, .playRules, OnlineRuleChip (+8 more)

### Community 85 - "FriendEditView"
Cohesion: 0.10
Nodes (17): Contacts, ContactsUI, FriendCreateView, .body, .canSave, Field, email, name (+9 more)

### Community 86 - "GhostKind"
Cohesion: 0.10
Nodes (15): GhostInfoSheet, .body, .intro, GhostPickerSheet, .body, .canConfirm, .catalogOffers, .confirmBar (+7 more)

### Community 87 - "ContributionGrid"
Cohesion: 0.15
Nodes (12): MatchPoint, Components, ContributionCell, .id, ContributionGrid, ContributionWeek, Day, .id (+4 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "Opening"
Cohesion: 0.15
Nodes (11): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+3 more)

### Community 90 - "OnlineRoomView"
Cohesion: 0.10
Nodes (10): LobbyPanel, OnlineLiveMatch, .body, OnlineRoomView, .body, .leaveAction, .leaveTitle, .lobbyChrome (+2 more)

### Community 91 - ".adoptLocalServer"
Cohesion: 0.22
Nodes (3): ServerConfig, LocalServerDiscovery, .parts

### Community 93 - "LiveMatchState"
Cohesion: 0.18
Nodes (6): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, LiveMatchStateTests

### Community 95 - "MatchCompletionLedger"
Cohesion: 0.15
Nodes (10): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+2 more)

### Community 96 - "TrainingXPBreakdown"
Cohesion: 0.16
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 98 - "DirectoryPerson"
Cohesion: 0.22
Nodes (6): DirectoryPerson, .fullName, FriendFindView, .body, .localHits, .ready

### Community 99 - "Commentator"
Cohesion: 0.11
Nodes (17): Commentator, custom, .id, system, .title, .body, CommentaryCopy, CommentaryStudioLink (+9 more)

### Community 100 - "ThrowRow"
Cohesion: 0.18
Nodes (14): czechWord(), DartTile, .body, .tileFill, ThrowRow, .body, .darts, .isOpen (+6 more)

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

### Community 105 - "MatchUpload"
Cohesion: 0.38
Nodes (9): MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap, PlayerLine (+1 more)

### Community 106 - "FriendRecordView"
Cohesion: 0.10
Nodes (16): FriendBanner, .body, FriendCardModifier, .radius, FriendPersonRow, .body, FriendRecordView, .body (+8 more)

### Community 107 - "Avatar"
Cohesion: 0.20
Nodes (11): Avatar, .header, .body, .body, .body, .playerStrip, MatchScoreline, .body (+3 more)

### Community 109 - "AvatarPicker"
Cohesion: 0.08
Nodes (21): AvatarArtwork, AvatarFace, .body, AvatarMorph, .animatableData, .body, AvatarOption, Kind (+13 more)

### Community 110 - ".feedback"
Cohesion: 0.10
Nodes (18): CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micButton, .micCaption, .owner (+10 more)

### Community 111 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 112 - "ProfileZoomPlacement"
Cohesion: 0.23
Nodes (5): ProfileZoomCard, .body, ProfileZoomClip, ProfileZoomPlacement, .animatableData

### Community 113 - "LoginView.swift"
Cohesion: 0.08
Nodes (22): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+14 more)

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

### Community 118 - "HistoryResultFilter"
Cohesion: 0.14
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 119 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 120 - "HomeView.swift"
Cohesion: 0.14
Nodes (18): AnimatedLogo, .body, FeaturePreview, .body, HomeCell, .body, HomeRing, .body (+10 more)

### Community 121 - "ScoreEntryError"
Cohesion: 0.11
Nodes (18): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+10 more)

### Community 122 - "ProfileSummary"
Cohesion: 0.18
Nodes (13): TrainingAchievements, Milestone, .id, MilestonesView, .body, ProfileGroup, .body, .body (+5 more)

### Community 123 - "InactivityLockTests"
Cohesion: 0.21
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 124 - "TrainingSetupView"
Cohesion: 0.21
Nodes (5): TrainingSetupView, .body, .cricketDefaults, .ghost, .options

### Community 126 - "ZoomableDartboard"
Cohesion: 0.27
Nodes (6): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls, .stride

### Community 127 - "SettingsView.swift"
Cohesion: 0.05
Nodes (52): CalibrationPage, .body, .calibration, .mapped, .statusCard, CalibrationSettingsSection, .body, CommentatorPage (+44 more)

### Community 129 - "GameMode"
Cohesion: 0.09
Nodes (16): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+8 more)

### Community 131 - "LobbyCard"
Cohesion: 0.29
Nodes (6): HomeHeroBackground, .body, .actionGrid, .wideCards, LobbyCard, .body

### Community 132 - "PlayerStatsSheetController"
Cohesion: 0.19
Nodes (4): PlayerStatsSheetController, PlayerStatsSheetLock, PopGestureLock, Controller

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "HistoryRowPlace"
Cohesion: 0.15
Nodes (7): HistoryCardStyle, HistoryGroupRowStyle, HistoryHeroStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 136 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 137 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 138 - "OnlineHistoryRecord"
Cohesion: 0.23
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 139 - "VisitDetailView"
Cohesion: 0.23
Nodes (6): VisitDetailView, .body, .index, .player, .round, VisitLogPreview

### Community 140 - "CompareRow"
Cohesion: 0.30
Nodes (7): CompareRow, .id, .leader, .split, DuelCard, .body, .meta

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.21
Nodes (8): HeatmapView, .body, PlayTimeActivityCalendar, .body, .monthBars, MonthGroup, .visibleHint, .yearMonthTotals

### Community 142 - "GameConfig"
Cohesion: 0.10
Nodes (14): GameConfig, handicaps, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs (+6 more)

### Community 143 - "CodingKeys"
Cohesion: 0.08
Nodes (25): CodingKeys, doubleIn, format, legsToWin, mode, options, outRule, setsToWin (+17 more)

### Community 144 - "BotLevel"
Cohesion: 0.17
Nodes (12): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+4 more)

### Community 145 - "RootView"
Cohesion: 0.12
Nodes (14): EnvironmentValues, MainTabView, .body, RootView, .body, .content, .contentReady, .guestBound (+6 more)

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 149 - "Theme.swift"
Cohesion: 0.16
Nodes (8): DartboardArt, .body, EmptyCard, .body, StatTile, .body, Surface, View

### Community 150 - ".tasks"
Cohesion: 0.19
Nodes (10): DailyChallengeSheet, .body, .dailyToolbarButton, TrainingCategory, .tileColors, TrainingDaily, TrainingDailyTask, .id (+2 more)

### Community 151 - "SwiftUI"
Cohesion: 0.08
Nodes (15): ActivityKit, AVFoundation, Combine, BotThrowModel, Array, Notification.Name, TrainingColors, .resultXPBanner (+7 more)

### Community 152 - "FriendPickerSheet"
Cohesion: 0.35
Nodes (5): .asPicked, FriendPickerSheet, .body, .full, PickedFriend

### Community 154 - "Match"
Cohesion: 0.09
Nodes (7): Match, .dartLimitRounds, Match, .currentDarts, .liveProjection, ScoringRules, VisitOutcome

### Community 155 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 156 - "SwiftUI"
Cohesion: 0.06
Nodes (22): DartiqoApp, AppSection, games, home, play, training, DartiqoPersonHit, JSONDocument (+14 more)

### Community 157 - "TrainingInfoSheet"
Cohesion: 0.29
Nodes (10): AVKit, TrainingClipPage, TrainingDemoBeat, TrainingInfoSheet, .animationPage, .body, .lesson, .shown (+2 more)

### Community 158 - "HomeHero"
Cohesion: 0.21
Nodes (10): CountingNumber, .animatableData, .body, HomeDots, .body, HomeHero, .body, .statsPanel (+2 more)

### Community 159 - "QuickPlaySheet"
Cohesion: 0.23
Nodes (6): HomeActivityCard, .body, QuickPlayOption, QuickPlaySheet, .body, .options

### Community 160 - "Color"
Cohesion: 0.29
Nodes (7): DartChip, .body, .tint, scoreBandColor(), VisitRowView, .scoreColor, .tag

### Community 161 - "ProfileBadge"
Cohesion: 0.26
Nodes (9): ProfileBadge, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body, ProfilePhoto (+1 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 165 - "ButtonStyle"
Cohesion: 0.20
Nodes (4): HomePressStyle, HomeRowPressStyle, TrainingRowPressStyle, TrainingTilePressStyle

### Community 166 - "StreakSheet"
Cohesion: 0.17
Nodes (12): .dateText, .streakToolbarButton, StreakDay, .id, StreakSheet, .body, .days, .hero (+4 more)

### Community 168 - "CommentaryCue"
Cohesion: 0.08
Nodes (17): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+9 more)

### Community 169 - "OnlineJoinView"
Cohesion: 0.20
Nodes (5): OnlineJoinView, .body, .codeField, .complete, .joinBar

### Community 170 - "Phase"
Cohesion: 0.50
Nodes (4): Phase, dragged, held, pressing

### Community 171 - "LogoutConfirmation"
Cohesion: 0.25
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 173 - "Equatable"
Cohesion: 0.06
Nodes (37): MatchCompletionSnapshot, .decided, SeatDraft, .ghostSeat, AimTally, .id, .rate, TrainingPhase (+29 more)

### Community 174 - ".chart"
Cohesion: 0.23
Nodes (8): TrainingChartsView, .body, .points, TrainingDayPoint, .id, TrainingPlanView, .body, .form

### Community 176 - "MatchDetailPage"
Cohesion: 0.15
Nodes (12): HistoryOrder, .id, newest, oldest, .symbol, .title, MatchDetailPage, board (+4 more)

### Community 177 - "CodingKeys"
Cohesion: 0.18
Nodes (11): CodingKeys, activeMatchId, career, finance, nextTournament, pendingDecision, player, rankings (+3 more)

### Community 178 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 179 - "RivalSummary"
Cohesion: 0.40
Nodes (4): ProfileHeadToHeadCard, .body, .total, RivalSummary

### Community 180 - "SettingsView"
Cohesion: 0.20
Nodes (7): SettingsView, .accountValue, .appearanceTitle, .calibrationValue, .graceTitle, .lockGraceSelection, .profile

### Community 181 - "Level"
Cohesion: 0.20
Nodes (9): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .abilityCard (+1 more)

### Community 182 - "MatchSettingsSheet"
Cohesion: 0.27
Nodes (5): MatchSettingsSheet, .averageSection, .extraNumbersSection, .scope, .settingsSheet

### Community 184 - "ProfileView"
Cohesion: 0.28
Nodes (5): ProfileHero, .memberSince, ProfileRows, ProfileView, .body

### Community 185 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 186 - "GhostCategory"
Cohesion: 0.25
Nodes (8): GhostCategory, day, form, .id, match, record, smart, .title

### Community 187 - "CodingKeys"
Cohesion: 0.25
Nodes (8): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds

### Community 188 - "MatchDisplay"
Cohesion: 0.25
Nodes (7): MatchDisplay, .bestVisit, .dartCount, .first9, .lastVisit, .scope, .showsExtraNumbers

### Community 189 - "ProfileCardButtonStyle"
Cohesion: 0.25
Nodes (4): AvatarPressStyle, ProfileCardButtonStyle, .body, ProfileRowButtonStyle

### Community 191 - "ProfileView.swift"
Cohesion: 0.15
Nodes (16): FriendFace, .body, .tint, ProfileChrome, ProfileDotGrid, .body, ProfileDotTile, ProfileHeroBackground (+8 more)

### Community 192 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 194 - "TrainingClipPlayer"
Cohesion: 0.33
Nodes (4): TrainingClip, .body, TrainingClipPlayer, .body

### Community 195 - "CaseIterable"
Cohesion: 0.29
Nodes (6): Filter, all, .id, mine, played, upcoming

### Community 196 - "Phase"
Cohesion: 0.29
Nodes (7): Phase, askingPermission, idle, listening, preparing, recognizing, unavailable

### Community 197 - "BotPortrait"
Cohesion: 0.17
Nodes (8): .hero, .modeBar, .readingSummary, .roster, BotPortrait, .body, .corner, .info

### Community 198 - "Mode"
Cohesion: 0.29
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

### Community 200 - "Setting"
Cohesion: 0.29
Nodes (7): Setting, accuracy, checkoutHint, descent, level, rounds, target

### Community 202 - "MatchOptions.swift"
Cohesion: 0.33
Nodes (5): EntryStyle, darts, .id, .title, total

### Community 203 - "VoiceScoreCommand"
Cohesion: 0.33
Nodes (4): VoiceScoreCommand, bust, darts, total

### Community 207 - "GameOutcome"
Cohesion: 0.09
Nodes (24): GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill, practice (+16 more)

### Community 213 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

## Knowledge Gaps
- **1080 isolated node(s):** `.divider`, `.body`, `.tileColors`, `.id`, `.appIsActive` (+1075 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1462 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **27 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `TrainingCenterView`, `MatchView`, `AppStore`, `Dart`, `SegmentRoseChart`, `Identifiable`, `SetupView`, `CareerStore`, `NormPoint`, `GhostOffer`, `TrainingRun`, `FriendLink`, `ManualScorePad`, `DartWatch`, `ScoringSurface`, `Int`, `BotPlayingStyle`, `Bool`, `BoardCalibrationTests`, `VisitLog`, `View`, `CareerOverviewView.swift`, `DartiqoAccount`, `MatchDetailView`, `BoardTrack`, `TrainingPlayView`, `CareerMoneyView`, `CareerMatchResult`, `SetupView.swift`, `View`, `TrainingHomeView`, `TrainingKind`, `Aim`, `StatsView.swift`, `LegCeremonyView`, `.make`, `Visit`, `.award`, `SetupDraft`, `HeadToHeadStandingView`, `OnlineMatchLink`, `CareerText`, `Int`, `Checkout`, `BotChoice`, `CommentaryCue`, `RivalRow`, `HistoryView`, `BotProfile`, `TrainingGoal`, `VoiceScoreListener`, `OnlineSession`, `Theme`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `PlayTime`, `CareerTournamentDetail`, `BoardCalibration`, `GhostKind`, `DoubleInsight`, `PushRegistrar`, `Decodable`, `DecidingLegStarterView`, `CelebrationFillGIF`, `CheckoutStats`, `Int`, `ClassicTrainingSetupView`, `CommentaryTakeRecorder`, `.data`, `Coordinator`, `HeadToHeadPregameView`, `Profile`, `OnlineRules`, `GhostKind`, `ContributionGrid`, `BullOffView`, `Opening`, `OnlineRoomView`, `.adoptLocalServer`, `.shouldPlay`, `LiveMatchState`, `MatchCompletionLedger`, `TrainingXPBreakdown`, `MatchLiveActivity`, `DirectoryPerson`, `Commentator`, `ThrowRow`, `MatchLiveActivityWidget.swift`, `MatchTabAccessory`, `RivalKey`, `DateRangeSheet`, `MatchUpload`, `FriendRecordView`, `Avatar`, `.body`, `AvatarPicker`, `.feedback`, `Int`, `LoginView.swift`, `CodingKeys`, `AverageScope`, `AppIconPicker`, `MakersNoteView.swift`, `HistoryResultFilter`, `MatchLiveActivityViews.swift`, `HomeView.swift`, `ScoreEntryError`, `ProfileSummary`, `TrainingSetupView`, `Probe`, `SettingsView.swift`, `CommentaryLibrary`, `GameMode`, `LobbyCard`, `Bool`, `ContentState`, `OnlineHistoryRecord`, `VisitDetailView`, `CompareRow`, `PlayTimeActivityCalendar`, `GameConfig`, `CodingKeys`, `BotLevel`, `VoiceScoreParser`, `PlayTimeLabel`, `Theme.swift`, `.tasks`, `FriendPickerSheet`, `Kind`, `SwiftUI`, `TrainingInfoSheet`, `HomeHero`, `QuickPlaySheet`, `Color`, `ProfileBadge`, `StatsPeriod`, `HistoryModeFilter`, `StreakSheet`, `CommentaryCue`, `OnlineJoinView`, `Equatable`, `.chart`, `MatchDetailPage`, `CodingKeys`, `.player`, `RivalSummary`, `SettingsView`, `Level`, `.parse`, `ProfileView`, `GhostCategory`, `CodingKeys`, `ProfileView.swift`, `ProfileFriendsCard`, `TrainingClipPlayer`, `CaseIterable`, `Phase`, `BotPortrait`, `Mode`, `MatchOptions.swift`, `VoiceScoreCommand`, `GameOutcome`, `MatchScoreboard`, `MatchClock`?**
  _High betweenness centrality (0.540) - this node is a cross-community bridge._
- **Are the 114 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 114 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.divider`, `.body`, `.tileColors` to the rest of the system?**
  _1080 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `TrainingCenterView` be split into smaller, more focused modules?**
  _Cohesion score 0.13666666666666666 - nodes in this community are weakly interconnected._
- **Why does `Dart` connect `Dart` to `MatchView`, `GameMode`, `SegmentRoseChart`, `Identifiable`, `GhostOffer`, `OnlineHistoryRecord`, `TrainingRun`, `VisitDetailView`, `ManualScorePad`, `PlayTimeActivityCalendar`, `BotPlayingStyle`, `VoiceScoreParser`, `BoardCalibrationTests`, `Bool`, `VisitLog`, `View`, `MatchDetailView`, `Match`, `TrainingPlayView`, `Foundation`, `TrainingInfoSheet`, `View`, `String`, `Color`, `XCTestCase`, `Aim`, `StatsView.swift`, `Visit`, `.award`, `Equatable`, `OnlineMatchLink`, `Int`, `Checkout`, `BotProfile`, `.parse`, `OnlineSession`, `BoardDetector`, `HeadToHead`, `PlayerStatsView`, `BoardCalibration`, `OnlineMatchDecodeTests`, `Decodable`, `.aim`, `CheckoutStats`, `VoiceScoreCommand`, `Int`, `HeadToHeadPregameView`, `BullOffView`, `LiveMatchState`, `ScoringSetup`, `ThrowRow`, `RivalKey`, `TrainingSetupView`, `ZoomableDartboard`?**
  _High betweenness centrality (0.127) - this node is a cross-community bridge._
- **Are the 23 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 23 INFERRED edges - model-reasoned connections that need verification._
- **Should `MatchView` be split into smaller, more focused modules?**
  _Cohesion score 0.042502004811547714 - nodes in this community are weakly interconnected._