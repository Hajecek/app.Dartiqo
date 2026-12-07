# Graph Report - design-unify-app-3d4d41  (2026-12-07)

## Corpus Check
- 234 files · ~360,645 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 17 file(s) not represented in the graph (top: .plist 6, (none) 2, .mlmodel 2)

## Summary
- 7099 nodes · 21694 edges · 226 communities (198 shown, 28 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 2067 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `2bf11c37`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- CameraScoreView
- CareerAPI
- AppStore
- Dart
- SegmentRoseChart
- Aim
- SetupView
- LiveMatchState
- synth.py
- GhostOffer
- AverageScope
- TrainingRun
- OutRule
- ManualScorePad
- DartWatch
- TrainingPlayView
- TrainingGoal
- BotEngineTests
- CareerSummary
- OnlineSession
- VisitLog
- Level
- CareerState
- RankedHomeView
- CareerPlayerDetail
- BoardCalibration.swift
- .find
- CareerMoneyView
- Foundation
- Path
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
- Identifiable
- .award
- String
- CoinTossView
- MatchDetailView
- OnlineMatchLink
- GameConfig
- PreviewView
- Checkout
- OnlineRoomView
- TouchDownControl
- DartiqoUITests
- HistoryView
- ClockStyle
- RivalRow
- Color
- LoginView
- Double
- Color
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
- Coordinator
- .format
- ContentState
- CelebrationFillGIF
- CheckoutStats
- DoubleInsight
- HomeView.swift
- CommentaryTakeRecorder
- train.py
- DartiqoAccount
- GameMode
- Context
- .dismiss
- GhostKind
- HeadToHeadPregameView
- CareerTournamentView
- GameMode
- ViewModifier
- BullOffView
- evaluate.py
- .isBust
- CareerState
- SettingsView.swift
- CommentaryCue
- ScoringSetup
- CommentaryRecordView
- CareerSkill
- MatchLiveActivity
- IslandPullRefresh
- Transaction
- ProfileDotPulse
- MatchLiveActivityWidget.swift
- .render
- DateRangeSheet
- ScoreEntryError
- Commentator
- TrainingInfoSheet
- BotPortrait
- AvatarPicker
- VoiceScoreParser
- ButtonStyle
- BoardCalibrationView
- ShakeView
- CareerCalendarItem
- TapOrHoldControl
- BotChoice
- MakersNoteView.swift
- RecentGamesCard
- BoardPointModel
- FriendFindView
- Friend
- Dartiqo
- View
- RankedLeague
- ProfileView.swift
- FriendRecordView
- Equatable
- .aim
- TrainingXPBreakdown
- MatchTabAccessory
- .make
- NormPoint
- FriendLink
- LaunchView
- LegCeremonyView
- ProfileBadge
- .parse
- PopGestureLock
- .reading
- .body
- PlayTimeActivityCalendar
- ShakeView
- CommentaryLibrary
- .tasks
- Int
- CodingKeys
- PlayTimeLabel
- Mode
- MatchView
- RankedSearchView
- FriendPickerSheet
- MatchLiveActivityViews.swift
- CGFloat
- View
- CaseIterable
- MatchHistoryRow
- APIConnection
- Equatable
- HistoryModeFilter
- InactivityLockTests
- CodingKeys
- Match
- StatsPeriod
- .caption
- PreviewSupport
- QuickPlaySheet
- SmoothExpand
- Opening
- DartTipTests
- AppIconPicker
- HomeAverageTrend
- DuelRow
- ScoringSurface
- PairDataset
- LogoutConfirmation
- AppStore.swift
- CareerLiveSimView
- Match
- HistoryResultFilter
- CameraSession
- BiometryKind
- Theme.swift
- pairs.py
- StreakSheet
- ShareSheet
- Phase
- PushRegistrar.swift
- Event
- MapState
- SwiftUI
- Kind
- CGFloat
- HeatmapView
- .subscript
- MatchUpload
- VoiceScoreMode
- SkillChart
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- MatchSavedSplash
- BoardDataset
- SeatDraft
- HeadToHead
- VisitScore
- CommentaryCueTests
- ProfileFriendsCard
- Level
- .player
- Theme
- MatchScoreBanner
- Phase
- .chart
- RivalSummary
- SeededRandom
- Kind
- String
- README.md
- Kind
- Status
- .likelyFixes
- MatchLiveActivityWidget
- HomeActivityCard
- MatchScoreboard
- MatchClock
- GameConfig

## God Nodes (most connected - your core abstractions)
1. `Dart` - 305 edges
2. `AppStore` - 304 edges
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
- `main()` --calls--> `os`  [EXTRACTED]
  Tools/DartVision/pairs.py → Dartiqo/Features/Match/CameraScoreView.swift
- `.averageTrend` --references--> `AppStore`  [INFERRED]
  Dartiqo/Features/Home/HomeView.swift → Dartiqo/Data/AppStore.swift

## Import Cycles
- None detected.

## Communities (226 total, 28 thin omitted)

### Community 0 - "CameraScoreView"
Cohesion: 0.07
Nodes (34): VisionPacket, BoardCalibration, .cameraSpace, .isCalibrated, .isCameraMapped, .tiltRatio, BoardFitCanvas, CameraHit (+26 more)

### Community 1 - "CareerAPI"
Cohesion: 0.09
Nodes (15): CareerAPI, AbilityPreview, Empty, Failure, ForecastResponse, CareerAPIError, .errorDescription, CareerAutoplay (+7 more)

### Community 2 - "AppStore"
Cohesion: 0.05
Nodes (38): AppStore, .activeMatch, .activeTrainingSession, .average, .boardCalibration, .boardMapper, .cameraAccuracy, .commentator (+30 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (14): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .targets, .summary (+6 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (26): BoardGeometry, triples, singles, .body, BoardFace, BoardInteractionModifier, TouchDartboard, .body (+18 more)

### Community 5 - "Aim"
Cohesion: 0.09
Nodes (24): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), resolvedLevel(), TrainingDeals, Aim, anyDouble (+16 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (51): GameMode, .tileColors, OnlineSetupMode, PressScale, SetupStep, game, opening, rules (+43 more)

### Community 7 - "LiveMatchState"
Cohesion: 0.14
Nodes (6): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, LiveMatchStateTests

### Community 8 - "synth.py"
Cohesion: 0.12
Nodes (12): pose(), colour(), grey(), paint(), Painter, polygon(), random_dart(), random_light() (+4 more)

### Community 9 - "GhostOffer"
Cohesion: 0.08
Nodes (19): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+11 more)

### Community 10 - "AverageScope"
Cohesion: 0.09
Nodes (21): AverageScope, .detail, hidden, .id, leg, match, perLeg, .symbol (+13 more)

### Community 11 - "TrainingRun"
Cohesion: 0.24
Nodes (6): idealScoringDart(), TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult

### Community 13 - "ManualScorePad"
Cohesion: 0.05
Nodes (44): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .presets (+36 more)

### Community 14 - "DartWatch"
Cohesion: 0.05
Nodes (28): BoardAnchors, .outers, .anchors, .draft, NormPoint, .isUsable, BoardGrid, Sampler (+20 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.07
Nodes (19): TrainingPlayView, .body, .bottomBar, .cameraReady, .canEditThrownDarts, .canUndo, .checkoutRemaining, .classicScoreboard (+11 more)

### Community 16 - "TrainingGoal"
Cohesion: 0.14
Nodes (5): TrainingCoach, TrainingPlans, TrainingRecommendation, .id, TrainingRNG

### Community 17 - "BotEngineTests"
Cohesion: 0.06
Nodes (19): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+11 more)

### Community 18 - "CareerSummary"
Cohesion: 0.08
Nodes (17): ListResponse, CareerSummary, CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body (+9 more)

### Community 19 - "OnlineSession"
Cohesion: 0.06
Nodes (19): OnlineLobby, OnlineToast, OnlineHomeView, .body, .completionCard, .hall, .invitesSection, .mine (+11 more)

### Community 20 - "VisitLog"
Cohesion: 0.08
Nodes (31): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, Kind (+23 more)

### Community 21 - "Level"
Cohesion: 0.21
Nodes (3): BotDifficulty, Blend, BotThrowModel

### Community 22 - "CareerState"
Cohesion: 0.04
Nodes (65): Ranking, CareerDefense, .id, Ranking, .code, oom, protour, .short (+57 more)

### Community 23 - "RankedHomeView"
Cohesion: 0.07
Nodes (29): RankedBoardPlayer, RankedLeaderboard, OnlineSectionHeader, .body, RankedBoardRows, .body, RankedHomeView, .api (+21 more)

### Community 24 - "CareerPlayerDetail"
Cohesion: 0.19
Nodes (9): CareerPlayerDetail, Attributes, Real, CareerStats, PhotoCredit, CareerMetric, .body, CareerPlayerView (+1 more)

### Community 25 - "BoardCalibration.swift"
Cohesion: 0.19
Nodes (4): BoardRings, Homography, LinearSolve, .matrix

### Community 26 - ".find"
Cohesion: 0.08
Nodes (13): TrainingEngine, TrainingConfig, TrainingSession, TrainingLaunch, .id, TrainingSuggestion, .id, TrainingSuggestions (+5 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (30): Charts, CareerFinance, PrizeMoney, CareerMoneyView, .body, Flow, .id, Point (+22 more)

### Community 28 - "Foundation"
Cohesion: 0.10
Nodes (7): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, Gaussian, DartboardGeometry, DartThrowSimulator

### Community 29 - "Path"
Cohesion: 0.05
Nodes (43): Path, LobbyPanel, OnlinePill, .body, .body, RankedBadge, .accessibilityText, .body (+35 more)

### Community 30 - "VoiceScoreListener"
Cohesion: 0.11
Nodes (3): RecorderFinishProxy, VoiceScoreListener, .isListening

### Community 31 - "SetupView.swift"
Cohesion: 0.06
Nodes (43): ClosedRange, .modeBar, AddPlayerTile, .body, AddTilePressStyle, Pin, ChoiceCard, .body (+35 more)

### Community 32 - "CareerStore"
Cohesion: 0.03
Nodes (72): CareerPlayersPage, ArenaScene, .body, .palette, .symbol, .symbolStyle, CareerArticle, .readMinutes (+64 more)

### Community 33 - "dataset.py"
Cohesion: 0.12
Nodes (13): apply(), canvas_from_board(), background(), board_from_image(), dart_mask(), dart_style(), directional_blur(), disc() (+5 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.11
Nodes (17): TrainingHomeView, .canAdvance, .games, .hasRulesStep, .headline, .isLastStep, .motion, .progress (+9 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (51): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+43 more)

### Community 36 - "Int"
Cohesion: 0.19
Nodes (9): ResolvedBot, .isCustom, SetupDraft, .includesMe, .canContinue, .coinTossPlayers, .handicapOverview, SeatFace (+1 more)

### Community 37 - "PlayTime"
Cohesion: 0.16
Nodes (11): MatchPoint, Components, ContributionCell, .id, ContributionGrid, ContributionWeek, Day, .id (+3 more)

### Community 38 - "Sendable"
Cohesion: 0.05
Nodes (25): DartShot, TipSamples, .count, Found, Kind, added, corrected, Point (+17 more)

### Community 39 - ".make"
Cohesion: 0.19
Nodes (6): PlayerLevel, .growthLabel, TrainingAchievements, .level, .levelProgress, PlayerLevelTests

### Community 40 - "Identifiable"
Cohesion: 0.06
Nodes (77): AchievementsResponse, ArticleResponse, AutoplayResponse, Result, MatchResponse, NewsResponse, Outcome, .isWin (+69 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "String"
Cohesion: 0.05
Nodes (26): CareerText, OnlineHistoryRecord, Person, Turn, CareerNextMatchCard, .body, .format, .header (+18 more)

### Community 43 - "CoinTossView"
Cohesion: 0.11
Nodes (20): .currentPlayer, Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront() (+12 more)

### Community 44 - "MatchDetailView"
Cohesion: 0.12
Nodes (16): PrimaryButton, BarItem, .id, BarList, .body, czech(), MatchDetailView, .body (+8 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.10
Nodes (12): .activeMatch, .botIsThrowing, .holdingBotVisit, .screen, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer (+4 more)

### Community 46 - "GameConfig"
Cohesion: 0.10
Nodes (19): .inputDescription, handicaps, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentState (+11 more)

### Community 47 - "PreviewView"
Cohesion: 0.24
Nodes (4): CameraPreview, PreviewView, .layerClass, .videoPreviewLayer

### Community 48 - "Checkout"
Cohesion: 0.10
Nodes (17): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+9 more)

### Community 49 - "OnlineRoomView"
Cohesion: 0.06
Nodes (30): .you, OnlinePlayer, OnlineCapsuleButton, .body, OnlineCompletion, OnlineHeader, .body, OnlineNotice (+22 more)

### Community 50 - "TouchDownControl"
Cohesion: 0.15
Nodes (3): .body, TouchDownCatcher, TouchDownControl

### Community 52 - "HistoryView"
Cohesion: 0.10
Nodes (17): czechCount(), HistoryMonth, HistoryPressStyle, HistoryView, .archiveEmpty, .body, .deleteAlertMessage, .deleteAlertTitle (+9 more)

### Community 53 - "ClockStyle"
Cohesion: 0.15
Nodes (10): ClockStyle, any, doubles, .id, .title, .config, .lengthRules, .rulesStep (+2 more)

### Community 54 - "RivalRow"
Cohesion: 0.15
Nodes (13): H2HOutcome, draw, .id, loss, .short, .title, win, RivalRow (+5 more)

### Community 55 - "Color"
Cohesion: 0.09
Nodes (31): HomeDots, .body, h2hCount(), H2HFace, h2hOutcomeColor(), H2HPanelLabel, .body, H2HPanelMeter (+23 more)

### Community 56 - "LoginView"
Cohesion: 0.09
Nodes (21): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+13 more)

### Community 57 - "Double"
Cohesion: 0.05
Nodes (29): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, Double, BoardDetection, .score (+21 more)

### Community 58 - "Color"
Cohesion: 0.18
Nodes (10): DefenceBar, .body, LobbyState, Color, HeadToHeadProfileEntry, .accessibilityLabel, .rivals, .standingTint (+2 more)

### Community 59 - "HeadToHead"
Cohesion: 0.10
Nodes (17): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+9 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.10
Nodes (17): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+9 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.11
Nodes (14): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+6 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.13
Nodes (13): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+5 more)

### Community 64 - "MatchCompletionLedger"
Cohesion: 0.08
Nodes (14): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+6 more)

### Community 65 - "View"
Cohesion: 0.17
Nodes (15): Avatar, .body, .header, .body, CompareRow, .id, .leader, .split (+7 more)

### Community 66 - "CareerMatchResult"
Cohesion: 0.07
Nodes (19): sets, CareerMatchView, .body, CareerMatchResult, .background, .body, .currentScore, .detail (+11 more)

### Community 67 - "ClassicTrainingSetupView"
Cohesion: 0.12
Nodes (19): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, Setting, accuracy, checkoutHint (+11 more)

### Community 68 - "TrainingDefinition"
Cohesion: 0.09
Nodes (21): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingCategory, accuracy (+13 more)

### Community 70 - "Coordinator"
Cohesion: 0.19
Nodes (4): ContactPicker, Coordinator, Draft, ImportedContact

### Community 71 - ".format"
Cohesion: 0.07
Nodes (38): .score, GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill (+30 more)

### Community 72 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.10
Nodes (19): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+11 more)

### Community 75 - "DoubleInsight"
Cohesion: 0.09
Nodes (18): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+10 more)

### Community 76 - "HomeView.swift"
Cohesion: 0.07
Nodes (31): .body, AnimatedLogo, .body, FeaturePreview, .body, HomeHero, .body, HomePressStyle (+23 more)

### Community 78 - "train.py"
Cohesion: 0.11
Nodes (8): main(), Block, conv(), decode(), Deployed, DeployedPair, PointNet, stage()

### Community 79 - "DartiqoAccount"
Cohesion: 0.06
Nodes (13): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, AccountUser (+5 more)

### Community 80 - "GameMode"
Cohesion: 0.15
Nodes (19): PlayTime, .activeDays, .busiestDay, .perActiveDay, .perMatch, .total, .playTime, PlayTimeCard (+11 more)

### Community 81 - "Context"
Cohesion: 0.24
Nodes (3): TapOrHoldOverlay, PlayerStatsSheetController, PlayerStatsSheetLock

### Community 82 - ".dismiss"
Cohesion: 0.11
Nodes (15): .actions, FriendCreateView, .body, .canSave, Field, email, name, username (+7 more)

### Community 83 - "GhostKind"
Cohesion: 0.05
Nodes (38): GhostCategory, day, form, .id, match, record, smart, .title (+30 more)

### Community 84 - "HeadToHeadPregameView"
Cohesion: 0.11
Nodes (16): .yearMonthTotals, HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration (+8 more)

### Community 85 - "CareerTournamentView"
Cohesion: 0.09
Nodes (16): CareerTournamentDetail, Reference, Array, CareerMatchRow, .body, .userResult, CareerTournamentInfoSheet, .body (+8 more)

### Community 86 - "GameMode"
Cohesion: 0.17
Nodes (10): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+2 more)

### Community 87 - "ViewModifier"
Cohesion: 0.10
Nodes (8): Surface, ResultDetailCard, HistoryCardStyle, HistoryGroupRowStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 88 - "BullOffView"
Cohesion: 0.12
Nodes (18): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+10 more)

### Community 89 - "evaluate.py"
Cohesion: 0.11
Nodes (15): score(), boards(), main(), pairs(), outcomes(), pair_line(), pair_outcomes(), phantom() (+7 more)

### Community 91 - "CareerState"
Cohesion: 0.05
Nodes (32): StateResponse, CareerState, Attributes, Career, Finance, Player, .body, .body (+24 more)

### Community 92 - "SettingsView.swift"
Cohesion: 0.04
Nodes (59): Commentator, custom, .id, system, .title, CalibrationPage, .body, .calibration (+51 more)

### Community 93 - "CommentaryCue"
Cohesion: 0.08
Nodes (19): ClipFilter, all, .id, missing, ready, .symbol, .title, CommentaryLibraryView (+11 more)

### Community 95 - "CommentaryRecordView"
Cohesion: 0.11
Nodes (17): samples, CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micCaption, .owner (+9 more)

### Community 96 - "CareerSkill"
Cohesion: 0.11
Nodes (26): CareerMatchAnalyzer, CareerMatchSample, .checkoutPct, CareerSkill, .color, .id, CareerSkillDetailSheet, .body (+18 more)

### Community 98 - "IslandPullRefresh"
Cohesion: 0.15
Nodes (13): IslandBlob, .animatableData, .body, IslandDrop, IslandPull, IslandPullRefresh, .body, .drop (+5 more)

### Community 99 - "Transaction"
Cohesion: 0.17
Nodes (4): Transaction, .id, .body, .matchCanvas

### Community 100 - "ProfileDotPulse"
Cohesion: 0.13
Nodes (11): FriendFace, .body, .tint, ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile (+3 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 103 - ".render"
Cohesion: 0.31
Nodes (3): BoardImage, FrameWarp, Planes

### Community 104 - "DateRangeSheet"
Cohesion: 0.16
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - "ScoreEntryError"
Cohesion: 0.11
Nodes (18): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+10 more)

### Community 106 - "Commentator"
Cohesion: 0.16
Nodes (12): .body, CommentaryCopy, CommentaryStudioLink, .body, .count, .fraction, .total, CommentatorOptionRow (+4 more)

### Community 107 - "TrainingInfoSheet"
Cohesion: 0.18
Nodes (13): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingInfoSheet (+5 more)

### Community 108 - "BotPortrait"
Cohesion: 0.14
Nodes (7): .levelScrubber, .readingSummary, BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 109 - "AvatarPicker"
Cohesion: 0.13
Nodes (14): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+6 more)

### Community 111 - "ButtonStyle"
Cohesion: 0.15
Nodes (13): TrainingCategory, .tileColors, TrainingCenterView, .body, .divider, .header, .progressCard, .suggestionsSection (+5 more)

### Community 112 - "BoardCalibrationView"
Cohesion: 0.04
Nodes (40): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+32 more)

### Community 113 - "ShakeView"
Cohesion: 0.22
Nodes (3): CodePasteControl, PasteTarget, .joinBar

### Community 114 - "CareerCalendarItem"
Cohesion: 0.11
Nodes (19): CalendarResponse, CareerCalendarItem, .isMine, .month, CareerCalendarView, .body, .emptyText, .emptyTitle (+11 more)

### Community 115 - "TapOrHoldControl"
Cohesion: 0.15
Nodes (5): TapOrHoldControl, Phase, dragged, held, pressing

### Community 116 - "BotChoice"
Cohesion: 0.15
Nodes (6): BotChoice, .isCustom, BotPickerTarget, FriendPickerTarget, .openSeatTile, .rosterStep

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "RecentGamesCard"
Cohesion: 0.14
Nodes (15): HistoryDeleteTarget, .id, match, training, .detailHero, outcome(), RecentGamesCard, .allRow (+7 more)

### Community 119 - "BoardPointModel"
Cohesion: 0.09
Nodes (11): BoardPointModel, Found, .isAvailable, heat, BoardPointTests, DartVision, Data, Naměřeno (3. 12. 2026, testovací část) (+3 more)

### Community 120 - "FriendFindView"
Cohesion: 0.22
Nodes (7): DirectoryPerson, .fullName, fetchedAvatar(), FriendFindView, .body, .localHits, .ready

### Community 121 - "Friend"
Cohesion: 0.20
Nodes (6): Contacts, ContactsUI, Friend, .asPicked, MatchUploadTests, PhotosUI

### Community 122 - "Dartiqo"
Cohesion: 0.08
Nodes (12): ActivityKit, CoreGraphics, CoreML, CoreVideo, Dartiqo, DartiqoTests, Foundation, ImageIO (+4 more)

### Community 123 - "View"
Cohesion: 0.09
Nodes (5): AnyPrimitiveButtonStyle, HomeRowPressStyle, ResultRise, TrainingStartBar, .body

### Community 124 - "RankedLeague"
Cohesion: 0.04
Nodes (60): RankedChange, .after, .afterTitle, .before, .beforeTitle, .changedLeague, RankedEvent, promoted (+52 more)

### Community 125 - "ProfileView.swift"
Cohesion: 0.11
Nodes (25): Milestone, .id, MilestonesView, .body, ProfileChrome, ProfileGroup, .body, ProfileHero (+17 more)

### Community 126 - "FriendRecordView"
Cohesion: 0.13
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "Equatable"
Cohesion: 0.04
Nodes (46): APIError, badServer, .errorDescription, network, server, unauthorized, DartiqoAPI, ProfilePhotoUpdate (+38 more)

### Community 129 - "TrainingXPBreakdown"
Cohesion: 0.15
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 130 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 131 - ".make"
Cohesion: 0.11
Nodes (10): BotStatistics, CodingKeys, clockTarget, legs, marks, opened, points, remaining (+2 more)

### Community 132 - "NormPoint"
Cohesion: 0.06
Nodes (15): BoardMapper, .isReady, .quality, CalibrationPoints, CalibrationQuality, DartLearning, DartSample, .verifySections (+7 more)

### Community 133 - "FriendLink"
Cohesion: 0.05
Nodes (41): FriendBook, FriendLink, FriendActionButton, .body, FriendBanner, .body, FriendCardModifier, .radius (+33 more)

### Community 134 - "LaunchView"
Cohesion: 0.09
Nodes (12): .body, LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView (+4 more)

### Community 135 - "LegCeremonyView"
Cohesion: 0.09
Nodes (27): LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body, .checkoutCard (+19 more)

### Community 136 - "ProfileBadge"
Cohesion: 0.14
Nodes (12): AvatarPressStyle, ProfileBadge, .body, .initials, ProfileBadgeRays, .body, ProfileCardButtonStyle, ProfileGlassBadge (+4 more)

### Community 139 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 140 - ".body"
Cohesion: 0.31
Nodes (5): CareerMovement, .body, CareerRankingRow, CareerRankingsView, .body

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.35
Nodes (5): PlayTimeActivityCalendar, .body, .monthBars, MonthGroup, .visibleHint

### Community 142 - "ShakeView"
Cohesion: 0.29
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 143 - "CommentaryLibrary"
Cohesion: 0.11
Nodes (18): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+10 more)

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
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "Mode"
Cohesion: 0.29
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

### Community 149 - "MatchView"
Cohesion: 0.05
Nodes (32): BoardDetailSelection, .id, MatchColors, MatchView, .appIsActive, .botTaskKey, .ceremonyChromeGap, .clockRuns (+24 more)

### Community 150 - "RankedSearchView"
Cohesion: 0.05
Nodes (33): RankedVersus, Form, Mutual, RankedSearchFeedback, RankedSearchView, .actions, .avatarSize, .awaitingConfirm (+25 more)

### Community 151 - "FriendPickerSheet"
Cohesion: 0.39
Nodes (4): FriendPickerSheet, .body, .full, PickedFriend

### Community 152 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 154 - "View"
Cohesion: 0.10
Nodes (25): DartChip, .body, .tint, HistoryDetailHeader, .body, HistoryHeroStyle, HistorySection, .body (+17 more)

### Community 155 - "CaseIterable"
Cohesion: 0.07
Nodes (26): EntryStyle, darts, .id, .title, total, BoardLens, fields, .id (+18 more)

### Community 156 - "MatchHistoryRow"
Cohesion: 0.28
Nodes (7): MatchHistoryRow, .body, .detail, .me, .rivals, .rowStatus, .title

### Community 158 - "Equatable"
Cohesion: 0.06
Nodes (53): AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare, weak (+45 more)

### Community 159 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 160 - "InactivityLockTests"
Cohesion: 0.09
Nodes (11): EnvironmentValues, MainTabView, RootView, .content, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate (+3 more)

### Community 161 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, doubleIn, format, legsToWin, mode, options, outRule, setsToWin (+1 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - ".caption"
Cohesion: 0.07
Nodes (27): .expanded, AppFont, .score, .header, .header, .missing, DartFixChips, .body (+19 more)

### Community 165 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 166 - "QuickPlaySheet"
Cohesion: 0.33
Nodes (4): QuickPlayOption, QuickPlaySheet, .body, .options

### Community 167 - "SmoothExpand"
Cohesion: 0.22
Nodes (4): Shake, .animatableData, ShakeEffect, .animatableData

### Community 168 - "Opening"
Cohesion: 0.14
Nodes (11): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+3 more)

### Community 169 - "DartTipTests"
Cohesion: 0.05
Nodes (19): BoardReference, Pick, .sure, DartTipModel, .isAvailable, TipCandidate, VisionNetwork, .isAvailable (+11 more)

### Community 170 - "AppIconPicker"
Cohesion: 0.24
Nodes (13): AppIconPicker, .body, .dots, .icons, .selected, DartiqoIcon, .current, .preview (+5 more)

### Community 171 - "HomeAverageTrend"
Cohesion: 0.19
Nodes (9): .summaryBlock, SkillRadar, .body, CountingNumber, .animatableData, .body, HomeAverageTrend, .body (+1 more)

### Community 172 - "DuelRow"
Cohesion: 0.33
Nodes (4): DuelRow, .id, .leader, .split

### Community 173 - "ScoringSurface"
Cohesion: 0.22
Nodes (9): ScoringSurface, board, camera, grid, .icon, .id, .title, total (+1 more)

### Community 176 - "AppStore.swift"
Cohesion: 0.08
Nodes (12): DartiqoPersonHit, JSONDocument, .readableContentTypes, SettingsView, .accountValue, .appearanceTitle, .calibrationValue, .graceTitle (+4 more)

### Community 177 - "CareerLiveSimView"
Cohesion: 0.09
Nodes (19): CareerAvatar, .hue, .initials, CareerLiveSimView, .api, .body, .content, .footer (+11 more)

### Community 178 - "Match"
Cohesion: 0.25
Nodes (3): Match, .currentDarts, .liveProjection

### Community 179 - "HistoryResultFilter"
Cohesion: 0.14
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 180 - "CameraSession"
Cohesion: 0.08
Nodes (8): VisionMode, calibrate, score, .cameraLayer, CameraSession, .maxZoom, FrameRelay, SnapshotBox

### Community 181 - "BiometryKind"
Cohesion: 0.25
Nodes (8): BiometryKind, .current, deviceCode, faceID, opticID, .symbol, touchID, .unlockTitle

### Community 182 - "Theme.swift"
Cohesion: 0.17
Nodes (12): BlockLabelStyle, DartboardArt, .body, EmptyCard, .body, Eyebrow, .body, HeroCardBackground (+4 more)

### Community 183 - "pairs.py"
Cohesion: 0.21
Nodes (6): main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 184 - "StreakSheet"
Cohesion: 0.19
Nodes (12): .dateText, .streakToolbarButton, StreakDay, .id, StreakSheet, .body, .days, .hero (+4 more)

### Community 186 - "Phase"
Cohesion: 0.29
Nodes (7): Phase, askingPermission, idle, listening, preparing, recognizing, unavailable

### Community 187 - "PushRegistrar.swift"
Cohesion: 0.40
Nodes (4): Notification.Name, FirebaseCore, FirebaseMessaging, UserNotifications

### Community 188 - "Event"
Cohesion: 0.40
Nodes (5): Event, bust, dart, leg, visit

### Community 189 - "MapState"
Cohesion: 0.25
Nodes (8): MapState, .color, lost, off, rough, .spoken, starting, tracked

### Community 190 - "SwiftUI"
Cohesion: 0.13
Nodes (13): AVFoundation, Combine, AppSection, home, play, training, TrainingColors, .resultXPBanner (+5 more)

### Community 191 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

### Community 192 - "CGFloat"
Cohesion: 0.12
Nodes (20): Array, BracketCard, .body, BracketConnectors, .animatableData, BracketPlacement, .animatableData, CareerBracket (+12 more)

### Community 195 - "MatchUpload"
Cohesion: 0.26
Nodes (10): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+2 more)

### Community 196 - "VoiceScoreMode"
Cohesion: 0.17
Nodes (9): VoiceScoreCommand, bust, darts, total, VoiceScoreMode, darts, .id, .title (+1 more)

### Community 197 - "SkillChart"
Cohesion: 0.53
Nodes (5): SkillChart, .body, .low, Point, .top

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 200 - "MatchSavedSplash"
Cohesion: 0.08
Nodes (9): CeremonyFade, MatchSavedSplash, .backdrop, .badge, .body, .card, .meshPoints, .body (+1 more)

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 202 - "SeatDraft"
Cohesion: 0.12
Nodes (6): GamePreset, Match, SeatDraft, .ghostSeat, .ghostOffer, .rosterHint

### Community 203 - "HeadToHead"
Cohesion: 0.21
Nodes (10): .body, HomeHeroBackground, .body, HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body (+2 more)

### Community 206 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 207 - "Level"
Cohesion: 0.22
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 208 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 209 - "Theme"
Cohesion: 0.07
Nodes (28): Theme, DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick (+20 more)

### Community 210 - "MatchScoreBanner"
Cohesion: 0.29
Nodes (5): HistoryTabs, .body, MatchScoreBanner, .body, .tint

### Community 211 - "Phase"
Cohesion: 0.25
Nodes (8): Phase, accepted, found, missed, opponentMissed, queueing, searching, starting

### Community 212 - ".chart"
Cohesion: 0.23
Nodes (8): TrainingChartsView, .body, .points, TrainingDayPoint, .id, TrainingPlanView, .body, .form

### Community 213 - "RivalSummary"
Cohesion: 0.29
Nodes (5): ProfileHeadToHeadCard, .body, .total, ProfilePhoto, RivalSummary

### Community 216 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 217 - "String"
Cohesion: 0.08
Nodes (5): ServerConfig, LocalServerDiscovery, Probe, .parts, .body

### Community 219 - "Kind"
Cohesion: 0.29
Nodes (7): Kind, consistency, deciding, finishing, mental, pressure, scoring

### Community 220 - "Status"
Cohesion: 0.33
Nodes (6): Status, denied, idle, ready, requesting, unavailable

### Community 223 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 233 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

### Community 240 - "GameConfig"
Cohesion: 0.10
Nodes (13): GameConfig, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs, .shownSets (+5 more)

## Knowledge Gaps
- **1285 isolated node(s):** `.averageText`, `.completionText`, `pressing`, `held`, `dragged` (+1280 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1764 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **28 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `CameraScoreView`, `CareerAPI`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `SetupView`, `LiveMatchState`, `GhostOffer`, `AverageScope`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `TrainingGoal`, `BotEngineTests`, `CareerSummary`, `OnlineSession`, `VisitLog`, `Level`, `CareerState`, `RankedHomeView`, `CareerPlayerDetail`, `.find`, `CareerMoneyView`, `Path`, `VoiceScoreListener`, `SetupView.swift`, `CareerStore`, `TrainingHomeView`, `TrainingKind`, `Int`, `PlayTime`, `Sendable`, `.make`, `Identifiable`, `.award`, `CoinTossView`, `MatchDetailView`, `OnlineMatchLink`, `GameConfig`, `Checkout`, `OnlineRoomView`, `HistoryView`, `ClockStyle`, `RivalRow`, `Color`, `LoginView`, `Color`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `MatchCompletionLedger`, `View`, `CareerMatchResult`, `ClassicTrainingSetupView`, `TrainingDefinition`, `.data`, `Coordinator`, `.format`, `ContentState`, `CelebrationFillGIF`, `CheckoutStats`, `DoubleInsight`, `HomeView.swift`, `CommentaryTakeRecorder`, `DartiqoAccount`, `GameMode`, `GhostKind`, `HeadToHeadPregameView`, `CareerTournamentView`, `GameMode`, `BullOffView`, `CareerState`, `SettingsView.swift`, `CommentaryCue`, `CommentaryRecordView`, `CareerSkill`, `MatchLiveActivity`, `Transaction`, `ProfileDotPulse`, `MatchLiveActivityWidget.swift`, `.commitRecording`, `DateRangeSheet`, `ScoreEntryError`, `Commentator`, `TrainingInfoSheet`, `BotPortrait`, `AvatarPicker`, `VoiceScoreParser`, `ButtonStyle`, `BoardCalibrationView`, `ShakeView`, `CareerCalendarItem`, `BotChoice`, `MakersNoteView.swift`, `RecentGamesCard`, `BoardPointModel`, `FriendFindView`, `Friend`, `View`, `RankedLeague`, `ProfileView.swift`, `FriendRecordView`, `Equatable`, `TrainingXPBreakdown`, `MatchTabAccessory`, `.make`, `NormPoint`, `FriendLink`, `LegCeremonyView`, `ProfileBadge`, `.parse`, `.body`, `PlayTimeActivityCalendar`, `CommentaryLibrary`, `.tasks`, `Int`, `CodingKeys`, `PlayTimeLabel`, `Mode`, `MatchView`, `RankedSearchView`, `FriendPickerSheet`, `MatchLiveActivityViews.swift`, `View`, `CaseIterable`, `MatchHistoryRow`, `Equatable`, `HistoryModeFilter`, `CodingKeys`, `Match`, `StatsPeriod`, `.caption`, `QuickPlaySheet`, `Opening`, `DartTipTests`, `AppIconPicker`, `HomeAverageTrend`, `DuelRow`, `ScoringSurface`, `AppStore.swift`, `CareerLiveSimView`, `HistoryResultFilter`, `BiometryKind`, `Theme.swift`, `StreakSheet`, `Phase`, `MapState`, `Kind`, `CGFloat`, `HeatmapView`, `MatchUpload`, `VoiceScoreMode`, `SkillChart`, `MatchSavedSplash`, `SeatDraft`, `CommentaryCueTests`, `ProfileFriendsCard`, `Level`, `.player`, `Theme`, `MatchScoreBanner`, `.chart`, `RivalSummary`, `Kind`, `String`, `Kind`, `HomeActivityCard`, `MatchScoreboard`, `MatchClock`, `GameConfig`?**
  _High betweenness centrality (0.474) - this node is a cross-community bridge._
- **Are the 104 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 104 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.averageText`, `.completionText`, `pressing` to the rest of the system?**
  _1285 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `CameraScoreView` be split into smaller, more focused modules?**
  _Cohesion score 0.07459505541346974 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `CameraScoreView`, `CareerAPI`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `LiveMatchState`, `GhostOffer`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `BotEngineTests`, `CareerSummary`, `Level`, `CareerState`, `CareerPlayerDetail`, `BoardCalibration.swift`, `.find`, `CareerMoneyView`, `Foundation`, `Path`, `SetupView.swift`, `TrainingKind`, `Int`, `PlayTime`, `Sendable`, `.make`, `Identifiable`, `.award`, `String`, `CoinTossView`, `MatchDetailView`, `GameConfig`, `OnlineRoomView`, `Color`, `LoginView`, `Color`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `XCTestCase`, `MatchCompletionLedger`, `View`, `CareerMatchResult`, `ClassicTrainingSetupView`, `.format`, `CheckoutStats`, `DoubleInsight`, `HomeView.swift`, `GameMode`, `HeadToHeadPregameView`, `CareerTournamentView`, `CareerState`, `SettingsView.swift`, `CommentaryCue`, `ScoringSetup`, `CareerSkill`, `Transaction`, `ProfileDotPulse`, `.render`, `Commentator`, `BoardCalibrationView`, `BotChoice`, `BoardPointModel`, `View`, `RankedLeague`, `ProfileView.swift`, `FriendRecordView`, `.make`, `NormPoint`, `FriendLink`, `LaunchView`, `LegCeremonyView`, `.reading`, `.tasks`, `MatchView`, `RankedSearchView`, `CGFloat`, `View`, `Equatable`, `.caption`, `DartTipTests`, `HomeAverageTrend`, `DuelRow`, `CareerLiveSimView`, `CameraSession`, `CGFloat`, `MatchUpload`, `SkillChart`, `SeatDraft`, `Level`, `.chart`, `.likelyFixes`?**
  _High betweenness centrality (0.133) - this node is a cross-community bridge._
- **Are the 25 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 25 INFERRED edges - model-reasoned connections that need verification._
- **Should `CareerAPI` be split into smaller, more focused modules?**
  _Cohesion score 0.09343200740055504 - nodes in this community are weakly interconnected._