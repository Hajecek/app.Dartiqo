# Graph Report - design-league-search-5e0ce4  (2026-12-08)

## Corpus Check
- 238 files · ~367,258 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 17 file(s) not represented in the graph (top: .plist 6, (none) 2, .mlmodel 2)

## Summary
- 7252 nodes · 22133 edges · 239 communities (211 shown, 28 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 2121 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `742a4aa2`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- BoardCalibration
- String
- AppStore
- Dart
- Path
- Aim
- SetupView
- LiveMatchState
- Painter
- GhostOffer
- CareerTournamentDetail
- TrainingRun
- OutRule
- ManualScorePad
- DartWatch
- TrainingConfig
- TrainingGoal
- BotPlayingStyle
- CareerHomeView
- OnlineSession
- VisitLog
- CareerAPI
- Color
- RankedHomeView
- DartShot
- OnlineHomeView
- BoardCalibrationTests
- CareerMoneyView
- .simulateDart
- Double
- VoiceScoreListener
- SetupView.swift
- CareerStore
- dataset.py
- TrainingHomeView
- TrainingKind
- Theme
- .make
- TrainingPlayView
- .progress
- CareerProfileView
- .award
- ContentState
- CoinTossView
- MatchDetailView
- OnlineMatchLink
- GameConfig
- Sendable
- .route
- OnlineRoomView
- BoardCalibrationView
- TrainingFeedback
- HistoryView
- CommentaryCue
- H2HOutcome
- HeadToHeadStandingView
- LoginView
- BoardFrameAnalyzer
- Match
- IslandRefresh.swift
- BotPickerSheet
- ProfileZoom
- View
- XCTestCase
- BoardGeometry
- View
- CareerMatchResult
- ClassicTrainingSetupView
- CaseIterable
- PushRegistrar
- GhostKind
- CareerTimeTravelView
- TrainingSetupView
- CelebrationFillGIF
- CheckoutStats
- DoubleInsight
- OnlineMatch
- CommentaryTakeRecorder
- train.py
- DartiqoAccount
- PlayTime
- BotChoice
- FriendPicker.swift
- StatsView.swift
- HeadToHeadPregameView
- NormPoint
- TrainingCenterView
- RankedOverallBoardView
- Int
- evaluate.py
- MatchView
- SIMD2
- Profile
- CommentaryRecordView
- ScoringSetup
- RankedLadder
- CareerSkill
- MatchLiveActivity
- FriendLink
- FriendEditView
- .custom
- MatchLiveActivityWidget.swift
- CodingKeys
- .project
- DateRangeSheet
- ScoreEntryError
- RankedRulesSheet
- HeadToHead
- .cardStroke
- AvatarPicker
- .render
- Equatable
- FrameRelay
- Data
- CareerCalendarView
- TapOrHoldControl
- .dismiss
- MakersNoteView.swift
- FriendFindView
- Commentator
- TrainingXPBreakdown
- Opening
- Dartiqo
- ZoomableDartboard
- RankedLeague
- ProfileView.swift
- BotLevel
- OnlineMatch
- CommentaryLibrary
- RankedResultView
- .pixel
- MatchLiveActivityViews.swift
- .make
- BoardReference
- LaunchDust
- LegCeremonyView
- RivalSummary
- PlayTimeActivityCalendar
- .data
- .reading
- CareerNextMatchCard
- CareerDefendingDecodeTests
- CodingKeys
- .tips
- LogoutConfirmation
- Int
- PreviewView
- PlayTimeLabel
- ProfileDotPulse
- VisionNetwork
- RankedSearchView
- CodingKeys
- MatchLiveActivityViews.swift
- RivalKey
- GameOutcome
- RecentGamesCard
- TrainingDefinition
- CommentaryCueTests
- CodingKeys
- AppIconPicker
- InactivityLockTests
- .clockTracking
- .tapHaptic
- StatsPeriod
- .caption
- PreviewSupport
- ShakeView
- TouchDownControl
- DartTipTests
- HeadToHeadProfileEntry
- Avatar
- QuickPlaySheet
- CareerCreateView
- MatchScoreBanner
- PairDataset
- DuelRow
- SeededRandom
- LiveBoard
- MatchLiveActivityWidget
- HistoryResultFilter
- CareerTimeBar
- SettingsView.swift
- OnlineJoinView
- pairs.py
- .initials
- CheckoutStatsView
- Color
- Level
- GameOutcome
- Kind
- SwiftUI
- Identifiable
- CareerBracketCanvas
- HistoryModeFilter
- TakeWaveform
- .isBust
- CareerLiveSimView
- ScoringSurface
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- .apply
- BoardDataset
- SeatDraft
- SkillRadar
- .rankedRequest
- HomeCareerCard
- PlayTime
- .hideKeyboard
- ClipFilter
- CalibrationDemo
- RootView
- Theme.swift
- PopGestureLock
- DartVision
- ViewModifier
- Tab
- Probe
- README.md
- ProfileFriendsCard
- ProfilePhotoUpdate
- Kind
- PlayerStatsSheetController
- Field
- MatchDetailPage
- .fromDarts
- BotStatistics
- AverageScope
- board.py
- CodePasteControl
- .chart
- MatchScoreboard
- HomeView.swift
- MatchClock
- OnlineRules
- AppStore.swift
- Theme
- SkillChart
- .playedMatch

## God Nodes (most connected - your core abstractions)
1. `AppStore` - 308 edges
2. `Dart` - 305 edges
3. `MatchView` - 244 edges
4. `SetupView` - 165 edges
5. `Theme` - 98 edges
6. `RankedSearchView` - 82 edges
7. `OutRule` - 80 edges
8. `StoredData` - 79 edges
9. `GameConfig` - 79 edges
10. `SetupDraft` - 72 edges

## Surprising Connections (you probably didn't know these)
- `Opravy z aplikace` --references--> `TipSamples`  [INFERRED]
  Tools/DartVision/README.md → Dartiqo/Core/Board/DartShot.swift
- `Postup` --references--> `BoardPointTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/BoardPointTests.swift
- `Postup` --references--> `DartTipTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/DartTipTests.swift
- `.signedOut` --calls--> `OnlineHeader`  [INFERRED]
  Dartiqo/Features/Ranked/RankedHomeView.swift → Dartiqo/Features/Online/OnlineDesign.swift
- `.shown` --references--> `RankedBoardPlayer`  [INFERRED]
  Dartiqo/Features/Ranked/RankedLeagueBoardView.swift → Dartiqo/Data/Online/RankedModels.swift

## Import Cycles
- None detected.

## Communities (239 total, 28 thin omitted)

### Community 0 - "BoardCalibration"
Cohesion: 0.08
Nodes (32): BoardCalibration, .cameraSpace, .isCalibrated, .isCameraMapped, .tiltRatio, BoardFitCanvas, CameraHit, .needsCheck (+24 more)

### Community 1 - "String"
Cohesion: 0.06
Nodes (25): .defenses, CareerText, .defenses, CareerDefending, .net, CareerDefense, .id, Ranking (+17 more)

### Community 2 - "AppStore"
Cohesion: 0.04
Nodes (41): DartiqoApp, AppStore, .activeMatch, .activeTrainingSession, .average, .boardCalibration, .boardMapper, .commentator (+33 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (10): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .targets, .usingCustomLimit (+2 more)

### Community 4 - "Path"
Cohesion: 0.06
Nodes (28): triples, singles, Path, .body, BoardFace, BoardInteractionModifier, TouchDartboard, .body (+20 more)

### Community 5 - "Aim"
Cohesion: 0.08
Nodes (26): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+18 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (52): GameMode, .tileColors, ModeInfoSheet, .beats, .body, .rules, SetupStep, game (+44 more)

### Community 7 - "LiveMatchState"
Cohesion: 0.10
Nodes (16): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, Array, MatchUpload, Bot (+8 more)

### Community 9 - "GhostOffer"
Cohesion: 0.09
Nodes (17): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+9 more)

### Community 10 - "CareerTournamentDetail"
Cohesion: 0.08
Nodes (20): CareerTournamentDetail, Reference, Tournament, CareerAvatar, .body, .hue, .initials, Array (+12 more)

### Community 11 - "TrainingRun"
Cohesion: 0.26
Nodes (5): TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult

### Community 12 - "OutRule"
Cohesion: 0.18
Nodes (3): BotCheckoutEngine, BotProfile, BotTargetSelector

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (40): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .presets (+32 more)

### Community 14 - "DartWatch"
Cohesion: 0.07
Nodes (18): Sampler, DartBlobs, Scan, Tip, DartWatch, Absorb, dart, fresh (+10 more)

### Community 15 - "TrainingConfig"
Cohesion: 0.12
Nodes (6): TrainingEngine, TrainingConfig, TrainingSession, trainingTitle(), DoubleTrainingTests, TrainingEngineTests

### Community 16 - "TrainingGoal"
Cohesion: 0.09
Nodes (15): TrainingCoach, TrainingPlans, TrainingGoal, average, checkouts, complete, consistency, doubles (+7 more)

### Community 17 - "BotPlayingStyle"
Cohesion: 0.06
Nodes (19): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+11 more)

### Community 18 - "CareerHomeView"
Cohesion: 0.18
Nodes (7): CareerHomeView, .body, .content, .header, .newCareerCard, CareerRowPressStyle, CareerTilePressStyle

### Community 19 - "OnlineSession"
Cohesion: 0.14
Nodes (7): OnlineLobbySettings, .invitesSection, OnlineSession, .api, OnlineLiveMatch, .body, .body

### Community 20 - "VisitLog"
Cohesion: 0.07
Nodes (31): .shown, czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine (+23 more)

### Community 21 - "CareerAPI"
Cohesion: 0.06
Nodes (58): CareerAPI, AbilityPreview, AchievementsResponse, ArticleResponse, AutoplayResponse, Result, Empty, Failure (+50 more)

### Community 22 - "Color"
Cohesion: 0.04
Nodes (64): .months, CareerDateBadge, .body, CareerDateSheet, .body, CareerDecisionCard, .body, CareerDefenseChips (+56 more)

### Community 23 - "RankedHomeView"
Cohesion: 0.07
Nodes (25): RankedHistoryEntry, .change, RankedLeagueInfo, .id, .league, RankedOverview, RankedQueueResult, RankedSeason (+17 more)

### Community 24 - "DartShot"
Cohesion: 0.10
Nodes (15): DartShot, DartFusion, DartFixChips, .body, DartPhotoPicker, .body, .pinch, DartPhotoSheet (+7 more)

### Community 25 - "OnlineHomeView"
Cohesion: 0.15
Nodes (9): OnlineLobby, OnlineHomeView, .body, .mine, OnlineRoute, create, edit, join (+1 more)

### Community 26 - "BoardCalibrationTests"
Cohesion: 0.08
Nodes (10): BoardMapper, .isReady, BoardVision, DartLearning, DartSample, .cameraAccuracy, .verifySections, BoardCalibrationTests (+2 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (29): CareerFinance, PrizeMoney, CareerMoneyView, .body, Flow, .id, Point, .id (+21 more)

### Community 28 - ".simulateDart"
Cohesion: 0.14
Nodes (5): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartThrowSimulator

### Community 29 - "Double"
Cohesion: 0.09
Nodes (13): Double, Homography, LinearSolve, PlaneFit, BoardLabels, BoardRefiner, Crossing, Result (+5 more)

### Community 30 - "VoiceScoreListener"
Cohesion: 0.05
Nodes (16): RecorderFinishProxy, VoiceScoreListener, .isListening, Phase, askingPermission, idle, listening, preparing (+8 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.06
Nodes (36): ClosedRange, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData, Pin, ChoiceCard (+28 more)

### Community 32 - "CareerStore"
Cohesion: 0.04
Nodes (61): CareerNewsArticle, .summary, CareerNewsItem, CareerPlayersPage, ArenaScene, .body, .palette, .symbol (+53 more)

### Community 33 - "dataset.py"
Cohesion: 0.11
Nodes (17): background(), board_from_image(), dart_mask(), directional_blur(), disc(), photometric(), photometric_pair(), recolour() (+9 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.07
Nodes (32): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingHomeView (+24 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (51): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+43 more)

### Community 36 - "Theme"
Cohesion: 0.16
Nodes (11): ResolvedBot, .isCustom, SetupDraft, .includesMe, .canContinue, .coinTossPlayers, .ghostOffer, .handicapOverview (+3 more)

### Community 37 - ".make"
Cohesion: 0.20
Nodes (6): MatchPoint, Day, .id, SoloSegment, .playTime, .stats

### Community 38 - "TrainingPlayView"
Cohesion: 0.07
Nodes (23): TrainingAction, dart, ready, TrainingPlayView, .body, .bottomBar, .cameraReady, .canEditThrownDarts (+15 more)

### Community 39 - ".progress"
Cohesion: 0.19
Nodes (6): PlayerLevel, .growthLabel, TrainingAchievements, .level, .levelProgress, PlayerLevelTests

### Community 40 - "CareerProfileView"
Cohesion: 0.20
Nodes (7): CareerProfileView, .body, .panelDivider, HomeDots, .body, HeadToHeadListView, .body

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "ContentState"
Cohesion: 0.15
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 43 - "CoinTossView"
Cohesion: 0.11
Nodes (20): .currentPlayer, Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront() (+12 more)

### Community 44 - "MatchDetailView"
Cohesion: 0.13
Nodes (13): PrimaryButton, czech(), czechCount(), MatchDetailView, .body, .infoCard, .legList, .legs (+5 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.09
Nodes (12): .activeMatch, .botIsThrowing, .holdingBotVisit, .screen, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer (+4 more)

### Community 46 - "GameConfig"
Cohesion: 0.05
Nodes (44): .inputDescription, GameConfig, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs (+36 more)

### Community 47 - "Sendable"
Cohesion: 0.12
Nodes (9): TipSamples, .count, Found, Kind, added, corrected, Point, Record (+1 more)

### Community 48 - ".route"
Cohesion: 0.10
Nodes (19): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+11 more)

### Community 49 - "OnlineRoomView"
Cohesion: 0.06
Nodes (34): LobbyPanel, OnlineCapsuleButton, .body, OnlineCompletion, OnlineHeader, .body, OnlineNotice, .body (+26 more)

### Community 50 - "BoardCalibrationView"
Cohesion: 0.05
Nodes (33): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+25 more)

### Community 51 - "TrainingFeedback"
Cohesion: 0.22
Nodes (9): TrainingFeedback, advance, bust, checkout, halved, hit, life, miss (+1 more)

### Community 52 - "HistoryView"
Cohesion: 0.11
Nodes (17): HistoryMonth, HistoryPressStyle, HistoryView, .archiveEmpty, .deleteAlertMessage, .deleteAlertTitle, .deleteConfirmTitle, .deleteDialog (+9 more)

### Community 53 - "CommentaryCue"
Cohesion: 0.07
Nodes (28): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+20 more)

### Community 54 - "H2HOutcome"
Cohesion: 0.17
Nodes (10): H2HOutcome, draw, .id, loss, .short, .title, win, h2hOutcomeColor() (+2 more)

### Community 55 - "HeadToHeadStandingView"
Cohesion: 0.09
Nodes (30): h2hCount(), H2HFace, H2HPanelLabel, .body, H2HPanelMeter, .body, H2HStandingBadge, .body (+22 more)

### Community 56 - "LoginView"
Cohesion: 0.08
Nodes (22): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+14 more)

### Community 57 - "BoardFrameAnalyzer"
Cohesion: 0.07
Nodes (20): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardDetection, .score (+12 more)

### Community 58 - "Match"
Cohesion: 0.09
Nodes (7): VoiceScoreMode, darts, .id, .title, total, TurnSnapshot, .dartTitle

### Community 59 - "IslandRefresh.swift"
Cohesion: 0.13
Nodes (14): EnvironmentValues, IslandBlob, .animatableData, .body, IslandDrop, IslandPull, IslandPullRefresh, .body (+6 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.11
Nodes (17): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+9 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.11
Nodes (16): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+8 more)

### Community 62 - "View"
Cohesion: 0.06
Nodes (33): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, HeroCardBackground, .body (+25 more)

### Community 64 - "BoardGeometry"
Cohesion: 0.10
Nodes (6): DartboardGeometry, BoardGeometry, BoardGeometry, Match, .currentDarts, .liveProjection

### Community 65 - "View"
Cohesion: 0.16
Nodes (18): CompareRow, .id, .leader, .split, CompareTable, .body, DuelCard, .body (+10 more)

### Community 66 - "CareerMatchResult"
Cohesion: 0.07
Nodes (21): sets, ForecastResponse, CareerForecast, CareerMatchView, .body, CareerMatchResult, .background, .body (+13 more)

### Community 67 - "ClassicTrainingSetupView"
Cohesion: 0.12
Nodes (20): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, Setting, accuracy, checkoutHint (+12 more)

### Community 68 - "CaseIterable"
Cohesion: 0.10
Nodes (19): EntryStyle, darts, .id, .title, total, Kind, consistency, deciding (+11 more)

### Community 70 - "GhostKind"
Cohesion: 0.05
Nodes (39): GhostCategory, day, form, .id, match, record, smart, .title (+31 more)

### Community 71 - "CareerTimeTravelView"
Cohesion: 0.07
Nodes (24): AnyTransition, .tearOff, CalendarSheet, .body, CareerTimeTravelView, .body, .calendar, .days (+16 more)

### Community 72 - "TrainingSetupView"
Cohesion: 0.19
Nodes (7): .playConfig, .scorePadNumbers, TrainingSetupView, .config, .cricketDefaults, .ghost, .options

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.07
Nodes (25): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+17 more)

### Community 75 - "DoubleInsight"
Cohesion: 0.07
Nodes (25): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+17 more)

### Community 76 - "OnlineMatch"
Cohesion: 0.16
Nodes (12): Dart, OnlineBoard, .thrownDarts, OnlineMatch, .isHost, .isLive, .isOpen, .isPublic (+4 more)

### Community 78 - "train.py"
Cohesion: 0.10
Nodes (9): main(), Block, conv(), decode(), Deployed, DeployedPair, focal_loss(), PointNet (+1 more)

### Community 79 - "DartiqoAccount"
Cohesion: 0.08
Nodes (9): .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, TokenStore, MatchSync (+1 more)

### Community 80 - "PlayTime"
Cohesion: 0.18
Nodes (13): .monthBars, PlayTimeCard, .body, PlayTimeDetailView, .body, .kindBreakdown, .longestList, .weekdayBreakdown (+5 more)

### Community 81 - "BotChoice"
Cohesion: 0.13
Nodes (7): BotChoice, .isCustom, Gaussian, BotPickerTarget, FriendPickerTarget, .openSeatTile, .rosterStep

### Community 82 - "FriendPicker.swift"
Cohesion: 0.19
Nodes (4): ContactPicker, Coordinator, Draft, ImportedContact

### Community 83 - "StatsView.swift"
Cohesion: 0.09
Nodes (29): BoardLens, fields, .id, impacts, .symbol, .title, BoardLensPicker, .body (+21 more)

### Community 84 - "HeadToHeadPregameView"
Cohesion: 0.11
Nodes (16): .yearMonthTotals, HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration (+8 more)

### Community 85 - "NormPoint"
Cohesion: 0.07
Nodes (18): BoardAnchors, .outers, .anchors, .draft, .quality, BoardRings, CalibrationPoints, CalibrationQuality (+10 more)

### Community 86 - "TrainingCenterView"
Cohesion: 0.08
Nodes (14): BlockLabelStyle, AnyPrimitiveButtonStyle, HomeRowPressStyle, OnlineToastLabel, .body, TrainingCenterView, .divider, .header (+6 more)

### Community 87 - "RankedOverallBoardView"
Cohesion: 0.17
Nodes (12): RankedOverallPage, RankedOverallPlayer, .league, .title, RankedOverallBoardView, .body, .currentTier, .filled (+4 more)

### Community 88 - "Int"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "evaluate.py"
Cohesion: 0.13
Nodes (13): score(), boards(), main(), outcomes(), pair_line(), pair_outcomes(), phantom(), evaluate_board() (+5 more)

### Community 90 - "MatchView"
Cohesion: 0.06
Nodes (27): MatchColors, MatchView, .appIsActive, .botTaskKey, .ceremonyChromeGap, .clockRuns, .correctionCover, .correctionPresented (+19 more)

### Community 91 - "SIMD2"
Cohesion: 0.15
Nodes (6): BoardGrid, DartAxis, Pose, .label, .body, CameraFeed

### Community 93 - "CommentaryRecordView"
Cohesion: 0.13
Nodes (14): CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micButton, .micCaption, .owner (+6 more)

### Community 95 - "RankedLadder"
Cohesion: 0.14
Nodes (11): RankedRank, RankedLadder, .body, .chart, .currentStep, .detail, .journey, .journeyDone (+3 more)

### Community 96 - "CareerSkill"
Cohesion: 0.14
Nodes (22): CareerMatchSample, .checkoutPct, CareerSkill, .id, CareerSkillDetailSheet, .body, .current, CareerSkillPage (+14 more)

### Community 98 - "FriendLink"
Cohesion: 0.05
Nodes (44): FriendBook, FriendLink, EmptyCard, .body, Eyebrow, .body, FriendActionButton, .body (+36 more)

### Community 99 - "FriendEditView"
Cohesion: 0.11
Nodes (14): Contacts, ContactsUI, .actions, FriendCreateView, .body, .canSave, Field, email (+6 more)

### Community 100 - ".custom"
Cohesion: 0.19
Nodes (4): BotDifficulty, Blend, BotThrowModel, .shownLevel

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.14
Nodes (18): ActivityKit, PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing (+10 more)

### Community 102 - "CodingKeys"
Cohesion: 0.12
Nodes (16): CodingKeys, email, id, last, matchCompletion, photo, profileRevision, username (+8 more)

### Community 103 - ".project"
Cohesion: 0.14
Nodes (5): BoardPointModel, Found, .isAvailable, heat, BoardPointTests

### Community 104 - "DateRangeSheet"
Cohesion: 0.14
Nodes (10): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+2 more)

### Community 105 - "ScoreEntryError"
Cohesion: 0.10
Nodes (20): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+12 more)

### Community 106 - "RankedRulesSheet"
Cohesion: 0.07
Nodes (28): RankedBonusRules, RankedPoints, RankedRules, RankedRulesSheet, .body, .bonus180, .bonusCheckout, .bonusControls (+20 more)

### Community 107 - "HeadToHead"
Cohesion: 0.14
Nodes (14): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+6 more)

### Community 108 - ".cardStroke"
Cohesion: 0.18
Nodes (5): BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 109 - "AvatarPicker"
Cohesion: 0.14
Nodes (14): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+6 more)

### Community 110 - ".render"
Cohesion: 0.28
Nodes (3): BoardImage, FrameWarp, Planes

### Community 111 - "Equatable"
Cohesion: 0.06
Nodes (42): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+34 more)

### Community 112 - "FrameRelay"
Cohesion: 0.09
Nodes (8): VisionMode, calibrate, score, .cameraLayer, CameraSession, .maxZoom, FrameRelay, SnapshotBox

### Community 113 - "Data"
Cohesion: 0.18
Nodes (8): RankedAvatar, .body, .image, .initials, RankedPhotoCache, HeadToHeadDetailView, .body, .series

### Community 114 - "CareerCalendarView"
Cohesion: 0.13
Nodes (16): CalendarResponse, CareerCalendarItem, .isMine, .month, CareerCalendarView, .body, .emptyText, .emptyTitle (+8 more)

### Community 115 - "TapOrHoldControl"
Cohesion: 0.19
Nodes (5): TapOrHoldControl, Phase, dragged, held, pressing

### Community 116 - ".dismiss"
Cohesion: 0.35
Nodes (5): .asPicked, FriendPickerSheet, .body, .full, PickedFriend

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "FriendFindView"
Cohesion: 0.22
Nodes (7): DirectoryPerson, .fullName, fetchedAvatar(), FriendFindView, .body, .localHits, .ready

### Community 119 - "Commentator"
Cohesion: 0.11
Nodes (17): Commentator, custom, .id, system, .title, .body, CommentaryCopy, CommentaryStudioLink (+9 more)

### Community 120 - "TrainingXPBreakdown"
Cohesion: 0.15
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 121 - "Opening"
Cohesion: 0.08
Nodes (22): .modeBar, Opening, bull, .id, pick, random, OpeningInfoSheet, .body (+14 more)

### Community 122 - "Dartiqo"
Cohesion: 0.13
Nodes (6): CoreGraphics, CoreVideo, Dartiqo, ImageIO, simd, XCTest

### Community 123 - "ZoomableDartboard"
Cohesion: 0.29
Nodes (5): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls

### Community 124 - "RankedLeague"
Cohesion: 0.04
Nodes (65): RankedChange, .after, .afterTitle, .before, .beforeTitle, .changedLeague, RankedEvent, promoted (+57 more)

### Community 125 - "ProfileView.swift"
Cohesion: 0.15
Nodes (19): Milestone, .id, MilestonesView, .body, ProfileBadge, .body, ProfileBadgeRays, .body (+11 more)

### Community 126 - "BotLevel"
Cohesion: 0.14
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "OnlineMatch"
Cohesion: 0.09
Nodes (13): APIError, badServer, .errorDescription, network, server, unauthorized, DartiqoAPI, SocialProvider (+5 more)

### Community 129 - "RankedResultView"
Cohesion: 0.08
Nodes (24): RankedBonus, Kind, checkout, oneEighty, .percentText, .shortTitle, .symbol, .title (+16 more)

### Community 131 - "MatchLiveActivityViews.swift"
Cohesion: 0.27
Nodes (8): HintRoute, .body, LivePalette, MatchFooter, .body, MatchStatus, VisitDarts, .body

### Community 132 - ".make"
Cohesion: 0.23
Nodes (7): ProfileHero, .memberSince, ProfileHeroBackground, .body, .glow, ProfileView, .body

### Community 134 - "LaunchDust"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "LegCeremonyView"
Cohesion: 0.07
Nodes (32): BoardDetailSelection, .id, CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background (+24 more)

### Community 136 - "RivalSummary"
Cohesion: 0.29
Nodes (5): ProfileHeadToHeadCard, .body, .total, ProfilePhoto, RivalSummary

### Community 137 - "PlayTimeActivityCalendar"
Cohesion: 0.25
Nodes (6): HeatmapView, .body, PlayTimeActivityCalendar, .body, MonthGroup, .visibleHint

### Community 139 - ".reading"
Cohesion: 0.27
Nodes (5): AdaptiveBotEngine, LegSample, AdaptiveReading, .readingSummary, .adaptiveReading

### Community 140 - "CareerNextMatchCard"
Cohesion: 0.14
Nodes (13): CareerNextMatchCard, .body, .format, .header, .versus, .when, CareerText, CareerUpNextCard (+5 more)

### Community 141 - "CareerDefendingDecodeTests"
Cohesion: 0.20
Nodes (3): CareerDefendingDecodeTests, DartiqoTests, Testing

### Community 142 - "CodingKeys"
Cohesion: 0.11
Nodes (19): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+11 more)

### Community 143 - ".tips"
Cohesion: 0.26
Nodes (3): ModelFixtures, Anchor, .bundle

### Community 144 - "LogoutConfirmation"
Cohesion: 0.25
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 145 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 146 - "PreviewView"
Cohesion: 0.14
Nodes (6): CameraPreview, PreviewView, .layerClass, .videoPreviewLayer, .actionGrid, TapOrHoldOverlay

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "ProfileDotPulse"
Cohesion: 0.11
Nodes (14): FriendFace, .body, .tint, ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile (+6 more)

### Community 149 - "VisionNetwork"
Cohesion: 0.20
Nodes (3): VisionNetwork, .isAvailable, Output

### Community 150 - "RankedSearchView"
Cohesion: 0.04
Nodes (50): RankedVersus, Form, Mutual, .style, RankedLeagueStyle, .gradient, .body, RankedSearchFeedback (+42 more)

### Community 151 - "CodingKeys"
Cohesion: 0.17
Nodes (12): CodingKeys, activeMatchId, career, defenceOutlook, finance, nextTournament, pendingDecision, player (+4 more)

### Community 152 - "MatchLiveActivityViews.swift"
Cohesion: 0.17
Nodes (14): LiveBackground, .body, LiveBadge, .body, .style, MatchLockScreenView, .body, .content (+6 more)

### Community 153 - "RivalKey"
Cohesion: 0.19
Nodes (4): RivalKey, .id, .rivals, HeadToHeadTests

### Community 154 - "GameOutcome"
Cohesion: 0.09
Nodes (24): .score, GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill (+16 more)

### Community 155 - "RecentGamesCard"
Cohesion: 0.13
Nodes (15): HistoryDeleteTarget, .id, match, training, .detailHero, outcome(), RecentGamesCard, .allRow (+7 more)

### Community 156 - "TrainingDefinition"
Cohesion: 0.06
Nodes (37): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, AimTally, .id (+29 more)

### Community 158 - "CodingKeys"
Cohesion: 0.20
Nodes (10): CodingKeys, doubleIn, format, handicaps, legsToWin, mode, options, outRule (+2 more)

### Community 159 - "AppIconPicker"
Cohesion: 0.16
Nodes (14): AppIconPicker, .body, .dots, .icons, .selected, DartiqoIcon, .current, .preview (+6 more)

### Community 160 - "InactivityLockTests"
Cohesion: 0.21
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 162 - ".tapHaptic"
Cohesion: 0.07
Nodes (7): .body, Transaction, .id, .dartEditCover, .matchPrompts, .visitLogSheet, .profile

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - ".caption"
Cohesion: 0.06
Nodes (30): MatchTabAccessory, .accessibilityLabel, .body, .detail, .expanded, .inline, .liveScore, .matchup (+22 more)

### Community 165 - "PreviewSupport"
Cohesion: 0.24
Nodes (5): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch

### Community 166 - "ShakeView"
Cohesion: 0.25
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 168 - "DartTipTests"
Cohesion: 0.16
Nodes (9): Pick, .sure, Source, model, shape, TipCandidate, .stride, DartTipTests (+1 more)

### Community 169 - "HeadToHeadProfileEntry"
Cohesion: 0.22
Nodes (9): h2hStandingTint(), .tint, HeadToHeadProfileEntry, .accessibilityLabel, .body, .rivals, .standingTint, .totalLosses (+1 more)

### Community 170 - "Avatar"
Cohesion: 0.17
Nodes (12): Avatar, .body, .header, .body, DartChip, .body, .tint, .standingsCard (+4 more)

### Community 171 - "QuickPlaySheet"
Cohesion: 0.33
Nodes (4): QuickPlayOption, QuickPlaySheet, .body, .options

### Community 172 - "CareerCreateView"
Cohesion: 0.24
Nodes (4): CareerCreateView, .body, .rangeChooser, .statsSource

### Community 173 - "MatchScoreBanner"
Cohesion: 0.29
Nodes (5): HistoryTabs, .body, MatchScoreBanner, .body, .tint

### Community 174 - "PairDataset"
Cohesion: 0.11
Nodes (8): apply(), dart_style(), PairDataset, pose(), read_image(), DetailedPairs, pairs(), random_pose()

### Community 175 - "DuelRow"
Cohesion: 0.33
Nodes (4): DuelRow, .id, .leader, .split

### Community 177 - "LiveBoard"
Cohesion: 0.13
Nodes (12): CareerLiveSimView, .api, .content, .footer, .logSheet, LogVisit, .logVisits, .progressDivider (+4 more)

### Community 178 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 179 - "HistoryResultFilter"
Cohesion: 0.14
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 180 - "CareerTimeBar"
Cohesion: 0.23
Nodes (7): CareerTimeBar, .action, .bar, .body, .dateText, .icon, .status

### Community 181 - "SettingsView.swift"
Cohesion: 0.04
Nodes (62): CalibrationPage, .body, .calibration, .mapped, .statusCard, CalibrationSettingsSection, .body, CommentatorPage (+54 more)

### Community 182 - "OnlineJoinView"
Cohesion: 0.27
Nodes (4): OnlineJoinView, .codeField, .complete, .progress

### Community 183 - "pairs.py"
Cohesion: 0.19
Nodes (7): os, main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 184 - ".initials"
Cohesion: 0.18
Nodes (9): AvatarPressStyle, .initials, ProfileGlassBadge, .body, .body, ProfileRowButtonStyle, ProfileZoomSourceBadge, .body (+1 more)

### Community 185 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 186 - "Color"
Cohesion: 0.14
Nodes (13): .stage, LivePop, .color, MapState, .color, lost, off, rough (+5 more)

### Community 187 - "Level"
Cohesion: 0.22
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 188 - "GameOutcome"
Cohesion: 0.22
Nodes (9): BarItem, .id, BarList, .body, HistoryHeroStyle, scoreBandColor(), VisitRowView, .scoreColor (+1 more)

### Community 189 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 190 - "SwiftUI"
Cohesion: 0.10
Nodes (14): AVFoundation, Combine, CoreML, Notification.Name, TrainingColors, .resultXPBanner, FirebaseCore, FirebaseMessaging (+6 more)

### Community 191 - "Identifiable"
Cohesion: 0.06
Nodes (47): CareerAchievement, .id, Equipment, .id, Sponsor, CareerHistory, Result, .id (+39 more)

### Community 192 - "CareerBracketCanvas"
Cohesion: 0.09
Nodes (23): Array, BracketCard, .body, BracketConnectors, .animatableData, BracketMetrics, .unit, BracketPlacement (+15 more)

### Community 193 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 194 - "TakeWaveform"
Cohesion: 0.32
Nodes (4): samples, .stageCard, TakeWaveform, .body

### Community 197 - "ScoringSurface"
Cohesion: 0.22
Nodes (9): ScoringSurface, board, camera, grid, .icon, .id, .title, total (+1 more)

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 200 - ".apply"
Cohesion: 0.40
Nodes (5): Event, bust, dart, leg, visit

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 202 - "SeatDraft"
Cohesion: 0.18
Nodes (4): GamePreset, Match, SeatDraft, .ghostSeat

### Community 205 - "HomeCareerCard"
Cohesion: 0.36
Nodes (3): HomeCareerCard, .body, HomeCareerPressStyle

### Community 206 - "PlayTime"
Cohesion: 0.22
Nodes (12): PlayTime, .activeDays, .busiestDay, Components, ContributionCell, .id, ContributionGrid, ContributionWeek (+4 more)

### Community 208 - ".hideKeyboard"
Cohesion: 0.33
Nodes (4): RuleRowLayout, .body, .handicapCardSection, .scoreOnlyCard

### Community 209 - "ClipFilter"
Cohesion: 0.29
Nodes (7): ClipFilter, all, .id, missing, ready, .symbol, .title

### Community 210 - "CalibrationDemo"
Cohesion: 0.32
Nodes (3): CalibrationDemo, Frame, .isOn

### Community 211 - "RootView"
Cohesion: 0.09
Nodes (14): EnvironmentValues, MainTabView, RootView, .content, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate (+6 more)

### Community 212 - "Theme.swift"
Cohesion: 0.32
Nodes (5): DartboardArt, .body, StatTile, .body, View

### Community 214 - "DartVision"
Cohesion: 0.29
Nodes (6): DartVision, Data, Naměřeno (3. 12. 2026, testovací část), Opravy z aplikace, Postup, Proč dvojice snímků

### Community 215 - "ViewModifier"
Cohesion: 0.10
Nodes (8): Surface, ResultDetailCard, HistoryCardStyle, HistoryGroupRowStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 216 - "Tab"
Cohesion: 0.33
Nodes (6): Tab, calendar, money, overview, player, rankings

### Community 217 - "Probe"
Cohesion: 0.10
Nodes (3): ServerConfig, LocalServerDiscovery, Probe

### Community 219 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 220 - "ProfilePhotoUpdate"
Cohesion: 0.50
Nodes (4): ProfilePhotoUpdate, clear, dataURL, unchanged

### Community 221 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

### Community 223 - "Field"
Cohesion: 0.50
Nodes (4): Field, email, name, username

### Community 224 - "MatchDetailPage"
Cohesion: 0.10
Nodes (18): HistoryOrder, .id, newest, oldest, .symbol, .title, HistoryStatCell, .body (+10 more)

### Community 228 - "AverageScope"
Cohesion: 0.09
Nodes (21): AverageScope, .detail, hidden, .id, leg, match, perLeg, .symbol (+13 more)

### Community 231 - "CodePasteControl"
Cohesion: 0.22
Nodes (3): CodePasteControl, PasteTarget, .joinBar

### Community 232 - ".chart"
Cohesion: 0.36
Nodes (6): Charts, TrainingChartsView, .body, .points, TrainingDayPoint, .id

### Community 233 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

### Community 235 - "HomeView.swift"
Cohesion: 0.04
Nodes (57): AnimatedLogo, .body, CountingNumber, .animatableData, .body, DailyChallengeSheet, .body, FeaturePreview (+49 more)

### Community 241 - "OnlineRules"
Cohesion: 0.09
Nodes (22): ClockStyle, any, doubles, .id, .title, .summary, OnlineInvite, .rules (+14 more)

### Community 242 - "AppStore.swift"
Cohesion: 0.11
Nodes (17): .body, AppSection, home, play, training, BiometryKind, .current, deviceCode (+9 more)

### Community 244 - "Theme"
Cohesion: 0.07
Nodes (26): Theme, DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick (+18 more)

### Community 246 - "SkillChart"
Cohesion: 0.53
Nodes (5): SkillChart, .body, .low, Point, .top

## Knowledge Gaps
- **1313 isolated node(s):** `.initials`, `search`, `room`, `league`, `overall` (+1308 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1802 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **28 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `BoardCalibration`, `AppStore`, `Dart`, `Path`, `Aim`, `SetupView`, `LiveMatchState`, `GhostOffer`, `CareerTournamentDetail`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingConfig`, `TrainingGoal`, `BotPlayingStyle`, `CareerHomeView`, `OnlineSession`, `VisitLog`, `CareerAPI`, `Color`, `RankedHomeView`, `DartShot`, `OnlineHomeView`, `BoardCalibrationTests`, `CareerMoneyView`, `VoiceScoreListener`, `SetupView.swift`, `CareerStore`, `TrainingHomeView`, `TrainingKind`, `Theme`, `.make`, `TrainingPlayView`, `.progress`, `CareerProfileView`, `.award`, `ContentState`, `CoinTossView`, `MatchDetailView`, `OnlineMatchLink`, `GameConfig`, `Sendable`, `.route`, `OnlineRoomView`, `BoardCalibrationView`, `TrainingFeedback`, `HistoryView`, `CommentaryCue`, `H2HOutcome`, `HeadToHeadStandingView`, `LoginView`, `Match`, `BotPickerSheet`, `View`, `View`, `CareerMatchResult`, `ClassicTrainingSetupView`, `CaseIterable`, `PushRegistrar`, `GhostKind`, `CareerTimeTravelView`, `TrainingSetupView`, `CelebrationFillGIF`, `CheckoutStats`, `DoubleInsight`, `OnlineMatch`, `CommentaryTakeRecorder`, `DartiqoAccount`, `PlayTime`, `BotChoice`, `FriendPicker.swift`, `StatsView.swift`, `HeadToHeadPregameView`, `NormPoint`, `TrainingCenterView`, `RankedOverallBoardView`, `Int`, `MatchView`, `Profile`, `CommentaryRecordView`, `RankedLadder`, `CareerSkill`, `MatchLiveActivity`, `FriendLink`, `.custom`, `MatchLiveActivityWidget.swift`, `CodingKeys`, `.project`, `DateRangeSheet`, `ScoreEntryError`, `RankedRulesSheet`, `HeadToHead`, `AvatarPicker`, `Equatable`, `Data`, `CareerCalendarView`, `.dismiss`, `MakersNoteView.swift`, `FriendFindView`, `Commentator`, `TrainingXPBreakdown`, `Opening`, `RankedLeague`, `ProfileView.swift`, `BotLevel`, `OnlineMatch`, `CommentaryLibrary`, `RankedResultView`, `.pixel`, `MatchLiveActivityViews.swift`, `.make`, `LegCeremonyView`, `RivalSummary`, `PlayTimeActivityCalendar`, `.data`, `CareerNextMatchCard`, `CodingKeys`, `.tips`, `Int`, `PlayTimeLabel`, `ProfileDotPulse`, `VisionNetwork`, `RankedSearchView`, `CodingKeys`, `MatchLiveActivityViews.swift`, `RivalKey`, `GameOutcome`, `RecentGamesCard`, `TrainingDefinition`, `CommentaryCueTests`, `CodingKeys`, `AppIconPicker`, `.tapHaptic`, `StatsPeriod`, `.caption`, `DartTipTests`, `HeadToHeadProfileEntry`, `Avatar`, `QuickPlaySheet`, `CareerCreateView`, `MatchScoreBanner`, `DuelRow`, `LiveBoard`, `HistoryResultFilter`, `CareerTimeBar`, `SettingsView.swift`, `OnlineJoinView`, `.initials`, `CheckoutStatsView`, `Color`, `Level`, `GameOutcome`, `Kind`, `Identifiable`, `CareerBracketCanvas`, `HistoryModeFilter`, `CareerLiveSimView`, `ScoringSurface`, `SeatDraft`, `.rankedRequest`, `HomeCareerCard`, `PlayTime`, `.init`, `.hideKeyboard`, `ClipFilter`, `Theme.swift`, `Probe`, `ProfileFriendsCard`, `ProfilePhotoUpdate`, `Kind`, `MatchDetailPage`, `AverageScope`, `CodePasteControl`, `.chart`, `MatchScoreboard`, `HomeView.swift`, `MatchClock`, `OnlineRules`, `AppStore.swift`, `Theme`, `SkillChart`?**
  _High betweenness centrality (0.542) - this node is a cross-community bridge._
- **Are the 26 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 26 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.initials`, `search`, `room` to the rest of the system?**
  _1313 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `BoardCalibration` be split into smaller, more focused modules?**
  _Cohesion score 0.07688828584350972 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `BoardCalibration`, `String`, `AppStore`, `Dart`, `Path`, `Aim`, `LiveMatchState`, `GhostOffer`, `CareerTournamentDetail`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingConfig`, `BotPlayingStyle`, `CareerAPI`, `Color`, `DartShot`, `BoardCalibrationTests`, `CareerMoneyView`, `.simulateDart`, `SetupView.swift`, `TrainingKind`, `Theme`, `.make`, `.progress`, `CareerProfileView`, `.award`, `CoinTossView`, `MatchDetailView`, `GameConfig`, `Sendable`, `OnlineRoomView`, `BoardCalibrationView`, `CommentaryCue`, `HeadToHeadStandingView`, `LoginView`, `BoardFrameAnalyzer`, `BotPickerSheet`, `View`, `XCTestCase`, `BoardGeometry`, `View`, `CareerMatchResult`, `ClassicTrainingSetupView`, `CareerTimeTravelView`, `CheckoutStats`, `DoubleInsight`, `PlayTime`, `BotChoice`, `HeadToHeadPregameView`, `NormPoint`, `MatchView`, `SIMD2`, `ScoringSetup`, `RankedLadder`, `CareerSkill`, `FriendLink`, `.custom`, `.project`, `HeadToHead`, `.render`, `Equatable`, `FrameRelay`, `Commentator`, `RankedLeague`, `ProfileView.swift`, `BotLevel`, `RankedResultView`, `.pixel`, `BoardReference`, `LaunchDust`, `LegCeremonyView`, `.reading`, `CareerNextMatchCard`, `.tips`, `ProfileDotPulse`, `RankedSearchView`, `GameOutcome`, `TrainingDefinition`, `.tapHaptic`, `.caption`, `DartTipTests`, `CareerCreateView`, `DuelRow`, `LiveBoard`, `SettingsView.swift`, `Level`, `Identifiable`, `CareerBracketCanvas`, `SeatDraft`, `SkillRadar`, `CalibrationDemo`, `MatchDetailPage`, `BotStatistics`, `.chart`, `HomeView.swift`, `SkillChart`?**
  _High betweenness centrality (0.137) - this node is a cross-community bridge._
- **Are the 104 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 104 INFERRED edges - model-reasoned connections that need verification._
- **Should `String` be split into smaller, more focused modules?**
  _Cohesion score 0.05928614640048397 - nodes in this community are weakly interconnected._