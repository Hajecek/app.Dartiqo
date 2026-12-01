# Graph Report - home-screen-profile-redesign-87c5d7  (2026-12-02)

## Corpus Check
- 192 files · ~267,717 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 12 file(s) not represented in the graph (top: .plist 6, (none) 1, .entitlements 1)

## Summary
- 5726 nodes · 17296 edges · 201 communities (182 shown, 19 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1673 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `fab870f1`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- AppStore
- MatchView
- String
- Dart
- SegmentRoseChart
- TrainingModels.swift
- SetupView
- CareerStore
- NormPoint
- .offer
- Double
- TrainingRun
- FriendLink
- ManualScorePad
- DartWatch
- TrainingPlayView
- Decodable
- BotPlayingStyle
- Match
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
- VoiceScoreListener
- TrainingHomeView
- TrainingKind
- Aim
- DartiqoAPI
- LegCeremonyView
- BoardCalibration
- GameConfig
- .award
- SetupDraft
- .makePacket
- HeadToHeadStandingView
- OnlineMatchLink
- CareerCalendarView
- SeatDraft
- Checkout
- CareerProfileView
- CommentaryCue
- RivalRow
- HistoryView
- BotProfile
- TrainingGoal
- VoiceScoreParser
- OnlineSession
- BoardDetector
- TrainingCategory
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- PlayTime
- CareerTournamentDetail
- PopGestureLock
- LaunchDust
- DoubleInsight
- TapOrHoldControl
- PushRegistrar
- .body
- TrainingCenterView
- CoinTossView
- OnlineHomeView
- CheckoutStats
- Match
- ClassicTrainingSetupView
- CommentaryTakeRecorder
- .data
- CareerAvatar
- HeadToHeadPregameView
- GameOutcome
- Profile
- DartSample
- OnlineMatch
- FriendPicker.swift
- GhostOffer
- ContributionGrid
- BullOffView
- Theme
- OnlineRoomView
- Match
- CelebrationFillGIF
- Dartiqo
- ScoringSetup
- MatchCompletionLedger
- TrainingXPBreakdown
- MatchLiveActivity
- View
- H2HOutcome
- .dismiss
- MatchLiveActivityWidget.swift
- MatchTabAccessory
- RivalKey
- DateRangeSheet
- Phase
- FriendRecordView
- LiveMatchState
- .body
- AvatarPicker
- CommentaryRecordView
- Int
- FriendsView
- LoginView.swift
- CodingKeys
- AverageScope
- AppIconPicker
- MakersNoteView.swift
- HistoryResultFilter
- MatchLiveActivityViews.swift
- ButtonStyle
- ScoreEntryError
- ProfileSummary
- InactivityLockTests
- TrainingInfoSheet
- Probe
- ZoomableDartboard
- SettingsView.swift
- DirectoryPerson
- GameMode
- .custom
- .tapHaptic
- .adoptLocalServer
- QuickPlaySheet
- GhostKind
- HistoryRowPlace
- ContentState
- .reading
- .progress
- .finishedMatch
- CompareRow
- PlayTimeActivityCalendar
- Int
- LoginView.swift
- BotLevel
- FriendPickerSheet
- OnlineHistoryRecord
- PlayTimeLabel
- PreviewSupport
- Theme.swift
- .tasks
- SwiftUI
- OptionSwitcher
- TouchDownControl
- Opening
- ShakeView
- PlayerStatsSheetController
- .discoverLocalServer
- HomeHero
- GhostStyleMemory
- Color
- ProfileBadge
- XCTestCase
- StatsPeriod
- HistoryModeFilter
- MatchSettingsSheet
- StreakSheet
- TouchDownCatcher
- HistoryDeleteTarget
- .player
- GhostCategory
- LogoutConfirmation
- CodingKeys
- MatchDisplay
- .chart
- ClockStyle
- GameError
- HomeActivityCard
- AnyPrimitiveButtonStyle
- RivalSummary
- MatchOptions.swift
- Avatar
- CodingKeys
- AvatarPressStyle
- CheckoutStatsView
- MatchLiveActivityWidget
- Level
- CodingKeys
- Kind
- SplitMix64
- ProfileDotPulse
- ProfileFriendsCard
- .feedback
- BotPortrait
- Mode
- Foundation
- Status
- StatsView.swift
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
- `.winnerMark` --calls--> `Avatar`  [INFERRED]
  Dartiqo/Features/Match/MatchView.swift → Dartiqo/Design/Theme.swift
- `.modeMatches` --references--> `AppStore`  [INFERRED]
  Dartiqo/Features/Stats/StatsView.swift → Dartiqo/Data/AppStore.swift
- `.trainings` --references--> `AppStore`  [INFERRED]
  Dartiqo/Features/Stats/StatsView.swift → Dartiqo/Data/AppStore.swift
- `.playedDays` --references--> `AppStore`  [INFERRED]
  Dartiqo/Features/Profile/PlayerStatsView.swift → Dartiqo/Data/AppStore.swift

## Import Cycles
- None detected.

## Communities (201 total, 19 thin omitted)

### Community 0 - "AppStore"
Cohesion: 0.05
Nodes (28): TrainingPlan, AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .commentator, .currentTrainingPlan (+20 more)

### Community 1 - "MatchView"
Cohesion: 0.04
Nodes (30): CameraHit, MatchView, .appIsActive, .body, .botTaskKey, .ceremonyChromeGap, .clockRuns, .correctionCover (+22 more)

### Community 2 - "String"
Cohesion: 0.07
Nodes (30): CareerAPI, AbilityPreview, Empty, Failure, StateResponse, CareerAPIError, .errorDescription, CareerCreated (+22 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (13): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .score, .targets (+5 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (24): triples, singles, Path, BoardFace, BoardInteractionModifier, TouchDartboard, .body, RGB (+16 more)

### Community 5 - "TrainingModels.swift"
Cohesion: 0.08
Nodes (21): AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare, weak (+13 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (48): SetupStep, game, opening, rules, .title, SetupView, .advanceHint, .advanceSymbol (+40 more)

### Community 7 - "CareerStore"
Cohesion: 0.08
Nodes (21): CareerNewsView, .body, CareerShellView, .body, Tab, calendar, money, overview (+13 more)

### Community 8 - "NormPoint"
Cohesion: 0.05
Nodes (35): BoardAnchors, .outers, BoardCalibration, .anchors, .cameraSpace, .draft, .isCalibrated, .isCameraMapped (+27 more)

### Community 9 - ".offer"
Cohesion: 0.28
Nodes (3): GhostMode, Row, .finishedAt

### Community 10 - "Double"
Cohesion: 0.10
Nodes (11): Double, Homography, PlaneFit, BoardRefiner, Crossing, Result, Run, .mid (+3 more)

### Community 11 - "TrainingRun"
Cohesion: 0.16
Nodes (18): idealScoringDart(), TrainingAssignment, TrainingFeedback, advance, bust, checkout, halved, hit (+10 more)

### Community 12 - "FriendLink"
Cohesion: 0.14
Nodes (14): FriendBook, FriendLink, FriendActionButton, .body, FriendDirectory, .ready, FriendInboxView, .body (+6 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (38): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .body (+30 more)

### Community 14 - "DartWatch"
Cohesion: 0.08
Nodes (10): BoardGrid, DartAxis, Pose, DartBlobs, Tip, DartWatch, .isHoldingDart, .isIdle (+2 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.07
Nodes (26): TrainingResult, ScoringSurface, board, camera, grid, .icon, .id, .title (+18 more)

### Community 16 - "Decodable"
Cohesion: 0.08
Nodes (63): AchievementsResponse, ListResponse, MatchResponse, NewsResponse, Outcome, .isWin, CareerMatch, .finished (+55 more)

### Community 17 - "BotPlayingStyle"
Cohesion: 0.06
Nodes (20): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+12 more)

### Community 18 - "Match"
Cohesion: 0.11
Nodes (6): BoardDetailSelection, .id, .scoreboard, BoardStats, .total, .matchCovers

### Community 19 - "BoardCalibrationTests"
Cohesion: 0.09
Nodes (10): BoardMapper, .isReady, .quality, CalibrationQuality, BoardLabels, BoardGeometry, .body, BoardCalibrationTests (+2 more)

### Community 20 - "VisitLog"
Cohesion: 0.07
Nodes (32): .shown, czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine (+24 more)

### Community 21 - "View"
Cohesion: 0.09
Nodes (26): BoardLens, fields, heat, .id, impacts, .symbol, .title, BoardLensPicker (+18 more)

### Community 22 - "CareerOverviewView.swift"
Cohesion: 0.07
Nodes (33): .parts, CareerDateBadge, .body, CareerDateSheet, .body, CareerMeter, .body, .color (+25 more)

### Community 23 - "DartiqoAccount"
Cohesion: 0.08
Nodes (9): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, TokenStore (+1 more)

### Community 24 - "MatchDetailView"
Cohesion: 0.13
Nodes (15): BarItem, .id, BarList, .body, czech(), MatchDetailView, .body, .infoCard (+7 more)

### Community 25 - "BoardTrack"
Cohesion: 0.07
Nodes (21): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+13 more)

### Community 26 - "TrainingSession"
Cohesion: 0.08
Nodes (16): TrainingEngine, TrainingAction, dart, ready, TrainingConfig, TrainingRecommendation, .id, TrainingSession (+8 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (30): Charts, CareerFinance, PrizeMoney, CareerMoneyView, .body, Flow, .id, Point (+22 more)

### Community 28 - "Foundation"
Cohesion: 0.11
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "CameraSession"
Cohesion: 0.10
Nodes (9): .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer, CameraSession, .maxZoom, FrameRelay (+1 more)

### Community 30 - "CareerMatchResult"
Cohesion: 0.07
Nodes (22): sets, ForecastResponse, CareerForecast, CareerMatchView, .body, CareerMatchResult, .background, .body (+14 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.08
Nodes (30): ClosedRange, BullPins, .animatableData, .body, Pin, ChoiceCard, ChoicePill, .body (+22 more)

### Community 32 - ".caption"
Cohesion: 0.07
Nodes (27): .expanded, AppFont, .score, PrimaryButton, .header, .missing, MatchColors, .card (+19 more)

### Community 33 - "VoiceScoreListener"
Cohesion: 0.10
Nodes (3): RecorderFinishProxy, VoiceScoreListener, .isListening

### Community 34 - "TrainingHomeView"
Cohesion: 0.11
Nodes (18): TrainingHomeView, .body, .canAdvance, .games, .gameStep, .hasRulesStep, .headline, .isLastStep (+10 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Aim"
Cohesion: 0.09
Nodes (25): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), resolvedLevel(), TrainingDeals, Aim, anyDouble (+17 more)

### Community 37 - "DartiqoAPI"
Cohesion: 0.08
Nodes (13): APIError, badServer, .errorDescription, network, server, unauthorized, DartiqoAPI, ProfilePhotoUpdate (+5 more)

### Community 38 - "LegCeremonyView"
Cohesion: 0.07
Nodes (29): CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body (+21 more)

### Community 39 - "BoardCalibration"
Cohesion: 0.14
Nodes (7): CameraHitChips, .body, CameraScoreView, .body, .mapBadge, .usable, DartDroop

### Community 40 - "GameConfig"
Cohesion: 0.04
Nodes (49): .inputDescription, GameConfig, CodingKeys, doubleIn, format, handicaps, legsToWin, mode (+41 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "SetupDraft"
Cohesion: 0.14
Nodes (16): ResolvedBot, .isCustom, SetupDraft, .includesMe, .canAddSeat, .canContinue, .coinTossPlayers, .ghostOffer (+8 more)

### Community 43 - ".makePacket"
Cohesion: 0.08
Nodes (11): CoreImage, CoreVideo, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionMode, calibrate (+3 more)

### Community 44 - "HeadToHeadStandingView"
Cohesion: 0.07
Nodes (27): HeadToHeadStandingView, .body, .cardFill, .debutMark, .debutNote, .header, .headerStroke, .isAhead (+19 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.10
Nodes (10): .activeMatch, .botIsThrowing, .holdingBotVisit, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID (+2 more)

### Community 46 - "CareerCalendarView"
Cohesion: 0.13
Nodes (17): CalendarResponse, CareerCalendarItem, .isMine, .month, CareerCalendarView, .body, .emptyText, .emptyTitle (+9 more)

### Community 47 - "SeatDraft"
Cohesion: 0.15
Nodes (5): BotChoice, .isCustom, GamePreset, SeatDraft, .ghostSeat

### Community 48 - "Checkout"
Cohesion: 0.13
Nodes (16): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, OutRule (+8 more)

### Community 49 - "CareerProfileView"
Cohesion: 0.10
Nodes (15): CareerPlayerDetail, Attributes, Real, CareerStats, PhotoCredit, CareerMetric, .body, CareerPlayerView (+7 more)

### Community 50 - "CommentaryCue"
Cohesion: 0.08
Nodes (19): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+11 more)

### Community 51 - "RivalRow"
Cohesion: 0.09
Nodes (28): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .rivals (+20 more)

### Community 52 - "HistoryView"
Cohesion: 0.10
Nodes (19): czechCount(), HistoryMonth, HistoryPressStyle, HistoryView, .archiveEmpty, .deleteAlertMessage, .deleteAlertTitle, .deleteConfirmTitle (+11 more)

### Community 53 - "BotProfile"
Cohesion: 0.24
Nodes (3): BotCheckoutEngine, BotProfile, .stride

### Community 54 - "TrainingGoal"
Cohesion: 0.12
Nodes (13): TrainingCoach, TrainingPlans, TrainingGoal, average, checkouts, complete, consistency, doubles (+5 more)

### Community 55 - "VoiceScoreParser"
Cohesion: 0.14
Nodes (6): VoiceScoreCommand, bust, darts, total, VoiceScoreParser, VoiceScoreParserTests

### Community 56 - "OnlineSession"
Cohesion: 0.11
Nodes (9): OnlineLobbySettings, .invitesSection, OnlineJoinView, .body, .codeField, .complete, .joinBar, OnlineSession (+1 more)

### Community 57 - "BoardDetector"
Cohesion: 0.18
Nodes (11): BoardDetection, .score, BoardDetector, Number, Ray, Run, .isPure, .isRed (+3 more)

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
Cohesion: 0.13
Nodes (23): PlayTime, .activeDays, .busiestDay, Components, ContributionCell, .id, ContributionGrid, ContributionWeek (+15 more)

### Community 64 - "CareerTournamentDetail"
Cohesion: 0.07
Nodes (21): CareerText, CareerTournamentDetail, Reference, CareerAvatar, .body, .hue, .initials, CareerDecisionCard (+13 more)

### Community 66 - "LaunchDust"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 67 - "DoubleInsight"
Cohesion: 0.09
Nodes (16): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+8 more)

### Community 68 - "TapOrHoldControl"
Cohesion: 0.11
Nodes (6): TapOrHoldControl, Phase, dragged, held, pressing, TapOrHoldOverlay

### Community 69 - "PushRegistrar"
Cohesion: 0.09
Nodes (5): Notification.Name, PushRegistrar, FirebaseCore, FirebaseMessaging, UserNotifications

### Community 70 - ".body"
Cohesion: 0.22
Nodes (8): Ranking, .body, CareerMovement, .body, CareerRankingRow, .body, CareerRankingsView, .body

### Community 71 - "TrainingCenterView"
Cohesion: 0.07
Nodes (24): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingDefinition, TrainingOptions (+16 more)

### Community 72 - "CoinTossView"
Cohesion: 0.12
Nodes (19): Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront(), CoinTossPlayer (+11 more)

### Community 73 - "OnlineHomeView"
Cohesion: 0.12
Nodes (12): OnlineLobby, OnlineHomeView, .body, .hall, .hallMenu, .lobbyList, .mine, OnlineRoute (+4 more)

### Community 74 - "CheckoutStats"
Cohesion: 0.10
Nodes (17): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+9 more)

### Community 75 - "Match"
Cohesion: 0.08
Nodes (7): VoiceScoreMode, darts, .id, .title, total, TurnSnapshot, .dartTitle

### Community 76 - "ClassicTrainingSetupView"
Cohesion: 0.13
Nodes (16): ClassicTrainingSetupView, .body, .descent, ClassicTrainingSpec, Setting, accuracy, checkoutHint, descent (+8 more)

### Community 79 - "CareerAvatar"
Cohesion: 0.14
Nodes (8): CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body, .list, OpenCareer

### Community 80 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 81 - "GameOutcome"
Cohesion: 0.10
Nodes (23): GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill, practice (+15 more)

### Community 82 - "Profile"
Cohesion: 0.05
Nodes (25): .content, AppSection, games, home, play, training, DartiqoPersonHit, JSONDocument (+17 more)

### Community 83 - "DartSample"
Cohesion: 0.12
Nodes (8): CoreGraphics, DartLearning, DartSample, .cameraAccuracy, CalibrationDemo, Frame, .isOn, simd

### Community 84 - "OnlineMatch"
Cohesion: 0.07
Nodes (42): .snapshot, MatchCompletionSnapshot, .decided, AccountUser, .fullName, AccountXP, FriendRecord, Career (+34 more)

### Community 85 - "FriendPicker.swift"
Cohesion: 0.14
Nodes (8): Contacts, ContactsUI, ContactPicker, Coordinator, Draft, fetchedAvatar(), ImportedContact, PhotosUI

### Community 86 - "GhostOffer"
Cohesion: 0.10
Nodes (19): GhostOffer, .averageText, .displayName, .id, GhostInfoSheet, .body, .intro, GhostPickerSheet (+11 more)

### Community 87 - "ContributionGrid"
Cohesion: 0.11
Nodes (14): MatchPoint, Kind, .detail, friends, .id, online, .symbol, .title (+6 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "Theme"
Cohesion: 0.07
Nodes (23): Theme, DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick (+15 more)

### Community 90 - "OnlineRoomView"
Cohesion: 0.09
Nodes (15): OnlineMatch, .isHost, .isLive, .isOpen, .isPublic, LobbyPanel, OnlineLiveMatch, .body (+7 more)

### Community 91 - "Match"
Cohesion: 0.09
Nodes (7): Match, .dartLimitRounds, Match, .currentDarts, .liveProjection, ScoringRules, VisitOutcome

### Community 92 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (6): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body, ImageIO

### Community 93 - "Dartiqo"
Cohesion: 0.15
Nodes (4): Dartiqo, DartiqoTests, Testing, XCTest

### Community 95 - "MatchCompletionLedger"
Cohesion: 0.14
Nodes (9): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, MatchCompletionOutcome, abandoned (+1 more)

### Community 96 - "TrainingXPBreakdown"
Cohesion: 0.19
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 98 - "View"
Cohesion: 0.11
Nodes (4): PanelChip, ScoringDartboard, .body, VisitHoldSummaryCard

### Community 99 - "H2HOutcome"
Cohesion: 0.29
Nodes (7): H2HOutcome, draw, .id, loss, .short, .title, win

### Community 100 - ".dismiss"
Cohesion: 0.10
Nodes (17): .toolbar, .body, FriendCreateView, .body, .canSave, Field, email, name (+9 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 103 - "RivalKey"
Cohesion: 0.20
Nodes (3): RivalKey, .id, HeadToHeadTests

### Community 104 - "DateRangeSheet"
Cohesion: 0.16
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - "Phase"
Cohesion: 0.29
Nodes (7): Phase, askingPermission, idle, listening, preparing, recognizing, unavailable

### Community 106 - "FriendRecordView"
Cohesion: 0.12
Nodes (12): FriendBanner, .body, FriendCardModifier, .radius, .notices, FriendPersonRow, FriendRecordView, .body (+4 more)

### Community 107 - "LiveMatchState"
Cohesion: 0.13
Nodes (15): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, Array, MatchUpload, Bot (+7 more)

### Community 108 - ".body"
Cohesion: 0.13
Nodes (5): ModeInfoSheet, .beats, .body, .rules, .body

### Community 109 - "AvatarPicker"
Cohesion: 0.14
Nodes (13): AvatarArtwork, AvatarFace, .body, AvatarMorph, .animatableData, .body, AvatarOption, AvatarPicker (+5 more)

### Community 110 - "CommentaryRecordView"
Cohesion: 0.04
Nodes (45): samples, .body, ClipFilter, all, .id, missing, ready, .symbol (+37 more)

### Community 111 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 112 - "FriendsView"
Cohesion: 0.13
Nodes (12): FriendCopy, .subtitle, FriendsProfileEntry, .body, .incoming, .incomingLabel, FriendsView, .hub (+4 more)

### Community 113 - "LoginView.swift"
Cohesion: 0.10
Nodes (15): segments, GoogleMark, .body, LoginView, .background, .canLogin, .divider, Field (+7 more)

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
Cohesion: 0.13
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 119 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 120 - "ButtonStyle"
Cohesion: 0.15
Nodes (8): HomeCell, .body, HomePressStyle, HomeRing, .body, HomeRowPressStyle, .moreGroup, StudioPressStyle

### Community 121 - "ScoreEntryError"
Cohesion: 0.29
Nodes (7): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust

### Community 122 - "ProfileSummary"
Cohesion: 0.11
Nodes (23): Milestone, .id, MilestonesView, .body, ProfileChrome, ProfileGroup, .body, ProfileHero (+15 more)

### Community 123 - "InactivityLockTests"
Cohesion: 0.10
Nodes (11): RootView, .body, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, .lockGrace, InactivityLock (+3 more)

### Community 124 - "TrainingInfoSheet"
Cohesion: 0.17
Nodes (14): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingInfoSheet (+6 more)

### Community 126 - "ZoomableDartboard"
Cohesion: 0.29
Nodes (5): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls

### Community 127 - "SettingsView.swift"
Cohesion: 0.05
Nodes (59): Commentator, custom, .id, system, .title, AccountView, .body, CalibrationPage (+51 more)

### Community 128 - "DirectoryPerson"
Cohesion: 0.24
Nodes (6): DirectoryPerson, .fullName, FriendFindView, .body, .localHits, .ready

### Community 129 - "GameMode"
Cohesion: 0.15
Nodes (11): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+3 more)

### Community 130 - ".custom"
Cohesion: 0.19
Nodes (4): BotDifficulty, Blend, BotThrowModel, .shownLevel

### Community 131 - ".tapHaptic"
Cohesion: 0.15
Nodes (14): AnimatedLogo, .body, HomeHeroBackground, .body, HomeView, .actionGrid, .averageText, .body (+6 more)

### Community 133 - "QuickPlaySheet"
Cohesion: 0.36
Nodes (4): QuickPlayOption, QuickPlaySheet, .body, .options

### Community 134 - "GhostKind"
Cohesion: 0.12
Nodes (16): GhostKind, beatPB, best, .catalog, .category, .detail, .id, last (+8 more)

### Community 135 - "HistoryRowPlace"
Cohesion: 0.15
Nodes (7): HistoryCardStyle, HistoryGroupRowStyle, HistoryHeroStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 136 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 137 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 138 - ".progress"
Cohesion: 0.19
Nodes (6): PlayerLevel, .growthLabel, TrainingAchievements, .level, .levelProgress, PlayerLevelTests

### Community 140 - "CompareRow"
Cohesion: 0.27
Nodes (9): CompareRow, .id, .leader, .split, CompareTable, .body, DuelCard, .body (+1 more)

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.16
Nodes (11): HeatmapView, .body, PlayTimeActivityCalendar, .body, .monthBars, MonthGroup, .visibleHint, .yearMonthTotals (+3 more)

### Community 142 - "Int"
Cohesion: 0.22
Nodes (6): Match, .summary, .playConfig, .rulesSummary, .scorePadNumbers, .config

### Community 143 - "LoginView.swift"
Cohesion: 0.22
Nodes (7): AuthenticationServices, FieldRow, .body, .body, ServerSheet, .body, View

### Community 144 - "BotLevel"
Cohesion: 0.17
Nodes (12): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+4 more)

### Community 145 - "FriendPickerSheet"
Cohesion: 0.35
Nodes (5): .asPicked, FriendPickerSheet, .body, .full, PickedFriend

### Community 146 - "OnlineHistoryRecord"
Cohesion: 0.26
Nodes (3): OnlineHistoryRecord, Person, Turn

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
Cohesion: 0.21
Nodes (6): DailyChallengeSheet, .body, .dailyToolbarButton, TrainingDaily, TrainingDailyTask, .id

### Community 151 - "SwiftUI"
Cohesion: 0.11
Nodes (15): AVFoundation, Combine, EnvironmentValues, VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable, recordFailed (+7 more)

### Community 152 - "OptionSwitcher"
Cohesion: 0.18
Nodes (13): OptionSwitcher, .body, .chips, .clockGroup, .countUpGroup, .cricketNumbersGroup, .cricketScoringGroup, .inGroup (+5 more)

### Community 154 - "Opening"
Cohesion: 0.18
Nodes (10): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+2 more)

### Community 155 - "ShakeView"
Cohesion: 0.23
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 158 - "HomeHero"
Cohesion: 0.15
Nodes (15): CountingNumber, .animatableData, .body, FeaturePreview, .body, HomeDots, .body, HomeHero (+7 more)

### Community 159 - "GhostStyleMemory"
Cohesion: 0.20
Nodes (8): GhostStyleMemory, .checkoutRate, .confidence, .evaluationLabel, .favoriteDoubles, .storageKey, GhostStyleProfile, .styleNote

### Community 160 - "Color"
Cohesion: 0.27
Nodes (8): DartChip, .body, .tint, scoreBandColor(), VisitRowView, .body, .scoreColor, .tag

### Community 161 - "ProfileBadge"
Cohesion: 0.20
Nodes (12): FriendFace, .body, .tint, ProfileBadge, .body, .initials, ProfileBadgeRays, .body (+4 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 165 - "MatchSettingsSheet"
Cohesion: 0.27
Nodes (5): MatchSettingsSheet, .averageSection, .extraNumbersSection, .scope, .settingsSheet

### Community 166 - "StreakSheet"
Cohesion: 0.16
Nodes (12): .dateText, .streakToolbarButton, StreakDay, .id, StreakSheet, .body, .days, .hero (+4 more)

### Community 167 - "TouchDownCatcher"
Cohesion: 0.24
Nodes (3): .body, TouchDownCatcher, .label

### Community 168 - "HistoryDeleteTarget"
Cohesion: 0.22
Nodes (8): HistoryDeleteTarget, .id, match, training, .detailHero, MatchScoreline, .body, outcome()

### Community 169 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 170 - "GhostCategory"
Cohesion: 0.25
Nodes (8): GhostCategory, day, form, .id, match, record, smart, .title

### Community 172 - "CodingKeys"
Cohesion: 0.18
Nodes (11): CodingKeys, activeMatchId, career, finance, nextTournament, pendingDecision, player, rankings (+3 more)

### Community 173 - "MatchDisplay"
Cohesion: 0.25
Nodes (7): MatchDisplay, .bestVisit, .dartCount, .first9, .lastVisit, .scope, .showsExtraNumbers

### Community 174 - ".chart"
Cohesion: 0.43
Nodes (5): TrainingChartsView, .body, .points, TrainingDayPoint, .id

### Community 175 - "ClockStyle"
Cohesion: 0.29
Nodes (6): ClockStyle, any, doubles, .id, .title, .config

### Community 176 - "GameError"
Cohesion: 0.29
Nodes (6): GameError, .errorDescription, finished, invalidDarts, legEnded, unfinishedVisit

### Community 179 - "RivalSummary"
Cohesion: 0.21
Nodes (10): ProfileCardButtonStyle, ProfileHeadToHeadCard, .body, .total, ProfileStatsCard, .body, .formChart, .matchWord (+2 more)

### Community 180 - "MatchOptions.swift"
Cohesion: 0.33
Nodes (5): EntryStyle, darts, .id, .title, total

### Community 181 - "Avatar"
Cohesion: 0.40
Nodes (4): Avatar, .body, .body, .body

### Community 182 - "CodingKeys"
Cohesion: 0.20
Nodes (10): CodingKeys, email, first, id, last, matchCompletion, photo, profileRevision (+2 more)

### Community 184 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 185 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 186 - "Level"
Cohesion: 0.22
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 187 - "CodingKeys"
Cohesion: 0.13
Nodes (14): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds (+6 more)

### Community 188 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

### Community 191 - "ProfileDotPulse"
Cohesion: 0.20
Nodes (5): ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile

### Community 192 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 193 - ".feedback"
Cohesion: 0.11
Nodes (13): MainTabView, .body, ProfileZoomHost, .closeButton, .micButton, SettingsView, .accountValue, .appearanceTitle (+5 more)

### Community 197 - "BotPortrait"
Cohesion: 0.29
Nodes (5): .hero, BotPortrait, .body, .corner, .info

### Community 198 - "Mode"
Cohesion: 0.25
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

### Community 201 - "Foundation"
Cohesion: 0.13
Nodes (4): ActivityKit, BotStatistics, BotTargetSelector, Foundation

### Community 204 - "Status"
Cohesion: 0.33
Nodes (6): Status, denied, idle, ready, requesting, unavailable

### Community 207 - "StatsView.swift"
Cohesion: 0.08
Nodes (30): historyDay(), HistoryOrder, .id, newest, oldest, .symbol, .title, MatchDetailPage (+22 more)

### Community 213 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

## Knowledge Gaps
- **1076 isolated node(s):** `.id`, `.hidesMatchChrome`, `.ceremonyChromeGap`, `.scoreErrorPresented`, `.correctionPresented` (+1071 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1463 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **19 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `AppStore`, `MatchView`, `Dart`, `SegmentRoseChart`, `TrainingModels.swift`, `SetupView`, `CareerStore`, `NormPoint`, `.offer`, `TrainingRun`, `FriendLink`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `Decodable`, `BotPlayingStyle`, `Match`, `BoardCalibrationTests`, `VisitLog`, `View`, `CareerOverviewView.swift`, `DartiqoAccount`, `MatchDetailView`, `BoardTrack`, `TrainingSession`, `CareerMoneyView`, `CareerMatchResult`, `SetupView.swift`, `.caption`, `VoiceScoreListener`, `TrainingHomeView`, `TrainingKind`, `Aim`, `DartiqoAPI`, `LegCeremonyView`, `BoardCalibration`, `GameConfig`, `.award`, `SetupDraft`, `HeadToHeadStandingView`, `OnlineMatchLink`, `CareerCalendarView`, `SeatDraft`, `Checkout`, `CareerProfileView`, `CommentaryCue`, `RivalRow`, `HistoryView`, `BotProfile`, `TrainingGoal`, `VoiceScoreParser`, `OnlineSession`, `TrainingCategory`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `PlayTime`, `CareerTournamentDetail`, `DoubleInsight`, `PushRegistrar`, `.body`, `TrainingCenterView`, `CoinTossView`, `OnlineHomeView`, `CheckoutStats`, `Match`, `ClassicTrainingSetupView`, `CommentaryTakeRecorder`, `CareerAvatar`, `HeadToHeadPregameView`, `GameOutcome`, `Profile`, `OnlineMatch`, `FriendPicker.swift`, `GhostOffer`, `ContributionGrid`, `BullOffView`, `Theme`, `OnlineRoomView`, `CelebrationFillGIF`, `MatchCompletionLedger`, `TrainingXPBreakdown`, `MatchLiveActivity`, `View`, `H2HOutcome`, `MatchLiveActivityWidget.swift`, `MatchTabAccessory`, `RivalKey`, `DateRangeSheet`, `Phase`, `FriendRecordView`, `LiveMatchState`, `.body`, `AvatarPicker`, `CommentaryRecordView`, `Int`, `FriendsView`, `LoginView.swift`, `CodingKeys`, `AverageScope`, `AppIconPicker`, `MakersNoteView.swift`, `HistoryResultFilter`, `MatchLiveActivityViews.swift`, `ButtonStyle`, `ScoreEntryError`, `ProfileSummary`, `TrainingInfoSheet`, `Probe`, `SettingsView.swift`, `DirectoryPerson`, `GameMode`, `.custom`, `.tapHaptic`, `.adoptLocalServer`, `QuickPlaySheet`, `GhostKind`, `ContentState`, `.progress`, `CompareRow`, `PlayTimeActivityCalendar`, `Int`, `LoginView.swift`, `BotLevel`, `FriendPickerSheet`, `OnlineHistoryRecord`, `PlayTimeLabel`, `Theme.swift`, `.tasks`, `SwiftUI`, `OptionSwitcher`, `Opening`, `.discoverLocalServer`, `HomeHero`, `GhostStyleMemory`, `Color`, `ProfileBadge`, `StatsPeriod`, `HistoryModeFilter`, `StreakSheet`, `HistoryDeleteTarget`, `.player`, `GhostCategory`, `CodingKeys`, `.chart`, `ClockStyle`, `GameError`, `HomeActivityCard`, `RivalSummary`, `MatchOptions.swift`, `Avatar`, `CodingKeys`, `CheckoutStatsView`, `Level`, `CodingKeys`, `Kind`, `ProfileDotPulse`, `ProfileFriendsCard`, `.feedback`, `Mode`, `StatsView.swift`, `MatchScoreboard`, `MatchClock`?**
  _High betweenness centrality (0.484) - this node is a cross-community bridge._
- **Are the 114 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 114 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.id`, `.hidesMatchChrome`, `.ceremonyChromeGap` to the rest of the system?**
  _1076 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `AppStore` be split into smaller, more focused modules?**
  _Cohesion score 0.05254805149003703 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `AppStore`, `MatchView`, `String`, `Dart`, `SegmentRoseChart`, `TrainingModels.swift`, `NormPoint`, `.offer`, `TrainingRun`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `Decodable`, `BotPlayingStyle`, `Match`, `BoardCalibrationTests`, `View`, `MatchDetailView`, `BoardTrack`, `TrainingSession`, `CareerMoneyView`, `Foundation`, `CameraSession`, `CareerMatchResult`, `SetupView.swift`, `.caption`, `TrainingKind`, `Aim`, `LegCeremonyView`, `BoardCalibration`, `GameConfig`, `.award`, `SetupDraft`, `.makePacket`, `HeadToHeadStandingView`, `SeatDraft`, `CareerProfileView`, `BotProfile`, `BoardDetector`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `PlayTime`, `CareerTournamentDetail`, `LaunchDust`, `DoubleInsight`, `.body`, `CoinTossView`, `CheckoutStats`, `ClassicTrainingSetupView`, `CareerAvatar`, `HeadToHeadPregameView`, `GameOutcome`, `DartSample`, `OnlineMatch`, `GhostOffer`, `ContributionGrid`, `ScoringSetup`, `MatchCompletionLedger`, `View`, `LiveMatchState`, `CommentaryRecordView`, `FriendsView`, `ButtonStyle`, `SettingsView.swift`, `.custom`, `.tapHaptic`, `.reading`, `.progress`, `CompareRow`, `LoginView.swift`, `BotLevel`, `HomeHero`, `GhostStyleMemory`, `.chart`, `RivalSummary`, `Level`, `ProfileDotPulse`, `Foundation`?**
  _High betweenness centrality (0.158) - this node is a cross-community bridge._
- **Are the 23 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 23 INFERRED edges - model-reasoned connections that need verification._
- **Should `MatchView` be split into smaller, more focused modules?**
  _Cohesion score 0.04322344322344322 - nodes in this community are weakly interconnected._