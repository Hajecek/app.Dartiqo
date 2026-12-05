# Graph Report - arrow-recognition-accuracy-eb95fc  (2026-12-04)

## Corpus Check
- 219 files · ~315,616 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 17 file(s) not represented in the graph (top: .plist 6, (none) 2, .mlmodel 2)

## Summary
- 6365 nodes · 19311 edges · 218 communities (193 shown, 25 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1855 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `1ba3bfd9`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- CameraScoreView
- DecidingLegStarterView
- AppStore
- Dart
- SegmentRoseChart
- HeadToHeadPregameView
- SetupView
- CareerStore
- Painter
- GhostOffer
- NormPoint
- TrainingRun
- Double
- ManualScorePad
- DartWatch
- TrainingPlayView
- OnlineHistoryRecord
- BotPlayingStyle
- CareerCreateView
- BoardCalibrationTests
- VisitLog
- DartShot
- CareerOverviewView.swift
- LogoutConfirmation
- MatchDetailView
- HeadToHeadStandingView
- TrainingDefinition
- CareerMoneyView
- Foundation
- BoardCalibrationView
- CareerMatchResult
- SetupView.swift
- Int
- dataset.py
- TrainingHomeView
- TrainingKind
- Aim
- SetupDraft
- LegCeremonyView
- .make
- Visit
- .award
- NormPoint
- TargetSeriesStats
- RivalRow
- OnlineMatchLink
- GameConfig
- CareerCalendarView
- Checkout
- Decodable
- Pick
- GhostPickerSheet
- HistoryView
- BotProfile
- TrainingGoal
- MatchUpload
- DartiqoAccount
- LiveMatchState
- BoardLens
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- Avatar
- OnlineSession
- CoinTossView
- DartTipModel
- DoubleInsight
- .data
- View
- CareerPlayerDetail
- CommentaryRecordView
- CelebrationFillGIF
- CheckoutStats
- MatchView
- ClassicTrainingSetupView
- CommentaryTakeRecorder
- train.py
- TrainingSession
- AppIconPicker
- LoginView
- DartTipTests
- Equatable
- .caption
- CareerTournamentDetail
- Coordinator
- FriendEditView
- BullOffView
- evaluate.py
- HomeView.swift
- DartiqoUITests
- SettingsView.swift
- CommentaryLibrary
- ScoringSetup
- MatchCompletionLedger
- Identifiable
- MatchLiveActivity
- .project
- SIMD2
- AppStore.swift
- MatchLiveActivityWidget.swift
- MatchTabAccessory
- PlayTimeDetailView
- DateRangeSheet
- TrainingXPBreakdown
- ZoomableDartboard
- TrainingInfoSheet
- RecentGamesCard
- AvatarPicker
- MatchSettingsSheet
- Int
- CameraSession
- OnlineRules
- CodingKeys
- TouchDownControl
- CodingKeys
- MakersNoteView.swift
- Kind
- PreviewView
- FriendFindView
- Foundation
- InactivityLockTests
- TrainingDefinition
- Probe
- BotLevel
- .flushSave
- CommentaryCue
- GameMode
- Visit
- ClockStyle
- ShakeView
- DirectoryPerson
- LaunchView
- BoardReference
- ContentState
- FriendPickerSheet
- TapOrHoldControl
- .reading
- ProfileView
- PlayTime
- CodingKeys
- BotChoice
- CaseIterable
- MatchLiveActivityViews.swift
- PopGestureLock
- PlayTimeLabel
- PreviewSupport
- .body
- TrainingCenterView
- SwiftUI
- .tips
- .feedback
- .chart
- CareerRankingPage
- .match
- ScoreEntryError
- VisionNetwork
- QuickPlaySheet
- ProfileBadge
- HistoryModeFilter
- .orderedCricketNumbers
- StatsPeriod
- TrainingSetupView
- Sendable
- StreakSheet
- .stride
- VoiceScoreListener
- OnlineSession
- APIConnection
- PlayerStatsView.swift
- LobbyCard
- Equatable
- PairDataset
- PlayTime
- CodingKeys
- .custom
- H2HOutcome
- FriendRecordView
- BotPortrait
- .render
- ClipFilter
- pairs.py
- CalibrationDemo
- SeatDraft
- CodingKeys
- CheckoutStatsView
- .tasks
- .dismiss
- PlayerStatsSheetController
- ProfileView.swift
- .player
- board.py
- .live
- HistoryModeFilter
- .match
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- ShareSheet
- BoardDataset
- Level
- .isBust
- View
- ProfileDotPulse
- Theme
- MapState
- MatchLiveActivityWidget
- BoardFrameAnalyzer
- ProfileFriendsCard
- README.md
- GameOutcome
- MatchDetailPage
- MatchScoreboard
- MatchClock
- Kind

## God Nodes (most connected - your core abstractions)
1. `Dart` - 349 edges
2. `AppStore` - 298 edges
3. `MatchView` - 244 edges
4. `SetupView` - 165 edges
5. `Theme` - 85 edges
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
- `Scene` --references--> `VisionFrame`  [EXTRACTED]
  DartiqoTests/BoardCalibrationTests.swift → Dartiqo/Core/Board/BoardVision.swift
- `main()` --calls--> `os`  [EXTRACTED]
  Tools/DartVision/pairs.py → Dartiqo/Features/Match/CameraScoreView.swift

## Import Cycles
- None detected.

## Communities (218 total, 25 thin omitted)

### Community 0 - "CameraScoreView"
Cohesion: 0.08
Nodes (30): BoardCalibration, .cameraSpace, .isCalibrated, .isCameraMapped, CameraHit, .needsCheck, CameraHitChips, .body (+22 more)

### Community 1 - "DecidingLegStarterView"
Cohesion: 0.09
Nodes (23): DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick, random (+15 more)

### Community 2 - "AppStore"
Cohesion: 0.04
Nodes (32): DartiqoApp, .body, AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .commentator (+24 more)

### Community 3 - "Dart"
Cohesion: 0.05
Nodes (15): BoardGeometry, MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .targets (+7 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (27): BoardGeometry, triples, singles, Path, .body, BoardFace, BoardInteractionModifier, TouchDartboard (+19 more)

### Community 5 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (44): OnlineSetupMode, PressScale, SetupStep, game, opening, rules, .title, SetupView (+36 more)

### Community 7 - "CareerStore"
Cohesion: 0.06
Nodes (27): CareerMeter, .body, .color, CareerProfileView, .body, .cost, .equipmentSection, .rivalsSection (+19 more)

### Community 9 - "GhostOffer"
Cohesion: 0.09
Nodes (17): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+9 more)

### Community 10 - "NormPoint"
Cohesion: 0.10
Nodes (14): BoardAnchors, .outers, .anchors, .draft, BoardMapper, .isReady, .quality, BoardRings (+6 more)

### Community 11 - "TrainingRun"
Cohesion: 0.26
Nodes (5): TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult

### Community 12 - "Double"
Cohesion: 0.09
Nodes (20): Double, Homography, LinearSolve, BoardDetector, Number, Ray, Run, .isPure (+12 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.05
Nodes (41): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .presets (+33 more)

### Community 14 - "DartWatch"
Cohesion: 0.10
Nodes (16): Sampler, DartBlobs, Scan, Tip, DartWatch, Absorb, dart, fresh (+8 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.05
Nodes (30): ScoringSurface, board, camera, grid, .icon, .id, .title, total (+22 more)

### Community 16 - "OnlineHistoryRecord"
Cohesion: 0.23
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 17 - "BotPlayingStyle"
Cohesion: 0.05
Nodes (20): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+12 more)

### Community 18 - "CareerCreateView"
Cohesion: 0.11
Nodes (12): CareerAvatar, .body, .hue, .initials, CareerCreateView, .body, .rangeChooser, .statsSource (+4 more)

### Community 19 - "BoardCalibrationTests"
Cohesion: 0.08
Nodes (8): .tiltRatio, BoardLabels, DartLearning, DartSample, .cameraAccuracy, BoardCalibrationTests, Scene, .frame

### Community 20 - "VisitLog"
Cohesion: 0.08
Nodes (28): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, ThrowRow (+20 more)

### Community 21 - "DartShot"
Cohesion: 0.10
Nodes (13): DartShot, DartFusion, DartPhotoPicker, .body, .pinch, DartPhotoSheet, .body, .manualBoard (+5 more)

### Community 22 - "CareerOverviewView.swift"
Cohesion: 0.05
Nodes (39): NewsResponse, CareerText, CareerNewsItem, .parts, AnyPrimitiveButtonStyle, CareerDateBadge, .body, CareerDateSheet (+31 more)

### Community 24 - "MatchDetailView"
Cohesion: 0.11
Nodes (14): BarItem, .id, BarList, .body, czech(), MatchDetailView, .body, .infoCard (+6 more)

### Community 25 - "HeadToHeadStandingView"
Cohesion: 0.07
Nodes (27): HeadToHeadStandingView, .body, .cardFill, .debutMark, .debutNote, .header, .headerStroke, .isAhead (+19 more)

### Community 26 - "TrainingDefinition"
Cohesion: 0.10
Nodes (8): TrainingEngine, TrainingConfig, TrainingSession, .trainingAccuracy, .trainingPlayed, .definition, DoubleTrainingTests, TrainingEngineTests

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (29): CareerFinance, PrizeMoney, Sponsor, CareerMoneyView, .body, Flow, .id, Point (+21 more)

### Community 28 - "Foundation"
Cohesion: 0.11
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "BoardCalibrationView"
Cohesion: 0.06
Nodes (23): CalibrationPoints, VisionFrame, .bufferAspect, .cropsSides, .previewAspect, BoardCalibrationView, .autoSections, .body (+15 more)

### Community 30 - "CareerMatchResult"
Cohesion: 0.07
Nodes (20): sets, ForecastResponse, CareerForecast, CareerMatchView, .body, CareerMatchResult, .background, .body (+12 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.05
Nodes (47): ClosedRange, .modeBar, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData, .body (+39 more)

### Community 32 - "Int"
Cohesion: 0.08
Nodes (7): BoardDetailSelection, .id, BoardStats, .total, .matchCovers, TurnSnapshot, .dartTitle

### Community 33 - "dataset.py"
Cohesion: 0.11
Nodes (17): background(), board_from_image(), dart_mask(), directional_blur(), disc(), photometric(), photometric_pair(), recolour() (+9 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.10
Nodes (19): TrainingHomeView, .body, .canAdvance, .games, .gameStep, .hasRulesStep, .headline, .isLastStep (+11 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Aim"
Cohesion: 0.08
Nodes (25): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+17 more)

### Community 37 - "SetupDraft"
Cohesion: 0.12
Nodes (16): ResolvedBot, .isCustom, SetupDraft, .includesMe, .canAddSeat, .canContinue, .coinTossPlayers, .ghostOffer (+8 more)

### Community 38 - "LegCeremonyView"
Cohesion: 0.07
Nodes (31): CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body (+23 more)

### Community 39 - ".make"
Cohesion: 0.19
Nodes (6): PlayerLevel, .growthLabel, TrainingAchievements, .level, .levelProgress, PlayerLevelTests

### Community 40 - "Visit"
Cohesion: 0.12
Nodes (15): GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentState, .isGhostTurn, .needsBullOff (+7 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "NormPoint"
Cohesion: 0.11
Nodes (18): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+10 more)

### Community 43 - "TargetSeriesStats"
Cohesion: 0.12
Nodes (12): TargetSeriesStats, .goalReachable, .goalReached, .hitsNeeded, .left, .rate, TrainingLength, .id (+4 more)

### Community 44 - "RivalRow"
Cohesion: 0.10
Nodes (26): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .standingTint (+18 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.12
Nodes (8): .activeMatch, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID, RemoteUpdate, .yourTurn

### Community 46 - "GameConfig"
Cohesion: 0.11
Nodes (15): GameConfig, handicaps, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs (+7 more)

### Community 47 - "CareerCalendarView"
Cohesion: 0.18
Nodes (11): CalendarResponse, CareerCalendarItem, .isMine, .month, CareerCalendarView, .body, .emptyText, .emptyTitle (+3 more)

### Community 48 - "Checkout"
Cohesion: 0.08
Nodes (14): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+6 more)

### Community 49 - "Decodable"
Cohesion: 0.06
Nodes (56): CareerAPI, AbilityPreview, Empty, Failure, ListResponse, MatchResponse, StateResponse, CareerAPIError (+48 more)

### Community 50 - "Pick"
Cohesion: 0.19
Nodes (7): Pick, .sure, Source, model, shape, TipCandidate, .stride

### Community 51 - "GhostPickerSheet"
Cohesion: 0.05
Nodes (39): GhostCategory, day, form, .id, match, record, smart, .title (+31 more)

### Community 52 - "HistoryView"
Cohesion: 0.11
Nodes (17): czechCount(), HistoryPressStyle, HistoryView, .archiveEmpty, .deleteAlertMessage, .deleteAlertTitle, .deleteConfirmTitle, .deleteDialog (+9 more)

### Community 53 - "BotProfile"
Cohesion: 0.21
Nodes (10): BotCheckoutEngine, BotProfile, OutRule, .detail, double, .id, master, .shortTitle (+2 more)

### Community 54 - "TrainingGoal"
Cohesion: 0.14
Nodes (5): TrainingCoach, TrainingPlans, TrainingRecommendation, .id, TrainingRNG

### Community 55 - "MatchUpload"
Cohesion: 0.18
Nodes (11): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+3 more)

### Community 56 - "DartiqoAccount"
Cohesion: 0.11
Nodes (7): DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, .body, .signedOut

### Community 57 - "LiveMatchState"
Cohesion: 0.14
Nodes (6): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, LiveMatchStateTests

### Community 58 - "BoardLens"
Cohesion: 0.25
Nodes (8): BoardLens, fields, .id, impacts, .symbol, .title, BoardLensPicker, .body

### Community 59 - "HeadToHead"
Cohesion: 0.12
Nodes (16): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+8 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.11
Nodes (17): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+9 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.11
Nodes (14): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+6 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.13
Nodes (13): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+5 more)

### Community 63 - "Avatar"
Cohesion: 0.14
Nodes (17): Avatar, .header, .body, .body, .body, CompareRow, .id, .leader (+9 more)

### Community 64 - "OnlineSession"
Cohesion: 0.06
Nodes (25): OnlineLobby, OnlineLobbySettings, OnlineHomeView, .body, .hall, .hallMenu, .invitesSection, .lobbyList (+17 more)

### Community 65 - "CoinTossView"
Cohesion: 0.11
Nodes (20): .currentPlayer, Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront() (+12 more)

### Community 67 - "DoubleInsight"
Cohesion: 0.12
Nodes (11): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, DoubleTrainingSetupView, .definition (+3 more)

### Community 70 - "View"
Cohesion: 0.14
Nodes (4): MatchColors, PanelChip, .progressSheet, MatchXPBreakdownSheet

### Community 71 - "CareerPlayerDetail"
Cohesion: 0.18
Nodes (11): CareerPlayerDetail, Attributes, Real, CareerStats, HeadToHead, PhotoCredit, Ranking, CareerMetric (+3 more)

### Community 72 - "CommentaryRecordView"
Cohesion: 0.10
Nodes (19): samples, .body, CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micButton (+11 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.11
Nodes (17): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+9 more)

### Community 75 - "MatchView"
Cohesion: 0.04
Nodes (33): Transaction, .id, MatchView, .appIsActive, .body, .botIsThrowing, .botTaskKey, .ceremonyChromeGap (+25 more)

### Community 76 - "ClassicTrainingSetupView"
Cohesion: 0.18
Nodes (14): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, TrainingSettingCard, .body, TrainingSetupDestination (+6 more)

### Community 78 - "train.py"
Cohesion: 0.10
Nodes (9): main(), Block, conv(), decode(), Deployed, DeployedPair, focal_loss(), PointNet (+1 more)

### Community 79 - "TrainingSession"
Cohesion: 0.05
Nodes (48): .score, GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill (+40 more)

### Community 80 - "AppIconPicker"
Cohesion: 0.19
Nodes (15): AppIconPicker, .body, .dots, .icons, .selected, .status, DartiqoIcon, .current (+7 more)

### Community 81 - "LoginView"
Cohesion: 0.09
Nodes (21): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+13 more)

### Community 82 - "DartTipTests"
Cohesion: 0.16
Nodes (4): both, first, DartTipTests, .handAtTheBoard

### Community 83 - "Equatable"
Cohesion: 0.06
Nodes (50): AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare, weak (+42 more)

### Community 84 - ".caption"
Cohesion: 0.08
Nodes (22): .expanded, AppFont, .score, .header, .missing, DartFixChips, .body, .card (+14 more)

### Community 85 - "CareerTournamentDetail"
Cohesion: 0.10
Nodes (16): CareerTournamentDetail, Qualification, Reference, Array, CareerMatchRow, .body, CareerTournamentView, .body (+8 more)

### Community 86 - "Coordinator"
Cohesion: 0.18
Nodes (4): ContactPicker, Coordinator, Draft, ImportedContact

### Community 87 - "FriendEditView"
Cohesion: 0.10
Nodes (17): Contacts, ContactsUI, FriendCreateView, .body, .canSave, Field, email, name (+9 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "evaluate.py"
Cohesion: 0.13
Nodes (13): score(), boards(), main(), outcomes(), pair_line(), pair_outcomes(), phantom(), evaluate_board() (+5 more)

### Community 90 - "HomeView.swift"
Cohesion: 0.12
Nodes (19): CountingNumber, .animatableData, .body, FeaturePreview, .body, HomeCell, .body, HomeDots (+11 more)

### Community 92 - "SettingsView.swift"
Cohesion: 0.06
Nodes (49): AccountView, .body, CalibrationPage, .body, .calibration, .mapped, .statusCard, CalibrationSettingsSection (+41 more)

### Community 95 - "MatchCompletionLedger"
Cohesion: 0.09
Nodes (14): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+6 more)

### Community 96 - "Identifiable"
Cohesion: 0.11
Nodes (24): AchievementsResponse, CareerAchievement, .id, Equipment, .id, Player, Recent, CareerPlayerRef (+16 more)

### Community 98 - ".project"
Cohesion: 0.10
Nodes (11): BoardPointModel, Found, .isAvailable, heat, BoardPointTests, DartVision, Data, Naměřeno (3. 12. 2026, testovací část) (+3 more)

### Community 99 - "SIMD2"
Cohesion: 0.16
Nodes (6): BoardGrid, DartAxis, Pose, .label, .body, CameraFeed

### Community 100 - "AppStore.swift"
Cohesion: 0.07
Nodes (18): AppSection, home, play, training, JSONDocument, .readableContentTypes, BiometryKind, .current (+10 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "MatchTabAccessory"
Cohesion: 0.15
Nodes (11): .body, MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup (+3 more)

### Community 103 - "PlayTimeDetailView"
Cohesion: 0.20
Nodes (9): PlayTimeDetailView, .body, .kindBreakdown, .longestList, .weekdayBreakdown, .weekdayRows, .window, playTimeTint() (+1 more)

### Community 104 - "DateRangeSheet"
Cohesion: 0.16
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - "TrainingXPBreakdown"
Cohesion: 0.10
Nodes (15): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak (+7 more)

### Community 106 - "ZoomableDartboard"
Cohesion: 0.29
Nodes (5): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls

### Community 107 - "TrainingInfoSheet"
Cohesion: 0.18
Nodes (13): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingInfoSheet (+5 more)

### Community 108 - "RecentGamesCard"
Cohesion: 0.13
Nodes (16): HistoryDeleteTarget, .id, match, training, .detailHero, outcome(), RecentGamesCard, .allRow (+8 more)

### Community 109 - "AvatarPicker"
Cohesion: 0.14
Nodes (14): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+6 more)

### Community 110 - "MatchSettingsSheet"
Cohesion: 0.11
Nodes (17): Commentator, custom, .id, system, .title, .body, CommentaryCopy, CommentaryStudioLink (+9 more)

### Community 111 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 112 - "CameraSession"
Cohesion: 0.07
Nodes (13): VisionMode, calibrate, score, CameraSession, .maxZoom, Status, denied, idle (+5 more)

### Community 113 - "OnlineRules"
Cohesion: 0.12
Nodes (19): OnlineBoard, OnlineInvite, .rules, .summary, .playRules, OnlineLobbyInvite, .id, .playRules (+11 more)

### Community 114 - "CodingKeys"
Cohesion: 0.11
Nodes (19): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+11 more)

### Community 116 - "CodingKeys"
Cohesion: 0.13
Nodes (14): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds (+6 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 119 - "PreviewView"
Cohesion: 0.19
Nodes (5): .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer

### Community 120 - "FriendFindView"
Cohesion: 0.24
Nodes (4): FriendFindView, .body, .localHits, .ready

### Community 122 - "Foundation"
Cohesion: 0.11
Nodes (8): CoreGraphics, CoreVideo, Dartiqo, DartiqoTests, ImageIO, simd, Testing, XCTest

### Community 123 - "InactivityLockTests"
Cohesion: 0.11
Nodes (11): RootView, .body, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, .lockGrace, InactivityLock (+3 more)

### Community 124 - "TrainingDefinition"
Cohesion: 0.09
Nodes (21): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingCategory, accuracy (+13 more)

### Community 125 - "Probe"
Cohesion: 0.08
Nodes (11): ServerConfig, TokenStore, LocalServerDiscovery, Probe, String, .nilIfEmpty, ProfileSectionHeader, .body (+3 more)

### Community 126 - "BotLevel"
Cohesion: 0.14
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - ".flushSave"
Cohesion: 0.16
Nodes (5): MainTabView, .content, LockView, .body, .lockMark

### Community 128 - "CommentaryCue"
Cohesion: 0.06
Nodes (25): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+17 more)

### Community 129 - "GameMode"
Cohesion: 0.13
Nodes (15): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+7 more)

### Community 130 - "Visit"
Cohesion: 0.13
Nodes (10): .inputDescription, Visit, .average, .n180, .visitLogSheet, Kind, open, visit (+2 more)

### Community 131 - "ClockStyle"
Cohesion: 0.18
Nodes (8): ClockStyle, any, .id, .title, .config, .rulesStep, .scoreOnlyCard, .tournamentFormats

### Community 132 - "ShakeView"
Cohesion: 0.23
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 133 - "DirectoryPerson"
Cohesion: 0.07
Nodes (38): Response, DirectoryPerson, .fullName, FriendBook, FriendLink, Eyebrow, .body, FriendActionButton (+30 more)

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 136 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 137 - "FriendPickerSheet"
Cohesion: 0.35
Nodes (5): .asPicked, FriendPickerSheet, .body, .full, PickedFriend

### Community 138 - "TapOrHoldControl"
Cohesion: 0.15
Nodes (6): TapOrHoldControl, Phase, dragged, held, pressing, TapOrHoldOverlay

### Community 139 - ".reading"
Cohesion: 0.27
Nodes (5): AdaptiveBotEngine, LegSample, AdaptiveReading, .readingSummary, .adaptiveReading

### Community 140 - "ProfileView"
Cohesion: 0.19
Nodes (8): ProfileHero, .memberSince, ProfileInfoRow, .body, ProfileRowLabel, .body, ProfileView, .body

### Community 141 - "PlayTime"
Cohesion: 0.15
Nodes (17): PlayTime, .activeDays, .busiestDay, Components, ContributionCell, .id, ContributionGrid, ContributionWeek (+9 more)

### Community 142 - "CodingKeys"
Cohesion: 0.18
Nodes (11): CodingKeys, activeMatchId, career, finance, nextTournament, pendingDecision, player, rankings (+3 more)

### Community 143 - "BotChoice"
Cohesion: 0.13
Nodes (7): BotChoice, .isCustom, Gaussian, BotPickerTarget, FriendPickerTarget, .openSeatTile, .rosterStep

### Community 144 - "CaseIterable"
Cohesion: 0.05
Nodes (34): AverageScope, .detail, hidden, .id, leg, match, perLeg, .symbol (+26 more)

### Community 145 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 149 - ".body"
Cohesion: 0.06
Nodes (18): DartboardArt, .body, EmptyCard, .body, PrimaryButton, StatTile, .body, Surface (+10 more)

### Community 150 - "TrainingCenterView"
Cohesion: 0.13
Nodes (13): TrainingLaunch, .id, TrainingSuggestion, .id, TrainingSuggestions, TrainingCenterView, .body, .divider (+5 more)

### Community 151 - "SwiftUI"
Cohesion: 0.08
Nodes (16): ActivityKit, AVFoundation, Combine, CoreML, EnvironmentValues, Notification.Name, StudioGroup, .body (+8 more)

### Community 152 - ".tips"
Cohesion: 0.19
Nodes (5): ModelFixtures, Anchor, .bundle, Sample, Point

### Community 153 - ".feedback"
Cohesion: 0.18
Nodes (8): ProfileBadge, SettingsView, .accountValue, .appearanceTitle, .calibrationValue, .graceTitle, .lockGraceSelection, .profile

### Community 154 - ".chart"
Cohesion: 0.43
Nodes (5): TrainingChartsView, .body, .points, TrainingDayPoint, .id

### Community 155 - "CareerRankingPage"
Cohesion: 0.15
Nodes (12): CareerMovement, .body, CareerRankingRow, .body, CareerRankingsView, .body, Tab, calendar (+4 more)

### Community 157 - "ScoreEntryError"
Cohesion: 0.10
Nodes (20): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+12 more)

### Community 158 - "VisionNetwork"
Cohesion: 0.21
Nodes (3): VisionNetwork, .isAvailable, Output

### Community 159 - "QuickPlaySheet"
Cohesion: 0.23
Nodes (6): HomeActivityCard, .body, QuickPlayOption, QuickPlaySheet, .body, .options

### Community 160 - "ProfileBadge"
Cohesion: 0.16
Nodes (13): .body, .body, .initials, ProfileBadgeRays, .body, .body, ProfileHeadToHeadCard, .body (+5 more)

### Community 161 - "HistoryModeFilter"
Cohesion: 0.14
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 162 - ".orderedCricketNumbers"
Cohesion: 0.29
Nodes (5): .summary, .playConfig, .rulesSummary, .scorePadNumbers, .config

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "TrainingSetupView"
Cohesion: 0.39
Nodes (3): TrainingSetupView, .cricketDefaults, .options

### Community 165 - "Sendable"
Cohesion: 0.12
Nodes (9): TipSamples, .count, Found, Kind, added, corrected, Point, Record (+1 more)

### Community 166 - "StreakSheet"
Cohesion: 0.23
Nodes (8): .dateText, StreakDay, .id, StreakSheet, .body, .days, .streak, .todayDone

### Community 168 - "VoiceScoreListener"
Cohesion: 0.05
Nodes (16): RecorderFinishProxy, VoiceScoreListener, .isListening, Phase, askingPermission, idle, listening, preparing (+8 more)

### Community 169 - "OnlineSession"
Cohesion: 0.11
Nodes (6): OnlineRoomView, .leaveAction, .leaveTitle, .lobbyChrome, .match, .title

### Community 171 - "PlayerStatsView.swift"
Cohesion: 0.21
Nodes (8): Charts, BlockLabelStyle, HeatmapView, .body, .playTime, PlayTimeCard, .body, playTimeFact()

### Community 172 - "LobbyCard"
Cohesion: 0.12
Nodes (16): AnimatedLogo, .body, HomeHeroBackground, .body, HomeView, .actionGrid, .averageText, .completionText (+8 more)

### Community 173 - "Equatable"
Cohesion: 0.07
Nodes (24): AccountUser, .fullName, AccountXP, APIError, badServer, .errorDescription, network, server (+16 more)

### Community 174 - "PairDataset"
Cohesion: 0.11
Nodes (8): apply(), dart_style(), PairDataset, pose(), read_image(), DetailedPairs, pairs(), random_pose()

### Community 175 - "PlayTime"
Cohesion: 0.21
Nodes (6): MatchPoint, Day, .id, SoloSegment, .won, .stats

### Community 176 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, email, id, last, matchCompletion, photo, profileRevision, username (+1 more)

### Community 177 - ".custom"
Cohesion: 0.19
Nodes (4): BotDifficulty, Blend, BotThrowModel, .shownLevel

### Community 178 - "H2HOutcome"
Cohesion: 0.29
Nodes (7): H2HOutcome, draw, .id, loss, .short, .title, win

### Community 179 - "FriendRecordView"
Cohesion: 0.21
Nodes (7): FriendCardModifier, .radius, FriendRecordView, .body, .name, .theirFirst, View

### Community 180 - "BotPortrait"
Cohesion: 0.17
Nodes (5): BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 181 - ".render"
Cohesion: 0.31
Nodes (3): BoardImage, FrameWarp, Planes

### Community 182 - "ClipFilter"
Cohesion: 0.29
Nodes (7): ClipFilter, all, .id, missing, ready, .symbol, .title

### Community 183 - "pairs.py"
Cohesion: 0.19
Nodes (7): os, main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 184 - "CalibrationDemo"
Cohesion: 0.32
Nodes (3): CalibrationDemo, Frame, .isOn

### Community 185 - "SeatDraft"
Cohesion: 0.16
Nodes (9): EntryStyle, darts, .id, .title, total, GamePreset, Match, SeatDraft (+1 more)

### Community 186 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, doubleIn, format, legsToWin, mode, options, outRule, setsToWin (+1 more)

### Community 187 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 188 - ".tasks"
Cohesion: 0.14
Nodes (11): DailyChallengeSheet, .body, .dailyToolbarButton, .moreGroup, TrainingCategory, .tileColors, TrainingDaily, TrainingDailyTask (+3 more)

### Community 189 - ".dismiss"
Cohesion: 0.40
Nodes (3): .toolbar, .body, .actions

### Community 191 - "ProfileView.swift"
Cohesion: 0.13
Nodes (21): AvatarPressStyle, Milestone, .id, MilestonesView, .body, ProfileCardButtonStyle, ProfileChrome, ProfileGlassBadge (+13 more)

### Community 192 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 194 - ".live"
Cohesion: 0.13
Nodes (5): VoiceScoreMode, darts, .id, .title, total

### Community 195 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 196 - ".match"
Cohesion: 0.19
Nodes (4): RivalKey, .id, .rivals, HeadToHeadTests

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 205 - "Level"
Cohesion: 0.22
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 207 - "View"
Cohesion: 0.12
Nodes (19): HeatBoard, HistoryDetailHeader, .body, HistorySection, .body, HistoryStatCell, .body, HistoryTabs (+11 more)

### Community 208 - "ProfileDotPulse"
Cohesion: 0.17
Nodes (7): FriendFace, .tint, ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile

### Community 211 - "Theme"
Cohesion: 0.07
Nodes (25): .body, Theme, .body, .body, .body, Opening, bull, .id (+17 more)

### Community 214 - "MapState"
Cohesion: 0.25
Nodes (8): MapState, .color, lost, off, rough, .spoken, starting, tracked

### Community 215 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 216 - "BoardFrameAnalyzer"
Cohesion: 0.09
Nodes (12): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardDetection, .score (+4 more)

### Community 217 - "ProfileFriendsCard"
Cohesion: 0.39
Nodes (4): .yearMonthTotals, ProfileFriendsCard, .body, .empty

### Community 219 - "GameOutcome"
Cohesion: 0.14
Nodes (16): DartChip, .body, .tint, HistoryHeroStyle, RateRing, .body, .text, scoreBandColor() (+8 more)

### Community 224 - "MatchDetailPage"
Cohesion: 0.33
Nodes (6): MatchDetailPage, board, .id, overview, stats, .title

### Community 226 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

### Community 234 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

## Knowledge Gaps
- **1120 isolated node(s):** `CoreImage`, `Vision`, `calibrate`, `score`, `.bufferAspect` (+1115 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1601 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **25 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `Probe` to `CameraScoreView`, `DecidingLegStarterView`, `AppStore`, `Dart`, `SegmentRoseChart`, `HeadToHeadPregameView`, `SetupView`, `CareerStore`, `GhostOffer`, `NormPoint`, `TrainingRun`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `OnlineHistoryRecord`, `BotPlayingStyle`, `CareerCreateView`, `VisitLog`, `DartShot`, `CareerOverviewView.swift`, `MatchDetailView`, `HeadToHeadStandingView`, `TrainingDefinition`, `CareerMoneyView`, `BoardCalibrationView`, `CareerMatchResult`, `SetupView.swift`, `Int`, `TrainingHomeView`, `TrainingKind`, `Aim`, `SetupDraft`, `LegCeremonyView`, `.make`, `Visit`, `.award`, `NormPoint`, `TargetSeriesStats`, `RivalRow`, `OnlineMatchLink`, `GameConfig`, `CareerCalendarView`, `Checkout`, `Decodable`, `GhostPickerSheet`, `HistoryView`, `BotProfile`, `TrainingGoal`, `MatchUpload`, `DartiqoAccount`, `LiveMatchState`, `BoardLens`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `Avatar`, `OnlineSession`, `CoinTossView`, `DartTipModel`, `DoubleInsight`, `.data`, `View`, `CareerPlayerDetail`, `CommentaryRecordView`, `CelebrationFillGIF`, `CheckoutStats`, `MatchView`, `ClassicTrainingSetupView`, `CommentaryTakeRecorder`, `TrainingSession`, `AppIconPicker`, `LoginView`, `Equatable`, `.caption`, `CareerTournamentDetail`, `Coordinator`, `BullOffView`, `HomeView.swift`, `SettingsView.swift`, `CommentaryLibrary`, `MatchCompletionLedger`, `Identifiable`, `MatchLiveActivity`, `.project`, `AppStore.swift`, `MatchLiveActivityWidget.swift`, `MatchTabAccessory`, `PlayTimeDetailView`, `DateRangeSheet`, `TrainingXPBreakdown`, `TrainingInfoSheet`, `RecentGamesCard`, `AvatarPicker`, `MatchSettingsSheet`, `Int`, `OnlineRules`, `CodingKeys`, `CodingKeys`, `MakersNoteView.swift`, `Kind`, `FriendFindView`, `TrainingDefinition`, `BotLevel`, `.flushSave`, `CommentaryCue`, `GameMode`, `Visit`, `ClockStyle`, `DirectoryPerson`, `ContentState`, `FriendPickerSheet`, `ProfileView`, `PlayTime`, `CodingKeys`, `BotChoice`, `CaseIterable`, `MatchLiveActivityViews.swift`, `PlayTimeLabel`, `.body`, `TrainingCenterView`, `.tips`, `.feedback`, `.chart`, `CareerRankingPage`, `ScoreEntryError`, `VisionNetwork`, `QuickPlaySheet`, `ProfileBadge`, `HistoryModeFilter`, `.orderedCricketNumbers`, `StatsPeriod`, `Sendable`, `StreakSheet`, `VoiceScoreListener`, `OnlineSession`, `APIConnection`, `PlayerStatsView.swift`, `LobbyCard`, `Equatable`, `PlayTime`, `CodingKeys`, `.custom`, `H2HOutcome`, `FriendRecordView`, `ClipFilter`, `SeatDraft`, `CodingKeys`, `CheckoutStatsView`, `.tasks`, `ProfileView.swift`, `.player`, `.live`, `HistoryModeFilter`, `.match`, `Level`, `View`, `ProfileDotPulse`, `Theme`, `MapState`, `ProfileFriendsCard`, `GameOutcome`, `.init`, `MatchDetailPage`, `MatchScoreboard`, `MatchClock`, `Kind`?**
  _High betweenness centrality (0.497) - this node is a cross-community bridge._
- **Are the 124 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 124 INFERRED edges - model-reasoned connections that need verification._
- **What connects `CoreImage`, `Vision`, `calibrate` to the rest of the system?**
  _1120 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `CameraScoreView` be split into smaller, more focused modules?**
  _Cohesion score 0.08234126984126984 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `CameraScoreView`, `AppStore`, `Dart`, `SegmentRoseChart`, `HeadToHeadPregameView`, `GhostOffer`, `NormPoint`, `TrainingRun`, `ManualScorePad`, `DartWatch`, `BotPlayingStyle`, `CareerCreateView`, `BoardCalibrationTests`, `DartShot`, `MatchDetailView`, `HeadToHeadStandingView`, `TrainingDefinition`, `CareerMoneyView`, `Foundation`, `BoardCalibrationView`, `CareerMatchResult`, `SetupView.swift`, `Int`, `TrainingKind`, `Aim`, `SetupDraft`, `LegCeremonyView`, `.make`, `Visit`, `.award`, `NormPoint`, `TargetSeriesStats`, `GameConfig`, `Decodable`, `Pick`, `BotProfile`, `MatchUpload`, `LiveMatchState`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `Avatar`, `CoinTossView`, `DartTipModel`, `DoubleInsight`, `View`, `CareerPlayerDetail`, `CheckoutStats`, `MatchView`, `ClassicTrainingSetupView`, `LoginView`, `Equatable`, `.caption`, `CareerTournamentDetail`, `HomeView.swift`, `SettingsView.swift`, `ScoringSetup`, `MatchCompletionLedger`, `Identifiable`, `.project`, `SIMD2`, `PlayTimeDetailView`, `MatchSettingsSheet`, `CameraSession`, `BotLevel`, `CommentaryCue`, `Visit`, `DirectoryPerson`, `LaunchView`, `BoardReference`, `.reading`, `BotChoice`, `.tips`, `.chart`, `CareerRankingPage`, `.match`, `Sendable`, `.stride`, `PlayTime`, `.custom`, `.render`, `CalibrationDemo`, `SeatDraft`, `ProfileView.swift`, `Level`, `ProfileDotPulse`, `BoardFrameAnalyzer`, `GameOutcome`?**
  _High betweenness centrality (0.131) - this node is a cross-community bridge._
- **Are the 24 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 24 INFERRED edges - model-reasoned connections that need verification._
- **Should `DecidingLegStarterView` be split into smaller, more focused modules?**
  _Cohesion score 0.08866995073891626 - nodes in this community are weakly interconnected._