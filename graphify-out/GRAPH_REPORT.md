# Graph Report - Dartiqo  (2026-12-05)

## Corpus Check
- 219 files · ~316,660 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 16 file(s) not represented in the graph (top: .plist 6, .mlmodel 2, .bin 2)

## Summary
- 6366 nodes · 19351 edges · 221 communities (193 shown, 28 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1857 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `39b32f55`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- CameraScoreView
- Double
- AppStore
- Dart
- SegmentRoseChart
- HeadToHeadPregameView
- SetupView
- CareerStore
- synth.py
- GhostOffer
- OnlineHomeView
- TrainingRun
- OutRule
- ManualScorePad
- DartWatch
- TrainingPlayView
- OnlineHistoryRecord
- BotPlayingStyle
- CareerCreateView
- BoardCalibrationTests
- VisitLog
- Sendable
- CareerOverviewView.swift
- PrimaryButton
- MatchDetailView
- HeadToHeadStandingView
- TrainingDefinition
- CareerMoneyView
- Foundation
- BoardCalibrationView
- CareerMatchResult
- SetupView.swift
- MatchView
- dataset.py
- TrainingHomeView
- TrainingKind
- Aim
- SetupDraft
- LegCeremonyView
- .make
- BoardTrack
- .award
- Match
- DartShot
- RivalRow
- OnlineMatchLink
- GameConfig
- AnyPrimitiveButtonStyle
- Checkout
- Decodable
- String
- .dismiss
- HistoryView
- GameConfig
- TrainingGoal
- MatchUpload
- DartiqoAccount
- LiveMatchState
- BoardLens
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- View
- OnlineSession
- CoinTossView
- CommentaryCue
- DoubleInsight
- TapOrHoldControl
- .data
- GhostKind
- CareerProfileView
- CommentaryRecordView
- CelebrationFillGIF
- CheckoutStats
- Match
- ClassicTrainingSetupView
- CommentaryTakeRecorder
- train.py
- TrainingSession
- CGFloat
- LoginView
- DartTipTests
- Equatable
- .caption
- CareerTournamentDetail
- Coordinator
- FriendEditView
- BullOffView
- evaluate.py
- Bool
- OnlineMatch
- SettingsView.swift
- CommentaryLibrary
- ScoringSetup
- Equatable
- Identifiable
- MatchLiveActivity
- .project
- SIMD2
- AppStore.swift
- MatchLiveActivityWidget.swift
- MatchTabAccessory
- PlayTime
- DateRangeSheet
- TrainingXPBreakdown
- ShakeView
- FriendsView
- SettingsView
- AvatarPicker
- Commentator
- Int
- CameraSession
- OnlineRules
- CodingKeys
- TouchDownCatcher
- Theme
- MakersNoteView.swift
- Kind
- MatchScoreBanner
- FriendFindView
- TouchDownControl
- Foundation
- InactivityLockTests
- RootView
- Probe
- BotLevel
- FriendDirectory
- DartiqoUITests
- GameMode
- DartTipModel
- ClockStyle
- NormPoint
- FriendsView
- LaunchView
- HistoryRowPlace
- ContentState
- FriendPickerSheet
- GhostCategory
- .reading
- ProfileView.swift
- PlayTimeActivityCalendar
- ButtonStyle
- BotChoice
- CaseIterable
- MatchLiveActivityViews.swift
- PopGestureLock
- PlayTimeLabel
- PreviewSupport
- Theme.swift
- TrainingCenterView
- SwiftUI
- Setting
- TrainingInfoSheet
- .aim
- ShareSheet
- .match
- ScoreEntryError
- VisionNetwork
- .orderedCricketNumbers
- ProfileBadge
- TargetSeriesStats
- .playedMatch
- StatsPeriod
- BotStatistics
- FriendPicker.swift
- .likelyFixes
- .stride
- VoiceScoreListener
- View
- APIConnection
- .tips
- Kind
- APIError
- PairDataset
- PlayTime
- .custom
- CodingKeys
- FriendRecordView
- BotPortrait
- .render
- BoardReference
- pairs.py
- BlockLabelStyle
- SeatDraft
- CodingKeys
- CheckoutStatsView
- VisitScore
- Profile
- .pixel
- ProfileCardButtonStyle
- .player
- HistoryModeFilter
- .match
- Mode
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- BoardDataset
- PlayTimeDetailView
- Level
- .isBust
- TrainingPlanView
- ProfileDotPulse
- TrainingCategory
- Opening
- CodingKeys
- FriendFace
- .boardDetailPage
- MatchLiveActivityWidget
- BoardFrameAnalyzer
- ProfileFriendsCard
- README.md
- StatsView.swift
- CodingKeys
- H2HOutcome
- MatchSavedSplash
- CaseIterable
- MatchScoreboard
- DartVision
- MatchClock

## God Nodes (most connected - your core abstractions)
1. `Dart` - 349 edges
2. `AppStore` - 298 edges
3. `MatchView` - 244 edges
4. `SetupView` - 165 edges
5. `Theme` - 86 edges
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
- `main()` --calls--> `os`  [EXTRACTED]
  Tools/DartVision/pairs.py → Dartiqo/Features/Match/CameraScoreView.swift
- `.body` --calls--> `Path`  [INFERRED]
  Dartiqo/Features/Home/HomeView.swift → Dartiqo/Data/Online/CareerModels.swift

## Import Cycles
- None detected.

## Communities (221 total, 28 thin omitted)

### Community 0 - "CameraScoreView"
Cohesion: 0.08
Nodes (30): BoardCalibration, .cameraSpace, .isCalibrated, .isCameraMapped, .tiltRatio, CameraHit, .needsCheck, CameraHitChips (+22 more)

### Community 1 - "Double"
Cohesion: 0.08
Nodes (21): BoardRings, Double, Homography, LinearSolve, BoardDetector, Number, Ray, Run (+13 more)

### Community 2 - "AppStore"
Cohesion: 0.06
Nodes (31): AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .commentator, .currentTrainingPlan, .favoriteTrainingIDs (+23 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (10): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .targets, .usingCustomLimit (+2 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (25): BoardGeometry, triples, singles, Path, BoardFace, BoardInteractionModifier, TouchDartboard, .body (+17 more)

### Community 5 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (43): PressScale, SetupStep, game, opening, rules, .title, SetupView, .advanceHint (+35 more)

### Community 7 - "CareerStore"
Cohesion: 0.04
Nodes (44): CareerCalendarView, .body, .emptyText, .emptyTitle, Filter, all, .id, mine (+36 more)

### Community 8 - "synth.py"
Cohesion: 0.12
Nodes (12): pose(), colour(), grey(), paint(), Painter, polygon(), random_dart(), random_light() (+4 more)

### Community 9 - "GhostOffer"
Cohesion: 0.09
Nodes (17): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+9 more)

### Community 10 - "OnlineHomeView"
Cohesion: 0.12
Nodes (12): OnlineLobby, OnlineHomeView, .body, .hall, .hallMenu, .lobbyList, .mine, OnlineRoute (+4 more)

### Community 11 - "TrainingRun"
Cohesion: 0.26
Nodes (5): TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult

### Community 12 - "OutRule"
Cohesion: 0.22
Nodes (9): BotCheckoutEngine, BotProfile, OutRule, .detail, double, .id, master, .shortTitle (+1 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (41): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .presets (+33 more)

### Community 14 - "DartWatch"
Cohesion: 0.10
Nodes (16): Sampler, DartBlobs, Scan, Tip, DartWatch, Absorb, dart, fresh (+8 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.05
Nodes (32): TrainingResult, ScoringSurface, board, camera, grid, .icon, .id, .title (+24 more)

### Community 16 - "OnlineHistoryRecord"
Cohesion: 0.23
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 17 - "BotPlayingStyle"
Cohesion: 0.06
Nodes (19): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+11 more)

### Community 18 - "CareerCreateView"
Cohesion: 0.14
Nodes (8): CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body, .list, OpenCareer

### Community 19 - "BoardCalibrationTests"
Cohesion: 0.07
Nodes (10): BoardLabels, DartLearning, DartSample, .cameraAccuracy, CalibrationDemo, Frame, .isOn, BoardCalibrationTests (+2 more)

### Community 20 - "VisitLog"
Cohesion: 0.08
Nodes (31): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, Kind (+23 more)

### Community 21 - "Sendable"
Cohesion: 0.13
Nodes (9): TipSamples, .count, Found, Kind, added, corrected, Point, Record (+1 more)

### Community 22 - "CareerOverviewView.swift"
Cohesion: 0.06
Nodes (37): Ranking, .parts, CareerDateBadge, .body, CareerDateSheet, .body, .title, CareerMeter (+29 more)

### Community 24 - "MatchDetailView"
Cohesion: 0.15
Nodes (11): PrimaryButton, czech(), MatchDetailView, .body, .legList, .legs, .overview, .playerIndex (+3 more)

### Community 25 - "HeadToHeadStandingView"
Cohesion: 0.07
Nodes (27): HeadToHeadStandingView, .body, .cardFill, .debutMark, .debutNote, .header, .headerStroke, .isAhead (+19 more)

### Community 26 - "TrainingDefinition"
Cohesion: 0.07
Nodes (18): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingEngine, TrainingConfig (+10 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (29): CareerFinance, PrizeMoney, CareerMoneyView, .body, Flow, .id, Point, .id (+21 more)

### Community 28 - "Foundation"
Cohesion: 0.11
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "BoardCalibrationView"
Cohesion: 0.05
Nodes (24): CalibrationPoints, VisionFrame, .bufferAspect, .cropsSides, .previewAspect, BoardCalibrationView, .autoSections, .body (+16 more)

### Community 30 - "CareerMatchResult"
Cohesion: 0.06
Nodes (24): sets, MatchResponse, CareerMatch, .finished, .isUserTurn, CareerMatchView, .body, CareerMatchResult (+16 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.05
Nodes (44): ClosedRange, .modeBar, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData, .body (+36 more)

### Community 32 - "MatchView"
Cohesion: 0.03
Nodes (35): .averageSection, CeremonyFade, MatchView, .appIsActive, .body, .botIsThrowing, .botTaskKey, .cameraMarks (+27 more)

### Community 33 - "dataset.py"
Cohesion: 0.12
Nodes (13): apply(), canvas_from_board(), background(), board_from_image(), dart_mask(), dart_style(), directional_blur(), disc() (+5 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.10
Nodes (19): TrainingHomeView, .body, .canAdvance, .games, .gameStep, .hasRulesStep, .headline, .isLastStep (+11 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Aim"
Cohesion: 0.09
Nodes (26): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+18 more)

### Community 37 - "SetupDraft"
Cohesion: 0.13
Nodes (15): ResolvedBot, .isCustom, SetupDraft, .includesMe, .canAddSeat, .canContinue, .coinTossPlayers, .ghostOffer (+7 more)

### Community 38 - "LegCeremonyView"
Cohesion: 0.12
Nodes (22): LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body, .checkoutCard (+14 more)

### Community 39 - ".make"
Cohesion: 0.26
Nodes (5): PlayerLevel, .growthLabel, .level, .levelProgress, PlayerLevelTests

### Community 40 - "BoardTrack"
Cohesion: 0.11
Nodes (18): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+10 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "Match"
Cohesion: 0.25
Nodes (3): Match, .currentDarts, .liveProjection

### Community 43 - "DartShot"
Cohesion: 0.09
Nodes (12): DartShot, DartPhotoPicker, .body, .pinch, DartPhotoSheet, .body, .manualBoard, .offersMiss (+4 more)

### Community 44 - "RivalRow"
Cohesion: 0.09
Nodes (27): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .rivals (+19 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.12
Nodes (8): .activeMatch, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID, RemoteUpdate, .yourTurn

### Community 46 - "GameConfig"
Cohesion: 0.10
Nodes (20): .inputDescription, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentState, .isGhostTurn (+12 more)

### Community 48 - "Checkout"
Cohesion: 0.11
Nodes (12): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+4 more)

### Community 49 - "Decodable"
Cohesion: 0.07
Nodes (32): CareerAPI, AbilityPreview, Empty, Failure, ForecastResponse, StateResponse, CareerCreated, CareerDraft (+24 more)

### Community 50 - "String"
Cohesion: 0.09
Nodes (14): VoiceScoreCommand, bust, darts, total, VoiceScoreParser, String, .nilIfEmpty, ProfileSectionHeader (+6 more)

### Community 51 - ".dismiss"
Cohesion: 0.09
Nodes (17): .body, .signedOut, GhostInfoSheet, .body, .intro, GhostPickerSheet, .body, .canConfirm (+9 more)

### Community 52 - "HistoryView"
Cohesion: 0.06
Nodes (31): czechCount(), HistoryDeleteTarget, .id, match, training, HistoryMonth, HistoryPressStyle, HistoryView (+23 more)

### Community 53 - "GameConfig"
Cohesion: 0.08
Nodes (15): GameConfig, handicaps, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs (+7 more)

### Community 54 - "TrainingGoal"
Cohesion: 0.16
Nodes (4): TrainingCoach, TrainingRecommendation, .id, TrainingRNG

### Community 55 - "MatchUpload"
Cohesion: 0.26
Nodes (10): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+2 more)

### Community 56 - "DartiqoAccount"
Cohesion: 0.08
Nodes (9): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, TokenStore (+1 more)

### Community 57 - "LiveMatchState"
Cohesion: 0.15
Nodes (6): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, LiveMatchStateTests

### Community 58 - "BoardLens"
Cohesion: 0.20
Nodes (9): BoardLens, fields, .id, impacts, .symbol, .title, BoardLensPicker, .body (+1 more)

### Community 59 - "HeadToHead"
Cohesion: 0.12
Nodes (16): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+8 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.11
Nodes (16): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+8 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.10
Nodes (14): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+6 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.10
Nodes (17): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, .matchCanvas, HeatmapView (+9 more)

### Community 63 - "View"
Cohesion: 0.12
Nodes (20): CompareRow, .id, .leader, .split, CompareTable, .body, DuelCard, .body (+12 more)

### Community 64 - "OnlineSession"
Cohesion: 0.11
Nodes (8): .invitesSection, OnlineJoinView, .body, .codeField, .complete, .joinBar, OnlineSession, .api

### Community 65 - "CoinTossView"
Cohesion: 0.11
Nodes (20): .currentPlayer, Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront() (+12 more)

### Community 66 - "CommentaryCue"
Cohesion: 0.06
Nodes (26): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+18 more)

### Community 67 - "DoubleInsight"
Cohesion: 0.12
Nodes (12): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, DoubleTrainingSetupView, .body (+4 more)

### Community 68 - "TapOrHoldControl"
Cohesion: 0.16
Nodes (5): TapOrHoldControl, Phase, dragged, held, pressing

### Community 70 - "GhostKind"
Cohesion: 0.12
Nodes (16): GhostKind, beatPB, best, .catalog, .category, .detail, .id, last (+8 more)

### Community 71 - "CareerProfileView"
Cohesion: 0.10
Nodes (15): CareerPlayerDetail, Attributes, Real, CareerStats, PhotoCredit, CareerMetric, .body, CareerPlayerView (+7 more)

### Community 72 - "CommentaryRecordView"
Cohesion: 0.11
Nodes (17): samples, CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micCaption, .owner (+9 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.11
Nodes (17): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+9 more)

### Community 75 - "Match"
Cohesion: 0.08
Nodes (7): VoiceScoreMode, darts, .id, .title, total, TurnSnapshot, .dartTitle

### Community 76 - "ClassicTrainingSetupView"
Cohesion: 0.20
Nodes (11): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, TrainingSettingCard, .body, TrainingSetupHeader (+3 more)

### Community 78 - "train.py"
Cohesion: 0.11
Nodes (8): main(), Block, conv(), decode(), Deployed, DeployedPair, PointNet, stage()

### Community 79 - "TrainingSession"
Cohesion: 0.06
Nodes (39): .score, GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill (+31 more)

### Community 80 - "CGFloat"
Cohesion: 0.11
Nodes (21): HomeHeroBackground, .body, ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls, AppIconPicker (+13 more)

### Community 81 - "LoginView"
Cohesion: 0.08
Nodes (23): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+15 more)

### Community 82 - "DartTipTests"
Cohesion: 0.09
Nodes (12): DartFusion, Pick, .sure, Source, model, shape, TipCandidate, both (+4 more)

### Community 83 - "Equatable"
Cohesion: 0.06
Nodes (32): TrainingPlans, AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare (+24 more)

### Community 84 - ".caption"
Cohesion: 0.05
Nodes (29): .expanded, AppFont, .score, .body, .missing, DartFixChips, .body, BoardDetailSelection (+21 more)

### Community 85 - "CareerTournamentDetail"
Cohesion: 0.08
Nodes (15): CareerText, CareerTournamentDetail, Reference, CareerAvatar, .body, .hue, .initials, CareerDecisionCard (+7 more)

### Community 86 - "Coordinator"
Cohesion: 0.18
Nodes (4): ContactPicker, Coordinator, Draft, ImportedContact

### Community 87 - "FriendEditView"
Cohesion: 0.12
Nodes (14): FriendCreateView, .body, .canSave, Field, email, name, username, FriendEditView (+6 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "evaluate.py"
Cohesion: 0.11
Nodes (15): score(), boards(), main(), pairs(), outcomes(), pair_line(), pair_outcomes(), phantom() (+7 more)

### Community 90 - "Bool"
Cohesion: 0.03
Nodes (65): .body, AnimatedLogo, .body, CountingNumber, .animatableData, .body, DailyChallengeSheet, .body (+57 more)

### Community 91 - "OnlineMatch"
Cohesion: 0.10
Nodes (9): DartiqoAPI, OnlineFailure, .errorDescription, OnlineMatch, .isHost, .isLive, .isOpen, .isPublic (+1 more)

### Community 92 - "SettingsView.swift"
Cohesion: 0.05
Nodes (54): Commentator, custom, .id, system, .title, AccountView, .body, CalibrationPage (+46 more)

### Community 95 - "Equatable"
Cohesion: 0.06
Nodes (46): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+38 more)

### Community 96 - "Identifiable"
Cohesion: 0.08
Nodes (57): AchievementsResponse, CalendarResponse, ListResponse, NewsResponse, Player, Result, Side, SimLeg (+49 more)

### Community 98 - ".project"
Cohesion: 0.16
Nodes (4): BoardPointModel, Found, .isAvailable, BoardPointTests

### Community 99 - "SIMD2"
Cohesion: 0.16
Nodes (6): BoardGrid, DartAxis, Pose, .label, .body, CameraFeed

### Community 100 - "AppStore.swift"
Cohesion: 0.07
Nodes (19): AppSection, home, play, training, DartiqoPersonHit, JSONDocument, .readableContentTypes, BiometryKind (+11 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 103 - "PlayTime"
Cohesion: 0.21
Nodes (13): PlayTime, .activeDays, .busiestDay, Components, ContributionCell, .id, ContributionGrid, ContributionWeek (+5 more)

### Community 104 - "DateRangeSheet"
Cohesion: 0.17
Nodes (8): DateRangeSheet, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today, .weekdaySymbols

### Community 105 - "TrainingXPBreakdown"
Cohesion: 0.10
Nodes (15): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak (+7 more)

### Community 106 - "ShakeView"
Cohesion: 0.23
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 107 - "FriendsView"
Cohesion: 0.15
Nodes (13): FriendActionButton, .body, FriendsProfileEntry, .body, .incoming, .incomingLabel, FriendsView, .hub (+5 more)

### Community 108 - "SettingsView"
Cohesion: 0.20
Nodes (7): SettingsView, .accountValue, .appearanceTitle, .calibrationValue, .graceTitle, .lockGraceSelection, .profile

### Community 109 - "AvatarPicker"
Cohesion: 0.14
Nodes (14): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+6 more)

### Community 110 - "Commentator"
Cohesion: 0.16
Nodes (12): .body, CommentaryCopy, CommentaryStudioLink, .body, .count, .fraction, .total, CommentatorOptionRow (+4 more)

### Community 111 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 112 - "CameraSession"
Cohesion: 0.06
Nodes (18): VisionMode, calibrate, score, .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer (+10 more)

### Community 113 - "OnlineRules"
Cohesion: 0.11
Nodes (20): OnlineBoard, .thrownDarts, OnlineInvite, .rules, .summary, .playRules, OnlineLobbySettings, .playRules (+12 more)

### Community 114 - "CodingKeys"
Cohesion: 0.11
Nodes (19): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+11 more)

### Community 115 - "TouchDownCatcher"
Cohesion: 0.22
Nodes (3): TapOrHoldOverlay, PlayerStatsSheetController, PlayerStatsSheetLock

### Community 116 - "Theme"
Cohesion: 0.06
Nodes (36): Avatar, .body, Theme, DecidingLegStarterView, .body, Choice, bull, .id (+28 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 119 - "MatchScoreBanner"
Cohesion: 0.29
Nodes (5): HistoryTabs, .body, MatchScoreBanner, .body, .tint

### Community 120 - "FriendFindView"
Cohesion: 0.24
Nodes (4): FriendFindView, .body, .localHits, .ready

### Community 122 - "Foundation"
Cohesion: 0.07
Nodes (16): ActivityKit, CoreGraphics, CoreML, CoreVideo, Dartiqo, Notification.Name, DartiqoTests, FirebaseCore (+8 more)

### Community 123 - "InactivityLockTests"
Cohesion: 0.13
Nodes (6): .lockGrace, InactivityLock, LockView, .body, .lockMark, InactivityLockTests

### Community 124 - "RootView"
Cohesion: 0.22
Nodes (8): RootView, .body, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, PrivacyCover, .body

### Community 125 - "Probe"
Cohesion: 0.10
Nodes (3): ServerConfig, LocalServerDiscovery, Probe

### Community 126 - "BotLevel"
Cohesion: 0.13
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "FriendDirectory"
Cohesion: 0.16
Nodes (8): FriendDirectory, .ready, FriendInboxView, .loadingRow, FriendPersonRow, .body, .body, .body

### Community 129 - "GameMode"
Cohesion: 0.10
Nodes (19): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+11 more)

### Community 131 - "ClockStyle"
Cohesion: 0.15
Nodes (11): ClockStyle, any, .id, .title, .config, RuleMenuRow, .lengthRules, .limitRules (+3 more)

### Community 132 - "NormPoint"
Cohesion: 0.11
Nodes (13): BoardAnchors, .outers, .anchors, .draft, BoardMapper, .isReady, .quality, CalibrationQuality (+5 more)

### Community 133 - "FriendsView"
Cohesion: 0.27
Nodes (4): FriendCopy, FriendRosterView, .subtitle, .rosterLink

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "HistoryRowPlace"
Cohesion: 0.13
Nodes (8): ResultDetailCard, ResultRise, HistoryCardStyle, HistoryGroupRowStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 136 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 137 - "FriendPickerSheet"
Cohesion: 0.35
Nodes (5): .asPicked, FriendPickerSheet, .body, .full, PickedFriend

### Community 138 - "GhostCategory"
Cohesion: 0.25
Nodes (8): GhostCategory, day, form, .id, match, record, smart, .title

### Community 139 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 140 - "ProfileView.swift"
Cohesion: 0.10
Nodes (26): TrainingAchievements, Milestone, .id, MilestonesView, .body, ProfileChrome, ProfileGroup, .body (+18 more)

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.30
Nodes (5): PlayTimeActivityCalendar, .body, .monthBars, MonthGroup, .visibleHint

### Community 142 - "ButtonStyle"
Cohesion: 0.13
Nodes (10): HomePressStyle, HomeRowPressStyle, StudioPressStyle, TrainingCategory, .tileColors, TrainingDaily, TrainingGameTile, .body (+2 more)

### Community 143 - "BotChoice"
Cohesion: 0.11
Nodes (8): BotChoice, .isCustom, Gaussian, BotPickerTarget, FriendPickerTarget, GhostPickerTarget, .openSeatTile, .rosterStep

### Community 144 - "CaseIterable"
Cohesion: 0.09
Nodes (20): AverageScope, .detail, hidden, .id, leg, match, perLeg, .symbol (+12 more)

### Community 145 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 149 - "Theme.swift"
Cohesion: 0.13
Nodes (11): DartboardArt, .body, EmptyCard, .body, Eyebrow, .body, StatTile, .body (+3 more)

### Community 150 - "TrainingCenterView"
Cohesion: 0.14
Nodes (13): TrainingLaunch, .id, TrainingSuggestion, .id, TrainingSuggestions, TrainingSetupDestination, .body, TrainingCenterView (+5 more)

### Community 151 - "SwiftUI"
Cohesion: 0.08
Nodes (22): AVFoundation, Combine, EnvironmentValues, VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable, recordFailed (+14 more)

### Community 152 - "Setting"
Cohesion: 0.25
Nodes (8): Setting, accuracy, checkoutHint, darts, descent, level, rounds, target

### Community 153 - "TrainingInfoSheet"
Cohesion: 0.17
Nodes (14): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingInfoSheet (+6 more)

### Community 157 - "ScoreEntryError"
Cohesion: 0.12
Nodes (15): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+7 more)

### Community 158 - "VisionNetwork"
Cohesion: 0.21
Nodes (3): VisionNetwork, .isAvailable, Output

### Community 159 - ".orderedCricketNumbers"
Cohesion: 0.29
Nodes (5): .summary, .playConfig, .rulesSummary, .scorePadNumbers, .config

### Community 160 - "ProfileBadge"
Cohesion: 0.40
Nodes (4): ProfileHeadToHeadCard, .body, .total, RivalSummary

### Community 161 - "TargetSeriesStats"
Cohesion: 0.29
Nodes (6): TargetSeriesStats, .goalReachable, .goalReached, .hitsNeeded, .left, .rate

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 165 - "FriendPicker.swift"
Cohesion: 0.40
Nodes (4): Contacts, ContactsUI, fetchedAvatar(), PhotosUI

### Community 168 - "VoiceScoreListener"
Cohesion: 0.08
Nodes (10): RecorderFinishProxy, VoiceScoreListener, .isListening, Phase, askingPermission, idle, listening, preparing (+2 more)

### Community 169 - "View"
Cohesion: 0.09
Nodes (10): LobbyPanel, OnlineLiveMatch, .body, OnlineRoomView, .body, .leaveAction, .leaveTitle, .lobbyChrome (+2 more)

### Community 171 - ".tips"
Cohesion: 0.21
Nodes (5): ModelFixtures, Anchor, .bundle, Sample, Point

### Community 172 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

### Community 173 - "APIError"
Cohesion: 0.18
Nodes (10): APIError, badServer, .errorDescription, network, server, unauthorized, SocialProvider, apple (+2 more)

### Community 175 - "PlayTime"
Cohesion: 0.19
Nodes (6): MatchPoint, Day, .id, SoloSegment, .playTime, .stats

### Community 177 - ".custom"
Cohesion: 0.23
Nodes (4): BotDifficulty, Blend, BotThrowModel, .shownLevel

### Community 178 - "CodingKeys"
Cohesion: 0.25
Nodes (8): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds

### Community 179 - "FriendRecordView"
Cohesion: 0.13
Nodes (11): FriendBanner, .body, FriendCardModifier, .radius, .notices, FriendRecordView, .body, .name (+3 more)

### Community 180 - "BotPortrait"
Cohesion: 0.14
Nodes (7): .levelScrubber, .readingSummary, BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 181 - ".render"
Cohesion: 0.28
Nodes (3): BoardImage, FrameWarp, Planes

### Community 183 - "pairs.py"
Cohesion: 0.21
Nodes (6): main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 185 - "SeatDraft"
Cohesion: 0.19
Nodes (4): GamePreset, Match, SeatDraft, .ghostSeat

### Community 186 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, doubleIn, format, legsToWin, mode, options, outRule, setsToWin (+1 more)

### Community 187 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 189 - "Profile"
Cohesion: 0.10
Nodes (4): MainTabView, .content, Profile, MatchCompletionTests

### Community 191 - "ProfileCardButtonStyle"
Cohesion: 0.22
Nodes (5): AvatarPressStyle, ProfileCardButtonStyle, .body, .body, ProfileRowButtonStyle

### Community 192 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 195 - "HistoryModeFilter"
Cohesion: 0.11
Nodes (20): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+12 more)

### Community 196 - ".match"
Cohesion: 0.20
Nodes (3): RivalKey, .id, HeadToHeadTests

### Community 197 - "Mode"
Cohesion: 0.29
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 202 - "PlayTimeDetailView"
Cohesion: 0.17
Nodes (13): Charts, PlayTimeCard, .body, PlayTimeDetailView, .body, .kindBreakdown, .longestList, .weekdayBreakdown (+5 more)

### Community 205 - "Level"
Cohesion: 0.22
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 207 - "TrainingPlanView"
Cohesion: 0.43
Nodes (5): TrainingChartsView, .body, .points, TrainingDayPoint, .id

### Community 208 - "ProfileDotPulse"
Cohesion: 0.17
Nodes (6): ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile, ProfileLink

### Community 209 - "TrainingCategory"
Cohesion: 0.17
Nodes (12): TrainingCategory, accuracy, adaptive, checkout, daily, doubles, endurance, .id (+4 more)

### Community 211 - "Opening"
Cohesion: 0.14
Nodes (11): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+3 more)

### Community 212 - "CodingKeys"
Cohesion: 0.18
Nodes (11): CodingKeys, activeMatchId, career, finance, nextTournament, pendingDecision, player, rankings (+3 more)

### Community 213 - "FriendFace"
Cohesion: 0.20
Nodes (12): FriendFace, .body, .tint, ProfileBadge, .body, .initials, ProfileBadgeRays, .body (+4 more)

### Community 214 - ".boardDetailPage"
Cohesion: 0.10
Nodes (12): MapState, .color, lost, off, rough, .spoken, starting, tracked (+4 more)

### Community 215 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 216 - "BoardFrameAnalyzer"
Cohesion: 0.09
Nodes (12): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardDetection, .score (+4 more)

### Community 217 - "ProfileFriendsCard"
Cohesion: 0.39
Nodes (4): .yearMonthTotals, ProfileFriendsCard, .body, .empty

### Community 219 - "StatsView.swift"
Cohesion: 0.10
Nodes (25): BarItem, .id, BarList, .body, DartChip, .body, .tint, HistoryHeroStyle (+17 more)

### Community 220 - "CodingKeys"
Cohesion: 0.12
Nodes (15): CodingKeys, email, id, last, matchCompletion, photo, profileRevision, username (+7 more)

### Community 222 - "H2HOutcome"
Cohesion: 0.29
Nodes (7): H2HOutcome, draw, .id, loss, .short, .title, win

### Community 223 - "MatchSavedSplash"
Cohesion: 0.25
Nodes (5): MatchSavedSplash, .backdrop, .badge, .body, .meshPoints

### Community 224 - "CaseIterable"
Cohesion: 0.08
Nodes (23): EntryStyle, darts, .id, .title, total, HistoryOrder, .id, newest (+15 more)

### Community 226 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

### Community 227 - "DartVision"
Cohesion: 0.29
Nodes (6): DartVision, Data, Naměřeno (3. 12. 2026, testovací část), Opravy z aplikace, Postup, Proč dvojice snímků

## Knowledge Gaps
- **1124 isolated node(s):** `.island`, `.drop`, `.ballCenter`, `.animatableData`, `.pullProgress` (+1119 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1603 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **28 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `CameraScoreView`, `AppStore`, `Dart`, `SegmentRoseChart`, `HeadToHeadPregameView`, `SetupView`, `CareerStore`, `GhostOffer`, `OnlineHomeView`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `OnlineHistoryRecord`, `BotPlayingStyle`, `CareerCreateView`, `VisitLog`, `Sendable`, `CareerOverviewView.swift`, `MatchDetailView`, `HeadToHeadStandingView`, `TrainingDefinition`, `CareerMoneyView`, `BoardCalibrationView`, `CareerMatchResult`, `SetupView.swift`, `MatchView`, `TrainingHomeView`, `TrainingKind`, `Aim`, `SetupDraft`, `LegCeremonyView`, `.make`, `BoardTrack`, `.award`, `DartShot`, `RivalRow`, `OnlineMatchLink`, `GameConfig`, `Checkout`, `Decodable`, `.dismiss`, `HistoryView`, `GameConfig`, `TrainingGoal`, `MatchUpload`, `DartiqoAccount`, `LiveMatchState`, `BoardLens`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `View`, `OnlineSession`, `CoinTossView`, `CommentaryCue`, `DoubleInsight`, `.data`, `GhostKind`, `CareerProfileView`, `CommentaryRecordView`, `CelebrationFillGIF`, `CheckoutStats`, `Match`, `ClassicTrainingSetupView`, `CommentaryTakeRecorder`, `TrainingSession`, `CGFloat`, `LoginView`, `Equatable`, `.caption`, `CareerTournamentDetail`, `Coordinator`, `BullOffView`, `Bool`, `OnlineMatch`, `SettingsView.swift`, `CommentaryLibrary`, `Equatable`, `Identifiable`, `MatchLiveActivity`, `AppStore.swift`, `MatchLiveActivityWidget.swift`, `MatchTabAccessory`, `PlayTime`, `DateRangeSheet`, `TrainingXPBreakdown`, `FriendsView`, `SettingsView`, `AvatarPicker`, `Commentator`, `Int`, `OnlineRules`, `CodingKeys`, `Theme`, `MakersNoteView.swift`, `Kind`, `MatchScoreBanner`, `FriendFindView`, `InactivityLockTests`, `Probe`, `BotLevel`, `FriendDirectory`, `GameMode`, `DartTipModel`, `ClockStyle`, `NormPoint`, `FriendsView`, `ContentState`, `FriendPickerSheet`, `GhostCategory`, `ProfileView.swift`, `PlayTimeActivityCalendar`, `BotChoice`, `CaseIterable`, `MatchLiveActivityViews.swift`, `PlayTimeLabel`, `Theme.swift`, `TrainingCenterView`, `SwiftUI`, `TrainingInfoSheet`, `.match`, `ScoreEntryError`, `VisionNetwork`, `.orderedCricketNumbers`, `ProfileBadge`, `StatsPeriod`, `FriendPicker.swift`, `VoiceScoreListener`, `View`, `APIConnection`, `.tips`, `Kind`, `APIError`, `PlayTime`, `.custom`, `CodingKeys`, `FriendRecordView`, `BotPortrait`, `SeatDraft`, `CodingKeys`, `CheckoutStatsView`, `Profile`, `.player`, `HistoryModeFilter`, `.match`, `Mode`, `PlayTimeDetailView`, `Level`, `TrainingPlanView`, `ProfileDotPulse`, `TrainingCategory`, `Opening`, `CodingKeys`, `FriendFace`, `.boardDetailPage`, `ProfileFriendsCard`, `StatsView.swift`, `CodingKeys`, `H2HOutcome`, `CaseIterable`, `MatchScoreboard`, `MatchClock`?**
  _High betweenness centrality (0.496) - this node is a cross-community bridge._
- **Are the 124 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 124 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.island`, `.drop`, `.ballCenter` to the rest of the system?**
  _1124 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `CameraScoreView` be split into smaller, more focused modules?**
  _Cohesion score 0.08076923076923077 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `CameraScoreView`, `AppStore`, `Dart`, `SegmentRoseChart`, `HeadToHeadPregameView`, `GhostOffer`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `BotPlayingStyle`, `CareerCreateView`, `BoardCalibrationTests`, `Sendable`, `CareerOverviewView.swift`, `MatchDetailView`, `HeadToHeadStandingView`, `TrainingDefinition`, `CareerMoneyView`, `Foundation`, `BoardCalibrationView`, `CareerMatchResult`, `SetupView.swift`, `MatchView`, `TrainingKind`, `Aim`, `SetupDraft`, `LegCeremonyView`, `.make`, `BoardTrack`, `.award`, `DartShot`, `GameConfig`, `Decodable`, `MatchUpload`, `LiveMatchState`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `View`, `CoinTossView`, `CommentaryCue`, `DoubleInsight`, `CareerProfileView`, `CheckoutStats`, `Match`, `ClassicTrainingSetupView`, `LoginView`, `DartTipTests`, `Equatable`, `.caption`, `CareerTournamentDetail`, `Bool`, `SettingsView.swift`, `ScoringSetup`, `Equatable`, `Identifiable`, `.project`, `SIMD2`, `Commentator`, `CameraSession`, `BotLevel`, `DartTipModel`, `NormPoint`, `FriendsView`, `LaunchView`, `HistoryRowPlace`, `.reading`, `ProfileView.swift`, `BotChoice`, `TargetSeriesStats`, `BotStatistics`, `.likelyFixes`, `.stride`, `.tips`, `PlayTime`, `.custom`, `.render`, `BoardReference`, `SeatDraft`, `.pixel`, `PlayTimeDetailView`, `Level`, `TrainingPlanView`, `ProfileDotPulse`, `.boardDetailPage`, `BoardFrameAnalyzer`, `StatsView.swift`?**
  _High betweenness centrality (0.135) - this node is a cross-community bridge._
- **Are the 24 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 24 INFERRED edges - model-reasoned connections that need verification._
- **Should `Double` be split into smaller, more focused modules?**
  _Cohesion score 0.07659850697825381 - nodes in this community are weakly interconnected._