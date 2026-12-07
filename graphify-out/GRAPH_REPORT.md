# Graph Report - design-unify-app-3d4d41  (2026-12-07)

## Corpus Check
- 234 files · ~359,480 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 17 file(s) not represented in the graph (top: .plist 6, (none) 2, .mlmodel 2)

## Summary
- 7090 nodes · 21651 edges · 237 communities (211 shown, 26 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 2068 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `ea480fe9`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- CameraScoreView
- TrainingFeedback
- AppStore
- Dart
- SegmentRoseChart
- Aim
- SetupView
- LiveMatchState
- Painter
- GhostOffer
- View
- TrainingRun
- OutRule
- ManualScorePad
- DartWatch
- TrainingPlayView
- TrainingGoal
- BotPlayingStyle
- CareerHomeView
- OnlineSession
- VisitLog
- ScoringSurface
- CareerState
- RankedHomeView
- CareerPlayerDetail
- BoardFrameAnalyzer
- .find
- CareerMoneyView
- Foundation
- SeatDraft
- VoiceScoreListener
- SetupView.swift
- CareerStore
- dataset.py
- TrainingHomeView
- TrainingKind
- Int
- PlayTime
- DartShot
- .make
- Double
- .award
- CareerRoute
- CoinTossView
- MatchDetailView
- OnlineMatchLink
- GameConfig
- .project
- Checkout
- OnlineRoomView
- MatchCompletionTests
- CommentaryCue
- HistoryView
- BoardReference
- FriendRecordView
- HeadToHeadStandingView
- LoginView
- Double
- SIMD2
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- XCTestCase
- MatchCompletionLedger
- View
- CareerMatchResult
- ClassicTrainingSetupView
- Foundation
- .data
- Sendable
- StatsView.swift
- ContentState
- CelebrationFillGIF
- CheckoutStats
- DoubleInsight
- HomeView.swift
- CommentaryTakeRecorder
- train.py
- DartiqoAccount
- GameMode
- CareerTimeTravelView
- .dismiss
- GhostKind
- HeadToHeadPregameView
- CareerTournamentView
- GameMode
- ViewModifier
- BullOffView
- evaluate.py
- .isBust
- TearOff
- SettingsView.swift
- CommentaryLibrary
- ScoringSetup
- CommentaryRecordView
- CareerSkill
- MatchLiveActivity
- IslandPullRefresh
- MatchView
- ProfileDotPulse
- MatchLiveActivityWidget.swift
- VisionNetwork
- .render
- DateRangeSheet
- AverageScope
- Commentator
- TrainingInfoSheet
- .playTime
- AvatarPicker
- DartTipModel
- TrainingDefinition
- BoardCalibrationView
- ShakeView
- CareerCalendarItem
- TapOrHoldControl
- BotChoice
- MakersNoteView.swift
- View
- BoardPointModel
- DirectoryPerson
- OnlineHistoryRecord
- Dartiqo
- CareerRankingPage
- RankedLeague
- .make
- FriendRecordView
- Equatable
- Path
- TrainingXPBreakdown
- MatchTabAccessory
- CommentaryLibraryView
- NormPoint
- FriendInboxView
- LaunchView
- LegCeremonyView
- Coordinator
- .body
- RivalRow
- .reading
- CodingKeys
- PlayTimeActivityCalendar
- ProfileCardButtonStyle
- Pick
- .tasks
- Int
- CodingKeys
- PlayTimeLabel
- Identifiable
- Match
- RankedSearchView
- ProfileView
- MatchLiveActivityViews.swift
- .data
- Color
- MatchHistoryRow
- Color
- .display
- FriendPickerSheet
- HistoryModeFilter
- InactivityLockTests
- ZoomableDartboard
- Bool
- StatsPeriod
- .caption
- PreviewSupport
- QuickPlaySheet
- SmoothExpand
- Opening
- DartTipTests
- Theme
- HomeHero
- OnlineMatch
- TrainingSetupView
- PairDataset
- LogoutConfirmation
- AppStore.swift
- CareerLiveSimView
- .chart
- TouchDownControl
- CameraSession
- DartSample
- Theme.swift
- pairs.py
- StreakSheet
- PlayerStatsSheetController
- FriendDirectory
- FriendsView
- .aim
- MapState
- SwiftUI
- CalibrationDemo
- CGFloat
- Kind
- CareerSummary
- MatchUpload
- CareerCreateView
- CareerProfileView
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- MatchScoreBanner
- BoardDataset
- MatchSettingsSheet
- LegChips
- DuelRow
- CareerTimeBar
- HeadToHeadProfileEntry
- Color
- .player
- HeadToHead
- .dismiss
- Phase
- DartVision
- RivalSummary
- ProfilePhotoUpdate
- HomeHeroBackground
- Kind
- String
- README.md
- ProfileFriendsCard
- ShareSheet
- Context
- ScoreEntryField
- MatchLiveActivityWidget
- Tab
- SkillChart
- MatchDetailPage
- Match
- Phase
- VisitScore
- Decodable
- HomeActivityCard
- MatchScoreboard
- BotStatistics
- board.py
- MatchClock
- GameConfig

## God Nodes (most connected - your core abstractions)
1. `Dart` - 305 edges
2. `AppStore` - 303 edges
3. `MatchView` - 244 edges
4. `SetupView` - 165 edges
5. `Theme` - 97 edges
6. `RankedSearchView` - 81 edges
7. `OutRule` - 80 edges
8. `StoredData` - 79 edges
9. `GameConfig` - 79 edges
10. `TrainingPlayView` - 72 edges

## Surprising Connections (you probably didn't know these)
- `Opravy z aplikace` --references--> `TipSamples`  [INFERRED]
  Tools/DartVision/README.md → Dartiqo/Core/Board/DartShot.swift
- `Postup` --references--> `BoardPointTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/BoardPointTests.swift
- `Postup` --references--> `DartTipTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/DartTipTests.swift
- `.historyMatches` --references--> `HeadToHead`  [INFERRED]
  Dartiqo/Features/Stats/HeadToHeadView.swift → Dartiqo/Core/Game/HeadToHead.swift
- `.totalWins` --references--> `HeadToHead`  [INFERRED]
  Dartiqo/Features/Stats/HeadToHeadView.swift → Dartiqo/Core/Game/HeadToHead.swift

## Import Cycles
- None detected.

## Communities (237 total, 26 thin omitted)

### Community 0 - "CameraScoreView"
Cohesion: 0.08
Nodes (31): BoardCalibration, .cameraSpace, .isCalibrated, .isCameraMapped, CameraHit, .needsCheck, CameraHitChips, .body (+23 more)

### Community 1 - "TrainingFeedback"
Cohesion: 0.22
Nodes (9): TrainingFeedback, advance, bust, checkout, halved, hit, life, miss (+1 more)

### Community 2 - "AppStore"
Cohesion: 0.05
Nodes (33): MainTabView, .content, AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .cameraAccuracy (+25 more)

### Community 3 - "Dart"
Cohesion: 0.05
Nodes (10): BoardGeometry, MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .targets (+2 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (27): triples, singles, Path, .body, BoardFace, TouchDartboard, .body, .body (+19 more)

### Community 5 - "Aim"
Cohesion: 0.09
Nodes (26): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+18 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (51): GameMode, .tileColors, PlayView, .body, PressScale, SetupStep, game, opening (+43 more)

### Community 7 - "LiveMatchState"
Cohesion: 0.14
Nodes (6): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, LiveMatchStateTests

### Community 9 - "GhostOffer"
Cohesion: 0.09
Nodes (17): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+9 more)

### Community 10 - "View"
Cohesion: 0.09
Nodes (11): MatchColors, MatchSavedSplash, .backdrop, .badge, .body, .card, .meshPoints, .matchCanvas (+3 more)

### Community 11 - "TrainingRun"
Cohesion: 0.26
Nodes (5): TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult

### Community 12 - "OutRule"
Cohesion: 0.21
Nodes (10): BotCheckoutEngine, BotProfile, OutRule, .detail, double, .id, master, .shortTitle (+2 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.05
Nodes (49): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .body (+41 more)

### Community 14 - "DartWatch"
Cohesion: 0.11
Nodes (16): Sampler, DartBlobs, Scan, Tip, DartWatch, Absorb, dart, fresh (+8 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.08
Nodes (19): TrainingColors, TrainingPlayView, .body, .bottomBar, .cameraReady, .canEditThrownDarts, .canUndo, .checkoutRemaining (+11 more)

### Community 16 - "TrainingGoal"
Cohesion: 0.15
Nodes (3): TrainingCoach, TrainingPlans, TrainingRNG

### Community 17 - "BotPlayingStyle"
Cohesion: 0.04
Nodes (31): Bot, .averageText, .tuning, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotDifficulty (+23 more)

### Community 18 - "CareerHomeView"
Cohesion: 0.18
Nodes (7): CareerHomeView, .body, .content, .header, .newCareerCard, CareerRowPressStyle, CareerTilePressStyle

### Community 19 - "OnlineSession"
Cohesion: 0.05
Nodes (38): OnlineLobby, OnlineHeader, .body, OnlineNotice, .body, OnlinePill, .body, OnlineSectionHeader (+30 more)

### Community 20 - "VisitLog"
Cohesion: 0.08
Nodes (31): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, Kind (+23 more)

### Community 21 - "ScoringSurface"
Cohesion: 0.15
Nodes (9): ScoringSurface, board, camera, grid, .icon, .id, .title, total (+1 more)

### Community 22 - "CareerState"
Cohesion: 0.04
Nodes (64): CareerState, Decision, Event, Opponent, Option, PendingMatch, Ranking, AnyPrimitiveButtonStyle (+56 more)

### Community 23 - "RankedHomeView"
Cohesion: 0.05
Nodes (40): DartiqoAPI, RankedBoardPlayer, RankedFailure, RankedHistoryEntry, RankedLeaderboard, RankedLeagueInfo, .id, .league (+32 more)

### Community 24 - "CareerPlayerDetail"
Cohesion: 0.19
Nodes (9): CareerPlayerDetail, Attributes, Real, CareerStats, PhotoCredit, CareerMetric, .body, CareerPlayerView (+1 more)

### Community 25 - "BoardFrameAnalyzer"
Cohesion: 0.09
Nodes (12): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardDetection, .score (+4 more)

### Community 26 - ".find"
Cohesion: 0.10
Nodes (11): TrainingEngine, TrainingConfig, TrainingSession, .trainingAccuracy, .trainingPlayed, TrainingHistoryMonth, .definition, .hitOrMiss (+3 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (29): CareerFinance, PrizeMoney, Sponsor, CareerMoneyView, .body, Flow, .id, Point (+21 more)

### Community 28 - "Foundation"
Cohesion: 0.11
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "SeatDraft"
Cohesion: 0.17
Nodes (6): Match, SeatDraft, .ghostSeat, .playConfig, .scorePadNumbers, .config

### Community 30 - "VoiceScoreListener"
Cohesion: 0.05
Nodes (16): RecorderFinishProxy, VoiceScoreListener, .isListening, Phase, askingPermission, idle, listening, preparing (+8 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.07
Nodes (43): .modeBar, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData, Pin, ChoiceCard (+35 more)

### Community 32 - "CareerStore"
Cohesion: 0.04
Nodes (66): NewsResponse, CareerNewsItem, ArticleSummary, CareerPlayersPage, ArenaScene, .body, .palette, .symbol (+58 more)

### Community 33 - "dataset.py"
Cohesion: 0.11
Nodes (17): background(), board_from_image(), dart_mask(), directional_blur(), disc(), photometric(), photometric_pair(), recolour() (+9 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.11
Nodes (18): TrainingHomeView, .body, .canAdvance, .games, .gameStep, .hasRulesStep, .headline, .isLastStep (+10 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (53): AimTally, .id, .rate, SegmentPick, list, rare, weak, TrainingKind (+45 more)

### Community 36 - "Int"
Cohesion: 0.12
Nodes (16): ResolvedBot, .isCustom, SetupDraft, .includesMe, .canAddSeat, .canContinue, .coinTossPlayers, .ghostOffer (+8 more)

### Community 37 - "PlayTime"
Cohesion: 0.14
Nodes (13): MatchPoint, Components, ContributionCell, .id, ContributionGrid, ContributionWeek, Day, .id (+5 more)

### Community 38 - "DartShot"
Cohesion: 0.09
Nodes (14): DartShot, DartFixChips, .body, DartPhotoPicker, .body, .pinch, DartPhotoSheet, .body (+6 more)

### Community 39 - ".make"
Cohesion: 0.26
Nodes (5): PlayerLevel, .growthLabel, .level, .levelProgress, PlayerLevelTests

### Community 40 - "Double"
Cohesion: 0.07
Nodes (18): BoardAnchors, .outers, .anchors, .draft, .quality, BoardRings, CalibrationPoints, CalibrationQuality (+10 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "CareerRoute"
Cohesion: 0.11
Nodes (17): CareerNextMatchCard, .body, .format, .header, .versus, .when, CareerText, CareerUpNextCard (+9 more)

### Community 43 - "CoinTossView"
Cohesion: 0.06
Nodes (35): .currentPlayer, DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick (+27 more)

### Community 44 - "MatchDetailView"
Cohesion: 0.14
Nodes (12): czech(), MatchDetailView, .body, .detailHero, .infoCard, .legList, .legs, .overview (+4 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.12
Nodes (9): .activeMatch, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .isRanked, .publicMatchID, RemoteUpdate (+1 more)

### Community 46 - "GameConfig"
Cohesion: 0.08
Nodes (21): .inputDescription, handicaps, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentState (+13 more)

### Community 47 - ".project"
Cohesion: 0.17
Nodes (9): .tiltRatio, BoardLabels, BoardRefiner, Crossing, Result, Run, .mid, .thickness (+1 more)

### Community 48 - "Checkout"
Cohesion: 0.10
Nodes (11): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+3 more)

### Community 49 - "OnlineRoomView"
Cohesion: 0.10
Nodes (12): OnlineCapsuleButton, .body, OnlineCompletion, OnlinePressScale, OnlineRoomView, .leaveAction, .leaveTitle, .lobbyChrome (+4 more)

### Community 51 - "CommentaryCue"
Cohesion: 0.09
Nodes (17): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+9 more)

### Community 52 - "HistoryView"
Cohesion: 0.09
Nodes (20): CompareTable, czechCount(), HistoryMonth, HistoryPressStyle, HistoryView, .archiveEmpty, .deleteAlertMessage, .deleteAlertTitle (+12 more)

### Community 54 - "FriendRecordView"
Cohesion: 0.22
Nodes (7): FriendCardModifier, .radius, FriendRecordView, .body, .name, .theirFirst, View

### Community 55 - "HeadToHeadStandingView"
Cohesion: 0.09
Nodes (32): HomeDots, .body, h2hCount(), H2HFace, .body, h2hOutcomeColor(), H2HPanelLabel, .body (+24 more)

### Community 56 - "LoginView"
Cohesion: 0.08
Nodes (22): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+14 more)

### Community 57 - "Double"
Cohesion: 0.16
Nodes (9): BoardDetector, Number, Ray, Run, .isPure, .isRed, .mid, Scan (+1 more)

### Community 58 - "SIMD2"
Cohesion: 0.18
Nodes (3): BoardGrid, Pose, CameraFeed

### Community 59 - "HeadToHead"
Cohesion: 0.09
Nodes (17): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+9 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.10
Nodes (17): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+9 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.11
Nodes (16): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+8 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.12
Nodes (13): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+5 more)

### Community 64 - "MatchCompletionLedger"
Cohesion: 0.16
Nodes (10): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+2 more)

### Community 65 - "View"
Cohesion: 0.17
Nodes (14): Avatar, .header, .body, CompareRow, .id, .leader, .split, .body (+6 more)

### Community 66 - "CareerMatchResult"
Cohesion: 0.07
Nodes (18): sets, ForecastResponse, CareerForecast, CareerMatchView, .body, CareerMatchResult, .background, .body (+10 more)

### Community 67 - "ClassicTrainingSetupView"
Cohesion: 0.13
Nodes (17): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, Setting, accuracy, checkoutHint (+9 more)

### Community 68 - "Foundation"
Cohesion: 0.10
Nodes (10): ActivityKit, CoreML, Notification.Name, DartiqoTests, FirebaseCore, FirebaseMessaging, Foundation, Network (+2 more)

### Community 70 - "Sendable"
Cohesion: 0.12
Nodes (10): TipSamples, .count, Found, Kind, added, corrected, Point, Record (+2 more)

### Community 71 - "StatsView.swift"
Cohesion: 0.08
Nodes (32): .monthBars, historyDay(), HistoryDeleteTarget, .id, match, training, HistoryOrder, .id (+24 more)

### Community 72 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.07
Nodes (28): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+20 more)

### Community 75 - "DoubleInsight"
Cohesion: 0.09
Nodes (18): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+10 more)

### Community 76 - "HomeView.swift"
Cohesion: 0.11
Nodes (20): AnimatedLogo, .body, FeaturePreview, .body, HomeCell, .body, HomeRow, .body (+12 more)

### Community 78 - "train.py"
Cohesion: 0.10
Nodes (9): main(), Block, conv(), decode(), Deployed, DeployedPair, focal_loss(), PointNet (+1 more)

### Community 79 - "DartiqoAccount"
Cohesion: 0.08
Nodes (9): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, MatchSync (+1 more)

### Community 80 - "GameMode"
Cohesion: 0.14
Nodes (19): Charts, PlayTime, .activeDays, .busiestDay, .perActiveDay, .perMatch, .total, PlayTimeCard (+11 more)

### Community 81 - "CareerTimeTravelView"
Cohesion: 0.08
Nodes (18): CalendarSheet, .body, CareerTimeTravelView, .body, .calendar, .days, .header, .legend (+10 more)

### Community 82 - ".dismiss"
Cohesion: 0.10
Nodes (17): Contacts, ContactsUI, FriendCreateView, .body, .canSave, Field, email, name (+9 more)

### Community 83 - "GhostKind"
Cohesion: 0.05
Nodes (39): GhostCategory, day, form, .id, match, record, smart, .title (+31 more)

### Community 84 - "HeadToHeadPregameView"
Cohesion: 0.11
Nodes (16): .yearMonthTotals, HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration (+8 more)

### Community 85 - "CareerTournamentView"
Cohesion: 0.07
Nodes (26): CareerPlayerRef, .isMe, CareerTournamentDetail, Match, .isPlayed, Round, StandingRow, .id (+18 more)

### Community 86 - "GameMode"
Cohesion: 0.09
Nodes (19): CodingKeys, doubleIn, format, legsToWin, mode, options, outRule, setsToWin (+11 more)

### Community 87 - "ViewModifier"
Cohesion: 0.10
Nodes (9): PrimaryButton, Surface, BoardInteractionModifier, HistoryCardStyle, HistoryGroupRowStyle, HistoryRowPlace, .isFirst, .isLast (+1 more)

### Community 88 - "BullOffView"
Cohesion: 0.10
Nodes (23): bots, Array, LogVisit, .logVisits, Event, bust, dart, leg (+15 more)

### Community 89 - "evaluate.py"
Cohesion: 0.13
Nodes (13): score(), boards(), main(), outcomes(), pair_line(), pair_outcomes(), phantom(), evaluate_board() (+5 more)

### Community 91 - "TearOff"
Cohesion: 0.50
Nodes (3): AnyTransition, .tearOff, TearOff

### Community 92 - "SettingsView.swift"
Cohesion: 0.04
Nodes (61): CalibrationPage, .body, .calibration, .mapped, .statusCard, CalibrationSettingsSection, .body, CommentatorPage (+53 more)

### Community 95 - "CommentaryRecordView"
Cohesion: 0.11
Nodes (17): samples, CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micButton, .micCaption (+9 more)

### Community 96 - "CareerSkill"
Cohesion: 0.11
Nodes (25): CareerMatchAnalyzer, CareerMatchSample, .checkoutPct, CareerSkill, .id, CareerSkillDetailSheet, .body, .current (+17 more)

### Community 98 - "IslandPullRefresh"
Cohesion: 0.15
Nodes (12): IslandBlob, .animatableData, .body, IslandPull, IslandPullRefresh, .ballCenter, .body, .drop (+4 more)

### Community 99 - "MatchView"
Cohesion: 0.04
Nodes (34): .body, Transaction, .id, MatchView, .appIsActive, .body, .botIsThrowing, .botTaskKey (+26 more)

### Community 100 - "ProfileDotPulse"
Cohesion: 0.10
Nodes (19): FriendFace, .body, .tint, ProfileChrome, ProfileDotGrid, .body, ProfileDotPulse, .body (+11 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "VisionNetwork"
Cohesion: 0.19
Nodes (3): VisionNetwork, .isAvailable, Output

### Community 103 - ".render"
Cohesion: 0.28
Nodes (3): BoardImage, FrameWarp, Planes

### Community 104 - "DateRangeSheet"
Cohesion: 0.18
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - "AverageScope"
Cohesion: 0.05
Nodes (36): AverageScope, .detail, hidden, .id, leg, match, perLeg, .symbol (+28 more)

### Community 106 - "Commentator"
Cohesion: 0.11
Nodes (17): Commentator, custom, .id, system, .title, .body, CommentaryCopy, CommentaryStudioLink (+9 more)

### Community 107 - "TrainingInfoSheet"
Cohesion: 0.17
Nodes (14): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingInfoSheet (+6 more)

### Community 108 - ".playTime"
Cohesion: 0.29
Nodes (4): BlockLabelStyle, OnlineToastLabel, .body, .playTime

### Community 109 - "AvatarPicker"
Cohesion: 0.13
Nodes (13): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarPicker (+5 more)

### Community 110 - "DartTipModel"
Cohesion: 0.11
Nodes (7): DartTipModel, .isAvailable, ModelFixtures, Anchor, .bundle, Sample, Point

### Community 111 - "TrainingDefinition"
Cohesion: 0.06
Nodes (30): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingDefinition, TrainingOptions (+22 more)

### Community 112 - "BoardCalibrationView"
Cohesion: 0.05
Nodes (30): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+22 more)

### Community 113 - "ShakeView"
Cohesion: 0.11
Nodes (6): CodePasteControl, PasteTarget, .joinBar, ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 114 - "CareerCalendarItem"
Cohesion: 0.09
Nodes (22): CalendarResponse, .defenses, CareerCalendarItem, .defenses, .isMine, .month, CareerDefense, .id (+14 more)

### Community 116 - "BotChoice"
Cohesion: 0.14
Nodes (7): BotChoice, .isCustom, Gaussian, BotPickerTarget, FriendPickerTarget, .openSeatTile, .rosterStep

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "View"
Cohesion: 0.10
Nodes (24): HeatmapView, .body, BoardLens, fields, .id, impacts, .symbol, .title (+16 more)

### Community 119 - "BoardPointModel"
Cohesion: 0.13
Nodes (5): BoardPointModel, Found, .isAvailable, heat, BoardPointTests

### Community 120 - "DirectoryPerson"
Cohesion: 0.26
Nodes (5): fetchedAvatar(), FriendFindView, .body, .localHits, .ready

### Community 121 - "OnlineHistoryRecord"
Cohesion: 0.26
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 122 - "Dartiqo"
Cohesion: 0.15
Nodes (5): CoreVideo, Dartiqo, ImageIO, simd, XCTest

### Community 123 - "CareerRankingPage"
Cohesion: 0.18
Nodes (12): CareerRankingPage, Row, .id, .movement, Rule, Standing, CareerMovement, .body (+4 more)

### Community 124 - "RankedLeague"
Cohesion: 0.03
Nodes (73): RankedChange, .after, .afterTitle, .before, .beforeTitle, .changedLeague, RankedEvent, promoted (+65 more)

### Community 125 - ".make"
Cohesion: 0.28
Nodes (5): ProfileHero, .memberSince, ProfileRows, ProfileView, .body

### Community 126 - "FriendRecordView"
Cohesion: 0.09
Nodes (18): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+10 more)

### Community 127 - "Equatable"
Cohesion: 0.06
Nodes (43): CalibrationAdvice, MatchCompletionSnapshot, .decided, TrainingAction, dart, ready, TrainingPhase, memorize (+35 more)

### Community 128 - "Path"
Cohesion: 0.17
Nodes (9): RankedSearchPulse, .body, .radar, RankedSlantHalf, RankedSlantLine, RankedVersusBackdrop, .body, RankedWaitingPulse (+1 more)

### Community 129 - "TrainingXPBreakdown"
Cohesion: 0.21
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 130 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 131 - "CommentaryLibraryView"
Cohesion: 0.12
Nodes (12): CommentaryLibraryView, .body, .owner, .progressCard, .progressFraction, .progressTitle, .progressValue, .recorded (+4 more)

### Community 132 - "NormPoint"
Cohesion: 0.07
Nodes (13): BoardMapper, .isReady, BoardVision, VisionFrame, .bufferAspect, .cropsSides, .previewAspect, .verifySections (+5 more)

### Community 133 - "FriendInboxView"
Cohesion: 0.14
Nodes (12): FriendActionButton, .body, FriendBanner, .body, FriendInboxView, .body, .loadingRow, .notices (+4 more)

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "LegCeremonyView"
Cohesion: 0.09
Nodes (27): BoardDetailSelection, .id, CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background (+19 more)

### Community 136 - "Coordinator"
Cohesion: 0.19
Nodes (4): ContactPicker, Coordinator, Draft, ImportedContact

### Community 137 - ".body"
Cohesion: 0.15
Nodes (5): ModeInfoSheet, .beats, .body, .rules, .body

### Community 138 - "RivalRow"
Cohesion: 0.14
Nodes (14): H2HOutcome, draw, .id, loss, .short, .title, win, RivalRow (+6 more)

### Community 139 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 140 - "CodingKeys"
Cohesion: 0.11
Nodes (19): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+11 more)

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.40
Nodes (4): PlayTimeActivityCalendar, .body, MonthGroup, .visibleHint

### Community 142 - "ProfileCardButtonStyle"
Cohesion: 0.33
Nodes (3): AvatarPressStyle, ProfileCardButtonStyle, .body

### Community 143 - "Pick"
Cohesion: 0.16
Nodes (9): DartFusion, Pick, .sure, Source, model, shape, TipCandidate, .lineupGrid (+1 more)

### Community 144 - ".tasks"
Cohesion: 0.23
Nodes (9): DailyChallengeSheet, .body, HomePressStyle, HomeRing, .body, .dailyToolbarButton, .moreGroup, TrainingDailyTask (+1 more)

### Community 145 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 146 - "CodingKeys"
Cohesion: 0.07
Nodes (28): CodingKeys, activeMatchId, career, defenceOutlook, finance, nextTournament, pendingDecision, player (+20 more)

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "Identifiable"
Cohesion: 0.03
Nodes (73): CalibrationGauge, .id, .isGood, EntryStyle, darts, .id, .title, total (+65 more)

### Community 149 - "Match"
Cohesion: 0.07
Nodes (9): VoiceScoreMode, darts, .id, .title, total, .matchCovers, PanelChip, TurnSnapshot (+1 more)

### Community 150 - "RankedSearchView"
Cohesion: 0.05
Nodes (35): RankedVersus, Form, Mutual, .style, RankedLeagueStyle, .gradient, RankedSearchFeedback, RankedSearchView (+27 more)

### Community 151 - "ProfileView"
Cohesion: 0.18
Nodes (13): TrainingAchievements, Milestone, .id, MilestonesView, .body, ProfileGroup, .body, .body (+5 more)

### Community 152 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 154 - "Color"
Cohesion: 0.16
Nodes (12): BarItem, .id, BarList, .body, DartChip, .body, .tint, HistoryHeroStyle (+4 more)

### Community 155 - "MatchHistoryRow"
Cohesion: 0.25
Nodes (9): RecentGamesCard, .allRow, .body, .entries, Entry, .date, .id, match (+1 more)

### Community 156 - "Color"
Cohesion: 0.10
Nodes (23): .score, GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill (+15 more)

### Community 157 - ".display"
Cohesion: 0.27
Nodes (4): FriendCopy, FriendRosterView, .body, .subtitle

### Community 158 - "FriendPickerSheet"
Cohesion: 0.29
Nodes (5): .asPicked, FriendPickerSheet, .body, .full, PickedFriend

### Community 159 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 160 - "InactivityLockTests"
Cohesion: 0.13
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 161 - "ZoomableDartboard"
Cohesion: 0.29
Nodes (5): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - ".caption"
Cohesion: 0.08
Nodes (22): .expanded, AppFont, .score, .header, .header, .missing, BoardStats, .averageRadius (+14 more)

### Community 165 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 166 - "QuickPlaySheet"
Cohesion: 0.39
Nodes (4): QuickPlayOption, QuickPlaySheet, .body, .options

### Community 167 - "SmoothExpand"
Cohesion: 0.13
Nodes (7): Shake, .animatableData, ShakeEffect, .animatableData, SmoothExpand, .body, SmoothExpandHeightKey

### Community 168 - "Opening"
Cohesion: 0.18
Nodes (10): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+2 more)

### Community 169 - "DartTipTests"
Cohesion: 0.15
Nodes (4): both, first, DartTipTests, .handAtTheBoard

### Community 170 - "Theme"
Cohesion: 0.18
Nodes (9): .body, Theme, .body, .body, .body, .hero, .body, .versusEmblem (+1 more)

### Community 171 - "HomeHero"
Cohesion: 0.27
Nodes (8): CountingNumber, .animatableData, .body, HomeHero, .body, .statsPanel, HomeTicks, .body

### Community 172 - "OnlineMatch"
Cohesion: 0.07
Nodes (32): DartiqoAPI, Dart, OnlineBoard, .thrownDarts, OnlineFailure, .errorDescription, OnlineInvite, .rules (+24 more)

### Community 173 - "TrainingSetupView"
Cohesion: 0.29
Nodes (4): TrainingSetupView, .cricketDefaults, .ghost, .options

### Community 174 - "PairDataset"
Cohesion: 0.11
Nodes (8): apply(), dart_style(), PairDataset, pose(), read_image(), DetailedPairs, pairs(), random_pose()

### Community 175 - "LogoutConfirmation"
Cohesion: 0.23
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 176 - "AppStore.swift"
Cohesion: 0.05
Nodes (27): RootView, .body, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, AppSection, home (+19 more)

### Community 177 - "CareerLiveSimView"
Cohesion: 0.11
Nodes (16): CareerAvatar, .body, .hue, .initials, CareerLiveSimView, .api, .body, .content (+8 more)

### Community 178 - ".chart"
Cohesion: 0.43
Nodes (5): TrainingChartsView, .body, .points, TrainingDayPoint, .id

### Community 180 - "CameraSession"
Cohesion: 0.06
Nodes (18): VisionMode, calibrate, score, .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer (+10 more)

### Community 182 - "Theme.swift"
Cohesion: 0.17
Nodes (10): DartboardArt, .body, EmptyCard, .body, Eyebrow, .body, StatTile, .body (+2 more)

### Community 183 - "pairs.py"
Cohesion: 0.19
Nodes (7): os, main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 184 - "StreakSheet"
Cohesion: 0.22
Nodes (10): .dateText, .streakToolbarButton, StreakSheet, .body, .days, .hero, .streak, .summary (+2 more)

### Community 185 - "PlayerStatsSheetController"
Cohesion: 0.22
Nodes (4): PlayerStatsSheetController, PlayerStatsSheetLock, PopGestureLock, Controller

### Community 186 - "FriendDirectory"
Cohesion: 0.28
Nodes (3): FriendDirectory, .ready, .body

### Community 187 - "FriendsView"
Cohesion: 0.18
Nodes (11): FriendsProfileEntry, .body, .incoming, .incomingLabel, FriendsView, .hub, .prominentInbox, .quietInbox (+3 more)

### Community 189 - "MapState"
Cohesion: 0.14
Nodes (13): .stage, LivePop, .color, Sparkline, .body, MapState, .color, lost (+5 more)

### Community 190 - "SwiftUI"
Cohesion: 0.13
Nodes (11): AVFoundation, Combine, EnvironmentValues, VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable, recordFailed (+3 more)

### Community 191 - "CalibrationDemo"
Cohesion: 0.24
Nodes (4): CoreGraphics, CalibrationDemo, Frame, .isOn

### Community 192 - "CGFloat"
Cohesion: 0.08
Nodes (35): Array, BracketCard, .body, BracketConnectors, .animatableData, BracketMetrics, .unit, BracketPlacement (+27 more)

### Community 193 - "Kind"
Cohesion: 0.29
Nodes (7): Kind, consistency, deciding, finishing, mental, pressure, scoring

### Community 194 - "CareerSummary"
Cohesion: 0.26
Nodes (5): ListResponse, CareerSummary, HomeCareerCard, .body, HomeCareerPressStyle

### Community 195 - "MatchUpload"
Cohesion: 0.26
Nodes (10): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+2 more)

### Community 196 - "CareerCreateView"
Cohesion: 0.24
Nodes (4): CareerCreateView, .body, .rangeChooser, .statsSource

### Community 197 - "CareerProfileView"
Cohesion: 0.29
Nodes (3): CareerProfileView, .body, .panelDivider

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 200 - "MatchScoreBanner"
Cohesion: 0.31
Nodes (5): HistoryTabs, .body, MatchScoreBanner, .body, .tint

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 202 - "MatchSettingsSheet"
Cohesion: 0.27
Nodes (5): MatchSettingsSheet, .averageSection, .extraNumbersSection, .scope, .settingsSheet

### Community 203 - "LegChips"
Cohesion: 0.11
Nodes (18): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+10 more)

### Community 204 - "DuelRow"
Cohesion: 0.33
Nodes (4): DuelRow, .id, .leader, .split

### Community 205 - "CareerTimeBar"
Cohesion: 0.23
Nodes (7): CareerTimeBar, .action, .bar, .body, .dateText, .icon, .status

### Community 206 - "HeadToHeadProfileEntry"
Cohesion: 0.22
Nodes (9): h2hStandingTint(), .tint, HeadToHeadProfileEntry, .accessibilityLabel, .body, .rivals, .standingTint, .totalLosses (+1 more)

### Community 207 - "Color"
Cohesion: 0.32
Nodes (5): HeroCardBackground, .body, DefenceBar, .body, Color

### Community 208 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 209 - "HeadToHead"
Cohesion: 0.36
Nodes (3): HeadToHeadDetailView, .body, .series

### Community 211 - "Phase"
Cohesion: 0.25
Nodes (8): Phase, accepted, found, missed, opponentMissed, queueing, searching, starting

### Community 212 - "DartVision"
Cohesion: 0.29
Nodes (6): DartVision, Data, Naměřeno (3. 12. 2026, testovací část), Opravy z aplikace, Postup, Proč dvojice snímků

### Community 213 - "RivalSummary"
Cohesion: 0.17
Nodes (13): ProfileBadge, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body, ProfileHeadToHeadCard (+5 more)

### Community 214 - "ProfilePhotoUpdate"
Cohesion: 0.50
Nodes (4): ProfilePhotoUpdate, clear, dataURL, unchanged

### Community 216 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 217 - "String"
Cohesion: 0.06
Nodes (17): CareerText, Equipment, .id, Player, Recent, Row, Qualification, ServerConfig (+9 more)

### Community 219 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 222 - "ScoreEntryField"
Cohesion: 0.47
Nodes (5): ClosedRange, ScoreEntryField, .body, .invalid, .range

### Community 223 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 224 - "Tab"
Cohesion: 0.33
Nodes (6): Tab, calendar, money, overview, player, rankings

### Community 225 - "SkillChart"
Cohesion: 0.53
Nodes (5): SkillChart, .body, .low, Point, .top

### Community 226 - "MatchDetailPage"
Cohesion: 0.33
Nodes (6): MatchDetailPage, board, .id, overview, stats, .title

### Community 227 - "Match"
Cohesion: 0.40
Nodes (3): Match, .currentDarts, .liveProjection

### Community 228 - "Phase"
Cohesion: 0.50
Nodes (4): Phase, dragged, held, pressing

### Community 230 - "Decodable"
Cohesion: 0.05
Nodes (62): CareerAPI, AbilityPreview, AchievementsResponse, ArticleResponse, AutoplayResponse, Result, Empty, Failure (+54 more)

### Community 233 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

### Community 240 - "GameConfig"
Cohesion: 0.08
Nodes (15): GameConfig, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs, .shownSets (+7 more)

## Knowledge Gaps
- **1283 isolated node(s):** `.body`, `.isDebut`, `.duration`, `.opponentIsBot`, `.body` (+1278 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1762 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **26 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `CameraScoreView`, `TrainingFeedback`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `SetupView`, `LiveMatchState`, `GhostOffer`, `View`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `TrainingGoal`, `BotPlayingStyle`, `CareerHomeView`, `OnlineSession`, `VisitLog`, `ScoringSurface`, `CareerState`, `RankedHomeView`, `CareerPlayerDetail`, `.find`, `CareerMoneyView`, `SeatDraft`, `VoiceScoreListener`, `SetupView.swift`, `CareerStore`, `TrainingHomeView`, `TrainingKind`, `Int`, `PlayTime`, `DartShot`, `.make`, `Double`, `.award`, `CareerRoute`, `CoinTossView`, `MatchDetailView`, `OnlineMatchLink`, `GameConfig`, `Checkout`, `OnlineRoomView`, `CommentaryCue`, `HistoryView`, `FriendRecordView`, `HeadToHeadStandingView`, `LoginView`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `MatchCompletionLedger`, `View`, `CareerMatchResult`, `ClassicTrainingSetupView`, `.data`, `Sendable`, `StatsView.swift`, `ContentState`, `CelebrationFillGIF`, `CheckoutStats`, `DoubleInsight`, `HomeView.swift`, `CommentaryTakeRecorder`, `DartiqoAccount`, `GameMode`, `CareerTimeTravelView`, `GhostKind`, `HeadToHeadPregameView`, `CareerTournamentView`, `GameMode`, `BullOffView`, `SettingsView.swift`, `CommentaryLibrary`, `CommentaryRecordView`, `CareerSkill`, `MatchLiveActivity`, `MatchView`, `ProfileDotPulse`, `MatchLiveActivityWidget.swift`, `VisionNetwork`, `DateRangeSheet`, `AverageScope`, `Commentator`, `TrainingInfoSheet`, `AvatarPicker`, `DartTipModel`, `TrainingDefinition`, `BoardCalibrationView`, `ShakeView`, `CareerCalendarItem`, `BotChoice`, `MakersNoteView.swift`, `View`, `BoardPointModel`, `DirectoryPerson`, `OnlineHistoryRecord`, `CareerRankingPage`, `RankedLeague`, `.make`, `FriendRecordView`, `Equatable`, `TrainingXPBreakdown`, `MatchTabAccessory`, `CommentaryLibraryView`, `NormPoint`, `FriendInboxView`, `LegCeremonyView`, `Coordinator`, `.body`, `RivalRow`, `CodingKeys`, `PlayTimeActivityCalendar`, `Pick`, `.tasks`, `Int`, `CodingKeys`, `PlayTimeLabel`, `Identifiable`, `Match`, `RankedSearchView`, `ProfileView`, `MatchLiveActivityViews.swift`, `.data`, `Color`, `MatchHistoryRow`, `Color`, `.display`, `FriendPickerSheet`, `HistoryModeFilter`, `Bool`, `StatsPeriod`, `.caption`, `QuickPlaySheet`, `Opening`, `HomeHero`, `OnlineMatch`, `TrainingSetupView`, `AppStore.swift`, `CareerLiveSimView`, `.chart`, `Theme.swift`, `StreakSheet`, `FriendDirectory`, `FriendsView`, `MapState`, `SwiftUI`, `CGFloat`, `Kind`, `CareerSummary`, `MatchUpload`, `CareerCreateView`, `CareerProfileView`, `MatchScoreBanner`, `LegChips`, `DuelRow`, `CareerTimeBar`, `HeadToHeadProfileEntry`, `.player`, `RivalSummary`, `ProfilePhotoUpdate`, `Kind`, `ProfileFriendsCard`, `SkillChart`, `MatchDetailPage`, `Decodable`, `HomeActivityCard`, `MatchScoreboard`, `MatchClock`, `GameConfig`?**
  _High betweenness centrality (0.514) - this node is a cross-community bridge._
- **Are the 104 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 104 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.body`, `.isDebut`, `.duration` to the rest of the system?**
  _1283 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `CameraScoreView` be split into smaller, more focused modules?**
  _Cohesion score 0.07598371777476255 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `CameraScoreView`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `LiveMatchState`, `GhostOffer`, `TrainingRun`, `OutRule`, `DartWatch`, `BotPlayingStyle`, `CareerState`, `RankedHomeView`, `CareerPlayerDetail`, `BoardFrameAnalyzer`, `.find`, `CareerMoneyView`, `Foundation`, `SeatDraft`, `SetupView.swift`, `TrainingKind`, `Int`, `PlayTime`, `DartShot`, `.make`, `.award`, `CareerRoute`, `CoinTossView`, `MatchDetailView`, `GameConfig`, `.project`, `OnlineRoomView`, `BoardReference`, `HeadToHeadStandingView`, `LoginView`, `Double`, `SIMD2`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `XCTestCase`, `MatchCompletionLedger`, `View`, `CareerMatchResult`, `ClassicTrainingSetupView`, `Sendable`, `CheckoutStats`, `DoubleInsight`, `GameMode`, `CareerTimeTravelView`, `HeadToHeadPregameView`, `CareerTournamentView`, `TearOff`, `SettingsView.swift`, `ScoringSetup`, `CareerSkill`, `MatchView`, `ProfileDotPulse`, `.render`, `Commentator`, `DartTipModel`, `BoardCalibrationView`, `BotChoice`, `View`, `BoardPointModel`, `CareerRankingPage`, `RankedLeague`, `FriendRecordView`, `Equatable`, `CommentaryLibraryView`, `NormPoint`, `LaunchView`, `LegCeremonyView`, `.reading`, `Pick`, `.tasks`, `Identifiable`, `Match`, `RankedSearchView`, `ProfileView`, `Color`, `.display`, `Bool`, `.caption`, `HomeHero`, `CareerLiveSimView`, `.chart`, `CameraSession`, `DartSample`, `MapState`, `CalibrationDemo`, `CGFloat`, `MatchUpload`, `CareerCreateView`, `CareerProfileView`, `DuelRow`, `Color`, `String`, `ScoreEntryField`, `SkillChart`, `Decodable`, `BotStatistics`?**
  _High betweenness centrality (0.147) - this node is a cross-community bridge._
- **Are the 24 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 24 INFERRED edges - model-reasoned connections that need verification._
- **Should `AppStore` be split into smaller, more focused modules?**
  _Cohesion score 0.05204336947456213 - nodes in this community are weakly interconnected._