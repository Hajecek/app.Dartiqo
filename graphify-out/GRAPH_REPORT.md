# Graph Report - arrow-recognition-display-9677c5  (2026-12-04)

## Corpus Check
- 218 files · ~309,088 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 17 file(s) not represented in the graph (top: .plist 6, (none) 2, .mlmodel 2)

## Summary
- 6329 nodes · 19136 edges · 205 communities (182 shown, 23 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1845 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `890dbbb0`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- CameraScoreView
- DartTipTests
- AppStore
- Dart
- SegmentRoseChart
- HeadToHeadPregameView
- SetupView
- CareerStore
- numpy
- GhostOffer
- Double
- TrainingRun
- BoardPointModel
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
- TrainingModels.swift
- RivalRow
- OnlineMatchLink
- GameConfig
- CareerText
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
- CaseIterable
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
- String
- CareerProfileView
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
- OnlineHomeView
- Equatable
- View
- CareerTournamentDetail
- VoiceScoreParser
- .dismiss
- BullOffView
- evaluate.py
- HomeView.swift
- XCTestCase
- SettingsView.swift
- Profile
- ScoringSetup
- MatchCompletionLedger
- Avatar
- MatchLiveActivity
- .project
- .body
- SettingsView
- MatchLiveActivityWidget.swift
- MatchTabAccessory
- PlayerStatsView.swift
- DateRangeSheet
- TrainingXPBreakdown
- ZoomableDartboard
- FriendCopy
- RecentGamesCard
- AvatarPicker
- CommentaryCue
- MatchLiveActivityViews.swift
- CameraSession
- OnlineLobbySettings
- CodingKeys
- TouchDownControl
- CodingKeys
- MakersNoteView.swift
- Kind
- TrainingFeedback
- ClipFilter
- Foundation
- InactivityLockTests
- TrainingCategory
- Probe
- BotLevel
- DirectoryPerson
- CommentaryLibrary
- GameMode
- Double
- AppSection
- ShakeView
- FriendLink
- LaunchView
- HistoryRowPlace
- ContentState
- DartSample
- TapOrHoldControl
- .reading
- SocialProvider
- PlayTimeActivityCalendar
- CodingKeys
- SeatDraft
- AverageScope
- StudioPressStyle
- PlayTimeLabel
- PreviewSupport
- Theme.swift
- TrainingCenterView
- SwiftUI
- BoardReference
- CommentaryCueTests
- .match
- ScoreEntryError
- VisionNetwork
- QuickPlaySheet
- ProfileBadge
- HistoryModeFilter
- StatsPeriod
- FriendPicker.swift
- Sendable
- StreakSheet
- .stride
- VoiceScoreListener
- OnlineSession
- APIConnection
- Equatable
- PairDataset
- PlayTime
- CodingKeys
- Level
- FriendRecordView
- BotPortrait
- .render
- SmoothExpand
- pairs.py
- CalibrationDemo
- CodingKeys
- CheckoutStatsView
- ButtonStyle
- ProfileView.swift
- TrainingPlanView
- .tasks
- PlayerStatsSheetController
- .match
- BiometryKind
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- ShareSheet
- BoardDataset
- .aim
- MatchScoreBanner
- ProfileFriendsCard
- DartVision
- Opening
- MapState
- H2HOutcome
- Mode
- README.md
- GameOutcome
- VisitScore
- VoiceScoreListener.swift
- Kind

## God Nodes (most connected - your core abstractions)
1. `Dart` - 349 edges
2. `AppStore` - 298 edges
3. `MatchView` - 242 edges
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
- `.body` --calls--> `MatchView`  [INFERRED]
  Dartiqo/Features/Online/OnlineRoomView.swift → Dartiqo/Features/Match/MatchView.swift

## Import Cycles
- None detected.

## Communities (205 total, 23 thin omitted)

### Community 0 - "CameraScoreView"
Cohesion: 0.08
Nodes (28): BoardCalibration, .cameraSpace, .isCalibrated, .isCameraMapped, BoardFitCanvas, CameraHit, .needsCheck, CameraMark (+20 more)

### Community 1 - "DartTipTests"
Cohesion: 0.19
Nodes (3): both, first, DartTipTests

### Community 2 - "AppStore"
Cohesion: 0.05
Nodes (38): AppStore, .activeMatch, .activeTrainingSession, .average, .boardCalibration, .boardMapper, .commentator, .currentTrainingPlan (+30 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (12): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .targets, .averageRadius (+4 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (25): triples, singles, Path, .body, BoardFace, BoardInteractionModifier, TouchDartboard, .body (+17 more)

### Community 5 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (53): PressScale, SetupStep, game, opening, rules, .title, SetupView, .advanceHint (+45 more)

### Community 7 - "CareerStore"
Cohesion: 0.06
Nodes (31): CareerRankingPage, CareerMovement, .body, CareerRankingRow, .body, CareerRankingsView, .body, CareerRoute (+23 more)

### Community 8 - "numpy"
Cohesion: 0.10
Nodes (14): apply(), canvas_from_board(), pose(), colour(), grey(), paint(), Painter, polygon() (+6 more)

### Community 9 - "GhostOffer"
Cohesion: 0.07
Nodes (27): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+19 more)

### Community 10 - "Double"
Cohesion: 0.07
Nodes (15): BoardAnchors, .outers, .anchors, .draft, .quality, BoardRings, CalibrationPoints, CalibrationQuality (+7 more)

### Community 11 - "TrainingRun"
Cohesion: 0.25
Nodes (6): TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult, .checkoutRemaining

### Community 12 - "BoardPointModel"
Cohesion: 0.08
Nodes (18): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardDetection, .score (+10 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.05
Nodes (41): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .presets (+33 more)

### Community 14 - "DartWatch"
Cohesion: 0.07
Nodes (12): BoardGrid, DartAxis, Pose, DartBlobs, Tip, DartWatch, .isHoldingDart, .isIdle (+4 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.06
Nodes (28): Transaction, .id, ScoringSurface, board, camera, grid, .icon, .id (+20 more)

### Community 16 - "OnlineHistoryRecord"
Cohesion: 0.21
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 17 - "BotPlayingStyle"
Cohesion: 0.05
Nodes (22): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+14 more)

### Community 18 - "CareerCreateView"
Cohesion: 0.14
Nodes (8): CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body, .list, OpenCareer

### Community 19 - "BoardCalibrationTests"
Cohesion: 0.11
Nodes (8): BoardMapper, .isReady, BoardGeometry, .verifySections, .body, BoardCalibrationTests, Scene, .frame

### Community 20 - "VisitLog"
Cohesion: 0.08
Nodes (28): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, ThrowRow (+20 more)

### Community 21 - "DartShot"
Cohesion: 0.10
Nodes (12): DartShot, DartPhotoPicker, .body, .pinch, DartPhotoSheet, .body, .manualBoard, .offersMiss (+4 more)

### Community 22 - "CareerOverviewView.swift"
Cohesion: 0.07
Nodes (38): NewsResponse, CareerNewsItem, .parts, CareerDateBadge, .body, CareerDateSheet, .body, CareerMeter (+30 more)

### Community 23 - "LogoutConfirmation"
Cohesion: 0.25
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 24 - "MatchDetailView"
Cohesion: 0.12
Nodes (13): PrimaryButton, czech(), MatchDetailView, .body, .detailHero, .infoCard, .legList, .legs (+5 more)

### Community 25 - "HeadToHeadStandingView"
Cohesion: 0.08
Nodes (25): HeadToHeadStandingView, .body, .cardFill, .debutMark, .debutNote, .header, .headerStroke, .isAhead (+17 more)

### Community 26 - "TrainingDefinition"
Cohesion: 0.08
Nodes (15): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingEngine, TrainingConfig (+7 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (28): CareerFinance, PrizeMoney, CareerMoneyView, .body, Flow, .id, Point, .id (+20 more)

### Community 28 - "Foundation"
Cohesion: 0.11
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "BoardCalibrationView"
Cohesion: 0.07
Nodes (22): BoardVision, VisionFrame, .bufferAspect, .cropsSides, .previewAspect, BoardCalibrationView, .autoSections, .body (+14 more)

### Community 30 - "CareerMatchResult"
Cohesion: 0.07
Nodes (17): CareerMatchView, .body, CareerMatchResult, .background, .body, .currentScore, .detail, .footnote (+9 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.05
Nodes (54): ClosedRange, .modeBar, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData, .body (+46 more)

### Community 32 - "Int"
Cohesion: 0.10
Nodes (6): BoardDetailSelection, .id, BoardStats, .total, .matchCovers, PanelChip

### Community 33 - "dataset.py"
Cohesion: 0.12
Nodes (11): background(), board_from_image(), dart_mask(), dart_style(), directional_blur(), disc(), photometric(), photometric_pair() (+3 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.07
Nodes (32): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingHomeView (+24 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Aim"
Cohesion: 0.08
Nodes (26): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+18 more)

### Community 37 - "SetupDraft"
Cohesion: 0.18
Nodes (9): SetupDraft, .includesMe, .canContinue, .coinTossPlayers, .ghostOffer, .handicapOverview, .rosterHint, SeatFace (+1 more)

### Community 38 - "LegCeremonyView"
Cohesion: 0.08
Nodes (28): OneEightyCelebrationOverlay, .body, CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background (+20 more)

### Community 39 - ".make"
Cohesion: 0.24
Nodes (5): PlayerLevel, .growthLabel, .level, .levelProgress, PlayerLevelTests

### Community 40 - "Visit"
Cohesion: 0.10
Nodes (19): .inputDescription, handicaps, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentState (+11 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "NormPoint"
Cohesion: 0.09
Nodes (18): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+10 more)

### Community 43 - "TrainingModels.swift"
Cohesion: 0.06
Nodes (35): TrainingPlans, AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare (+27 more)

### Community 44 - "RivalRow"
Cohesion: 0.09
Nodes (27): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .rivals (+19 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.12
Nodes (8): .activeMatch, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID, RemoteUpdate, .yourTurn

### Community 46 - "GameConfig"
Cohesion: 0.09
Nodes (14): GameConfig, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs, .shownSets (+6 more)

### Community 47 - "CareerText"
Cohesion: 0.07
Nodes (23): CalendarResponse, CareerText, CareerCalendarItem, .isMine, .month, CareerCalendarView, .body, .emptyText (+15 more)

### Community 48 - "Checkout"
Cohesion: 0.10
Nodes (12): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+4 more)

### Community 49 - "Decodable"
Cohesion: 0.06
Nodes (74): AbilityPreview, AchievementsResponse, ForecastResponse, ListResponse, MatchResponse, StateResponse, CareerCreated, CareerForecast (+66 more)

### Community 50 - "Pick"
Cohesion: 0.22
Nodes (7): DartFusion, Pick, .sure, Source, model, shape, TipCandidate

### Community 51 - "GhostPickerSheet"
Cohesion: 0.05
Nodes (39): GhostCategory, day, form, .id, match, record, smart, .title (+31 more)

### Community 52 - "HistoryView"
Cohesion: 0.09
Nodes (22): czechCount(), HistoryDeleteTarget, .id, match, training, HistoryMonth, HistoryPressStyle, HistoryView (+14 more)

### Community 54 - "TrainingGoal"
Cohesion: 0.17
Nodes (4): TrainingCoach, TrainingRecommendation, .id, TrainingRNG

### Community 55 - "MatchUpload"
Cohesion: 0.28
Nodes (10): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+2 more)

### Community 56 - "DartiqoAccount"
Cohesion: 0.05
Nodes (12): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, ServerConfig (+4 more)

### Community 57 - "LiveMatchState"
Cohesion: 0.21
Nodes (5): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job

### Community 58 - "CaseIterable"
Cohesion: 0.06
Nodes (31): EntryStyle, darts, .id, .title, total, BoardLens, fields, .id (+23 more)

### Community 59 - "HeadToHead"
Cohesion: 0.12
Nodes (16): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+8 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.11
Nodes (16): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+8 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.10
Nodes (16): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+8 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.13
Nodes (13): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+5 more)

### Community 63 - "Avatar"
Cohesion: 0.14
Nodes (18): CompareRow, .id, .leader, .split, CompareTable, DuelCard, .body, HeatBoard (+10 more)

### Community 64 - "OnlineSession"
Cohesion: 0.10
Nodes (11): .invitesSection, OnlineJoinView, .body, .codeField, .complete, .joinBar, OnlineSession, .api (+3 more)

### Community 65 - "CoinTossView"
Cohesion: 0.06
Nodes (35): .currentPlayer, DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick (+27 more)

### Community 66 - "DartTipModel"
Cohesion: 0.21
Nodes (3): DartTipModel, .isAvailable, heat

### Community 67 - "DoubleInsight"
Cohesion: 0.08
Nodes (19): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+11 more)

### Community 70 - "String"
Cohesion: 0.08
Nodes (19): CareerAPI, Empty, Failure, CareerDraft, .isValid, .payload, ProfilePhotoUpdate, clear (+11 more)

### Community 71 - "CareerProfileView"
Cohesion: 0.09
Nodes (15): CareerPlayerDetail, Attributes, Real, CareerStats, PhotoCredit, CareerMetric, .body, CareerPlayerView (+7 more)

### Community 72 - "CommentaryRecordView"
Cohesion: 0.06
Nodes (30): samples, .body, CommentaryCopy, CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader (+22 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.14
Nodes (3): CelebrationFillGIF, Coordinator, OneEightyCelebration

### Community 74 - "CheckoutStats"
Cohesion: 0.11
Nodes (17): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+9 more)

### Community 75 - "MatchView"
Cohesion: 0.04
Nodes (33): MatchView, .appIsActive, .body, .botIsThrowing, .botTaskKey, .ceremonyChromeGap, .clockRuns, .correctionCover (+25 more)

### Community 76 - "ClassicTrainingSetupView"
Cohesion: 0.11
Nodes (21): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, Setting, accuracy, checkoutHint (+13 more)

### Community 78 - "train.py"
Cohesion: 0.10
Nodes (9): main(), Block, conv(), decode(), Deployed, DeployedPair, focal_loss(), PointNet (+1 more)

### Community 79 - "TrainingSession"
Cohesion: 0.06
Nodes (39): .score, TrainingSession, TrainingStatus, abandoned, completed, playing, GameOutcome, .badgeSymbol (+31 more)

### Community 80 - "AppIconPicker"
Cohesion: 0.19
Nodes (15): AppIconPicker, .body, .dots, .icons, .selected, .status, DartiqoIcon, .current (+7 more)

### Community 81 - "LoginView"
Cohesion: 0.09
Nodes (21): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+13 more)

### Community 82 - "OnlineHomeView"
Cohesion: 0.09
Nodes (15): OnlineLobby, .playRules, .playRules, OnlineHomeView, .body, .hall, .hallMenu, .lobbyList (+7 more)

### Community 83 - "Equatable"
Cohesion: 0.10
Nodes (33): AccountUser, .fullName, AccountXP, Response, FriendBook, FriendLink, FriendRecord, Career (+25 more)

### Community 84 - "View"
Cohesion: 0.05
Nodes (34): .expanded, AppFont, .score, .header, CameraHitChips, .body, .missing, DartFixChips (+26 more)

### Community 85 - "CareerTournamentDetail"
Cohesion: 0.11
Nodes (11): CareerTournamentDetail, Reference, CareerAvatar, .body, .hue, .initials, Array, CareerMatchRow (+3 more)

### Community 87 - ".dismiss"
Cohesion: 0.09
Nodes (22): .toolbar, .body, .actions, .asPicked, FriendCreateView, .body, .canSave, Field (+14 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "evaluate.py"
Cohesion: 0.13
Nodes (13): score(), boards(), main(), outcomes(), pair_line(), pair_outcomes(), phantom(), evaluate_board() (+5 more)

### Community 90 - "HomeView.swift"
Cohesion: 0.08
Nodes (29): AnimatedLogo, .body, CountingNumber, .animatableData, .body, FeaturePreview, .body, HomeDots (+21 more)

### Community 92 - "SettingsView.swift"
Cohesion: 0.04
Nodes (66): Commentator, custom, .id, system, .title, CalibrationPage, .body, .calibration (+58 more)

### Community 95 - "MatchCompletionLedger"
Cohesion: 0.14
Nodes (12): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+4 more)

### Community 96 - "Avatar"
Cohesion: 0.20
Nodes (11): Avatar, .header, .body, .body, .body, .playerStrip, .standingsCard, MatchScoreline (+3 more)

### Community 98 - ".project"
Cohesion: 0.14
Nodes (4): BoardPointModel, Found, .isAvailable, BoardPointTests

### Community 100 - "SettingsView"
Cohesion: 0.12
Nodes (4): DartiqoPersonHit, JSONDocument, .readableContentTypes, .body

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.10
Nodes (21): DartiqoLiveActivityBundle, .body, PlayerMarker, .body, CompactLeading, .body, CompactScore, .body (+13 more)

### Community 102 - "MatchTabAccessory"
Cohesion: 0.14
Nodes (12): MainTabView, .body, MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore (+4 more)

### Community 103 - "PlayerStatsView.swift"
Cohesion: 0.14
Nodes (15): BlockLabelStyle, .playTime, .monthBars, PlayTimeCard, .body, PlayTimeDetailView, .body, .kindBreakdown (+7 more)

### Community 104 - "DateRangeSheet"
Cohesion: 0.16
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - "TrainingXPBreakdown"
Cohesion: 0.14
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 106 - "ZoomableDartboard"
Cohesion: 0.29
Nodes (5): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls

### Community 107 - "FriendCopy"
Cohesion: 0.24
Nodes (5): FriendCopy, .subtitle, .prominentInbox, .quietInbox, .rosterSubtitle

### Community 108 - "RecentGamesCard"
Cohesion: 0.15
Nodes (14): MatchHistoryRow, .body, .me, .rivals, .rowStatus, .title, RecentGamesCard, .allRow (+6 more)

### Community 109 - "AvatarPicker"
Cohesion: 0.13
Nodes (14): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+6 more)

### Community 110 - "CommentaryCue"
Cohesion: 0.08
Nodes (27): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+19 more)

### Community 111 - "MatchLiveActivityViews.swift"
Cohesion: 0.07
Nodes (38): DuelBoard, .body, HintRoute, .body, LiveBackground, .body, LiveBadge, .body (+30 more)

### Community 112 - "CameraSession"
Cohesion: 0.06
Nodes (18): VisionMode, calibrate, score, .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer (+10 more)

### Community 114 - "CodingKeys"
Cohesion: 0.11
Nodes (19): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+11 more)

### Community 116 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds (+1 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 119 - "TrainingFeedback"
Cohesion: 0.22
Nodes (9): TrainingFeedback, advance, bust, checkout, halved, hit, life, miss (+1 more)

### Community 120 - "ClipFilter"
Cohesion: 0.29
Nodes (7): ClipFilter, all, .id, missing, ready, .symbol, .title

### Community 122 - "Foundation"
Cohesion: 0.10
Nodes (7): CoreML, CoreVideo, Dartiqo, DartiqoTests, simd, Testing, XCTest

### Community 123 - "InactivityLockTests"
Cohesion: 0.13
Nodes (8): RootView, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, .lockGrace, InactivityLock, InactivityLockTests

### Community 124 - "TrainingCategory"
Cohesion: 0.17
Nodes (12): TrainingCategory, accuracy, adaptive, checkout, daily, doubles, endurance, .id (+4 more)

### Community 125 - "Probe"
Cohesion: 0.12
Nodes (3): LocalServerDiscovery, Probe, Network

### Community 126 - "BotLevel"
Cohesion: 0.14
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "DirectoryPerson"
Cohesion: 0.23
Nodes (7): DirectoryPerson, .fullName, fetchedAvatar(), FriendFindView, .body, .localHits, .ready

### Community 129 - "GameMode"
Cohesion: 0.12
Nodes (15): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+7 more)

### Community 130 - "Double"
Cohesion: 0.13
Nodes (10): .tiltRatio, PlaneFit, BoardLabels, BoardRefiner, Crossing, Result, Run, .mid (+2 more)

### Community 131 - "AppSection"
Cohesion: 0.50
Nodes (4): AppSection, home, play, training

### Community 132 - "ShakeView"
Cohesion: 0.23
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 133 - "FriendLink"
Cohesion: 0.11
Nodes (18): FriendActionButton, .body, FriendDirectory, .ready, FriendInboxView, .body, .loadingRow, FriendPersonRow (+10 more)

### Community 134 - "LaunchView"
Cohesion: 0.10
Nodes (12): .body, LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView (+4 more)

### Community 135 - "HistoryRowPlace"
Cohesion: 0.16
Nodes (6): HistoryCardStyle, HistoryGroupRowStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 136 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 137 - "DartSample"
Cohesion: 0.21
Nodes (3): DartLearning, DartSample, .cameraAccuracy

### Community 138 - "TapOrHoldControl"
Cohesion: 0.12
Nodes (6): TapOrHoldControl, Phase, dragged, held, pressing, TapOrHoldOverlay

### Community 139 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 140 - "SocialProvider"
Cohesion: 0.50
Nodes (4): SocialProvider, apple, google, .title

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.28
Nodes (6): HeatmapView, .body, PlayTimeActivityCalendar, .body, MonthGroup, .visibleHint

### Community 142 - "CodingKeys"
Cohesion: 0.18
Nodes (11): CodingKeys, activeMatchId, career, finance, nextTournament, pendingDecision, player, rankings (+3 more)

### Community 143 - "SeatDraft"
Cohesion: 0.06
Nodes (20): BotChoice, .isCustom, Gaussian, ResolvedBot, .isCustom, ClockStyle, any, .id (+12 more)

### Community 144 - "AverageScope"
Cohesion: 0.09
Nodes (21): AverageScope, .detail, hidden, .id, leg, match, perLeg, .symbol (+13 more)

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
Cohesion: 0.15
Nodes (11): TrainingLaunch, .id, TrainingSuggestion, .id, TrainingSuggestions, TrainingCenterView, .body, .divider (+3 more)

### Community 151 - "SwiftUI"
Cohesion: 0.08
Nodes (19): ActivityKit, AVFoundation, Combine, CoreGraphics, EnvironmentValues, BotThrowModel, Notification.Name, TrainingColors (+11 more)

### Community 152 - "BoardReference"
Cohesion: 0.19
Nodes (6): BoardReference, ModelFixtures, Anchor, .bundle, Sample, Point

### Community 157 - "ScoreEntryError"
Cohesion: 0.12
Nodes (15): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+7 more)

### Community 158 - "VisionNetwork"
Cohesion: 0.17
Nodes (3): VisionNetwork, .isAvailable, Output

### Community 159 - "QuickPlaySheet"
Cohesion: 0.23
Nodes (6): HomeActivityCard, .body, QuickPlayOption, QuickPlaySheet, .body, .options

### Community 160 - "ProfileBadge"
Cohesion: 0.14
Nodes (15): ProfileBadge, .body, .initials, ProfileBadgeRays, .body, .body, ProfileDotTile, ProfileGlassBadge (+7 more)

### Community 161 - "HistoryModeFilter"
Cohesion: 0.11
Nodes (20): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+12 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "FriendPicker.swift"
Cohesion: 0.15
Nodes (7): Contacts, ContactsUI, ContactPicker, Coordinator, Draft, ImportedContact, PhotosUI

### Community 165 - "Sendable"
Cohesion: 0.12
Nodes (9): TipSamples, .count, Found, Kind, added, corrected, Point, Record (+1 more)

### Community 166 - "StreakSheet"
Cohesion: 0.17
Nodes (12): .dateText, .streakToolbarButton, StreakDay, .id, StreakSheet, .body, .days, .hero (+4 more)

### Community 168 - "VoiceScoreListener"
Cohesion: 0.06
Nodes (19): RecorderFinishProxy, VoiceScoreListener, .isListening, Phase, askingPermission, idle, listening, preparing (+11 more)

### Community 169 - "OnlineSession"
Cohesion: 0.09
Nodes (11): .body, Theme, .body, OnlineRoomView, .leaveAction, .leaveTitle, .lobbyChrome, .match (+3 more)

### Community 173 - "Equatable"
Cohesion: 0.08
Nodes (15): APIError, badServer, .errorDescription, network, server, unauthorized, DartiqoAPI, OnlineFailure (+7 more)

### Community 174 - "PairDataset"
Cohesion: 0.14
Nodes (5): PairDataset, targets(), to_tensor(), DetailedPairs, pairs()

### Community 175 - "PlayTime"
Cohesion: 0.12
Nodes (19): MatchPoint, PlayTime, .activeDays, .busiestDay, Components, ContributionCell, .id, ContributionGrid (+11 more)

### Community 176 - "CodingKeys"
Cohesion: 0.12
Nodes (15): CodingKeys, email, id, last, matchCompletion, photo, profileRevision, username (+7 more)

### Community 177 - "Level"
Cohesion: 0.14
Nodes (11): .averageText, .tuning, BotDifficulty, Blend, Level, .horizontalDispersion, .id, .singleSigma (+3 more)

### Community 179 - "FriendRecordView"
Cohesion: 0.11
Nodes (14): FriendBanner, .body, FriendCardModifier, .radius, .notices, FriendRecordView, .body, .name (+6 more)

### Community 180 - "BotPortrait"
Cohesion: 0.13
Nodes (7): .levelScrubber, .readingSummary, BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 181 - ".render"
Cohesion: 0.28
Nodes (3): BoardImage, FrameWarp, Planes

### Community 182 - "SmoothExpand"
Cohesion: 0.16
Nodes (5): ShakeEffect, .animatableData, SmoothExpand, .body, SmoothExpandHeightKey

### Community 183 - "pairs.py"
Cohesion: 0.20
Nodes (6): main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 184 - "CalibrationDemo"
Cohesion: 0.32
Nodes (3): CalibrationDemo, Frame, .isOn

### Community 186 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, doubleIn, format, legsToWin, mode, options, outRule, setsToWin (+1 more)

### Community 187 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 188 - "ButtonStyle"
Cohesion: 0.12
Nodes (9): HomePressStyle, HomeRowPressStyle, TrainingCategory, .tileColors, TrainingDaily, TrainingGameTile, .body, TrainingRowPressStyle (+1 more)

### Community 191 - "ProfileView.swift"
Cohesion: 0.08
Nodes (32): TrainingAchievements, AvatarPressStyle, Milestone, .id, MilestonesView, .body, ProfileCardButtonStyle, ProfileChrome (+24 more)

### Community 192 - "TrainingPlanView"
Cohesion: 0.21
Nodes (9): Charts, TrainingChartsView, .body, .points, TrainingDayPoint, .id, TrainingPlanView, .body (+1 more)

### Community 193 - ".tasks"
Cohesion: 0.21
Nodes (10): DailyChallengeSheet, .body, HomeCell, .body, HomeRing, .body, .dailyToolbarButton, .moreGroup (+2 more)

### Community 194 - "PlayerStatsSheetController"
Cohesion: 0.19
Nodes (4): PlayerStatsSheetController, PlayerStatsSheetLock, PopGestureLock, Controller

### Community 196 - ".match"
Cohesion: 0.20
Nodes (3): RivalKey, .id, HeadToHeadTests

### Community 197 - "BiometryKind"
Cohesion: 0.25
Nodes (8): BiometryKind, .current, deviceCode, faceID, opticID, .symbol, touchID, .unlockTitle

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 201 - "BoardDataset"
Cohesion: 0.22
Nodes (3): BoardDataset, load_rows(), TipDataset

### Community 207 - "MatchScoreBanner"
Cohesion: 0.31
Nodes (5): HistoryTabs, .body, MatchScoreBanner, .body, .tint

### Community 208 - "ProfileFriendsCard"
Cohesion: 0.13
Nodes (10): .yearMonthTotals, FriendFace, .body, .tint, ProfileDotGrid, ProfileDotPulse, .body, ProfileFriendsCard (+2 more)

### Community 209 - "DartVision"
Cohesion: 0.29
Nodes (6): DartVision, Data, Naměřeno (3. 12. 2026, testovací část), Opravy z aplikace, Postup, Proč dvojice snímků

### Community 211 - "Opening"
Cohesion: 0.20
Nodes (10): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+2 more)

### Community 214 - "MapState"
Cohesion: 0.25
Nodes (8): MapState, .color, lost, off, rough, .spoken, starting, tracked

### Community 216 - "H2HOutcome"
Cohesion: 0.29
Nodes (7): H2HOutcome, draw, .id, loss, .short, .title, win

### Community 217 - "Mode"
Cohesion: 0.29
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

### Community 219 - "GameOutcome"
Cohesion: 0.12
Nodes (22): BarItem, .id, BarList, .body, DartChip, .body, .tint, HistoryHeroStyle (+14 more)

### Community 225 - "VisitScore"
Cohesion: 0.27
Nodes (5): Kind, open, visit, VisitScore, .body

### Community 229 - "VoiceScoreListener.swift"
Cohesion: 0.40
Nodes (5): VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable, recordFailed

### Community 234 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

## Knowledge Gaps
- **1115 isolated node(s):** `.bufferAspect`, `.previewAspect`, `.cropsSides`, `searching`, `edge` (+1110 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1602 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **23 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `CameraScoreView`, `AppStore`, `Dart`, `SegmentRoseChart`, `HeadToHeadPregameView`, `SetupView`, `CareerStore`, `GhostOffer`, `Double`, `TrainingRun`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `OnlineHistoryRecord`, `BotPlayingStyle`, `CareerCreateView`, `BoardCalibrationTests`, `VisitLog`, `DartShot`, `CareerOverviewView.swift`, `MatchDetailView`, `HeadToHeadStandingView`, `TrainingDefinition`, `CareerMoneyView`, `BoardCalibrationView`, `CareerMatchResult`, `SetupView.swift`, `Int`, `TrainingHomeView`, `TrainingKind`, `Aim`, `SetupDraft`, `LegCeremonyView`, `.make`, `Visit`, `.award`, `NormPoint`, `TrainingModels.swift`, `RivalRow`, `OnlineMatchLink`, `GameConfig`, `CareerText`, `Checkout`, `Decodable`, `GhostPickerSheet`, `HistoryView`, `BotProfile`, `TrainingGoal`, `MatchUpload`, `DartiqoAccount`, `LiveMatchState`, `CaseIterable`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `Avatar`, `OnlineSession`, `CoinTossView`, `DartTipModel`, `DoubleInsight`, `.data`, `CareerProfileView`, `CommentaryRecordView`, `CelebrationFillGIF`, `CheckoutStats`, `MatchView`, `ClassicTrainingSetupView`, `CommentaryTakeRecorder`, `TrainingSession`, `AppIconPicker`, `LoginView`, `OnlineHomeView`, `Equatable`, `View`, `CareerTournamentDetail`, `VoiceScoreParser`, `.dismiss`, `BullOffView`, `HomeView.swift`, `SettingsView.swift`, `Profile`, `MatchCompletionLedger`, `Avatar`, `MatchLiveActivity`, `.project`, `.body`, `SettingsView`, `MatchLiveActivityWidget.swift`, `MatchTabAccessory`, `PlayerStatsView.swift`, `DateRangeSheet`, `TrainingXPBreakdown`, `FriendCopy`, `RecentGamesCard`, `AvatarPicker`, `CommentaryCue`, `MatchLiveActivityViews.swift`, `OnlineLobbySettings`, `CodingKeys`, `CodingKeys`, `MakersNoteView.swift`, `Kind`, `TrainingFeedback`, `ClipFilter`, `TrainingCategory`, `Probe`, `BotLevel`, `DirectoryPerson`, `CommentaryLibrary`, `GameMode`, `FriendLink`, `ContentState`, `SocialProvider`, `PlayTimeActivityCalendar`, `CodingKeys`, `SeatDraft`, `AverageScope`, `PlayTimeLabel`, `Theme.swift`, `TrainingCenterView`, `BoardReference`, `CommentaryCueTests`, `ScoreEntryError`, `VisionNetwork`, `QuickPlaySheet`, `ProfileBadge`, `HistoryModeFilter`, `StatsPeriod`, `FriendPicker.swift`, `Sendable`, `StreakSheet`, `VoiceScoreListener`, `OnlineSession`, `Equatable`, `PlayTime`, `CodingKeys`, `Level`, `FriendRecordView`, `BotPortrait`, `CodingKeys`, `CheckoutStatsView`, `ProfileView.swift`, `TrainingPlanView`, `.tasks`, `.match`, `BiometryKind`, `MatchScoreBanner`, `ProfileFriendsCard`, `Opening`, `MapState`, `H2HOutcome`, `Mode`, `GameOutcome`, `VoiceScoreListener.swift`, `Kind`?**
  _High betweenness centrality (0.478) - this node is a cross-community bridge._
- **Are the 124 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 124 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.bufferAspect`, `.previewAspect`, `.cropsSides` to the rest of the system?**
  _1115 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `CameraScoreView` be split into smaller, more focused modules?**
  _Cohesion score 0.07782898105478751 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `CameraScoreView`, `AppStore`, `Dart`, `SegmentRoseChart`, `HeadToHeadPregameView`, `GhostOffer`, `TrainingRun`, `BoardPointModel`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `BotPlayingStyle`, `CareerCreateView`, `BoardCalibrationTests`, `DartShot`, `MatchDetailView`, `HeadToHeadStandingView`, `TrainingDefinition`, `CareerMoneyView`, `Foundation`, `BoardCalibrationView`, `CareerMatchResult`, `SetupView.swift`, `Int`, `TrainingKind`, `Aim`, `LegCeremonyView`, `.make`, `Visit`, `.award`, `NormPoint`, `TrainingModels.swift`, `Decodable`, `Pick`, `BotProfile`, `MatchUpload`, `LiveMatchState`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `Avatar`, `CoinTossView`, `DartTipModel`, `DoubleInsight`, `CareerProfileView`, `CommentaryRecordView`, `CheckoutStats`, `MatchView`, `ClassicTrainingSetupView`, `LoginView`, `Equatable`, `View`, `CareerTournamentDetail`, `HomeView.swift`, `SettingsView.swift`, `ScoringSetup`, `MatchCompletionLedger`, `Avatar`, `.project`, `PlayerStatsView.swift`, `FriendCopy`, `CommentaryCue`, `CameraSession`, `BotLevel`, `Double`, `LaunchView`, `DartSample`, `.reading`, `SeatDraft`, `BoardReference`, `.match`, `VisionNetwork`, `Sendable`, `.stride`, `PlayTime`, `Level`, `.render`, `CalibrationDemo`, `ProfileView.swift`, `TrainingPlanView`, `.tasks`, `ProfileFriendsCard`, `GameOutcome`?**
  _High betweenness centrality (0.131) - this node is a cross-community bridge._
- **Are the 24 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 24 INFERRED edges - model-reasoned connections that need verification._
- **Should `AppStore` be split into smaller, more focused modules?**
  _Cohesion score 0.04808080808080808 - nodes in this community are weakly interconnected._