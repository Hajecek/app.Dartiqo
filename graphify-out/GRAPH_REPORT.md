# Graph Report - design-unify-app-3d4d41  (2026-12-07)

## Corpus Check
- 234 files · ~359,527 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 17 file(s) not represented in the graph (top: .plist 6, (none) 2, .mlmodel 2)

## Summary
- 7090 nodes · 21652 edges · 213 communities (193 shown, 20 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 2068 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `88a43264`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- CameraScoreView
- Equatable
- AppStore
- Dart
- SegmentRoseChart
- Aim
- SetupView
- LiveMatchState
- Painter
- GhostOffer
- Void
- TrainingRun
- OutRule
- ManualScorePad
- DartWatch
- TrainingPlayView
- TrainingGoal
- BotEngineTests
- CareerHomeView
- OnlineSession
- VisitLog
- BotPlayingStyle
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
- Sendable
- .make
- CareerAPI
- .award
- CareerRoute
- CoinTossView
- MatchDetailView
- OnlineMatchLink
- GameConfig
- HeadToHeadStandingView
- Checkout
- OnlineRoomView
- CGFloat
- XCTestCase
- HistoryView
- CameraSession
- PreviewView
- HeadToHeadView.swift
- LoginView
- Double
- RivalKey
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- XCTestCase
- MatchCompletionLedger
- View
- CareerMatchResult
- ClassicTrainingSetupView
- TrainingDefinition
- .data
- .rulesStep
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
- FriendFindView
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
- CommentaryCue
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
- .data
- Commentator
- TrainingInfoSheet
- BotPortrait
- AvatarPicker
- CompareRow
- TrainingDefinition
- BoardCalibrationView
- ShakeView
- CareerCalendarItem
- TapOrHoldControl
- BotChoice
- MakersNoteView.swift
- View
- BoardPointModel
- CodingKeys
- OnlineHistoryRecord
- Dartiqo
- Configuration
- RankedLeague
- ProfileView
- FriendRecordView
- Equatable
- Path
- TrainingXPBreakdown
- MatchTabAccessory
- CodingKeys
- NormPoint
- FriendDirectory
- LaunchView
- LegCeremonyView
- ProfileBadge
- ContributionGrid
- RivalRow
- .reading
- PlayTimeActivityCalendar
- ButtonStyle
- HistoryOrder
- .tasks
- Int
- CodingKeys
- PlayTimeLabel
- Identifiable
- Match
- RankedSearchView
- ProfileView
- MatchLiveActivityViews.swift
- Event
- Color
- HeatmapView
- Color
- .make
- HistoryModeFilter
- InactivityLockTests
- ZoomableDartboard
- Bool
- StatsPeriod
- .caption
- PreviewSupport
- QuickPlaySheet
- Shake
- Opening
- DartTipTests
- Theme
- HomeHero
- OnlineRules
- TrainingSetupView
- PairDataset
- LogoutConfirmation
- AppStore.swift
- CareerLiveSimView
- AnimatedLogo
- FrameRelay
- Theme.swift
- pairs.py
- StreakSheet
- MapState
- SwiftUI
- CalibrationDemo
- CGFloat
- Kind
- CareerSummary
- MatchUpload
- CareerCreateView
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- BoardDataset
- MatchSettingsSheet
- LegChips
- CareerTimeBar
- .player
- Phase
- RivalSummary
- Kind
- String
- README.md
- ProfileFriendsCard
- MatchLiveActivityWidget
- Match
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
- `Postup` --references--> `DartTipTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/DartTipTests.swift
- `Postup` --references--> `BoardPointTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/BoardPointTests.swift
- `.historyMatches` --references--> `HeadToHead`  [INFERRED]
  Dartiqo/Features/Stats/HeadToHeadView.swift → Dartiqo/Core/Game/HeadToHead.swift
- `.totalWins` --references--> `HeadToHead`  [INFERRED]
  Dartiqo/Features/Stats/HeadToHeadView.swift → Dartiqo/Core/Game/HeadToHead.swift

## Import Cycles
- None detected.

## Communities (213 total, 20 thin omitted)

### Community 0 - "CameraScoreView"
Cohesion: 0.07
Nodes (33): BoardCalibration, .cameraSpace, .draft, .isCalibrated, .isCameraMapped, .tiltRatio, BoardFitCanvas, CameraHit (+25 more)

### Community 1 - "Equatable"
Cohesion: 0.05
Nodes (63): CalibrationAdvice, CalibrationGauge, .id, .isGood, AverageScope, .detail, hidden, .id (+55 more)

### Community 2 - "AppStore"
Cohesion: 0.05
Nodes (29): AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .cameraAccuracy, .commentator, .currentTrainingPlan (+21 more)

### Community 3 - "Dart"
Cohesion: 0.05
Nodes (12): BoardGeometry, MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .targets (+4 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (27): triples, singles, Path, .body, BoardFace, TouchDartboard, .body, .body (+19 more)

### Community 5 - "Aim"
Cohesion: 0.13
Nodes (14): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), resolvedLevel(), TrainingDeals, TrainingContext, TrainingLevel (+6 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (48): GameMode, .tileColors, ModeInfoSheet, .beats, .body, .rules, SetupStep, game (+40 more)

### Community 7 - "LiveMatchState"
Cohesion: 0.20
Nodes (5): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job

### Community 9 - "GhostOffer"
Cohesion: 0.09
Nodes (17): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+9 more)

### Community 10 - "Void"
Cohesion: 0.21
Nodes (5): BoardDetailSelection, .id, PanelChip, TrainingStartBar, .body

### Community 11 - "TrainingRun"
Cohesion: 0.13
Nodes (26): idealScoringDart(), Aim, anyDouble, anySingle, anyTriple, bull, .example, innerBull (+18 more)

### Community 12 - "OutRule"
Cohesion: 0.19
Nodes (10): BotCheckoutEngine, BotProfile, OutRule, .detail, double, .id, master, .shortTitle (+2 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.05
Nodes (43): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .presets (+35 more)

### Community 14 - "DartWatch"
Cohesion: 0.06
Nodes (27): BoardAnchors, .outers, .anchors, NormPoint, .isUsable, BoardGrid, Sampler, DartAxis (+19 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.06
Nodes (29): ScoringSurface, board, camera, grid, .icon, .id, .title, total (+21 more)

### Community 16 - "TrainingGoal"
Cohesion: 0.15
Nodes (3): TrainingCoach, TrainingPlans, TrainingRNG

### Community 17 - "BotEngineTests"
Cohesion: 0.07
Nodes (8): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotRNG, BotTargetSelector, BotEngineTests

### Community 18 - "CareerHomeView"
Cohesion: 0.18
Nodes (7): CareerHomeView, .body, .content, .header, .newCareerCard, CareerRowPressStyle, CareerTilePressStyle

### Community 19 - "OnlineSession"
Cohesion: 0.06
Nodes (27): OnlineInvite, .summary, OnlineLobby, Host, OnlineLobbySettings, .body, OnlineHomeView, .body (+19 more)

### Community 20 - "VisitLog"
Cohesion: 0.07
Nodes (33): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, Kind (+25 more)

### Community 21 - "BotPlayingStyle"
Cohesion: 0.07
Nodes (24): .averageText, .tuning, BotDifficulty, Blend, Level, .horizontalDispersion, .id, .singleSigma (+16 more)

### Community 22 - "CareerState"
Cohesion: 0.03
Nodes (78): CareerAutoplay, CareerCreated, CareerDraft, .isValid, .payload, Outcome, .isWin, CareerState (+70 more)

### Community 23 - "RankedHomeView"
Cohesion: 0.08
Nodes (21): OnlineSectionHeader, .body, RankedHomeView, .api, .body, .content, .leaderboard, .positionLine (+13 more)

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
Cohesion: 0.10
Nodes (4): Match, SeatDraft, .ghostSeat, MatchDiskWriter

### Community 30 - "VoiceScoreListener"
Cohesion: 0.05
Nodes (16): RecorderFinishProxy, VoiceScoreListener, .isListening, Phase, askingPermission, idle, listening, preparing (+8 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.06
Nodes (46): ClosedRange, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData, Pin, ChoiceCard (+38 more)

### Community 32 - "CareerStore"
Cohesion: 0.04
Nodes (70): NewsResponse, CareerNewsItem, ArticleSummary, CareerPlayersPage, ArenaScene, .body, .palette, .symbol (+62 more)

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
Cohesion: 0.11
Nodes (16): ResolvedBot, .isCustom, SetupDraft, .includesMe, OnlineSetupMode, .canAddSeat, .canContinue, .coinTossPlayers (+8 more)

### Community 37 - "PlayTime"
Cohesion: 0.17
Nodes (8): MatchPoint, Day, .id, SoloSegment, BlockLabelStyle, .won, .playTime, .stats

### Community 38 - "Sendable"
Cohesion: 0.05
Nodes (26): DartShot, TipSamples, .count, Found, Kind, added, corrected, Point (+18 more)

### Community 39 - ".make"
Cohesion: 0.26
Nodes (5): PlayerLevel, .growthLabel, .level, .levelProgress, PlayerLevelTests

### Community 40 - "CareerAPI"
Cohesion: 0.10
Nodes (10): CareerAPI, AbilityPreview, Empty, Failure, StateResponse, CareerAPIError, .errorDescription, Career (+2 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "CareerRoute"
Cohesion: 0.08
Nodes (23): CareerNextMatchCard, .body, .format, .header, .versus, .when, CareerText, CareerUpNextCard (+15 more)

### Community 43 - "CoinTossView"
Cohesion: 0.11
Nodes (20): .currentPlayer, Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront() (+12 more)

### Community 44 - "MatchDetailView"
Cohesion: 0.13
Nodes (14): PrimaryButton, BarItem, .id, BarList, .body, czech(), MatchDetailView, .body (+6 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.12
Nodes (9): .activeMatch, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .isRanked, .publicMatchID, RemoteUpdate (+1 more)

### Community 46 - "GameConfig"
Cohesion: 0.11
Nodes (20): .inputDescription, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentState, .isGhostTurn (+12 more)

### Community 47 - "HeadToHeadStandingView"
Cohesion: 0.15
Nodes (13): H2HFace, .body, HeadToHeadStandingView, .body, .decided, .historyMatches, .historySection, .isAhead (+5 more)

### Community 48 - "Checkout"
Cohesion: 0.10
Nodes (11): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+3 more)

### Community 49 - "OnlineRoomView"
Cohesion: 0.06
Nodes (34): Dart, OnlineBoard, .thrownDarts, OnlineMatch, .isHost, .isLive, .isOpen, .isPublic (+26 more)

### Community 50 - "CGFloat"
Cohesion: 0.24
Nodes (13): AppIconPicker, .body, .dots, .icons, .selected, DartiqoIcon, .current, .preview (+5 more)

### Community 52 - "HistoryView"
Cohesion: 0.07
Nodes (25): CompareTable, czechCount(), HistoryDeleteTarget, .id, match, training, HistoryMonth, HistoryPressStyle (+17 more)

### Community 53 - "CameraSession"
Cohesion: 0.15
Nodes (8): CameraSession, .maxZoom, Status, denied, idle, ready, requesting, unavailable

### Community 54 - "PreviewView"
Cohesion: 0.19
Nodes (5): .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer

### Community 55 - "HeadToHeadView.swift"
Cohesion: 0.08
Nodes (30): HomeDots, .body, h2hCount(), H2HPanelLabel, .body, H2HPanelMeter, .body, H2HStandingBadge (+22 more)

### Community 56 - "LoginView"
Cohesion: 0.08
Nodes (22): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+14 more)

### Community 57 - "Double"
Cohesion: 0.07
Nodes (21): BoardRings, Double, Homography, LinearSolve, BoardDetector, Number, Ray, Run (+13 more)

### Community 58 - "RivalKey"
Cohesion: 0.22
Nodes (3): RivalKey, .id, HeadToHeadTests

### Community 59 - "HeadToHead"
Cohesion: 0.12
Nodes (15): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+7 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.11
Nodes (17): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+9 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.11
Nodes (16): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+8 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.13
Nodes (13): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+5 more)

### Community 64 - "MatchCompletionLedger"
Cohesion: 0.09
Nodes (12): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+4 more)

### Community 65 - "View"
Cohesion: 0.22
Nodes (10): Avatar, .header, .body, .body, .playerStrip, MatchScoreline, .body, .order (+2 more)

### Community 66 - "CareerMatchResult"
Cohesion: 0.08
Nodes (18): sets, ForecastResponse, CareerForecast, CareerMatchResult, .background, .body, .currentScore, .detail (+10 more)

### Community 67 - "ClassicTrainingSetupView"
Cohesion: 0.13
Nodes (18): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, Setting, accuracy, checkoutHint (+10 more)

### Community 68 - "TrainingDefinition"
Cohesion: 0.17
Nodes (10): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingDefinition, TrainingOptions (+2 more)

### Community 70 - ".rulesStep"
Cohesion: 0.17
Nodes (11): .modeBar, OptionSwitcher, .body, .chips, RuleMenuRow, .body, .lengthRules, .limitRules (+3 more)

### Community 71 - "StatsView.swift"
Cohesion: 0.07
Nodes (36): .monthBars, BoardLens, fields, .id, impacts, .symbol, .title, BoardLensPicker (+28 more)

### Community 72 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.08
Nodes (20): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+12 more)

### Community 75 - "DoubleInsight"
Cohesion: 0.09
Nodes (17): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+9 more)

### Community 76 - "HomeView.swift"
Cohesion: 0.13
Nodes (18): FeaturePreview, .body, HomeHeroBackground, .body, HomePressStyle, HomeRow, .body, HomeView (+10 more)

### Community 78 - "train.py"
Cohesion: 0.10
Nodes (9): main(), Block, conv(), decode(), Deployed, DeployedPair, focal_loss(), PointNet (+1 more)

### Community 79 - "DartiqoAccount"
Cohesion: 0.09
Nodes (9): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, MatchSync (+1 more)

### Community 80 - "GameMode"
Cohesion: 0.13
Nodes (20): Charts, PlayTime, .activeDays, .busiestDay, .perActiveDay, .perMatch, .total, .monthCells (+12 more)

### Community 81 - "CareerTimeTravelView"
Cohesion: 0.08
Nodes (18): CalendarSheet, .body, CareerTimeTravelView, .body, .calendar, .days, .header, .legend (+10 more)

### Community 82 - "FriendFindView"
Cohesion: 0.05
Nodes (32): Contacts, ContactsUI, .actions, ContactPicker, Coordinator, Draft, fetchedAvatar(), .asPicked (+24 more)

### Community 83 - "GhostKind"
Cohesion: 0.05
Nodes (39): GhostCategory, day, form, .id, match, record, smart, .title (+31 more)

### Community 84 - "HeadToHeadPregameView"
Cohesion: 0.11
Nodes (16): .yearMonthTotals, HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration (+8 more)

### Community 85 - "CareerTournamentView"
Cohesion: 0.09
Nodes (15): CareerTournamentDetail, Reference, Array, CareerMatchRow, .body, CareerTournamentInfoSheet, .body, CareerTournamentView (+7 more)

### Community 86 - "GameMode"
Cohesion: 0.17
Nodes (10): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+2 more)

### Community 87 - "ViewModifier"
Cohesion: 0.08
Nodes (10): Surface, ResultDetailCard, BoardInteractionModifier, HistoryCardStyle, HistoryGroupRowStyle, HistoryHeroStyle, HistoryRowPlace, .isFirst (+2 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "evaluate.py"
Cohesion: 0.13
Nodes (13): score(), boards(), main(), outcomes(), pair_line(), pair_outcomes(), phantom(), evaluate_board() (+5 more)

### Community 91 - "TearOff"
Cohesion: 0.50
Nodes (3): AnyTransition, .tearOff, TearOff

### Community 92 - "SettingsView.swift"
Cohesion: 0.04
Nodes (61): CalibrationPage, .body, .calibration, .mapped, .statusCard, CalibrationSettingsSection, .body, CommentatorPage (+53 more)

### Community 93 - "CommentaryCue"
Cohesion: 0.07
Nodes (27): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+19 more)

### Community 95 - "CommentaryRecordView"
Cohesion: 0.08
Nodes (18): samples, CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micButton, .micCaption (+10 more)

### Community 96 - "CareerSkill"
Cohesion: 0.08
Nodes (33): CareerMatchAnalyzer, CareerMatchSample, .checkoutPct, CareerSkill, .color, .id, CareerSkillDetailSheet, .body (+25 more)

### Community 98 - "IslandPullRefresh"
Cohesion: 0.15
Nodes (12): IslandBlob, .animatableData, .body, IslandPull, IslandPullRefresh, .ballCenter, .body, .drop (+4 more)

### Community 99 - "MatchView"
Cohesion: 0.04
Nodes (33): Transaction, .id, MatchView, .appIsActive, .body, .botIsThrowing, .botTaskKey, .ceremonyChromeGap (+25 more)

### Community 100 - "ProfileDotPulse"
Cohesion: 0.16
Nodes (8): FriendFace, .body, .tint, ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "VisionNetwork"
Cohesion: 0.20
Nodes (3): VisionNetwork, .isAvailable, Output

### Community 103 - ".render"
Cohesion: 0.23
Nodes (3): BoardImage, FrameWarp, Planes

### Community 104 - "DateRangeSheet"
Cohesion: 0.20
Nodes (8): DateRangeSheet, .body, .calendarCard, .dayCount, .presets, .summary, .today, .weekdaySymbols

### Community 105 - ".data"
Cohesion: 0.07
Nodes (17): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+9 more)

### Community 106 - "Commentator"
Cohesion: 0.11
Nodes (17): Commentator, custom, .id, system, .title, .body, CommentaryCopy, CommentaryStudioLink (+9 more)

### Community 107 - "TrainingInfoSheet"
Cohesion: 0.17
Nodes (14): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingInfoSheet (+6 more)

### Community 108 - "BotPortrait"
Cohesion: 0.13
Nodes (8): OnlineToastLabel, .body, .levelScrubber, BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 109 - "AvatarPicker"
Cohesion: 0.12
Nodes (13): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarPicker (+5 more)

### Community 110 - "CompareRow"
Cohesion: 0.30
Nodes (7): CompareRow, .id, .leader, .split, DuelCard, .body, .meta

### Community 111 - "TrainingDefinition"
Cohesion: 0.09
Nodes (20): TrainingLaunch, .id, TrainingSuggestion, .id, TrainingSuggestions, TrainingSetupDestination, .body, TrainingCategory (+12 more)

### Community 112 - "BoardCalibrationView"
Cohesion: 0.04
Nodes (38): CalibrationPoints, BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors (+30 more)

### Community 113 - "ShakeView"
Cohesion: 0.11
Nodes (6): CodePasteControl, PasteTarget, .joinBar, ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 114 - "CareerCalendarItem"
Cohesion: 0.08
Nodes (26): CalendarResponse, .defenses, CareerCalendarItem, .defenses, .isMine, .month, CareerDefense, .id (+18 more)

### Community 115 - "TapOrHoldControl"
Cohesion: 0.05
Nodes (12): TapOrHoldControl, Phase, dragged, held, pressing, TapOrHoldOverlay, PlayerStatsSheetController, PlayerStatsSheetLock (+4 more)

### Community 116 - "BotChoice"
Cohesion: 0.14
Nodes (7): BotChoice, .isCustom, Gaussian, BotPickerTarget, FriendPickerTarget, .openSeatTile, .rosterStep

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "View"
Cohesion: 0.11
Nodes (21): HistoryDetailHeader, .body, HistorySection, .body, HistoryStatCell, .body, HistoryTabs, .body (+13 more)

### Community 119 - "BoardPointModel"
Cohesion: 0.10
Nodes (11): BoardPointModel, Found, .isAvailable, heat, BoardPointTests, DartVision, Data, Naměřeno (3. 12. 2026, testovací část) (+3 more)

### Community 120 - "CodingKeys"
Cohesion: 0.20
Nodes (10): CodingKeys, doubleIn, format, handicaps, legsToWin, mode, options, outRule (+2 more)

### Community 121 - "OnlineHistoryRecord"
Cohesion: 0.26
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 122 - "Dartiqo"
Cohesion: 0.11
Nodes (7): CoreVideo, Dartiqo, DartiqoTests, ImageIO, simd, Testing, XCTest

### Community 124 - "RankedLeague"
Cohesion: 0.03
Nodes (86): RankedChange, .after, .afterTitle, .before, .beforeTitle, .changedLeague, RankedEvent, promoted (+78 more)

### Community 125 - "ProfileView"
Cohesion: 0.16
Nodes (11): ProfileHero, .memberSince, ProfileHeroBackground, .body, .glow, ProfileInfoRow, .body, ProfileRowLabel (+3 more)

### Community 126 - "FriendRecordView"
Cohesion: 0.13
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "Equatable"
Cohesion: 0.06
Nodes (29): MatchCompletionSnapshot, .decided, AccountUser, .fullName, AccountXP, APIError, badServer, .errorDescription (+21 more)

### Community 128 - "Path"
Cohesion: 0.17
Nodes (9): RankedSearchPulse, .body, .radar, RankedSlantHalf, RankedSlantLine, RankedVersusBackdrop, .body, RankedWaitingPulse (+1 more)

### Community 129 - "TrainingXPBreakdown"
Cohesion: 0.21
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 130 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 131 - "CodingKeys"
Cohesion: 0.25
Nodes (8): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds

### Community 132 - "NormPoint"
Cohesion: 0.07
Nodes (12): BoardMapper, .isReady, .quality, CalibrationQuality, BoardLabels, DartLearning, DartSample, BoardGeometry (+4 more)

### Community 133 - "FriendDirectory"
Cohesion: 0.05
Nodes (42): EmptyCard, .body, Eyebrow, .body, FriendActionButton, .body, FriendBanner, .body (+34 more)

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "LegCeremonyView"
Cohesion: 0.08
Nodes (30): CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body (+22 more)

### Community 136 - "ProfileBadge"
Cohesion: 0.32
Nodes (8): ProfileBadge, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body, .body

### Community 137 - "ContributionGrid"
Cohesion: 0.48
Nodes (5): ContributionCell, .id, ContributionGrid, ContributionWeek, MonthLabel

### Community 138 - "RivalRow"
Cohesion: 0.15
Nodes (14): H2HOutcome, draw, .id, loss, .short, .title, win, h2hOutcomeColor() (+6 more)

### Community 139 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.40
Nodes (4): PlayTimeActivityCalendar, .body, MonthGroup, .visibleHint

### Community 142 - "ButtonStyle"
Cohesion: 0.15
Nodes (7): HomeRowPressStyle, AvatarPressStyle, ProfileCardButtonStyle, .body, .body, ProfileRowButtonStyle, StudioPressStyle

### Community 143 - "HistoryOrder"
Cohesion: 0.33
Nodes (6): HistoryOrder, .id, newest, oldest, .symbol, .title

### Community 144 - ".tasks"
Cohesion: 0.23
Nodes (10): DailyChallengeSheet, .body, HomeCell, .body, HomeRing, .body, .dailyToolbarButton, .moreGroup (+2 more)

### Community 145 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 146 - "CodingKeys"
Cohesion: 0.04
Nodes (47): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+39 more)

### Community 147 - "PlayTimeLabel"
Cohesion: 0.14
Nodes (10): Components, PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont (+2 more)

### Community 148 - "Identifiable"
Cohesion: 0.05
Nodes (43): EntryStyle, darts, .id, .title, total, TrainingCategory, accuracy, adaptive (+35 more)

### Community 149 - "Match"
Cohesion: 0.07
Nodes (9): MatchColors, BoardStats, .averageRadius, .averageScore, .total, .matchCovers, .progressSheet, TurnSnapshot (+1 more)

### Community 150 - "RankedSearchView"
Cohesion: 0.05
Nodes (35): RankedVersus, Form, Mutual, .style, RankedLeagueStyle, .gradient, RankedSearchFeedback, RankedSearchView (+27 more)

### Community 151 - "ProfileView"
Cohesion: 0.21
Nodes (15): Milestone, .id, MilestonesView, .body, ProfileChrome, ProfileGroup, .body, ProfileLink (+7 more)

### Community 152 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 153 - "Event"
Cohesion: 0.40
Nodes (5): Event, bust, dart, leg, visit

### Community 154 - "Color"
Cohesion: 0.16
Nodes (15): DartChip, .body, .tint, RateRing, .body, .text, scoreBandColor(), SummaryHero (+7 more)

### Community 156 - "Color"
Cohesion: 0.09
Nodes (24): .score, GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill (+16 more)

### Community 159 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 160 - "InactivityLockTests"
Cohesion: 0.21
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 161 - "ZoomableDartboard"
Cohesion: 0.29
Nodes (5): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls

### Community 162 - "Bool"
Cohesion: 0.11
Nodes (5): VoiceScoreMode, darts, .id, .title, total

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - ".caption"
Cohesion: 0.06
Nodes (31): .expanded, AppFont, .score, .header, .header, .missing, DartFixChips, .body (+23 more)

### Community 165 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 166 - "QuickPlaySheet"
Cohesion: 0.39
Nodes (4): QuickPlayOption, QuickPlaySheet, .body, .options

### Community 168 - "Opening"
Cohesion: 0.15
Nodes (11): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+3 more)

### Community 169 - "DartTipTests"
Cohesion: 0.06
Nodes (15): BoardReference, Pick, .sure, DartTipModel, .isAvailable, TipCandidate, both, first (+7 more)

### Community 170 - "Theme"
Cohesion: 0.06
Nodes (28): .body, Theme, .body, .body, DecidingLegStarterView, .body, Choice, bull (+20 more)

### Community 171 - "HomeHero"
Cohesion: 0.27
Nodes (8): CountingNumber, .animatableData, .body, HomeHero, .body, .statsPanel, HomeTicks, .body

### Community 172 - "OnlineRules"
Cohesion: 0.11
Nodes (17): ClockStyle, any, doubles, .id, .title, .rules, .playRules, .playRules (+9 more)

### Community 173 - "TrainingSetupView"
Cohesion: 0.19
Nodes (7): .playConfig, .scorePadNumbers, TrainingSetupView, .config, .cricketDefaults, .ghost, .options

### Community 174 - "PairDataset"
Cohesion: 0.11
Nodes (8): apply(), dart_style(), PairDataset, pose(), read_image(), DetailedPairs, pairs(), random_pose()

### Community 175 - "LogoutConfirmation"
Cohesion: 0.23
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 176 - "AppStore.swift"
Cohesion: 0.05
Nodes (31): EnvironmentValues, MainTabView, .body, RootView, .body, .content, .contentReady, .guestBound (+23 more)

### Community 177 - "CareerLiveSimView"
Cohesion: 0.08
Nodes (25): CareerAvatar, .body, .hue, .initials, Array, CareerLiveSimView, .api, .body (+17 more)

### Community 180 - "FrameRelay"
Cohesion: 0.13
Nodes (5): VisionMode, calibrate, score, FrameRelay, SnapshotBox

### Community 182 - "Theme.swift"
Cohesion: 0.27
Nodes (7): DartboardArt, .body, HeroCardBackground, .body, StatTile, .body, View

### Community 183 - "pairs.py"
Cohesion: 0.19
Nodes (7): os, main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 184 - "StreakSheet"
Cohesion: 0.22
Nodes (10): .dateText, .streakToolbarButton, StreakSheet, .body, .days, .hero, .streak, .summary (+2 more)

### Community 189 - "MapState"
Cohesion: 0.25
Nodes (8): MapState, .color, lost, off, rough, .spoken, starting, tracked

### Community 190 - "SwiftUI"
Cohesion: 0.07
Nodes (20): ActivityKit, AVFoundation, Combine, CoreML, VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable (+12 more)

### Community 191 - "CalibrationDemo"
Cohesion: 0.22
Nodes (4): CoreGraphics, CalibrationDemo, Frame, .isOn

### Community 192 - "CGFloat"
Cohesion: 0.10
Nodes (22): Array, BracketCard, .body, BracketConnectors, .animatableData, BracketMetrics, .unit, BracketPlacement (+14 more)

### Community 193 - "Kind"
Cohesion: 0.29
Nodes (7): Kind, consistency, deciding, finishing, mental, pressure, scoring

### Community 194 - "CareerSummary"
Cohesion: 0.23
Nodes (6): ListResponse, CareerSummary, Player, HomeCareerCard, .body, HomeCareerPressStyle

### Community 195 - "MatchUpload"
Cohesion: 0.18
Nodes (11): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+3 more)

### Community 196 - "CareerCreateView"
Cohesion: 0.24
Nodes (4): CareerCreateView, .body, .rangeChooser, .statsSource

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 202 - "MatchSettingsSheet"
Cohesion: 0.13
Nodes (12): MatchDisplay, .bestVisit, .dartCount, .first9, .lastVisit, .scope, .showsExtraNumbers, MatchSettingsSheet (+4 more)

### Community 203 - "LegChips"
Cohesion: 0.14
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 205 - "CareerTimeBar"
Cohesion: 0.23
Nodes (7): CareerTimeBar, .action, .bar, .body, .dateText, .icon, .status

### Community 208 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 211 - "Phase"
Cohesion: 0.25
Nodes (8): Phase, accepted, found, missed, opponentMissed, queueing, searching, starting

### Community 213 - "RivalSummary"
Cohesion: 0.29
Nodes (5): ProfileHeadToHeadCard, .body, .total, ProfilePhoto, RivalSummary

### Community 216 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 217 - "String"
Cohesion: 0.05
Nodes (25): CareerText, Equipment, .id, Player, Recent, Row, Qualification, ServerConfig (+17 more)

### Community 219 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 223 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 227 - "Match"
Cohesion: 0.40
Nodes (3): Match, .currentDarts, .liveProjection

### Community 230 - "Decodable"
Cohesion: 0.07
Nodes (55): AchievementsResponse, ArticleResponse, AutoplayResponse, Result, MatchResponse, CareerMatch, .finished, .isUserTurn (+47 more)

### Community 233 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

### Community 240 - "GameConfig"
Cohesion: 0.08
Nodes (15): GameConfig, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs, .shownSets (+7 more)

## Knowledge Gaps
- **1283 isolated node(s):** `.body`, `.isDebut`, `.duration`, `.opponentIsBot`, `.body` (+1278 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1762 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **20 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `CameraScoreView`, `Equatable`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `SetupView`, `LiveMatchState`, `GhostOffer`, `Void`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `TrainingGoal`, `CareerHomeView`, `OnlineSession`, `VisitLog`, `BotPlayingStyle`, `CareerState`, `RankedHomeView`, `CareerPlayerDetail`, `.find`, `CareerMoneyView`, `SeatDraft`, `VoiceScoreListener`, `SetupView.swift`, `CareerStore`, `TrainingHomeView`, `TrainingKind`, `Int`, `PlayTime`, `Sendable`, `.make`, `CareerAPI`, `.award`, `CareerRoute`, `CoinTossView`, `MatchDetailView`, `OnlineMatchLink`, `GameConfig`, `HeadToHeadStandingView`, `Checkout`, `OnlineRoomView`, `CGFloat`, `XCTestCase`, `HistoryView`, `HeadToHeadView.swift`, `LoginView`, `RivalKey`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `MatchCompletionLedger`, `View`, `CareerMatchResult`, `ClassicTrainingSetupView`, `TrainingDefinition`, `.data`, `.rulesStep`, `StatsView.swift`, `ContentState`, `CelebrationFillGIF`, `CheckoutStats`, `DoubleInsight`, `HomeView.swift`, `CommentaryTakeRecorder`, `DartiqoAccount`, `GameMode`, `CareerTimeTravelView`, `FriendFindView`, `GhostKind`, `HeadToHeadPregameView`, `CareerTournamentView`, `GameMode`, `BullOffView`, `SettingsView.swift`, `CommentaryCue`, `CommentaryRecordView`, `CareerSkill`, `MatchLiveActivity`, `MatchView`, `ProfileDotPulse`, `MatchLiveActivityWidget.swift`, `VisionNetwork`, `DateRangeSheet`, `.data`, `Commentator`, `TrainingInfoSheet`, `AvatarPicker`, `CompareRow`, `TrainingDefinition`, `BoardCalibrationView`, `ShakeView`, `CareerCalendarItem`, `BotChoice`, `MakersNoteView.swift`, `View`, `BoardPointModel`, `CodingKeys`, `OnlineHistoryRecord`, `RankedLeague`, `ProfileView`, `FriendRecordView`, `Equatable`, `TrainingXPBreakdown`, `MatchTabAccessory`, `CodingKeys`, `NormPoint`, `FriendDirectory`, `LegCeremonyView`, `ProfileBadge`, `ContributionGrid`, `RivalRow`, `.init`, `PlayTimeActivityCalendar`, `HistoryOrder`, `.tasks`, `Int`, `CodingKeys`, `PlayTimeLabel`, `Identifiable`, `Match`, `RankedSearchView`, `ProfileView`, `MatchLiveActivityViews.swift`, `Color`, `HeatmapView`, `Color`, `.make`, `HistoryModeFilter`, `Bool`, `StatsPeriod`, `.caption`, `QuickPlaySheet`, `Opening`, `DartTipTests`, `Theme`, `HomeHero`, `OnlineRules`, `TrainingSetupView`, `AppStore.swift`, `CareerLiveSimView`, `Theme.swift`, `StreakSheet`, `MapState`, `SwiftUI`, `CGFloat`, `Kind`, `CareerSummary`, `MatchUpload`, `CareerCreateView`, `LegChips`, `CareerTimeBar`, `.player`, `RivalSummary`, `Kind`, `ProfileFriendsCard`, `Decodable`, `HomeActivityCard`, `MatchScoreboard`, `MatchClock`, `GameConfig`?**
  _High betweenness centrality (0.503) - this node is a cross-community bridge._
- **Are the 104 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 104 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.body`, `.isDebut`, `.duration` to the rest of the system?**
  _1283 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `CameraScoreView` be split into smaller, more focused modules?**
  _Cohesion score 0.07163561076604555 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `CameraScoreView`, `Equatable`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `LiveMatchState`, `GhostOffer`, `Void`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `BotEngineTests`, `BotPlayingStyle`, `CareerState`, `CareerPlayerDetail`, `BoardFrameAnalyzer`, `.find`, `CareerMoneyView`, `Foundation`, `SeatDraft`, `SetupView.swift`, `TrainingKind`, `Int`, `PlayTime`, `Sendable`, `.make`, `CareerAPI`, `.award`, `CareerRoute`, `CoinTossView`, `MatchDetailView`, `GameConfig`, `HeadToHeadStandingView`, `OnlineRoomView`, `CameraSession`, `HeadToHeadView.swift`, `LoginView`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `XCTestCase`, `MatchCompletionLedger`, `CareerMatchResult`, `ClassicTrainingSetupView`, `CheckoutStats`, `DoubleInsight`, `GameMode`, `CareerTimeTravelView`, `HeadToHeadPregameView`, `CareerTournamentView`, `TearOff`, `SettingsView.swift`, `CommentaryCue`, `ScoringSetup`, `CareerSkill`, `MatchView`, `ProfileDotPulse`, `.render`, `Commentator`, `CompareRow`, `BoardCalibrationView`, `CareerCalendarItem`, `BotChoice`, `BoardPointModel`, `RankedLeague`, `FriendRecordView`, `Equatable`, `NormPoint`, `FriendDirectory`, `LaunchView`, `LegCeremonyView`, `.reading`, `.tasks`, `Match`, `RankedSearchView`, `ProfileView`, `Color`, `.caption`, `DartTipTests`, `HomeHero`, `CareerLiveSimView`, `FrameRelay`, `CalibrationDemo`, `CGFloat`, `MatchUpload`, `CareerCreateView`, `String`, `Decodable`, `BotStatistics`?**
  _High betweenness centrality (0.138) - this node is a cross-community bridge._
- **Are the 24 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 24 INFERRED edges - model-reasoned connections that need verification._
- **Should `Equatable` be split into smaller, more focused modules?**
  _Cohesion score 0.04736842105263158 - nodes in this community are weakly interconnected._