# Graph Report - hrat-online-lobby-design-26ffad  (2026-12-06)

## Corpus Check
- 228 files · ~342,425 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 17 file(s) not represented in the graph (top: .plist 6, (none) 2, .mlmodel 2)

## Summary
- 6779 nodes · 20668 edges · 234 communities (195 shown, 39 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1993 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `aecd209b`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- CameraScoreView
- Decodable
- AppStore
- Dart
- SegmentRoseChart
- HeadToHeadPregameView
- SetupView
- CameraSession
- Painter
- GhostOffer
- OnlineSession
- TrainingRun
- OutRule
- ManualScorePad
- DartWatch
- TrainingPlayView
- CareerLiveSimView
- BotPlayingStyle
- CareerCreateView
- BoardCalibrationView
- VisitLog
- CareerPlayerDetail
- CareerOverviewView.swift
- View
- HistoryResultFilter
- HeadToHeadStandingView
- TrainingDefinition
- CareerMoneyView
- Foundation
- Level
- CareerMatchResult
- SetupView.swift
- CareerStore
- dataset.py
- TrainingHomeView
- TrainingKind
- SeatDraft
- ContributionGrid
- Int
- .make
- BoardGeometry
- .award
- CareerRoute
- .format
- RivalRow
- OnlineMatchLink
- GameConfig
- Sendable
- Checkout
- RootView
- GameOutcome
- GhostPickerSheet
- HistoryView
- CoinTossView
- Aim
- RivalKey
- DartiqoAccount
- Double
- DartShot
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- XCTestCase
- CareerSkill
- TapOrHoldControl
- CareerTimeTravelView
- TrainingCenterView
- .data
- FriendRecordView
- SetupDraft
- Identifiable
- CelebrationFillGIF
- CheckoutStats
- Avatar
- Match
- CommentaryTakeRecorder
- train.py
- DartSample
- DartTipTests
- LoginView
- Friend
- TrainingModels.swift
- GameMode
- CareerTournamentView
- OnlineRoomView
- FriendEditView
- BullOffView
- evaluate.py
- HomeView.swift
- SIMD2
- SettingsView.swift
- TrainingCategory
- ScoringSetup
- IslandPullRefresh
- PlayTime
- MatchLiveActivity
- .aim
- FriendCopy
- ProfileDotPulse
- MatchLiveActivityWidget.swift
- .pixel
- MatchUpload
- DateRangeSheet
- TrainingXPBreakdown
- BotChoice
- CommentaryLibrary
- OnlineMatchDecodeTests
- AvatarPicker
- ClassicTrainingSetupView
- Int
- BoardCalibrationTests
- LiveMatchState
- TrainingCoach
- CommentaryRecordView
- MakersNoteView.swift
- TrainingCenterView
- QuickPlaySheet
- ClockStyle
- CodingKeys
- Foundation
- InactivityLockTests
- GameOutcome
- CareerAPI
- BotLevel
- OnlineMatch
- FriendEditView
- BoardRefiner
- RecentGamesCard
- NormPoint
- DartTipModel
- StatsView.swift
- LaunchView
- LegCeremonyView
- MatchCompletionTests
- Coordinator
- .money
- .reading
- .custom
- PlayTimeActivityCalendar
- LogoutConfirmation
- CareerBracketCanvas
- TargetSeriesStatsSheet
- MatchLiveActivityViews.swift
- Phase
- PlayTimeLabel
- CareerTournamentView.swift
- CareerCalendarView
- BoardReference
- GhostKind
- Visit
- OnlineRules
- Probe
- SkillChart
- HistoryModeFilter
- PreviewSupport
- MatchDetailPage
- CodingKeys
- CommentaryCue
- Opening
- Transaction
- StatsPeriod
- MatchView
- Pick
- FriendFindView
- OnlineRules
- VoiceScoreListener
- MatchSettingsSheet
- APIConnection
- CareerAvatar
- CareerTournamentDetail
- TouchDownControl
- PairDataset
- Kind
- PopGestureLock
- Event
- StarterPick
- FriendPickerSheet
- BotPortrait
- View
- CommentaryCueTests
- pairs.py
- ProfileView
- CommentaryLibraryView
- ProfileView.swift
- ContentState
- CalibrationDemo
- .aim
- Theme.swift
- ShakeView
- .player
- MatchTabAccessory
- TrainingSetupView
- ArenaScene
- RivalSummary
- .parse
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- Theme
- BoardDataset
- ProfileFriendsCard
- GhostCategory
- .chart
- FriendDirectory
- board.py
- ShareSheet
- String
- FriendFace
- H2HOutcome
- Foundation
- Equatable
- CodingKeys
- MatchLiveActivityWidget
- MatchHistoryRow
- DartVision
- README.md
- SwiftUI
- MapState
- BotStatistics
- DartiqoUITests
- CalibrationSettingsSection
- BlockLabelStyle
- MatchScoreboard
- CaseIterable
- MatchClock
- ScoreEntryError
- Tab
- PlayerStatsSheetController
- Kind

## God Nodes (most connected - your core abstractions)
1. `Dart` - 352 edges
2. `AppStore` - 301 edges
3. `MatchView` - 244 edges
4. `SetupView` - 165 edges
5. `Theme` - 94 edges
6. `OutRule` - 80 edges
7. `StoredData` - 79 edges
8. `GameConfig` - 79 edges
9. `TrainingPlayView` - 72 edges
10. `SetupDraft` - 72 edges

## Surprising Connections (you probably didn't know these)
- `Opravy z aplikace` --references--> `TipSamples`  [INFERRED]
  Tools/DartVision/README.md → Dartiqo/Core/Board/DartShot.swift
- `Postup` --references--> `DartTipTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/DartTipTests.swift
- `Postup` --references--> `BoardPointTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/BoardPointTests.swift
- `.body` --calls--> `MatchView`  [INFERRED]
  Dartiqo/Features/Online/OnlineRoomView.swift → Dartiqo/Features/Match/MatchView.swift
- `.body` --calls--> `Transaction`  [INFERRED]
  Dartiqo/Features/Play/SetupView.swift → Dartiqo/Data/Online/CareerModels.swift

## Import Cycles
- None detected.

## Communities (234 total, 39 thin omitted)

### Community 0 - "CameraScoreView"
Cohesion: 0.08
Nodes (31): BoardCalibration, .cameraSpace, .isCalibrated, .isCameraMapped, BoardFitCanvas, CameraHit, .needsCheck, CameraHitChips (+23 more)

### Community 1 - "Decodable"
Cohesion: 0.22
Nodes (9): CareerRankingPage, Rule, Standing, CareerMovement, .body, CareerRankingRow, .body, CareerRankingsView (+1 more)

### Community 2 - "AppStore"
Cohesion: 0.05
Nodes (34): TrainingPlan, AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .cameraAccuracy, .commentator (+26 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (12): BoardGeometry, MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .targets (+4 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (26): BoardGeometry, triples, singles, Path, .body, BoardFace, BoardInteractionModifier, TouchDartboard (+18 more)

### Community 5 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (49): GameMode, .tileColors, ModeInfoSheet, .beats, .body, .rules, OnlineSetupMode, SetupStep (+41 more)

### Community 7 - "CameraSession"
Cohesion: 0.06
Nodes (18): VisionMode, calibrate, score, .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer (+10 more)

### Community 9 - "GhostOffer"
Cohesion: 0.08
Nodes (25): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+17 more)

### Community 10 - "OnlineSession"
Cohesion: 0.06
Nodes (22): OnlineInvite, .summary, OnlineLobby, OnlineLobbySettings, .body, OnlineHomeView, .body, .mine (+14 more)

### Community 11 - "TrainingRun"
Cohesion: 0.26
Nodes (5): TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult

### Community 13 - "ManualScorePad"
Cohesion: 0.05
Nodes (44): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .presets (+36 more)

### Community 14 - "DartWatch"
Cohesion: 0.09
Nodes (16): Sampler, DartBlobs, Scan, Tip, DartWatch, Absorb, dart, fresh (+8 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.06
Nodes (28): TrainingAction, dart, ready, ScoringSurface, board, camera, grid, .icon (+20 more)

### Community 16 - "CareerLiveSimView"
Cohesion: 0.10
Nodes (16): CareerLiveSimView, .api, .body, .content, .footer, .logSheet, LogVisit, .logVisits (+8 more)

### Community 17 - "BotPlayingStyle"
Cohesion: 0.05
Nodes (22): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+14 more)

### Community 18 - "CareerCreateView"
Cohesion: 0.10
Nodes (12): CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body, .content, .header (+4 more)

### Community 19 - "BoardCalibrationView"
Cohesion: 0.04
Nodes (37): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+29 more)

### Community 20 - "VisitLog"
Cohesion: 0.08
Nodes (29): .shown, czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine (+21 more)

### Community 21 - "CareerPlayerDetail"
Cohesion: 0.18
Nodes (11): CareerPlayerDetail, Attributes, Real, CareerStats, HeadToHead, PhotoCredit, Ranking, CareerMetric (+3 more)

### Community 22 - "CareerOverviewView.swift"
Cohesion: 0.04
Nodes (55): .months, AnyPrimitiveButtonStyle, CareerDateBadge, .body, CareerDateSheet, .body, CareerDecisionCard, .body (+47 more)

### Community 23 - "View"
Cohesion: 0.09
Nodes (26): BoardLens, fields, .id, impacts, .symbol, .title, BoardLensPicker, .body (+18 more)

### Community 24 - "HistoryResultFilter"
Cohesion: 0.14
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 25 - "HeadToHeadStandingView"
Cohesion: 0.08
Nodes (27): HeadToHeadStandingView, .boardsCard, .body, .cardFill, .debutMark, .debutNote, .header, .isAhead (+19 more)

### Community 26 - "TrainingDefinition"
Cohesion: 0.08
Nodes (19): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingEngine, TrainingConfig (+11 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.12
Nodes (19): CareerFinance, PrizeMoney, CareerMoneyView, .body, Point, .id, CareerTransactionRow, CareerTransactionsView (+11 more)

### Community 28 - "Foundation"
Cohesion: 0.11
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "Level"
Cohesion: 0.25
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 30 - "CareerMatchResult"
Cohesion: 0.07
Nodes (18): sets, CareerMatchView, .body, CareerMatchResult, .background, .body, .currentScore, .detail (+10 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.05
Nodes (44): ClosedRange, HomeCareerPressStyle, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData, .body (+36 more)

### Community 32 - "CareerStore"
Cohesion: 0.06
Nodes (51): CareerNewsArticle, .summary, CareerNewsItem, CareerPlayersPage, CareerArticle, .readMinutes, Scene, arena (+43 more)

### Community 33 - "dataset.py"
Cohesion: 0.11
Nodes (17): background(), board_from_image(), dart_mask(), directional_blur(), disc(), photometric(), photometric_pair(), recolour() (+9 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.06
Nodes (38): AVKit, .summary, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat (+30 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (51): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+43 more)

### Community 36 - "SeatDraft"
Cohesion: 0.15
Nodes (7): ResolvedBot, .isCustom, GamePreset, Match, SeatDraft, .ghostSeat, SeatFace

### Community 37 - "ContributionGrid"
Cohesion: 0.14
Nodes (14): MatchPoint, Components, ContributionCell, .id, ContributionGrid, ContributionWeek, Day, .id (+6 more)

### Community 38 - "Int"
Cohesion: 0.10
Nodes (7): BoardDetailSelection, .id, MatchColors, BoardStats, .total, .matchCovers, .progressSheet

### Community 39 - ".make"
Cohesion: 0.19
Nodes (6): PlayerLevel, .growthLabel, TrainingAchievements, .level, .levelProgress, PlayerLevelTests

### Community 40 - "BoardGeometry"
Cohesion: 0.09
Nodes (12): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardDetection, .score (+4 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "CareerRoute"
Cohesion: 0.11
Nodes (17): CareerNextMatchCard, .body, .format, .header, .versus, .when, CareerText, CareerUpNextCard (+9 more)

### Community 43 - ".format"
Cohesion: 0.15
Nodes (15): czechCount(), historyDay(), .body, .filterCaption, .standingsCard, .detail, .countLine, trainingDuration() (+7 more)

### Community 44 - "RivalRow"
Cohesion: 0.09
Nodes (27): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .rivals (+19 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.12
Nodes (8): .activeMatch, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID, RemoteUpdate, .yourTurn

### Community 46 - "GameConfig"
Cohesion: 0.10
Nodes (15): GameConfig, handicaps, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs (+7 more)

### Community 47 - "Sendable"
Cohesion: 0.13
Nodes (9): TipSamples, .count, Found, Kind, added, corrected, Point, Record (+1 more)

### Community 48 - "Checkout"
Cohesion: 0.09
Nodes (14): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+6 more)

### Community 49 - "RootView"
Cohesion: 0.04
Nodes (36): EnvironmentValues, MainTabView, .body, RootView, .body, .content, .contentReady, .guestBound (+28 more)

### Community 50 - "GameOutcome"
Cohesion: 0.14
Nodes (6): .tiltRatio, BoardPointModel, Found, .isAvailable, heat, BoardPointTests

### Community 51 - "GhostPickerSheet"
Cohesion: 0.09
Nodes (17): .toolbar, .actions, GhostInfoSheet, .body, .intro, GhostPickerSheet, .body, .canConfirm (+9 more)

### Community 52 - "HistoryView"
Cohesion: 0.09
Nodes (16): CompareTable, HistoryMonth, HistoryPressStyle, HistoryView, .archiveEmpty, .deleteAlertMessage, .deleteAlertTitle, .deleteConfirmTitle (+8 more)

### Community 53 - "CoinTossView"
Cohesion: 0.06
Nodes (34): .currentPlayer, DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick (+26 more)

### Community 54 - "Aim"
Cohesion: 0.08
Nodes (28): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+20 more)

### Community 56 - "DartiqoAccount"
Cohesion: 0.09
Nodes (8): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, MatchSync

### Community 57 - "Double"
Cohesion: 0.11
Nodes (14): BoardRings, Double, Homography, LinearSolve, BoardDetector, Number, Ray, Run (+6 more)

### Community 58 - "DartShot"
Cohesion: 0.11
Nodes (10): DartShot, DartPhotoPicker, .body, .pinch, DartPhotoSheet, .body, .manualBoard, .offersMiss (+2 more)

### Community 59 - "HeadToHead"
Cohesion: 0.12
Nodes (17): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+9 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.11
Nodes (17): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+9 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.11
Nodes (16): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+8 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.13
Nodes (13): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+5 more)

### Community 64 - "CareerSkill"
Cohesion: 0.10
Nodes (29): CareerMatchAnalyzer, CareerMatchSample, .checkoutPct, CareerSkill, .color, .id, CareerSkillDetailSheet, .body (+21 more)

### Community 65 - "TapOrHoldControl"
Cohesion: 0.15
Nodes (7): .actionGrid, TapOrHoldControl, Phase, dragged, held, pressing, TapOrHoldOverlay

### Community 66 - "CareerTimeTravelView"
Cohesion: 0.07
Nodes (21): AnyTransition, .tearOff, CalendarSheet, .body, CareerTimeTravelView, .body, .calendar, .days (+13 more)

### Community 67 - "TrainingCenterView"
Cohesion: 0.09
Nodes (17): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+9 more)

### Community 70 - "FriendRecordView"
Cohesion: 0.21
Nodes (3): VisionNetwork, .isAvailable, Output

### Community 71 - "SetupDraft"
Cohesion: 0.13
Nodes (13): SetupDraft, .includesMe, .canAddSeat, .canContinue, .coinTossPlayers, .ghostOffer, .handicapOverview, .handicapSummary (+5 more)

### Community 72 - "Identifiable"
Cohesion: 0.10
Nodes (33): AchievementsResponse, CareerAchievement, .id, Equipment, .id, Sponsor, CareerHistory, Result (+25 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.07
Nodes (28): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+20 more)

### Community 75 - "Avatar"
Cohesion: 0.13
Nodes (17): Avatar, .header, .body, .body, CompareRow, .id, .leader, .split (+9 more)

### Community 76 - "Match"
Cohesion: 0.12
Nodes (15): GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentState, .isGhostTurn, .needsBullOff (+7 more)

### Community 78 - "train.py"
Cohesion: 0.10
Nodes (9): main(), Block, conv(), decode(), Deployed, DeployedPair, focal_loss(), PointNet (+1 more)

### Community 80 - "DartTipTests"
Cohesion: 0.15
Nodes (4): both, first, DartTipTests, .handAtTheBoard

### Community 81 - "LoginView"
Cohesion: 0.08
Nodes (22): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+14 more)

### Community 82 - "Friend"
Cohesion: 0.19
Nodes (12): .dateText, .streakToolbarButton, StreakDay, .id, StreakSheet, .body, .days, .hero (+4 more)

### Community 83 - "TrainingModels.swift"
Cohesion: 0.09
Nodes (21): AimTally, .id, .rate, SegmentPick, list, rare, weak, TrainingFeedback (+13 more)

### Community 84 - "GameMode"
Cohesion: 0.17
Nodes (10): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+2 more)

### Community 85 - "CareerTournamentView"
Cohesion: 0.17
Nodes (3): CareerText, CareerTournamentView, .body

### Community 86 - "OnlineRoomView"
Cohesion: 0.08
Nodes (26): LobbyPanel, OnlineCapsuleButton, .body, OnlineHeader, .body, OnlineNotice, .body, OnlinePill (+18 more)

### Community 88 - "BullOffView"
Cohesion: 0.11
Nodes (20): bots, Array, DuelRow, .id, .leader, .split, BullOffView, .body (+12 more)

### Community 89 - "evaluate.py"
Cohesion: 0.13
Nodes (13): score(), boards(), main(), outcomes(), pair_line(), pair_outcomes(), phantom(), evaluate_board() (+5 more)

### Community 90 - "HomeView.swift"
Cohesion: 0.08
Nodes (27): AnimatedLogo, .body, CountingNumber, .animatableData, .body, FeaturePreview, HomeHero, .body (+19 more)

### Community 91 - "SIMD2"
Cohesion: 0.15
Nodes (6): BoardGrid, DartAxis, Pose, .label, .body, CameraFeed

### Community 92 - "SettingsView.swift"
Cohesion: 0.05
Nodes (57): Commentator, custom, .id, system, .title, CalibrationPage, .calibration, .mapped (+49 more)

### Community 93 - "TrainingCategory"
Cohesion: 0.17
Nodes (12): TrainingCategory, accuracy, adaptive, checkout, daily, doubles, endurance, .id (+4 more)

### Community 95 - "IslandPullRefresh"
Cohesion: 0.15
Nodes (12): IslandBlob, .animatableData, .body, IslandPull, IslandPullRefresh, .ballCenter, .body, .drop (+4 more)

### Community 96 - "PlayTime"
Cohesion: 0.13
Nodes (20): Charts, PlayTime, .activeDays, .busiestDay, .perActiveDay, .perMatch, .total, .playTimeSoloSegments (+12 more)

### Community 98 - ".aim"
Cohesion: 0.16
Nodes (8): .micButton, SettingsView, .accountValue, .appearanceTitle, .calibrationValue, .graceTitle, .lockGraceSelection, .profile

### Community 99 - "FriendCopy"
Cohesion: 0.18
Nodes (6): HistoryCardStyle, HistoryGroupRowStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 100 - "ProfileDotPulse"
Cohesion: 0.12
Nodes (12): ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile, ProfileInfoRow, .body, ProfileLink (+4 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - ".pixel"
Cohesion: 0.16
Nodes (3): BoardImage, FrameWarp, Planes

### Community 103 - "MatchUpload"
Cohesion: 0.18
Nodes (11): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+3 more)

### Community 104 - "DateRangeSheet"
Cohesion: 0.16
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - "TrainingXPBreakdown"
Cohesion: 0.21
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 106 - "BotChoice"
Cohesion: 0.15
Nodes (5): BotChoice, .isCustom, BotPickerTarget, FriendPickerTarget, .rosterStep

### Community 109 - "AvatarPicker"
Cohesion: 0.13
Nodes (14): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+6 more)

### Community 110 - "ClassicTrainingSetupView"
Cohesion: 0.12
Nodes (20): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, Setting, accuracy, checkoutHint (+12 more)

### Community 111 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 112 - "BoardCalibrationTests"
Cohesion: 0.09
Nodes (10): BoardMapper, .isReady, .quality, CalibrationPoints, CalibrationQuality, .manualSections, ManualCheck, BoardCalibrationTests (+2 more)

### Community 113 - "LiveMatchState"
Cohesion: 0.14
Nodes (6): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, LiveMatchStateTests

### Community 115 - "TrainingCoach"
Cohesion: 0.09
Nodes (15): TrainingCoach, TrainingPlans, TrainingGoal, average, checkouts, complete, consistency, doubles (+7 more)

### Community 116 - "CommentaryRecordView"
Cohesion: 0.06
Nodes (30): samples, .body, CommentaryCopy, .body, CommentaryRecordView, .body, .canPlay, .clockText (+22 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "TrainingCenterView"
Cohesion: 0.09
Nodes (20): TrainingLaunch, .id, TrainingSuggestion, .id, TrainingSuggestions, TrainingSetupDestination, .body, TrainingCategory (+12 more)

### Community 119 - "QuickPlaySheet"
Cohesion: 0.39
Nodes (4): QuickPlayOption, QuickPlaySheet, .body, .options

### Community 120 - "ClockStyle"
Cohesion: 0.11
Nodes (17): ClockStyle, any, doubles, .id, .title, .config, .modeBar, OptionSwitcher (+9 more)

### Community 121 - "CodingKeys"
Cohesion: 0.17
Nodes (9): VoiceScoreCommand, bust, darts, total, VoiceScoreMode, darts, .id, .title (+1 more)

### Community 122 - "Foundation"
Cohesion: 0.15
Nodes (5): CoreVideo, Dartiqo, ImageIO, simd, XCTest

### Community 123 - "InactivityLockTests"
Cohesion: 0.13
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 124 - "GameOutcome"
Cohesion: 0.08
Nodes (27): .score, GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill (+19 more)

### Community 125 - "CareerAPI"
Cohesion: 0.07
Nodes (53): CareerAPI, AbilityPreview, ArticleResponse, AutoplayResponse, Result, Empty, Failure, ForecastResponse (+45 more)

### Community 126 - "BotLevel"
Cohesion: 0.13
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "OnlineMatch"
Cohesion: 0.07
Nodes (17): APIError, badServer, .errorDescription, network, server, unauthorized, DartiqoAPI, ProfilePhotoUpdate (+9 more)

### Community 128 - "FriendEditView"
Cohesion: 0.10
Nodes (17): Contacts, ContactsUI, FriendCreateView, .body, .canSave, Field, email, name (+9 more)

### Community 129 - "BoardRefiner"
Cohesion: 0.18
Nodes (8): BoardLabels, BoardRefiner, Crossing, Result, Run, .mid, .thickness, Sampler

### Community 130 - "RecentGamesCard"
Cohesion: 0.15
Nodes (14): HistoryDeleteTarget, .id, match, training, .detailHero, outcome(), RecentGamesCard, .allRow (+6 more)

### Community 131 - "NormPoint"
Cohesion: 0.14
Nodes (8): BoardAnchors, .outers, .anchors, .draft, NormPoint, .isUsable, LumaWindow, .body

### Community 132 - "DartTipModel"
Cohesion: 0.13
Nodes (7): DartTipModel, .isAvailable, ModelFixtures, Anchor, .bundle, Sample, Point

### Community 133 - "StatsView.swift"
Cohesion: 0.08
Nodes (32): BarItem, .id, BarList, .body, DartChip, .body, .tint, HistoryHeroStyle (+24 more)

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "LegCeremonyView"
Cohesion: 0.07
Nodes (31): CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body (+23 more)

### Community 137 - "Coordinator"
Cohesion: 0.18
Nodes (4): ContactPicker, Coordinator, Draft, ImportedContact

### Community 138 - ".money"
Cohesion: 0.16
Nodes (9): Flow, .id, .results, .body, MoneyIcon, .body, MoneyTotal, .body (+1 more)

### Community 139 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 140 - ".custom"
Cohesion: 0.18
Nodes (4): BotDifficulty, Blend, BotThrowModel, .shownLevel

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.23
Nodes (7): HeatmapView, .body, PlayTimeActivityCalendar, .body, .monthBars, MonthGroup, .visibleHint

### Community 142 - "LogoutConfirmation"
Cohesion: 0.19
Nodes (5): .hallMenu, AccountView, .body, LogoutConfirmation, View

### Community 143 - "CareerBracketCanvas"
Cohesion: 0.06
Nodes (38): Array, BracketCard, .body, BracketConnectors, .animatableData, BracketMetrics, .unit, BracketPlacement (+30 more)

### Community 144 - "TargetSeriesStatsSheet"
Cohesion: 0.11
Nodes (19): .expanded, AppFont, .score, .header, .header, .missing, .card, .body (+11 more)

### Community 145 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 146 - "Phase"
Cohesion: 0.29
Nodes (7): Phase, askingPermission, idle, listening, preparing, recognizing, unavailable

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "CareerTournamentView.swift"
Cohesion: 0.14
Nodes (11): Array, CareerMatchRow, .body, CareerTournamentDetail, .userResult, InfoTile, .body, TournamentSheet (+3 more)

### Community 149 - "CareerCalendarView"
Cohesion: 0.13
Nodes (16): CalendarResponse, CareerCalendarItem, .isMine, .month, CareerCalendarView, .body, .emptyText, .emptyTitle (+8 more)

### Community 151 - "GhostKind"
Cohesion: 0.12
Nodes (16): GhostKind, beatPB, best, .catalog, .category, .detail, .id, last (+8 more)

### Community 152 - "Visit"
Cohesion: 0.13
Nodes (10): .inputDescription, Visit, .average, .n180, .visitLogSheet, Kind, open, visit (+2 more)

### Community 154 - "Probe"
Cohesion: 0.05
Nodes (20): CalibrationAdvice, ServerConfig, SocialProvider, apple, google, .title, TokenStore, LocalServerDiscovery (+12 more)

### Community 155 - "SkillChart"
Cohesion: 0.53
Nodes (5): SkillChart, .body, .low, Point, .top

### Community 156 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 157 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 158 - "MatchDetailPage"
Cohesion: 0.33
Nodes (6): MatchDetailPage, board, .id, overview, stats, .title

### Community 159 - "CodingKeys"
Cohesion: 0.04
Nodes (45): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+37 more)

### Community 160 - "CommentaryCue"
Cohesion: 0.12
Nodes (16): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+8 more)

### Community 161 - "Opening"
Cohesion: 0.14
Nodes (11): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+3 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "MatchView"
Cohesion: 0.04
Nodes (32): MatchView, .appIsActive, .body, .botIsThrowing, .botTaskKey, .ceremonyChromeGap, .clockRuns, .correctionCover (+24 more)

### Community 165 - "Pick"
Cohesion: 0.22
Nodes (7): DartFusion, Pick, .sure, Source, model, shape, TipCandidate

### Community 166 - "FriendFindView"
Cohesion: 0.26
Nodes (4): FriendFindView, .body, .localHits, .ready

### Community 167 - "OnlineRules"
Cohesion: 0.15
Nodes (11): .rules, .playRules, .playRules, OnlineRuleChip, .id, OnlineRules, .gameMode, .lengthLabel (+3 more)

### Community 169 - "MatchSettingsSheet"
Cohesion: 0.09
Nodes (21): AverageScope, .detail, hidden, .id, leg, match, perLeg, .symbol (+13 more)

### Community 171 - "CareerAvatar"
Cohesion: 0.10
Nodes (14): ListResponse, CareerSummary, CareerAvatar, .body, .hue, .initials, OverviewPlaceholder, .body (+6 more)

### Community 174 - "PairDataset"
Cohesion: 0.11
Nodes (8): apply(), dart_style(), PairDataset, pose(), read_image(), DetailedPairs, pairs(), random_pose()

### Community 175 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 177 - "Event"
Cohesion: 0.40
Nodes (5): Event, bust, dart, leg, visit

### Community 178 - "StarterPick"
Cohesion: 0.20
Nodes (9): .coinPlayers, StarterPick, StarterPickerView, .backdrop, .body, .chosen, .confirm, .header (+1 more)

### Community 179 - "FriendPickerSheet"
Cohesion: 0.32
Nodes (5): .asPicked, FriendPickerSheet, .body, .full, PickedFriend

### Community 180 - "BotPortrait"
Cohesion: 0.17
Nodes (6): .levelScrubber, BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 181 - "View"
Cohesion: 0.08
Nodes (6): DartFixChips, .body, PhotoZoomControl, .body, PanelChip, ResultRise

### Community 183 - "pairs.py"
Cohesion: 0.19
Nodes (7): os, main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 184 - "ProfileView"
Cohesion: 0.22
Nodes (7): ProfileHero, .memberSince, ProfileHeroBackground, .body, .glow, ProfileView, .body

### Community 185 - "CommentaryLibraryView"
Cohesion: 0.09
Nodes (16): ClipFilter, all, .id, missing, ready, .symbol, .title, CommentaryLibraryView (+8 more)

### Community 186 - "ProfileView.swift"
Cohesion: 0.15
Nodes (17): AvatarPressStyle, Milestone, .id, MilestonesView, .body, ProfileCardButtonStyle, ProfileChrome, ProfileGroup (+9 more)

### Community 187 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 188 - "CalibrationDemo"
Cohesion: 0.32
Nodes (3): CalibrationDemo, Frame, .isOn

### Community 190 - "Theme.swift"
Cohesion: 0.18
Nodes (6): DartboardArt, .body, StatTile, .body, Surface, View

### Community 191 - "ShakeView"
Cohesion: 0.29
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 192 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 193 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 194 - "TrainingSetupView"
Cohesion: 0.29
Nodes (4): TrainingSetupView, .cricketDefaults, .ghost, .options

### Community 195 - "ArenaScene"
Cohesion: 0.14
Nodes (10): ArenaScene, .body, .palette, .symbol, .symbolStyle, Dartboard, .body, .content (+2 more)

### Community 196 - "RivalSummary"
Cohesion: 0.40
Nodes (4): ProfileHeadToHeadCard, .body, .total, RivalSummary

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 200 - "Theme"
Cohesion: 0.09
Nodes (21): .body, Theme, .body, DailyChallengeSheet, .body, .body, HomeActivityCard, .body (+13 more)

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 202 - "ProfileFriendsCard"
Cohesion: 0.39
Nodes (4): .yearMonthTotals, ProfileFriendsCard, .body, .empty

### Community 203 - "GhostCategory"
Cohesion: 0.25
Nodes (8): GhostCategory, day, form, .id, match, record, smart, .title

### Community 204 - ".chart"
Cohesion: 0.43
Nodes (5): TrainingChartsView, .body, .points, TrainingDayPoint, .id

### Community 205 - "FriendDirectory"
Cohesion: 0.05
Nodes (42): EmptyCard, .body, Eyebrow, .body, FriendActionButton, .body, FriendBanner, .body (+34 more)

### Community 210 - "FriendFace"
Cohesion: 0.24
Nodes (10): .body, ProfileBadge, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body (+2 more)

### Community 211 - "H2HOutcome"
Cohesion: 0.29
Nodes (7): H2HOutcome, draw, .id, loss, .short, .title, win

### Community 212 - "Foundation"
Cohesion: 0.12
Nodes (9): ActivityKit, CoreGraphics, CoreML, Notification.Name, FirebaseCore, FirebaseMessaging, Foundation, Network (+1 more)

### Community 213 - "Equatable"
Cohesion: 0.07
Nodes (41): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+33 more)

### Community 214 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, doubleIn, format, legsToWin, mode, options, outRule, setsToWin (+1 more)

### Community 215 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 216 - "MatchHistoryRow"
Cohesion: 0.33
Nodes (6): MatchHistoryRow, .body, .me, .rivals, .rowStatus, .title

### Community 217 - "DartVision"
Cohesion: 0.29
Nodes (6): DartVision, Data, Naměřeno (3. 12. 2026, testovací část), Opravy z aplikace, Postup, Proč dvojice snímků

### Community 219 - "SwiftUI"
Cohesion: 0.16
Nodes (9): AVFoundation, Combine, StudioGroup, .body, TrainingColors, .resultXPBanner, Speech, SwiftUI (+1 more)

### Community 220 - "MapState"
Cohesion: 0.25
Nodes (8): MapState, .color, lost, off, rough, .spoken, starting, tracked

### Community 226 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

### Community 227 - "CaseIterable"
Cohesion: 0.10
Nodes (19): EntryStyle, darts, .id, .title, total, Kind, consistency, deciding (+11 more)

### Community 231 - "ScoreEntryError"
Cohesion: 0.10
Nodes (20): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+12 more)

### Community 232 - "Tab"
Cohesion: 0.09
Nodes (16): .buttons, CareerShellView, .body, Tab, calendar, money, overview, player (+8 more)

### Community 240 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

## Knowledge Gaps
- **1203 isolated node(s):** `.body`, `.body`, `.body`, `.body`, `.body` (+1198 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1682 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **39 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `Probe` to `CameraScoreView`, `Decodable`, `AppStore`, `Dart`, `SegmentRoseChart`, `HeadToHeadPregameView`, `SetupView`, `GhostOffer`, `OnlineSession`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `CareerLiveSimView`, `BotPlayingStyle`, `CareerCreateView`, `BoardCalibrationView`, `VisitLog`, `CareerPlayerDetail`, `CareerOverviewView.swift`, `View`, `HistoryResultFilter`, `HeadToHeadStandingView`, `TrainingDefinition`, `CareerMoneyView`, `Level`, `CareerMatchResult`, `SetupView.swift`, `CareerStore`, `TrainingHomeView`, `TrainingKind`, `SeatDraft`, `ContributionGrid`, `Int`, `.make`, `.award`, `CareerRoute`, `.format`, `RivalRow`, `OnlineMatchLink`, `GameConfig`, `Sendable`, `Checkout`, `RootView`, `GameOutcome`, `GhostPickerSheet`, `HistoryView`, `CoinTossView`, `Aim`, `DartiqoAccount`, `DartShot`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `CareerSkill`, `CareerTimeTravelView`, `TrainingCenterView`, `.data`, `FriendRecordView`, `SetupDraft`, `Identifiable`, `CelebrationFillGIF`, `CheckoutStats`, `Avatar`, `Match`, `CommentaryTakeRecorder`, `LoginView`, `Friend`, `TrainingModels.swift`, `GameMode`, `CareerTournamentView`, `OnlineRoomView`, `BullOffView`, `HomeView.swift`, `SettingsView.swift`, `TrainingCategory`, `PlayTime`, `MatchLiveActivity`, `.aim`, `ProfileDotPulse`, `MatchLiveActivityWidget.swift`, `MatchUpload`, `DateRangeSheet`, `TrainingXPBreakdown`, `BotChoice`, `CommentaryLibrary`, `AvatarPicker`, `ClassicTrainingSetupView`, `Int`, `BoardCalibrationTests`, `LiveMatchState`, `.currentThrowStrip`, `TrainingCoach`, `CommentaryRecordView`, `MakersNoteView.swift`, `TrainingCenterView`, `QuickPlaySheet`, `ClockStyle`, `CodingKeys`, `GameOutcome`, `CareerAPI`, `BotLevel`, `OnlineMatch`, `RecentGamesCard`, `NormPoint`, `DartTipModel`, `StatsView.swift`, `LegCeremonyView`, `MatchCompletionTests`, `Coordinator`, `.money`, `.custom`, `PlayTimeActivityCalendar`, `CareerBracketCanvas`, `TargetSeriesStatsSheet`, `MatchLiveActivityViews.swift`, `Phase`, `PlayTimeLabel`, `CareerTournamentView.swift`, `CareerCalendarView`, `GhostKind`, `Visit`, `SkillChart`, `HistoryModeFilter`, `MatchDetailPage`, `CodingKeys`, `CommentaryCue`, `Opening`, `Transaction`, `StatsPeriod`, `MatchView`, `FriendFindView`, `OnlineRules`, `VoiceScoreListener`, `MatchSettingsSheet`, `APIConnection`, `CareerAvatar`, `CareerTournamentDetail`, `Kind`, `StarterPick`, `FriendPickerSheet`, `View`, `CommentaryCueTests`, `ProfileView`, `CommentaryLibraryView`, `ProfileView.swift`, `ContentState`, `Theme.swift`, `.player`, `MatchTabAccessory`, `TrainingSetupView`, `ArenaScene`, `RivalSummary`, `.parse`, `Theme`, `ProfileFriendsCard`, `GhostCategory`, `.chart`, `FriendDirectory`, `String`, `FriendFace`, `H2HOutcome`, `Equatable`, `CodingKeys`, `MatchHistoryRow`, `MapState`, `CalibrationSettingsSection`, `MatchScoreboard`, `CaseIterable`, `MatchClock`, `ScoreEntryError`, `Tab`, `.init`, `Kind`?**
  _High betweenness centrality (0.553) - this node is a cross-community bridge._
- **Are the 124 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 124 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.body`, `.body`, `.body` to the rest of the system?**
  _1203 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `CameraScoreView` be split into smaller, more focused modules?**
  _Cohesion score 0.07925407925407925 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `CameraScoreView`, `Decodable`, `AppStore`, `Dart`, `SegmentRoseChart`, `HeadToHeadPregameView`, `CameraSession`, `GhostOffer`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `CareerLiveSimView`, `BotPlayingStyle`, `CareerCreateView`, `BoardCalibrationView`, `CareerPlayerDetail`, `CareerOverviewView.swift`, `View`, `HeadToHeadStandingView`, `TrainingDefinition`, `CareerMoneyView`, `Foundation`, `Level`, `CareerMatchResult`, `SetupView.swift`, `TrainingKind`, `SeatDraft`, `ContributionGrid`, `Int`, `.make`, `BoardGeometry`, `.award`, `CareerRoute`, `GameConfig`, `Sendable`, `GameOutcome`, `CoinTossView`, `Aim`, `DartShot`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `XCTestCase`, `CareerSkill`, `CareerTimeTravelView`, `TrainingCenterView`, `Identifiable`, `CheckoutStats`, `Avatar`, `Match`, `DartSample`, `LoginView`, `TrainingModels.swift`, `CareerTournamentView`, `BullOffView`, `HomeView.swift`, `SIMD2`, `SettingsView.swift`, `ScoringSetup`, `PlayTime`, `ProfileDotPulse`, `.pixel`, `MatchUpload`, `BotChoice`, `ClassicTrainingSetupView`, `BoardCalibrationTests`, `LiveMatchState`, `CommentaryRecordView`, `CareerAPI`, `BotLevel`, `BoardRefiner`, `NormPoint`, `DartTipModel`, `StatsView.swift`, `LaunchView`, `LegCeremonyView`, `.money`, `.reading`, `.custom`, `CareerBracketCanvas`, `TargetSeriesStatsSheet`, `CareerTournamentView.swift`, `BoardReference`, `Visit`, `SkillChart`, `Transaction`, `MatchView`, `Pick`, `CareerAvatar`, `View`, `CommentaryLibraryView`, `ProfileView.swift`, `CalibrationDemo`, `Theme`, `.chart`, `FriendDirectory`, `Equatable`, `BotStatistics`, `CalibrationSettingsSection`?**
  _High betweenness centrality (0.118) - this node is a cross-community bridge._
- **Are the 24 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 24 INFERRED edges - model-reasoned connections that need verification._
- **Should `AppStore` be split into smaller, more focused modules?**
  _Cohesion score 0.05201465201465202 - nodes in this community are weakly interconnected._