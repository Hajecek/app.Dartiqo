# Graph Report - home-screen-profile-redesign-87c5d7  (2026-12-02)

## Corpus Check
- 192 files · ~267,927 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 12 file(s) not represented in the graph (top: .plist 6, (none) 1, .entitlements 1)

## Summary
- 5727 nodes · 17306 edges · 191 communities (172 shown, 19 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1674 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `b2d660bd`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- AppStore
- MatchView
- String
- Dart
- SegmentRoseChart
- Equatable
- SetupView
- CareerStore
- NormPoint
- GhostOffer
- Double
- TrainingRun
- FriendLink
- ManualScorePad
- DartWatch
- CaseIterable
- Decodable
- BotPlayingStyle
- Bool
- BoardCalibrationTests
- VisitLog
- View
- CareerOverviewView.swift
- PrimaryButton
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
- Visit
- .award
- SetupDraft
- .makePacket
- HeadToHeadStandingView
- OnlineMatchLink
- CareerText
- SeatDraft
- Checkout
- DartiqoAccount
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
- BoardMapper
- LaunchDust
- DoubleInsight
- TapOrHoldControl
- PushRegistrar
- .body
- TrainingDefinition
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
- OnlineRules
- .dismiss
- GhostKind
- ContributionGrid
- BullOffView
- Theme
- OnlineRoomView
- .isBust
- CelebrationFillGIF
- Dartiqo
- ScoringSetup
- MatchCompletionLedger
- TrainingXPBreakdown
- MatchLiveActivity
- View
- Commentator
- TrainingCenterView
- MatchLiveActivityWidget.swift
- MatchTabAccessory
- RivalKey
- DateRangeSheet
- Phase
- FriendRecordView
- MatchUpload
- .body
- AvatarPicker
- .feedback
- Int
- ThrowRow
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
- LiveMatchState
- Probe
- ZoomableDartboard
- SettingsView.swift
- NSObject
- GameMode
- .custom
- .tapHaptic
- .adoptLocalServer
- QuickPlaySheet
- OnlineJoinView
- HistoryRowPlace
- ContentState
- .reading
- .progress
- VisitDetailView
- CompareRow
- PlayTimeActivityCalendar
- GameConfig
- LiveMatchSync
- BotLevel
- RootView
- OnlineHistoryRecord
- PlayTimeLabel
- PreviewSupport
- Theme.swift
- .tasks
- SwiftUI
- CodingKeys
- TouchDownControl
- Opening
- Kind
- TrainingFeedback
- Match
- HomeHero
- TrainingSetupView
- Color
- ProfileBadge
- XCTestCase
- StatsPeriod
- HistoryModeFilter
- BiometryKind
- StreakSheet
- OnlineMatchDecodeTests
- HistoryDeleteTarget
- .player
- ClipFilter
- LogoutConfirmation
- BotStatistics
- ProfilePhotoUpdate
- .chart
- BlockLabelStyle
- RivalSummary
- AvatarPressStyle
- MatchLiveActivityWidget
- Level
- CodingKeys
- ProfileDotPulse
- ProfileFriendsCard
- BotPortrait
- Mode
- .aim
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

## Communities (191 total, 19 thin omitted)

### Community 0 - "AppStore"
Cohesion: 0.05
Nodes (27): AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .commentator, .currentTrainingPlan, .favoriteTrainingIDs (+19 more)

### Community 1 - "MatchView"
Cohesion: 0.04
Nodes (31): CameraHit, CeremonyFade, MatchView, .appIsActive, .body, .botTaskKey, .ceremonyChromeGap, .clockRuns (+23 more)

### Community 2 - "String"
Cohesion: 0.06
Nodes (53): CareerAPI, AbilityPreview, Empty, Failure, ForecastResponse, ListResponse, MatchResponse, StateResponse (+45 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (13): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .score, .targets (+5 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (25): triples, singles, Path, .body, BoardFace, BoardInteractionModifier, TouchDartboard, .body (+17 more)

### Community 5 - "Equatable"
Cohesion: 0.07
Nodes (49): .snapshot, MatchCompletionSnapshot, .decided, AchievementUnlock, AimTally, .id, .rate, SegmentPick (+41 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (59): OptionSwitcher, .body, .chips, SetupView, .advanceHint, .advanceSymbol, .advanceTitle, .canAddSeat (+51 more)

### Community 7 - "CareerStore"
Cohesion: 0.05
Nodes (32): CareerPlayerDetail, CareerStats, PhotoCredit, CareerMetric, .body, CareerNewsView, CareerPlayerView, .body (+24 more)

### Community 8 - "NormPoint"
Cohesion: 0.06
Nodes (21): CalibrationPoints, BoardCalibrationView, .autoSections, .body, .canSave, .help, .manualSections, .menu (+13 more)

### Community 9 - "GhostOffer"
Cohesion: 0.09
Nodes (18): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+10 more)

### Community 10 - "Double"
Cohesion: 0.11
Nodes (13): BoardRings, Double, Homography, LinearSolve, PlaneFit, BoardRefiner, Crossing, Result (+5 more)

### Community 11 - "TrainingRun"
Cohesion: 0.24
Nodes (5): TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult

### Community 12 - "FriendLink"
Cohesion: 0.08
Nodes (24): FriendActionButton, .body, FriendCopy, FriendDirectory, .ready, FriendInboxView, .body, .loadingRow (+16 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (37): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, InstantPressButton (+29 more)

### Community 14 - "DartWatch"
Cohesion: 0.07
Nodes (16): BoardAnchors, .outers, .anchors, NormPoint, .isUsable, BoardGrid, DartAxis, Pose (+8 more)

### Community 15 - "CaseIterable"
Cohesion: 0.06
Nodes (30): EntryStyle, darts, .id, .title, total, TrainingGoal, average, checkouts (+22 more)

### Community 16 - "Decodable"
Cohesion: 0.08
Nodes (51): AchievementsResponse, CalendarResponse, NewsResponse, CareerAchievement, .id, CareerCalendarItem, .isMine, .month (+43 more)

### Community 17 - "BotPlayingStyle"
Cohesion: 0.07
Nodes (19): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+11 more)

### Community 18 - "Bool"
Cohesion: 0.14
Nodes (5): VoiceScoreMode, darts, .id, .title, total

### Community 19 - "BoardCalibrationTests"
Cohesion: 0.08
Nodes (8): BoardVision, VisionFrame, .bufferAspect, .cropsSides, .previewAspect, BoardCalibrationTests, Scene, .frame

### Community 20 - "VisitLog"
Cohesion: 0.13
Nodes (13): LegSheet, .id, ThrowLine, Kind, open, visit, VisitLog, .body (+5 more)

### Community 21 - "View"
Cohesion: 0.09
Nodes (22): BoardLens, fields, heat, .id, impacts, .symbol, .title, BoardLensPicker (+14 more)

### Community 22 - "CareerOverviewView.swift"
Cohesion: 0.07
Nodes (35): .parts, CareerDateBadge, .body, CareerDateSheet, .body, CareerMeter, .body, .color (+27 more)

### Community 23 - "PrimaryButton"
Cohesion: 0.10
Nodes (4): DartiqoApp, .body, PrimaryButton, .signedOut

### Community 24 - "MatchDetailView"
Cohesion: 0.14
Nodes (14): BarItem, .id, BarList, .body, czech(), MatchDetailView, .infoCard, .legList (+6 more)

### Community 25 - "BoardTrack"
Cohesion: 0.12
Nodes (17): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+9 more)

### Community 26 - "TrainingSession"
Cohesion: 0.05
Nodes (26): TrainingEngine, TrainingAction, dart, ready, TrainingConfig, TrainingSession, .trainingAccuracy, .trainingPlayed (+18 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (28): CareerMoneyView, .body, Flow, .id, Point, .id, .results, CareerTransactionRow (+20 more)

### Community 28 - "Foundation"
Cohesion: 0.10
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "CameraSession"
Cohesion: 0.08
Nodes (12): VisionMode, calibrate, score, .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer (+4 more)

### Community 30 - "CareerMatchResult"
Cohesion: 0.07
Nodes (19): CareerMatchView, .body, CareerMatchResult, .background, .body, .currentScore, .detail, .footnote (+11 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.07
Nodes (31): ClosedRange, .coinPlayers, BullPins, .animatableData, .body, Pin, ChoiceCard, ChoicePill (+23 more)

### Community 32 - ".caption"
Cohesion: 0.09
Nodes (22): .expanded, AppFont, .score, .header, .missing, .card, BoardStats, .total (+14 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.07
Nodes (33): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingHomeView (+25 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Aim"
Cohesion: 0.08
Nodes (26): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+18 more)

### Community 37 - "DartiqoAPI"
Cohesion: 0.10
Nodes (9): DartiqoAPI, OnlineFailure, .errorDescription, OnlineMatch, .isHost, .isLive, .isOpen, .isPublic (+1 more)

### Community 38 - "LegCeremonyView"
Cohesion: 0.07
Nodes (30): LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body, .checkoutCard (+22 more)

### Community 39 - "BoardCalibration"
Cohesion: 0.09
Nodes (13): BoardCalibration, .cameraSpace, .draft, .isCalibrated, .isCameraMapped, .tiltRatio, CameraHitChips, .body (+5 more)

### Community 40 - "Visit"
Cohesion: 0.10
Nodes (20): .inputDescription, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentPlayer, .currentState (+12 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "SetupDraft"
Cohesion: 0.11
Nodes (18): SetupDraft, .includesMe, Avatar, .body, Theme, .header, .hero, .body (+10 more)

### Community 43 - ".makePacket"
Cohesion: 0.09
Nodes (9): CoreImage, CoreVideo, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardLabels (+1 more)

### Community 44 - "HeadToHeadStandingView"
Cohesion: 0.07
Nodes (30): HeatmapView, .body, HeadToHeadStandingView, .boardsCard, .body, .cardFill, .debutMark, .debutNote (+22 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.11
Nodes (10): .activeMatch, .botIsThrowing, .holdingBotVisit, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID (+2 more)

### Community 46 - "CareerText"
Cohesion: 0.06
Nodes (24): CareerText, CareerCalendarView, .body, .emptyText, .emptyTitle, Filter, all, .id (+16 more)

### Community 47 - "SeatDraft"
Cohesion: 0.07
Nodes (21): BotChoice, .isCustom, Gaussian, ResolvedBot, .isCustom, ClockStyle, any, doubles (+13 more)

### Community 48 - "Checkout"
Cohesion: 0.10
Nodes (18): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+10 more)

### Community 49 - "DartiqoAccount"
Cohesion: 0.13
Nodes (6): DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, MatchSync

### Community 50 - "CommentaryCue"
Cohesion: 0.06
Nodes (28): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+20 more)

### Community 51 - "RivalRow"
Cohesion: 0.10
Nodes (26): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .rivals (+18 more)

### Community 52 - "HistoryView"
Cohesion: 0.09
Nodes (19): czechCount(), HistoryMonth, HistoryPressStyle, HistoryView, .archiveEmpty, .deleteAlertMessage, .deleteAlertTitle, .deleteConfirmTitle (+11 more)

### Community 53 - "BotProfile"
Cohesion: 0.24
Nodes (3): BotCheckoutEngine, BotProfile, .stride

### Community 54 - "TrainingGoal"
Cohesion: 0.14
Nodes (5): TrainingCoach, TrainingPlans, TrainingRecommendation, .id, TrainingRNG

### Community 55 - "VoiceScoreParser"
Cohesion: 0.14
Nodes (6): VoiceScoreCommand, bust, darts, total, VoiceScoreParser, VoiceScoreParserTests

### Community 56 - "OnlineSession"
Cohesion: 0.17
Nodes (4): OnlineLobbySettings, .invitesSection, OnlineSession, .api

### Community 57 - "BoardDetector"
Cohesion: 0.18
Nodes (11): BoardDetection, .score, BoardDetector, Number, Ray, Run, .isPure, .isRed (+3 more)

### Community 58 - "TrainingCategory"
Cohesion: 0.14
Nodes (13): TrainingCategory, accuracy, adaptive, checkout, daily, doubles, endurance, .id (+5 more)

### Community 59 - "HeadToHead"
Cohesion: 0.09
Nodes (23): H2HFormPoint, H2HOutcome, draw, .id, loss, .short, .title, win (+15 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.10
Nodes (18): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmedChoice, .customDials, .heroSubtitle (+10 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.10
Nodes (14): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+6 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.13
Nodes (13): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+5 more)

### Community 63 - "PlayTime"
Cohesion: 0.15
Nodes (19): PlayTime, .activeDays, .busiestDay, .perActiveDay, .perMatch, .total, .playTimeSoloSegments, PlayTimeCard (+11 more)

### Community 64 - "CareerTournamentDetail"
Cohesion: 0.11
Nodes (11): CareerTournamentDetail, Reference, CareerAvatar, .body, .hue, .initials, Array, CareerMatchRow (+3 more)

### Community 65 - "BoardMapper"
Cohesion: 0.22
Nodes (6): BoardMapper, .isReady, .quality, CalibrationQuality, BoardGeometry, .body

### Community 66 - "LaunchDust"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 67 - "DoubleInsight"
Cohesion: 0.06
Nodes (24): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+16 more)

### Community 68 - "TapOrHoldControl"
Cohesion: 0.11
Nodes (6): TapOrHoldControl, Phase, dragged, held, pressing, TapOrHoldOverlay

### Community 70 - ".body"
Cohesion: 0.29
Nodes (6): CareerMovement, .body, CareerRankingRow, .body, CareerRankingsView, .body

### Community 71 - "TrainingDefinition"
Cohesion: 0.18
Nodes (9): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingDefinition, TrainingOptions (+1 more)

### Community 72 - "CoinTossView"
Cohesion: 0.12
Nodes (19): Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront(), CoinTossPlayer (+11 more)

### Community 73 - "OnlineHomeView"
Cohesion: 0.11
Nodes (13): OnlineLobby, OnlineHomeView, .body, .hall, .hallMenu, .lobbyList, .mine, OnlineRoute (+5 more)

### Community 74 - "CheckoutStats"
Cohesion: 0.08
Nodes (20): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+12 more)

### Community 75 - "Match"
Cohesion: 0.08
Nodes (7): BoardDetailSelection, .id, MatchColors, .matchCovers, .progressSheet, TurnSnapshot, .dartTitle

### Community 76 - "ClassicTrainingSetupView"
Cohesion: 0.11
Nodes (19): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, Setting, accuracy, checkoutHint (+11 more)

### Community 79 - "CareerAvatar"
Cohesion: 0.14
Nodes (8): CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body, .list, OpenCareer

### Community 80 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 81 - "GameOutcome"
Cohesion: 0.10
Nodes (21): GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill, practice (+13 more)

### Community 82 - "Profile"
Cohesion: 0.06
Nodes (19): .content, AppSection, games, home, play, training, DartiqoPersonHit, JSONDocument (+11 more)

### Community 83 - "DartSample"
Cohesion: 0.11
Nodes (8): CoreGraphics, DartLearning, DartSample, .cameraAccuracy, CalibrationDemo, Frame, .isOn, simd

### Community 84 - "OnlineRules"
Cohesion: 0.11
Nodes (21): OnlineBoard, .thrownDarts, OnlineInvite, .rules, .summary, .playRules, OnlineLobbyInvite, .id (+13 more)

### Community 85 - ".dismiss"
Cohesion: 0.05
Nodes (32): Contacts, ContactsUI, .body, .confirmBar, ContactPicker, Coordinator, Draft, fetchedAvatar() (+24 more)

### Community 86 - "GhostKind"
Cohesion: 0.05
Nodes (38): GhostCategory, day, form, .id, match, record, smart, .title (+30 more)

### Community 87 - "ContributionGrid"
Cohesion: 0.14
Nodes (12): MatchPoint, Components, ContributionCell, .id, ContributionGrid, ContributionWeek, Day, .id (+4 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "Theme"
Cohesion: 0.12
Nodes (14): DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick, random (+6 more)

### Community 90 - "OnlineRoomView"
Cohesion: 0.10
Nodes (9): OnlineLiveMatch, .body, OnlineRoomView, .body, .leaveAction, .leaveTitle, .lobbyChrome, .match (+1 more)

### Community 92 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (6): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body, ImageIO

### Community 93 - "Dartiqo"
Cohesion: 0.15
Nodes (4): Dartiqo, DartiqoTests, Testing, XCTest

### Community 95 - "MatchCompletionLedger"
Cohesion: 0.15
Nodes (9): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, MatchCompletionOutcome, abandoned (+1 more)

### Community 96 - "TrainingXPBreakdown"
Cohesion: 0.20
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 98 - "View"
Cohesion: 0.09
Nodes (8): PanelChip, ScoringDartboard, .body, VisitHoldSummaryCard, MatchXPBreakdownSheet, HitMissPad, .body, .input

### Community 99 - "Commentator"
Cohesion: 0.11
Nodes (17): Commentator, custom, .id, system, .title, .body, CommentaryCopy, CommentaryStudioLink (+9 more)

### Community 100 - "TrainingCenterView"
Cohesion: 0.17
Nodes (11): .streakToolbarButton, .hero, .summary, TrainingCenterView, .divider, .progressCard, .suggestionsSection, TrainingDaily (+3 more)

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
Nodes (13): FriendBanner, .body, FriendCardModifier, .radius, .notices, FriendPersonRow, .body, FriendRecordView (+5 more)

### Community 107 - "MatchUpload"
Cohesion: 0.38
Nodes (9): MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap, PlayerLine (+1 more)

### Community 108 - ".body"
Cohesion: 0.09
Nodes (10): SetupStep, game, opening, rules, .title, .body, .flow, .matchSummary (+2 more)

### Community 109 - "AvatarPicker"
Cohesion: 0.05
Nodes (25): PlayerStatsSheetController, PlayerStatsSheetLock, AvatarArtwork, AvatarFace, .body, AvatarMorph, .animatableData, .body (+17 more)

### Community 110 - ".feedback"
Cohesion: 0.06
Nodes (30): MainTabView, .body, samples, ProfileZoomHost, .closeButton, CommentaryRecordView, .body, .canPlay (+22 more)

### Community 111 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 112 - "ThrowRow"
Cohesion: 0.18
Nodes (14): czechWord(), DartTile, .body, .tileFill, ThrowRow, .body, .darts, .isOpen (+6 more)

### Community 113 - "LoginView.swift"
Cohesion: 0.08
Nodes (22): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+14 more)

### Community 114 - "CodingKeys"
Cohesion: 0.04
Nodes (45): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+37 more)

### Community 115 - "AverageScope"
Cohesion: 0.08
Nodes (22): AverageScope, both, .detail, hidden, .id, leg, match, perLeg (+14 more)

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

### Community 120 - "ButtonStyle"
Cohesion: 0.25
Nodes (3): HomePressStyle, HomeRowPressStyle, StudioPressStyle

### Community 121 - "ScoreEntryError"
Cohesion: 0.11
Nodes (18): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+10 more)

### Community 122 - "ProfileSummary"
Cohesion: 0.10
Nodes (26): TrainingAchievements, Milestone, .id, MilestonesView, .body, ProfileChrome, ProfileGroup, .body (+18 more)

### Community 123 - "InactivityLockTests"
Cohesion: 0.13
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 124 - "LiveMatchState"
Cohesion: 0.30
Nodes (4): LiveMatchState, PlayerLine, VisitLine, LiveMatchStateTests

### Community 125 - "Probe"
Cohesion: 0.11
Nodes (3): LocalServerDiscovery, Probe, Network

### Community 126 - "ZoomableDartboard"
Cohesion: 0.29
Nodes (5): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls

### Community 127 - "SettingsView.swift"
Cohesion: 0.05
Nodes (53): CalibrationPage, .body, .calibration, .mapped, .statusCard, CalibrationSettingsSection, .body, CommentatorPage (+45 more)

### Community 129 - "GameMode"
Cohesion: 0.11
Nodes (15): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+7 more)

### Community 131 - ".tapHaptic"
Cohesion: 0.15
Nodes (14): AnimatedLogo, .body, HomeHeroBackground, .body, HomeView, .actionGrid, .averageText, .body (+6 more)

### Community 133 - "QuickPlaySheet"
Cohesion: 0.23
Nodes (6): HomeActivityCard, .body, QuickPlayOption, QuickPlaySheet, .body, .options

### Community 134 - "OnlineJoinView"
Cohesion: 0.18
Nodes (5): OnlineJoinView, .body, .codeField, .complete, .joinBar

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
Cohesion: 0.24
Nodes (5): PlayerLevel, .growthLabel, .level, .levelProgress, PlayerLevelTests

### Community 139 - "VisitDetailView"
Cohesion: 0.24
Nodes (6): VisitDetailView, .body, .index, .player, .round, VisitLogPreview

### Community 140 - "CompareRow"
Cohesion: 0.25
Nodes (9): CompareRow, .id, .leader, .split, CompareTable, .body, DuelCard, .body (+1 more)

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.30
Nodes (5): PlayTimeActivityCalendar, .body, .monthBars, MonthGroup, .visibleHint

### Community 142 - "GameConfig"
Cohesion: 0.09
Nodes (15): GameConfig, handicaps, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs (+7 more)

### Community 144 - "BotLevel"
Cohesion: 0.17
Nodes (12): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+4 more)

### Community 145 - "RootView"
Cohesion: 0.22
Nodes (8): RootView, .body, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, PrivacyCover, .body

### Community 146 - "OnlineHistoryRecord"
Cohesion: 0.23
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 149 - "Theme.swift"
Cohesion: 0.12
Nodes (12): DartboardArt, EmptyCard, .body, Eyebrow, .body, StatTile, .body, Surface (+4 more)

### Community 150 - ".tasks"
Cohesion: 0.16
Nodes (10): DailyChallengeSheet, .body, HomeCell, .body, HomeRing, .body, .dailyToolbarButton, .moreGroup (+2 more)

### Community 151 - "SwiftUI"
Cohesion: 0.08
Nodes (18): ActivityKit, AVFoundation, Combine, EnvironmentValues, BotThrowModel, Array, Notification.Name, StudioGroup (+10 more)

### Community 152 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, doubleIn, format, legsToWin, mode, options, outRule, setsToWin (+1 more)

### Community 154 - "Opening"
Cohesion: 0.18
Nodes (10): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+2 more)

### Community 155 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 156 - "TrainingFeedback"
Cohesion: 0.22
Nodes (9): TrainingFeedback, advance, bust, checkout, halved, hit, life, miss (+1 more)

### Community 157 - "Match"
Cohesion: 0.25
Nodes (3): Match, .currentDarts, .liveProjection

### Community 158 - "HomeHero"
Cohesion: 0.16
Nodes (15): CountingNumber, .animatableData, .body, FeaturePreview, .body, HomeDots, .body, HomeHero (+7 more)

### Community 159 - "TrainingSetupView"
Cohesion: 0.39
Nodes (3): TrainingSetupView, .cricketDefaults, .options

### Community 160 - "Color"
Cohesion: 0.15
Nodes (16): DartChip, .body, .tint, RateRing, .body, .text, scoreBandColor(), SummaryHero (+8 more)

### Community 161 - "ProfileBadge"
Cohesion: 0.20
Nodes (12): FriendFace, .body, .tint, ProfileBadge, .body, .initials, ProfileBadgeRays, .body (+4 more)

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
Cohesion: 0.23
Nodes (8): .dateText, StreakDay, .id, StreakSheet, .body, .days, .streak, .todayDone

### Community 168 - "HistoryDeleteTarget"
Cohesion: 0.22
Nodes (8): HistoryDeleteTarget, .id, match, training, .detailHero, MatchScoreline, .body, .order

### Community 169 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 170 - "ClipFilter"
Cohesion: 0.29
Nodes (7): ClipFilter, all, .id, missing, ready, .symbol, .title

### Community 171 - "LogoutConfirmation"
Cohesion: 0.25
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 173 - "ProfilePhotoUpdate"
Cohesion: 0.50
Nodes (4): ProfilePhotoUpdate, clear, dataURL, unchanged

### Community 174 - ".chart"
Cohesion: 0.36
Nodes (6): Charts, TrainingChartsView, .body, .points, TrainingDayPoint, .id

### Community 179 - "RivalSummary"
Cohesion: 0.40
Nodes (4): ProfileHeadToHeadCard, .body, .total, RivalSummary

### Community 183 - "AvatarPressStyle"
Cohesion: 0.22
Nodes (5): AvatarPressStyle, ProfileCardButtonStyle, .body, .body, ProfileRowButtonStyle

### Community 185 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 186 - "Level"
Cohesion: 0.22
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 187 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds (+1 more)

### Community 191 - "ProfileDotPulse"
Cohesion: 0.17
Nodes (6): ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile, ProfileLink

### Community 192 - "ProfileFriendsCard"
Cohesion: 0.39
Nodes (4): .yearMonthTotals, ProfileFriendsCard, .body, .empty

### Community 197 - "BotPortrait"
Cohesion: 0.29
Nodes (5): .hero, BotPortrait, .body, .corner, .info

### Community 198 - "Mode"
Cohesion: 0.29
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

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
- **1077 isolated node(s):** `all`, `wins`, `losses`, `.id`, `.symbol` (+1072 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1464 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **19 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `AppStore`, `MatchView`, `Dart`, `SegmentRoseChart`, `Equatable`, `SetupView`, `CareerStore`, `NormPoint`, `GhostOffer`, `TrainingRun`, `FriendLink`, `ManualScorePad`, `DartWatch`, `CaseIterable`, `Decodable`, `BotPlayingStyle`, `Bool`, `VisitLog`, `View`, `CareerOverviewView.swift`, `PrimaryButton`, `MatchDetailView`, `BoardTrack`, `TrainingSession`, `CareerMoneyView`, `CareerMatchResult`, `SetupView.swift`, `.caption`, `VoiceScoreListener`, `TrainingHomeView`, `TrainingKind`, `Aim`, `DartiqoAPI`, `LegCeremonyView`, `BoardCalibration`, `Visit`, `.award`, `SetupDraft`, `HeadToHeadStandingView`, `OnlineMatchLink`, `CareerText`, `SeatDraft`, `Checkout`, `DartiqoAccount`, `CommentaryCue`, `RivalRow`, `HistoryView`, `BotProfile`, `TrainingGoal`, `VoiceScoreParser`, `OnlineSession`, `TrainingCategory`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `PlayTime`, `CareerTournamentDetail`, `BoardMapper`, `DoubleInsight`, `PushRegistrar`, `.body`, `TrainingDefinition`, `CoinTossView`, `OnlineHomeView`, `CheckoutStats`, `Match`, `ClassicTrainingSetupView`, `CommentaryTakeRecorder`, `CareerAvatar`, `HeadToHeadPregameView`, `GameOutcome`, `Profile`, `OnlineRules`, `.dismiss`, `GhostKind`, `ContributionGrid`, `BullOffView`, `Theme`, `OnlineRoomView`, `CelebrationFillGIF`, `MatchCompletionLedger`, `TrainingXPBreakdown`, `MatchLiveActivity`, `View`, `Commentator`, `TrainingCenterView`, `MatchLiveActivityWidget.swift`, `MatchTabAccessory`, `RivalKey`, `DateRangeSheet`, `Phase`, `FriendRecordView`, `MatchUpload`, `.body`, `AvatarPicker`, `.feedback`, `Int`, `ThrowRow`, `LoginView.swift`, `CodingKeys`, `AverageScope`, `AppIconPicker`, `MakersNoteView.swift`, `HistoryResultFilter`, `MatchLiveActivityViews.swift`, `ScoreEntryError`, `ProfileSummary`, `LiveMatchState`, `Probe`, `SettingsView.swift`, `GameMode`, `.custom`, `.tapHaptic`, `.adoptLocalServer`, `QuickPlaySheet`, `OnlineJoinView`, `ContentState`, `.progress`, `VisitDetailView`, `CompareRow`, `PlayTimeActivityCalendar`, `GameConfig`, `LiveMatchSync`, `BotLevel`, `OnlineHistoryRecord`, `PlayTimeLabel`, `Theme.swift`, `.tasks`, `CodingKeys`, `Opening`, `Kind`, `TrainingFeedback`, `HomeHero`, `Color`, `ProfileBadge`, `StatsPeriod`, `HistoryModeFilter`, `BiometryKind`, `StreakSheet`, `HistoryDeleteTarget`, `.player`, `ClipFilter`, `ProfilePhotoUpdate`, `.chart`, `RivalSummary`, `Level`, `CodingKeys`, `ProfileDotPulse`, `ProfileFriendsCard`, `Mode`, `StatsView.swift`, `MatchScoreboard`, `MatchClock`?**
  _High betweenness centrality (0.495) - this node is a cross-community bridge._
- **Are the 114 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 114 INFERRED edges - model-reasoned connections that need verification._
- **What connects `all`, `wins`, `losses` to the rest of the system?**
  _1077 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `AppStore` be split into smaller, more focused modules?**
  _Cohesion score 0.053009883198562445 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `AppStore`, `MatchView`, `.custom`, `Dart`, `String`, `Equatable`, `SegmentRoseChart`, `CareerStore`, `NormPoint`, `.reading`, `GhostOffer`, `.progress`, `TrainingRun`, `ManualScorePad`, `DartWatch`, `FriendLink`, `BotLevel`, `BotPlayingStyle`, `Decodable`, `BoardCalibrationTests`, `CompareRow`, `.tasks`, `MatchDetailView`, `BoardTrack`, `TrainingSession`, `CareerMoneyView`, `Foundation`, `CameraSession`, `CareerMatchResult`, `SetupView.swift`, `HomeHero`, `.caption`, `Color`, `TrainingKind`, `Aim`, `LegCeremonyView`, `BoardCalibration`, `Visit`, `.award`, `SetupDraft`, `.makePacket`, `BotStatistics`, `HeadToHeadStandingView`, `.chart`, `SeatDraft`, `CommentaryCue`, `BotProfile`, `BoardDetector`, `Level`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `PlayTime`, `CareerTournamentDetail`, `BoardMapper`, `ProfileDotPulse`, `DoubleInsight`, `LaunchDust`, `CoinTossView`, `CheckoutStats`, `Match`, `ClassicTrainingSetupView`, `CareerAvatar`, `HeadToHeadPregameView`, `DartSample`, `ContributionGrid`, `ScoringSetup`, `MatchCompletionLedger`, `View`, `Commentator`, `MatchUpload`, `LoginView.swift`, `ProfileSummary`, `LiveMatchState`, `SettingsView.swift`?**
  _High betweenness centrality (0.139) - this node is a cross-community bridge._
- **Are the 23 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 23 INFERRED edges - model-reasoned connections that need verification._
- **Should `MatchView` be split into smaller, more focused modules?**
  _Cohesion score 0.03927068723702665 - nodes in this community are weakly interconnected._