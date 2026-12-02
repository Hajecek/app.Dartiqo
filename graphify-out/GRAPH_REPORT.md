# Graph Report - home-screen-profile-redesign-87c5d7  (2026-12-02)

## Corpus Check
- 192 files · ~269,288 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 12 file(s) not represented in the graph (top: .plist 6, (none) 1, .entitlements 1)

## Summary
- 5737 nodes · 17359 edges · 200 communities (178 shown, 22 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1675 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `adb11bd9`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- TrainingCenterView
- Bool
- AppStore
- Dart
- SegmentRoseChart
- Equatable
- SetupView
- CareerStore
- NormPoint
- GhostOffer
- Double
- TrainingRun
- DirectoryPerson
- ManualScorePad
- DartWatch
- TrainingPlayView
- Identifiable
- BotPlayingStyle
- Match
- BoardCalibrationTests
- VisitLog
- CoinTossView
- CareerOverviewView.swift
- DartiqoAccount
- Int
- BoardTrack
- TrainingPlayView
- CareerMoneyView
- Foundation
- CameraSession
- CareerMatchResult
- SetupView.swift
- .caption
- .makePacket
- TrainingHomeView
- TrainingKind
- Aim
- SetupDraft
- LegCeremonyView
- .make
- Visit
- .award
- .progressThrowCard
- GameConfig
- HeadToHeadStandingView
- OnlineMatchLink
- CareerText
- SeatDraft
- Checkout
- CareerCreateView
- ClipFilter
- RivalRow
- HistoryView
- BotProfile
- TrainingGoal
- VoiceScoreListener
- OnlineRules
- BoardDetector
- StatsView.swift
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- View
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
- MatchView
- ClassicTrainingSetupView
- CommentaryTakeRecorder
- .data
- Coordinator
- HeadToHeadPregameView
- .ingest
- StoredData
- DartSample
- Avatar
- FriendEditView
- Bool
- ContributionGrid
- BullOffView
- Color
- OnlineRoomView
- BotChoice
- OptionSwitcher
- LiveMatchState
- ScoringSetup
- MatchCompletionLedger
- TrainingXPBreakdown
- MatchLiveActivity
- DirectoryPerson
- Commentator
- CareerRankingPage
- MatchLiveActivityWidget.swift
- MatchTabAccessory
- RivalKey
- DateRangeSheet
- TrainingCatalog
- ZoomableDartboard
- CommentaryLibraryView
- MatchUpload
- AvatarPicker
- .feedback
- Int
- ProfileZoomPlacement
- LoginView.swift
- CodingKeys
- AverageScope
- AppIconPicker
- MakersNoteView.swift
- CodingKeys
- MatchLiveActivityViews.swift
- Opening
- ScoreEntryError
- ProfileSummary
- InactivityLockTests
- TrainingSetupView
- String
- Coin3D
- SettingsView.swift
- CommentaryLibrary
- GameMode
- BotLevel
- .tapHaptic
- PopGestureLock
- CheckoutStatsView
- LaunchView
- HistoryRowPlace
- ContentState
- XCTestCase
- OnlineHistoryRecord
- .match
- .content
- PlayTimeActivityCalendar
- CodingKeys
- CodingKeys
- VisitDetailView
- PlayerStatsSheetController
- String
- PlayTimeLabel
- PreviewSupport
- Theme.swift
- .tasks
- SwiftUI
- FriendPickerSheet
- BoardLens
- Match
- Kind
- SwiftUI
- H2HOutcome
- HomeHero
- QuickPlaySheet
- Status
- HistoryModeFilter
- AvatarMorph
- StatsPeriod
- Kind
- ButtonStyle
- StreakSheet
- ShakeView
- CommentaryCue
- OnlineSession
- .aim
- LogoutConfirmation
- MatchScoreBanner
- Equatable
- .chart
- PlayerStatsView.swift
- MatchDetailPage
- CodingKeys
- .player
- RivalSummary
- .feedback
- Draft
- MatchSettingsSheet
- CalibrationDemo
- Setting
- MatchLiveActivityWidget
- BiometryKind
- CodingKeys
- OnlineMatchDecodeTests
- CareerMatchView
- BotStatistics
- ProfileView.swift
- ProfileFriendsCard
- PrimaryButton
- MatchSync.swift
- CaseIterable
- VisitScore
- GameOutcome
- MatchScoreboard
- README.md

## God Nodes (most connected - your core abstractions)
1. `Dart` - 324 edges
2. `AppStore` - 295 edges
3. `MatchView` - 232 edges
4. `SetupView` - 170 edges
5. `Theme` - 87 edges
6. `OutRule` - 80 edges
7. `StoredData` - 79 edges
8. `GameConfig` - 74 edges
9. `SetupDraft` - 72 edges
10. `TrainingPlayView` - 68 edges

## Surprising Connections (you probably didn't know these)
- `.hitOrMiss` --references--> `TrainingSession`  [INFERRED]
  Dartiqo/Features/Training/TrainingPlayView.swift → Dartiqo/Core/Training/TrainingModels.swift
- `Scene` --references--> `Double`  [EXTRACTED]
  DartiqoTests/BoardCalibrationTests.swift → Dartiqo/Core/Board/BoardCalibration.swift
- `CompactScore` --references--> `String`  [EXTRACTED]
  DartiqoLiveActivity/MatchLiveActivityWidget.swift → Dartiqo/Features/Career/CareerTournamentView.swift
- `MatchActivityAttributes` --references--> `String`  [EXTRACTED]
  DartiqoLiveActivity/MatchLiveActivityViews.swift → Dartiqo/Features/Career/CareerTournamentView.swift
- `MatchActivityAttributes.ContentState` --references--> `String`  [EXTRACTED]
  DartiqoLiveActivity/MatchLiveActivityViews.swift → Dartiqo/Features/Career/CareerTournamentView.swift

## Import Cycles
- None detected.

## Communities (200 total, 22 thin omitted)

### Community 0 - "TrainingCenterView"
Cohesion: 0.12
Nodes (15): TrainingLaunch, .id, TrainingSuggestion, .id, TrainingSuggestions, TrainingSetupDestination, .body, TrainingCenterView (+7 more)

### Community 1 - "Bool"
Cohesion: 0.12
Nodes (7): VoiceScoreMode, darts, .id, .title, total, TurnSnapshot, .dartTitle

### Community 2 - "AppStore"
Cohesion: 0.05
Nodes (27): AppStore, .boardCalibration, .boardMapper, .commentator, .friends, .learnedCorrections, .matchCompletion, .matchSyncKey (+19 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (12): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .score, .targets (+4 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (25): triples, singles, Path, .body, BoardFace, BoardInteractionModifier, TouchDartboard, .body (+17 more)

### Community 5 - "Equatable"
Cohesion: 0.10
Nodes (30): AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare, weak (+22 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (45): SetupStep, game, opening, rules, .title, SetupView, .advanceHint, .advanceSymbol (+37 more)

### Community 7 - "CareerStore"
Cohesion: 0.06
Nodes (29): CareerMetric, .body, CareerProfileView, .body, .cost, .equipmentSection, .rivalsSection, .trophies (+21 more)

### Community 8 - "NormPoint"
Cohesion: 0.06
Nodes (28): BoardAnchors, .outers, .anchors, CalibrationPoints, NormPoint, .isUsable, BoardVision, VisionFrame (+20 more)

### Community 9 - "GhostOffer"
Cohesion: 0.08
Nodes (18): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+10 more)

### Community 10 - "Double"
Cohesion: 0.10
Nodes (13): BoardRings, Double, Homography, LinearSolve, PlaneFit, BoardRefiner, Crossing, Result (+5 more)

### Community 11 - "TrainingRun"
Cohesion: 0.17
Nodes (16): idealScoringDart(), TrainingAssignment, TrainingFeedback, advance, bust, checkout, halved, hit (+8 more)

### Community 12 - "DirectoryPerson"
Cohesion: 0.05
Nodes (38): DirectoryPerson, .fullName, FriendActionButton, .body, FriendBanner, .body, FriendCardModifier, .radius (+30 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.05
Nodes (36): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .body (+28 more)

### Community 14 - "DartWatch"
Cohesion: 0.08
Nodes (10): BoardGrid, DartAxis, Pose, DartBlobs, Tip, DartWatch, .isHoldingDart, .isIdle (+2 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.06
Nodes (27): TrainingAction, dart, ready, ScoringSurface, board, camera, grid, .icon (+19 more)

### Community 16 - "Identifiable"
Cohesion: 0.07
Nodes (33): Equipment, .id, CareerPlayerDetail, Attributes, Real, CareerStats, HeadToHead, PhotoCredit (+25 more)

### Community 17 - "BotPlayingStyle"
Cohesion: 0.06
Nodes (20): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+12 more)

### Community 18 - "Match"
Cohesion: 0.09
Nodes (5): BoardDetailSelection, .id, BoardStats, .total, .matchCovers

### Community 19 - "BoardCalibrationTests"
Cohesion: 0.10
Nodes (9): BoardMapper, .isReady, .quality, CalibrationQuality, BoardGeometry, .body, BoardCalibrationTests, Scene (+1 more)

### Community 20 - "VisitLog"
Cohesion: 0.10
Nodes (25): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, Kind (+17 more)

### Community 21 - "CoinTossView"
Cohesion: 0.19
Nodes (11): CoinTossPlayer, CoinTossView, .accessLabel, .actions, .backdrop, .body, .playerA, .playerB (+3 more)

### Community 22 - "CareerOverviewView.swift"
Cohesion: 0.07
Nodes (38): NewsResponse, CareerNewsItem, .parts, CareerDateBadge, .body, CareerDateSheet, .body, CareerMeter (+30 more)

### Community 23 - "DartiqoAccount"
Cohesion: 0.09
Nodes (9): .body, MatchCompletionSnapshot, .decided, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing (+1 more)

### Community 24 - "Int"
Cohesion: 0.14
Nodes (10): czech(), MatchDetailView, .body, .infoCard, .legList, .legs, .overview, .playerIndex (+2 more)

### Community 25 - "BoardTrack"
Cohesion: 0.07
Nodes (22): CoreGraphics, BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors (+14 more)

### Community 26 - "TrainingPlayView"
Cohesion: 0.10
Nodes (10): TrainingEngine, TrainingConfig, TrainingRecommendation, .id, TrainingSession, .definition, .body, .gameStep (+2 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (30): CareerFinance, PrizeMoney, Sponsor, CareerMoneyView, .body, Flow, .id, Point (+22 more)

### Community 28 - "Foundation"
Cohesion: 0.06
Nodes (14): ActivityKit, BotThrowModel, BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, Gaussian, DartboardGeometry (+6 more)

### Community 29 - "CameraSession"
Cohesion: 0.08
Nodes (10): .body, .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer, CameraSession, .maxZoom (+2 more)

### Community 30 - "CareerMatchResult"
Cohesion: 0.08
Nodes (19): sets, ForecastResponse, CareerForecast, CareerMatchResult, .background, .body, .currentScore, .detail (+11 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.06
Nodes (35): ClosedRange, .coinPlayers, BullPins, .animatableData, .body, Pin, ChoiceCard, ChoicePill (+27 more)

### Community 32 - ".caption"
Cohesion: 0.09
Nodes (19): .expanded, AppFont, .score, .header, .missing, MatchColors, .card, PanelChip (+11 more)

### Community 33 - ".makePacket"
Cohesion: 0.08
Nodes (12): CoreImage, CoreVideo, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionMode, calibrate (+4 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.07
Nodes (30): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingHomeView (+22 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Aim"
Cohesion: 0.10
Nodes (25): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), resolvedLevel(), TrainingDeals, Aim, anyDouble (+17 more)

### Community 37 - "SetupDraft"
Cohesion: 0.12
Nodes (15): SetupDraft, .includesMe, .canAddSeat, .canContinue, .coinTossPlayers, .ghostOffer, .handicapGroup, .handicapOverview (+7 more)

### Community 38 - "LegCeremonyView"
Cohesion: 0.07
Nodes (31): CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body (+23 more)

### Community 39 - ".make"
Cohesion: 0.24
Nodes (5): PlayerLevel, .growthLabel, .level, .levelProgress, PlayerLevelTests

### Community 40 - "Visit"
Cohesion: 0.11
Nodes (21): .inputDescription, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentPlayer, .currentState (+13 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - ".progressThrowCard"
Cohesion: 0.10
Nodes (11): ScoringChrome, CheckoutGuide, ThrowSlotFace, .body, .compact, .ink, .slotRadius, ThrowSlotTile (+3 more)

### Community 43 - "GameConfig"
Cohesion: 0.09
Nodes (14): GameConfig, handicaps, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs (+6 more)

### Community 44 - "HeadToHeadStandingView"
Cohesion: 0.08
Nodes (27): HeadToHeadStandingView, .boardsCard, .body, .cardFill, .debutMark, .debutNote, .header, .headerStroke (+19 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.12
Nodes (9): .botIsThrowing, .holdingBotVisit, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID, RemoteUpdate (+1 more)

### Community 46 - "CareerText"
Cohesion: 0.07
Nodes (23): CalendarResponse, CareerText, CareerCalendarItem, .isMine, .month, CareerCalendarView, .body, .emptyText (+15 more)

### Community 47 - "SeatDraft"
Cohesion: 0.10
Nodes (12): ResolvedBot, .isCustom, GamePreset, Match, SeatDraft, .ghostSeat, .summary, .cricketNumbersGroup (+4 more)

### Community 48 - "Checkout"
Cohesion: 0.13
Nodes (15): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, OutRule (+7 more)

### Community 49 - "CareerCreateView"
Cohesion: 0.14
Nodes (8): CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body, .list, OpenCareer

### Community 50 - "ClipFilter"
Cohesion: 0.29
Nodes (7): ClipFilter, all, .id, missing, ready, .symbol, .title

### Community 51 - "RivalRow"
Cohesion: 0.09
Nodes (27): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .rivals (+19 more)

### Community 52 - "HistoryView"
Cohesion: 0.07
Nodes (30): CompareTable, czechCount(), HistoryDeleteTarget, .id, match, training, HistoryMonth, HistoryOrder (+22 more)

### Community 53 - "BotProfile"
Cohesion: 0.18
Nodes (4): BotCheckoutEngine, BotProfile, Knobs, .stride

### Community 54 - "TrainingGoal"
Cohesion: 0.15
Nodes (3): TrainingCoach, TrainingPlans, TrainingRNG

### Community 55 - "VoiceScoreListener"
Cohesion: 0.08
Nodes (10): RecorderFinishProxy, VoiceScoreListener, .isListening, Phase, askingPermission, idle, listening, preparing (+2 more)

### Community 56 - "OnlineRules"
Cohesion: 0.13
Nodes (16): OnlineBoard, .rules, .playRules, .playRules, .you, OnlinePlayer, OnlineRuleChip, .id (+8 more)

### Community 57 - "BoardDetector"
Cohesion: 0.17
Nodes (11): BoardDetection, .score, BoardDetector, Number, Ray, Run, .isPure, .isRed (+3 more)

### Community 58 - "StatsView.swift"
Cohesion: 0.11
Nodes (24): BarItem, .id, BarList, .body, historyDay(), .detail, MatchTotals, .average (+16 more)

### Community 59 - "HeadToHead"
Cohesion: 0.12
Nodes (16): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+8 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.06
Nodes (34): AdaptiveBotEngine, LegSample, AdaptiveReading, BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText (+26 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.13
Nodes (11): .body, .actions, .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar (+3 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.12
Nodes (14): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+6 more)

### Community 63 - "View"
Cohesion: 0.15
Nodes (17): CompareRow, .id, .leader, .split, DuelCard, .body, HistoryDetailHeader, .body (+9 more)

### Community 64 - "CareerTournamentDetail"
Cohesion: 0.13
Nodes (12): CareerTournamentDetail, Qualification, Reference, StandingRow, .id, Standings, Table, Array (+4 more)

### Community 65 - "BoardCalibration"
Cohesion: 0.09
Nodes (13): BoardCalibration, .cameraSpace, .draft, .isCalibrated, .isCameraMapped, .tiltRatio, CameraHitChips, .body (+5 more)

### Community 66 - "GhostKind"
Cohesion: 0.05
Nodes (39): GhostCategory, day, form, .id, match, record, smart, .title (+31 more)

### Community 67 - "DoubleInsight"
Cohesion: 0.09
Nodes (16): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+8 more)

### Community 68 - "TapOrHoldControl"
Cohesion: 0.06
Nodes (7): TapOrHoldControl, Phase, dragged, held, pressing, TapOrHoldOverlay, TouchDownControl

### Community 69 - "PushRegistrar"
Cohesion: 0.09
Nodes (5): Notification.Name, PushRegistrar, FirebaseCore, FirebaseMessaging, UserNotifications

### Community 70 - "Decodable"
Cohesion: 0.06
Nodes (55): CareerAPI, AbilityPreview, AchievementsResponse, Empty, Failure, ListResponse, MatchResponse, StateResponse (+47 more)

### Community 71 - "Dartiqo"
Cohesion: 0.15
Nodes (4): Dartiqo, DartiqoTests, Testing, XCTest

### Community 72 - "DecidingLegStarterView"
Cohesion: 0.08
Nodes (21): .body, Theme, DecidingLegStarterView, .body, Choice, bull, .id, matchOpener (+13 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (6): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body, ImageIO

### Community 74 - "CheckoutStats"
Cohesion: 0.11
Nodes (17): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+9 more)

### Community 75 - "MatchView"
Cohesion: 0.04
Nodes (35): Transaction, .id, CameraHit, MatchView, .appIsActive, .body, .botTaskKey, .ceremonyChromeGap (+27 more)

### Community 76 - "ClassicTrainingSetupView"
Cohesion: 0.20
Nodes (10): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, TrainingSettingCard, .body, TrainingSetupHeader (+2 more)

### Community 79 - "Coordinator"
Cohesion: 0.18
Nodes (6): Contacts, ContactsUI, ContactPicker, Coordinator, ImportedContact, PhotosUI

### Community 80 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 82 - "StoredData"
Cohesion: 0.10
Nodes (11): .activeMatch, .activeTrainingSession, .currentTrainingPlan, .favoriteTrainingIDs, .housemates, .lastSetup, .matches, .profile (+3 more)

### Community 83 - "DartSample"
Cohesion: 0.29
Nodes (3): DartLearning, DartSample, .cameraAccuracy

### Community 84 - "Avatar"
Cohesion: 0.17
Nodes (13): Avatar, .header, .body, .body, .body, .body, .playerStrip, .standingsCard (+5 more)

### Community 85 - "FriendEditView"
Cohesion: 0.12
Nodes (14): FriendCreateView, .body, .canSave, Field, email, name, username, FriendEditView (+6 more)

### Community 86 - "Bool"
Cohesion: 0.14
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 87 - "ContributionGrid"
Cohesion: 0.13
Nodes (23): PlayTime, .activeDays, .busiestDay, Components, ContributionCell, .id, ContributionGrid, ContributionWeek (+15 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "Color"
Cohesion: 0.16
Nodes (15): DartChip, .body, .tint, RateRing, .body, .text, scoreBandColor(), SummaryHero (+7 more)

### Community 90 - "OnlineRoomView"
Cohesion: 0.10
Nodes (9): OnlineLiveMatch, .body, OnlineRoomView, .body, .leaveAction, .leaveTitle, .lobbyChrome, .match (+1 more)

### Community 91 - "BotChoice"
Cohesion: 0.18
Nodes (7): BotChoice, .isCustom, BotPickerTarget, FriendPickerTarget, GhostPickerTarget, .openSeatTile, .rosterStep

### Community 92 - "OptionSwitcher"
Cohesion: 0.17
Nodes (16): ClockStyle, any, .id, .title, .config, OptionSwitcher, .body, .chips (+8 more)

### Community 93 - "LiveMatchState"
Cohesion: 0.18
Nodes (6): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, LiveMatchStateTests

### Community 95 - "MatchCompletionLedger"
Cohesion: 0.15
Nodes (10): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+2 more)

### Community 96 - "TrainingXPBreakdown"
Cohesion: 0.15
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 98 - "DirectoryPerson"
Cohesion: 0.27
Nodes (4): FriendFindView, .body, .localHits, .ready

### Community 99 - "Commentator"
Cohesion: 0.12
Nodes (15): .body, CommentaryCopy, CommentaryStudioLink, .body, .count, .fraction, .total, CommentatorOptionRow (+7 more)

### Community 100 - "CareerRankingPage"
Cohesion: 0.16
Nodes (12): CareerRankingPage, CareerMovement, .body, CareerRankingRow, .body, CareerRankingsView, .body, CareerRoute (+4 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 104 - "DateRangeSheet"
Cohesion: 0.14
Nodes (11): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+3 more)

### Community 105 - "TrainingCatalog"
Cohesion: 0.17
Nodes (10): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingDefinition, TrainingOptions (+2 more)

### Community 106 - "ZoomableDartboard"
Cohesion: 0.29
Nodes (5): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls

### Community 107 - "CommentaryLibraryView"
Cohesion: 0.16
Nodes (9): CommentaryLibraryView, .body, .owner, .progressCard, .progressFraction, .progressTitle, .progressValue, .recorded (+1 more)

### Community 108 - "MatchUpload"
Cohesion: 0.38
Nodes (9): MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap, PlayerLine (+1 more)

### Community 109 - "AvatarPicker"
Cohesion: 0.17
Nodes (10): AvatarArtwork, AvatarFace, .body, AvatarOption, AvatarPicker, .body, .index, .options (+2 more)

### Community 110 - ".feedback"
Cohesion: 0.10
Nodes (18): samples, CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micButton, .micCaption (+10 more)

### Community 111 - "Int"
Cohesion: 0.17
Nodes (9): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+1 more)

### Community 112 - "ProfileZoomPlacement"
Cohesion: 0.19
Nodes (7): ProfileZoomCard, .body, ProfileZoomClip, ProfileZoomHost, .closeButton, ProfileZoomPlacement, .animatableData

### Community 113 - "LoginView.swift"
Cohesion: 0.09
Nodes (21): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+13 more)

### Community 114 - "CodingKeys"
Cohesion: 0.11
Nodes (18): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+10 more)

### Community 115 - "AverageScope"
Cohesion: 0.11
Nodes (17): AverageScope, both, .detail, hidden, .id, leg, match, perLeg (+9 more)

### Community 116 - "AppIconPicker"
Cohesion: 0.19
Nodes (15): AppIconPicker, .body, .dots, .icons, .selected, .status, DartiqoIcon, .current (+7 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "CodingKeys"
Cohesion: 0.25
Nodes (8): CodingKeys, doubleIn, format, legsToWin, mode, outRule, setsToWin, startingScore

### Community 119 - "MatchLiveActivityViews.swift"
Cohesion: 0.14
Nodes (17): HintRoute, .body, LiveBadge, .body, .style, MatchClock, .body, MatchFooter (+9 more)

### Community 120 - "Opening"
Cohesion: 0.15
Nodes (11): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+3 more)

### Community 121 - "ScoreEntryError"
Cohesion: 0.12
Nodes (15): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+7 more)

### Community 122 - "ProfileSummary"
Cohesion: 0.12
Nodes (19): TrainingAchievements, Milestone, .id, MilestonesView, .body, ProfileHero, .memberSince, ProfileHeroBackground (+11 more)

### Community 123 - "InactivityLockTests"
Cohesion: 0.21
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 124 - "TrainingSetupView"
Cohesion: 0.29
Nodes (4): TrainingSetupView, .cricketDefaults, .ghost, .options

### Community 125 - "String"
Cohesion: 0.08
Nodes (14): ServerConfig, SocialProvider, apple, google, .title, TokenStore, LocalServerDiscovery, Probe (+6 more)

### Community 126 - "Coin3D"
Cohesion: 0.23
Nodes (8): Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront(), .coinStage

### Community 127 - "SettingsView.swift"
Cohesion: 0.05
Nodes (58): Commentator, custom, .id, system, .title, CalibrationPage, .body, .calibration (+50 more)

### Community 129 - "GameMode"
Cohesion: 0.15
Nodes (11): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+3 more)

### Community 130 - "BotLevel"
Cohesion: 0.08
Nodes (23): BotLevel, .averageHigh, .averageLow, .averageText, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText (+15 more)

### Community 131 - ".tapHaptic"
Cohesion: 0.09
Nodes (22): .body, AnimatedLogo, .body, FeaturePreview, .body, HomeHeroBackground, .body, HomePressStyle (+14 more)

### Community 133 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "HistoryRowPlace"
Cohesion: 0.15
Nodes (7): HistoryCardStyle, HistoryGroupRowStyle, HistoryHeroStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 136 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 138 - "OnlineHistoryRecord"
Cohesion: 0.26
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.31
Nodes (5): PlayTimeActivityCalendar, .body, .monthBars, MonthGroup, .visibleHint

### Community 142 - "CodingKeys"
Cohesion: 0.29
Nodes (6): CodingKeys, invites, lobbies, lobbyInvites, match, message

### Community 143 - "CodingKeys"
Cohesion: 0.20
Nodes (10): CodingKeys, email, first, id, last, matchCompletion, photo, profileRevision (+2 more)

### Community 144 - "VisitDetailView"
Cohesion: 0.23
Nodes (6): VisitDetailView, .body, .index, .player, .round, VisitLogPreview

### Community 146 - "String"
Cohesion: 0.14
Nodes (6): VoiceScoreCommand, bust, darts, total, VoiceScoreParser, VoiceScoreParserTests

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "PreviewSupport"
Cohesion: 0.18
Nodes (6): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, View

### Community 149 - "Theme.swift"
Cohesion: 0.20
Nodes (11): DartboardArt, .body, EmptyCard, .body, Eyebrow, .body, StatTile, .body (+3 more)

### Community 150 - ".tasks"
Cohesion: 0.21
Nodes (10): DailyChallengeSheet, .body, HomeCell, .body, HomeRing, .body, .dailyToolbarButton, .moreGroup (+2 more)

### Community 151 - "SwiftUI"
Cohesion: 0.06
Nodes (31): AVFoundation, Combine, DartiqoApp, EnvironmentValues, MainTabView, RootView, .body, .content (+23 more)

### Community 152 - "FriendPickerSheet"
Cohesion: 0.39
Nodes (4): FriendPickerSheet, .body, .full, PickedFriend

### Community 153 - "BoardLens"
Cohesion: 0.18
Nodes (10): BoardLens, fields, heat, .id, impacts, .symbol, .title, BoardLensPicker (+2 more)

### Community 154 - "Match"
Cohesion: 0.13
Nodes (4): Match, .dartLimitRounds, ScoringRules, VisitOutcome

### Community 155 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 156 - "SwiftUI"
Cohesion: 0.08
Nodes (11): DartiqoPersonHit, JSONDocument, .readableContentTypes, SettingsView, .accountValue, .appearanceTitle, .calibrationValue, .graceTitle (+3 more)

### Community 157 - "H2HOutcome"
Cohesion: 0.29
Nodes (7): H2HOutcome, draw, .id, loss, .short, .title, win

### Community 158 - "HomeHero"
Cohesion: 0.21
Nodes (10): CountingNumber, .animatableData, .body, HomeDots, .body, HomeHero, .body, .statsPanel (+2 more)

### Community 159 - "QuickPlaySheet"
Cohesion: 0.23
Nodes (6): HomeActivityCard, .body, QuickPlayOption, QuickPlaySheet, .body, .options

### Community 160 - "Status"
Cohesion: 0.33
Nodes (6): Status, denied, idle, ready, requesting, unavailable

### Community 161 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 162 - "AvatarMorph"
Cohesion: 0.50
Nodes (3): AvatarMorph, .animatableData, .body

### Community 163 - "StatsPeriod"
Cohesion: 0.12
Nodes (15): MatchPoint, SoloSegment, StatsPeriod, all, custom, .id, month, quarter (+7 more)

### Community 164 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

### Community 165 - "ButtonStyle"
Cohesion: 0.22
Nodes (5): TrainingCategory, .tileColors, TrainingDaily, TrainingRowPressStyle, TrainingTilePressStyle

### Community 166 - "StreakSheet"
Cohesion: 0.17
Nodes (12): .dateText, .streakToolbarButton, StreakDay, .id, StreakSheet, .body, .days, .hero (+4 more)

### Community 167 - "ShakeView"
Cohesion: 0.21
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 168 - "CommentaryCue"
Cohesion: 0.09
Nodes (17): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+9 more)

### Community 169 - "OnlineSession"
Cohesion: 0.06
Nodes (25): OnlineInvite, .summary, OnlineLobby, OnlineLobbySettings, OnlineHomeView, .body, .hall, .hallMenu (+17 more)

### Community 171 - "LogoutConfirmation"
Cohesion: 0.25
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 172 - "MatchScoreBanner"
Cohesion: 0.31
Nodes (5): HistoryTabs, .body, MatchScoreBanner, .body, .tint

### Community 173 - "Equatable"
Cohesion: 0.07
Nodes (24): AccountUser, .fullName, AccountXP, APIError, badServer, .errorDescription, network, server (+16 more)

### Community 174 - ".chart"
Cohesion: 0.21
Nodes (9): Charts, TrainingChartsView, .body, .points, TrainingDayPoint, .id, TrainingPlanView, .body (+1 more)

### Community 175 - "PlayerStatsView.swift"
Cohesion: 0.22
Nodes (5): BlockLabelStyle, HeatmapView, .body, .playTime, playTimeFact()

### Community 176 - "MatchDetailPage"
Cohesion: 0.33
Nodes (6): MatchDetailPage, board, .id, overview, stats, .title

### Community 177 - "CodingKeys"
Cohesion: 0.18
Nodes (11): CodingKeys, activeMatchId, career, finance, nextTournament, pendingDecision, player, rankings (+3 more)

### Community 178 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 179 - "RivalSummary"
Cohesion: 0.16
Nodes (14): .body, ProfileBadge, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body (+6 more)

### Community 182 - "MatchSettingsSheet"
Cohesion: 0.27
Nodes (5): MatchSettingsSheet, .averageSection, .extraNumbersSection, .scope, .settingsSheet

### Community 183 - "CalibrationDemo"
Cohesion: 0.32
Nodes (3): CalibrationDemo, Frame, .isOn

### Community 184 - "Setting"
Cohesion: 0.25
Nodes (8): Setting, accuracy, checkoutHint, darts, descent, level, rounds, target

### Community 185 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 186 - "BiometryKind"
Cohesion: 0.25
Nodes (8): BiometryKind, .current, deviceCode, faceID, opticID, .symbol, touchID, .unlockTitle

### Community 187 - "CodingKeys"
Cohesion: 0.25
Nodes (8): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds

### Community 191 - "ProfileView.swift"
Cohesion: 0.09
Nodes (20): AvatarPressStyle, FriendFace, .tint, ProfileCardButtonStyle, ProfileChrome, ProfileDotGrid, .body, ProfileDotPulse (+12 more)

### Community 192 - "ProfileFriendsCard"
Cohesion: 0.39
Nodes (4): .yearMonthTotals, ProfileFriendsCard, .body, .empty

### Community 195 - "CaseIterable"
Cohesion: 0.06
Nodes (33): EntryStyle, darts, .id, .title, total, TrainingCategory, accuracy, adaptive (+25 more)

### Community 207 - "GameOutcome"
Cohesion: 0.12
Nodes (18): GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill, practice (+10 more)

### Community 213 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

## Knowledge Gaps
- **1082 isolated node(s):** `.finished`, `.cameraReady`, `.visitDarts`, `.playSurfaces`, `.canUndo` (+1077 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1461 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **22 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `TrainingCenterView`, `Bool`, `AppStore`, `Dart`, `SegmentRoseChart`, `Equatable`, `SetupView`, `CareerStore`, `NormPoint`, `GhostOffer`, `TrainingRun`, `DirectoryPerson`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `Identifiable`, `BotPlayingStyle`, `Match`, `BoardCalibrationTests`, `VisitLog`, `CoinTossView`, `CareerOverviewView.swift`, `DartiqoAccount`, `Int`, `BoardTrack`, `TrainingPlayView`, `CareerMoneyView`, `CareerMatchResult`, `SetupView.swift`, `.caption`, `TrainingHomeView`, `TrainingKind`, `Aim`, `SetupDraft`, `LegCeremonyView`, `.make`, `Visit`, `.award`, `.progressThrowCard`, `GameConfig`, `HeadToHeadStandingView`, `OnlineMatchLink`, `CareerText`, `SeatDraft`, `Checkout`, `CareerCreateView`, `ClipFilter`, `RivalRow`, `HistoryView`, `BotProfile`, `TrainingGoal`, `VoiceScoreListener`, `OnlineRules`, `StatsView.swift`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `View`, `CareerTournamentDetail`, `BoardCalibration`, `GhostKind`, `DoubleInsight`, `PushRegistrar`, `Decodable`, `DecidingLegStarterView`, `CelebrationFillGIF`, `CheckoutStats`, `MatchView`, `ClassicTrainingSetupView`, `CommentaryTakeRecorder`, `.data`, `Coordinator`, `HeadToHeadPregameView`, `.ingest`, `StoredData`, `Avatar`, `Bool`, `ContributionGrid`, `BullOffView`, `Color`, `OnlineRoomView`, `BotChoice`, `OptionSwitcher`, `LiveMatchState`, `MatchCompletionLedger`, `TrainingXPBreakdown`, `MatchLiveActivity`, `DirectoryPerson`, `Commentator`, `CareerRankingPage`, `MatchLiveActivityWidget.swift`, `MatchTabAccessory`, `DateRangeSheet`, `TrainingCatalog`, `CommentaryLibraryView`, `MatchUpload`, `AvatarPicker`, `.feedback`, `Int`, `LoginView.swift`, `CodingKeys`, `AverageScope`, `AppIconPicker`, `MakersNoteView.swift`, `CodingKeys`, `MatchLiveActivityViews.swift`, `Opening`, `ScoreEntryError`, `ProfileSummary`, `TrainingSetupView`, `SettingsView.swift`, `CommentaryLibrary`, `GameMode`, `BotLevel`, `.tapHaptic`, `CheckoutStatsView`, `ContentState`, `OnlineHistoryRecord`, `.content`, `PlayTimeActivityCalendar`, `CodingKeys`, `CodingKeys`, `VisitDetailView`, `String`, `PlayTimeLabel`, `Theme.swift`, `.tasks`, `SwiftUI`, `FriendPickerSheet`, `BoardLens`, `Kind`, `SwiftUI`, `H2HOutcome`, `HomeHero`, `QuickPlaySheet`, `HistoryModeFilter`, `StatsPeriod`, `Kind`, `StreakSheet`, `CommentaryCue`, `OnlineSession`, `MatchScoreBanner`, `Equatable`, `.chart`, `PlayerStatsView.swift`, `MatchDetailPage`, `CodingKeys`, `.player`, `RivalSummary`, `.feedback`, `Draft`, `BiometryKind`, `CodingKeys`, `CareerMatchView`, `ProfileView.swift`, `ProfileFriendsCard`, `CaseIterable`, `GameOutcome`, `MatchScoreboard`?**
  _High betweenness centrality (0.490) - this node is a cross-community bridge._
- **Are the 114 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 114 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.finished`, `.cameraReady`, `.visitDarts` to the rest of the system?**
  _1082 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `TrainingCenterView` be split into smaller, more focused modules?**
  _Cohesion score 0.11904761904761904 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `BotLevel`, `Dart`, `AppStore`, `Equatable`, `SegmentRoseChart`, `LaunchView`, `NormPoint`, `GhostOffer`, `TrainingRun`, `DirectoryPerson`, `ManualScorePad`, `DartWatch`, `Identifiable`, `BotPlayingStyle`, `Match`, `BoardCalibrationTests`, `CoinTossView`, `.tasks`, `DartiqoAccount`, `Int`, `BoardTrack`, `TrainingPlayView`, `CareerMoneyView`, `Foundation`, `CameraSession`, `CareerMatchResult`, `SetupView.swift`, `HomeHero`, `.makePacket`, `.caption`, `StatsPeriod`, `Aim`, `TrainingKind`, `LegCeremonyView`, `.make`, `Visit`, `.award`, `.progressThrowCard`, `HeadToHeadStandingView`, `.chart`, `SeatDraft`, `CareerCreateView`, `BotProfile`, `CalibrationDemo`, `BoardDetector`, `HeadToHead`, `BotPickerSheet`, `BotStatistics`, `PlayerStatsView`, `CareerTournamentDetail`, `BoardCalibration`, `ProfileView.swift`, `DoubleInsight`, `View`, `Decodable`, `CheckoutStats`, `MatchView`, `ClassicTrainingSetupView`, `HeadToHeadPregameView`, `DartSample`, `Avatar`, `ContributionGrid`, `Color`, `BotChoice`, `LiveMatchState`, `ScoringSetup`, `MatchCompletionLedger`, `Commentator`, `CommentaryLibraryView`, `MatchUpload`, `LoginView.swift`, `ProfileSummary`, `Coin3D`, `SettingsView.swift`?**
  _High betweenness centrality (0.145) - this node is a cross-community bridge._
- **Are the 23 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 23 INFERRED edges - model-reasoned connections that need verification._
- **Should `Bool` be split into smaller, more focused modules?**
  _Cohesion score 0.12183908045977011 - nodes in this community are weakly interconnected._