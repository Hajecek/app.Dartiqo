# Graph Report - design-league-search-5e0ce4  (2026-12-08)

## Corpus Check
- 236 files · ~366,033 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 17 file(s) not represented in the graph (top: .plist 6, (none) 2, .mlmodel 2)

## Summary
- 7224 nodes · 22036 edges · 242 communities (215 shown, 27 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 2104 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `70da83c9`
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
- Identifiable
- TrainingRun
- OutRule
- ManualScorePad
- DartWatch
- TrainingConfig
- TrainingGoal
- BotPlayingStyle
- CareerSummary
- OnlineSession
- VisitLog
- Level
- Color
- RankedHomeView
- CareerAvatar
- OnlineRules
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
- DartShot
- HistoryView
- Profile
- RivalRow
- HeadToHeadStandingView
- LoginView
- BoardFrameAnalyzer
- ScoringSurface
- IslandRefresh.swift
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- XCTestCase
- RankedBadge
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
- HomeView.swift
- CommentaryTakeRecorder
- train.py
- DartiqoAccount
- PlayTime
- BotChoice
- FriendFindView
- TrainingSession
- HeadToHeadPregameView
- CareerTournamentDetail
- TrainingCenterView
- RankedOverallBoardView
- Int
- evaluate.py
- Match
- NormPoint
- View
- .tapHaptic
- ScoringSetup
- RankedLadder
- CareerSkill
- MatchLiveActivity
- TargetSeriesStats
- BoardReference
- Foundation
- MatchLiveActivityWidget.swift
- MatchUpload
- .project
- DateRangeSheet
- ScoreEntryError
- RankedRulesSheet
- HeadToHead
- .cardStroke
- AvatarPicker
- FriendRecordView
- MatchCompletionLedger
- FrameRelay
- .render
- CareerCalendarView
- TapOrHoldControl
- Int
- MakersNoteView.swift
- MatchHistoryRow
- Commentator
- TrainingXPBreakdown
- Opening
- Dartiqo
- ZoomableDartboard
- RankedLeague
- ProfileView.swift
- BotLevel
- OnlineMatch
- CommentaryCue
- RankedResultView
- MatchTabAccessory
- .player
- BoardRefiner
- FriendDirectory
- LaunchDust
- LegCeremonyView
- RivalSummary
- PlayTimeActivityCalendar
- .data
- .reading
- CareerRoute
- DartTipModel
- CodingKeys
- .adoptLocalServer
- LogoutConfirmation
- Int
- PreviewView
- PlayTimeLabel
- ProfileDotPulse
- VisionNetwork
- RankedSearchView
- TrainingInfoSheet
- MatchLiveActivityViews.swift
- .match
- GameOutcome
- View
- TrainingDefinition
- DartSample
- CodingKeys
- AppIconPicker
- InactivityLockTests
- VoiceScoreParser
- MatchView
- StatsPeriod
- .caption
- PreviewSupport
- Configuration
- TouchDownCatcher
- DartTipTests
- HeadToHeadProfileEntry
- .parse
- QuickPlaySheet
- TrainingModels.swift
- CGFloat
- PairDataset
- DuelRow
- SeededRandom
- LiveBoard
- MatchLiveActivityWidget
- HistoryResultFilter
- CameraSession
- SettingsView.swift
- RootView
- pairs.py
- CGFloat
- CheckoutStatsView
- Color
- .aim
- GameOutcome
- Kind
- SwiftUI
- .body
- CareerBracketCanvas
- HistoryModeFilter
- CodingKeys
- DartVision
- CareerLiveSimView
- Pick
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- .apply
- BoardDataset
- SeatDraft
- .likelyFixes
- Setting
- Phase
- PlayTime
- DartiqoUITests
- VoiceListenError
- CalibrationDemo
- JSONDocument
- ViewModifier
- HeatmapView
- .tasks
- ClipFilter
- AppSection
- Probe
- README.md
- ProfileFriendsCard
- Phase
- Context
- StreakSheet
- MatchDetailPage
- BotStatistics
- Mode
- AverageScope
- board.py
- SmoothExpand
- .chart
- MatchScoreboard
- .body
- HomeAverageTrend
- MatchClock
- Phase
- ClockStyle
- BiometryKind
- Theme
- SkillChart
- ShareSheet
- .playedMatch
- ModeInfoSheet

## God Nodes (most connected - your core abstractions)
1. `AppStore` - 307 edges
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
- `.rangeLine` --references--> `RankedLeague`  [INFERRED]
  Dartiqo/Features/Ranked/RankedHomeView.swift → Dartiqo/Data/Online/RankedModels.swift
- `.body` --calls--> `LobbyPanel`  [INFERRED]
  Dartiqo/Features/Ranked/RankedLadder.swift → Dartiqo/Features/Online/OnlineDesign.swift

## Import Cycles
- None detected.

## Communities (242 total, 27 thin omitted)

### Community 0 - "BoardCalibration"
Cohesion: 0.08
Nodes (33): BoardCalibration, .cameraSpace, .draft, .isCalibrated, .isCameraMapped, .tiltRatio, BoardFitCanvas, CameraHit (+25 more)

### Community 1 - "String"
Cohesion: 0.05
Nodes (31): CareerAPI, Empty, Failure, CareerAPIError, .errorDescription, CareerAutoplay, CareerDraft, .isValid (+23 more)

### Community 2 - "AppStore"
Cohesion: 0.04
Nodes (39): DartiqoApp, .body, AppStore, .activeMatch, .activeTrainingSession, .average, .boardCalibration, .boardMapper (+31 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (12): Match, .currentDarts, .liveProjection, MatchOptions, .activeCricketNumbers, Dart, .id, .isValid (+4 more)

### Community 4 - "Path"
Cohesion: 0.06
Nodes (29): BoardGeometry, triples, singles, Path, .body, BoardFace, BoardInteractionModifier, TouchDartboard (+21 more)

### Community 5 - "Aim"
Cohesion: 0.09
Nodes (26): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+18 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (50): GameMode, .tileColors, OnlineSetupMode, SetupStep, game, opening, rules, .title (+42 more)

### Community 7 - "LiveMatchState"
Cohesion: 0.15
Nodes (6): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, LiveMatchStateTests

### Community 9 - "GhostOffer"
Cohesion: 0.09
Nodes (17): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+9 more)

### Community 10 - "Identifiable"
Cohesion: 0.06
Nodes (90): AbilityPreview, AchievementsResponse, ArticleResponse, AutoplayResponse, Result, CalendarResponse, StateResponse, CareerCreated (+82 more)

### Community 11 - "TrainingRun"
Cohesion: 0.25
Nodes (6): TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult, .checkoutRemaining

### Community 12 - "OutRule"
Cohesion: 0.20
Nodes (9): BotCheckoutEngine, BotProfile, OutRule, .detail, double, .id, master, .shortTitle (+1 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (38): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .presets (+30 more)

### Community 14 - "DartWatch"
Cohesion: 0.09
Nodes (16): Sampler, DartBlobs, Scan, Tip, DartWatch, Absorb, dart, fresh (+8 more)

### Community 15 - "TrainingConfig"
Cohesion: 0.12
Nodes (6): TrainingEngine, TrainingConfig, .definition, .projection, DoubleTrainingTests, TrainingEngineTests

### Community 16 - "TrainingGoal"
Cohesion: 0.15
Nodes (4): TrainingCoach, TrainingRecommendation, .id, TrainingRNG

### Community 17 - "BotPlayingStyle"
Cohesion: 0.06
Nodes (20): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+12 more)

### Community 18 - "CareerSummary"
Cohesion: 0.07
Nodes (24): ListResponse, CareerSummary, CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body (+16 more)

### Community 19 - "OnlineSession"
Cohesion: 0.05
Nodes (24): OnlineLobby, Host, OnlineLobbySettings, .body, OnlineHomeView, .body, .completionCard, .invitesSection (+16 more)

### Community 20 - "VisitLog"
Cohesion: 0.07
Nodes (33): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, Kind (+25 more)

### Community 21 - "Level"
Cohesion: 0.12
Nodes (12): .averageText, .tuning, BotDifficulty, Blend, Level, .horizontalDispersion, .id, .singleSigma (+4 more)

### Community 22 - "Color"
Cohesion: 0.04
Nodes (64): Ranking, .code, oom, protour, .short, CareerDateBadge, CareerDateSheet, .body (+56 more)

### Community 23 - "RankedHomeView"
Cohesion: 0.09
Nodes (17): RankedHomeView, .api, .body, .positionLine, .searchButton, .seasonTitle, .standing, .standingChip (+9 more)

### Community 24 - "CareerAvatar"
Cohesion: 0.13
Nodes (13): CareerPlayerDetail, Attributes, Real, CareerStats, PhotoCredit, CareerAvatar, .body, .hue (+5 more)

### Community 25 - "OnlineRules"
Cohesion: 0.09
Nodes (27): Dart, OnlineBoard, .thrownDarts, OnlineFailure, .errorDescription, OnlineInvite, .rules, .summary (+19 more)

### Community 26 - "BoardCalibrationTests"
Cohesion: 0.08
Nodes (11): BoardMapper, .isReady, .quality, BoardRings, CalibrationPoints, CalibrationQuality, BoardLabels, .verifySections (+3 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (28): CareerFinance, PrizeMoney, CareerMoneyView, .body, Flow, .id, Point, .id (+20 more)

### Community 28 - ".simulateDart"
Cohesion: 0.11
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "Double"
Cohesion: 0.12
Nodes (13): Double, Homography, LinearSolve, BoardDetector, Number, Ray, Run, .isPure (+5 more)

### Community 30 - "VoiceScoreListener"
Cohesion: 0.10
Nodes (3): RecorderFinishProxy, VoiceScoreListener, .isListening

### Community 31 - "SetupView.swift"
Cohesion: 0.06
Nodes (49): ClosedRange, .modeBar, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData, Pin (+41 more)

### Community 32 - "CareerStore"
Cohesion: 0.04
Nodes (60): NewsResponse, CareerNewsItem, CareerPlayersPage, ArenaScene, .body, .palette, .symbol, .symbolStyle (+52 more)

### Community 33 - "dataset.py"
Cohesion: 0.11
Nodes (17): background(), board_from_image(), dart_mask(), directional_blur(), disc(), photometric(), photometric_pair(), recolour() (+9 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.11
Nodes (18): TrainingHomeView, .body, .canAdvance, .games, .gameStep, .hasRulesStep, .headline, .isLastStep (+10 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Theme"
Cohesion: 0.21
Nodes (8): SetupDraft, .includesMe, .canContinue, .coinTossPlayers, .ghostOffer, .handicapOverview, .rosterHint, .starterPicks

### Community 37 - ".make"
Cohesion: 0.25
Nodes (4): MatchPoint, SoloSegment, .playTime, .stats

### Community 38 - "TrainingPlayView"
Cohesion: 0.08
Nodes (19): Transaction, .id, TrainingPlayView, .body, .bottomBar, .cameraReady, .canEditThrownDarts, .canUndo (+11 more)

### Community 39 - ".progress"
Cohesion: 0.19
Nodes (6): PlayerLevel, .growthLabel, TrainingAchievements, .level, .levelProgress, PlayerLevelTests

### Community 40 - "CareerProfileView"
Cohesion: 0.27
Nodes (4): CareerProfileView, .body, .panelDivider, .trophies

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 43 - "CoinTossView"
Cohesion: 0.06
Nodes (35): .currentPlayer, DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick (+27 more)

### Community 44 - "MatchDetailView"
Cohesion: 0.12
Nodes (16): PrimaryButton, BarItem, .id, BarList, .body, czech(), czechCount(), MatchDetailView (+8 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.12
Nodes (9): .activeMatch, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .isRanked, .publicMatchID, RemoteUpdate (+1 more)

### Community 46 - "GameConfig"
Cohesion: 0.06
Nodes (31): .inputDescription, GameConfig, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs (+23 more)

### Community 47 - "Sendable"
Cohesion: 0.12
Nodes (9): TipSamples, .count, Found, Kind, added, corrected, Point, Record (+1 more)

### Community 48 - ".route"
Cohesion: 0.10
Nodes (12): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+4 more)

### Community 49 - "OnlineRoomView"
Cohesion: 0.07
Nodes (28): OnlinePlayer, OnlineCapsuleButton, .body, OnlineCompletion, OnlineHeader, .body, OnlineNotice, .body (+20 more)

### Community 50 - "BoardCalibrationView"
Cohesion: 0.04
Nodes (39): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+31 more)

### Community 51 - "DartShot"
Cohesion: 0.10
Nodes (15): DartShot, DartFusion, DartFixChips, .body, DartPhotoPicker, .body, .pinch, DartPhotoSheet (+7 more)

### Community 52 - "HistoryView"
Cohesion: 0.08
Nodes (21): HistoryDeleteTarget, .id, match, training, HistoryMonth, HistoryView, .archiveEmpty, .deleteAlertMessage (+13 more)

### Community 54 - "RivalRow"
Cohesion: 0.15
Nodes (13): H2HOutcome, draw, .id, loss, .short, .title, win, RivalRow (+5 more)

### Community 55 - "HeadToHeadStandingView"
Cohesion: 0.13
Nodes (15): H2HFace, .body, HeadToHeadStandingView, .boardsSection, .body, .decided, .hero, .historyMatches (+7 more)

### Community 56 - "LoginView"
Cohesion: 0.09
Nodes (21): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+13 more)

### Community 57 - "BoardFrameAnalyzer"
Cohesion: 0.09
Nodes (12): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardDetection, .score (+4 more)

### Community 58 - "ScoringSurface"
Cohesion: 0.10
Nodes (14): VoiceScoreMode, darts, .id, .title, total, ScoringSurface, board, camera (+6 more)

### Community 59 - "IslandRefresh.swift"
Cohesion: 0.13
Nodes (14): EnvironmentValues, IslandBlob, .animatableData, .body, IslandDrop, IslandPull, IslandPullRefresh, .body (+6 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.10
Nodes (18): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+10 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.11
Nodes (16): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+8 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.14
Nodes (12): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+4 more)

### Community 64 - "RankedBadge"
Cohesion: 0.10
Nodes (26): LobbyPanel, OnlinePill, .body, OnlineRowDivider, .body, RankedBadge, .body, .emblemOffset (+18 more)

### Community 65 - "View"
Cohesion: 0.16
Nodes (16): Avatar, .header, HeadToHeadPreviewCard, .body, .opponentPhoto, CompareRow, .id, .leader (+8 more)

### Community 66 - "CareerMatchResult"
Cohesion: 0.06
Nodes (25): sets, ForecastResponse, MatchResponse, CareerForecast, CareerMatch, .finished, .isUserTurn, CareerMatchView (+17 more)

### Community 67 - "ClassicTrainingSetupView"
Cohesion: 0.20
Nodes (11): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, TrainingSettingCard, .body, TrainingSetupHeader (+3 more)

### Community 68 - "CaseIterable"
Cohesion: 0.05
Nodes (37): EntryStyle, darts, .id, .title, total, GameMode, aroundClock, countUp (+29 more)

### Community 70 - "GhostKind"
Cohesion: 0.05
Nodes (39): GhostCategory, day, form, .id, match, record, smart, .title (+31 more)

### Community 71 - "CareerTimeTravelView"
Cohesion: 0.07
Nodes (22): AnyTransition, .tearOff, CalendarSheet, .body, CareerTimeTravelView, .body, .calendar, .days (+14 more)

### Community 72 - "TrainingSetupView"
Cohesion: 0.39
Nodes (3): TrainingSetupView, .cricketDefaults, .options

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.14
Nodes (3): CelebrationFillGIF, Coordinator, OneEightyCelebration

### Community 74 - "CheckoutStats"
Cohesion: 0.10
Nodes (17): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+9 more)

### Community 75 - "DoubleInsight"
Cohesion: 0.12
Nodes (12): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, DoubleTrainingSetupView, .body (+4 more)

### Community 76 - "HomeView.swift"
Cohesion: 0.11
Nodes (20): CountingNumber, .animatableData, .body, FeaturePreview, HomeCell, .body, HomeDots, .body (+12 more)

### Community 78 - "train.py"
Cohesion: 0.10
Nodes (9): main(), Block, conv(), decode(), Deployed, DeployedPair, focal_loss(), PointNet (+1 more)

### Community 79 - "DartiqoAccount"
Cohesion: 0.08
Nodes (8): DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, TokenStore, MatchSync, .hallMenu

### Community 80 - "PlayTime"
Cohesion: 0.16
Nodes (13): Charts, PlayTimeCard, .body, PlayTimeDetailView, .body, .kindBreakdown, .longestList, .weekdayBreakdown (+5 more)

### Community 81 - "BotChoice"
Cohesion: 0.13
Nodes (7): BotChoice, .isCustom, Gaussian, BotPickerTarget, FriendPickerTarget, .openSeatTile, .rosterStep

### Community 82 - "FriendFindView"
Cohesion: 0.05
Nodes (33): Contacts, ContactsUI, .toolbar, .actions, ContactPicker, Coordinator, Draft, fetchedAvatar() (+25 more)

### Community 83 - "TrainingSession"
Cohesion: 0.09
Nodes (31): TrainingSession, BoardLens, fields, .id, impacts, .symbol, .title, BoardLensPicker (+23 more)

### Community 84 - "HeadToHeadPregameView"
Cohesion: 0.12
Nodes (14): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+6 more)

### Community 85 - "CareerTournamentDetail"
Cohesion: 0.09
Nodes (16): CareerTournamentDetail, Reference, Array, CareerMatchRow, .body, .userResult, CareerTournamentInfoSheet, .body (+8 more)

### Community 86 - "TrainingCenterView"
Cohesion: 0.09
Nodes (20): TrainingLaunch, .id, TrainingSuggestion, .id, TrainingSuggestions, TrainingSetupDestination, .body, TrainingCategory (+12 more)

### Community 87 - "RankedOverallBoardView"
Cohesion: 0.18
Nodes (10): RankedOverallPage, RankedOverallPlayer, RankedOverallBoardView, .body, .currentTier, .filled, .hero, .jumpBar (+2 more)

### Community 88 - "Int"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "evaluate.py"
Cohesion: 0.13
Nodes (13): score(), boards(), main(), outcomes(), pair_line(), pair_outcomes(), phantom(), evaluate_board() (+5 more)

### Community 90 - "Match"
Cohesion: 0.09
Nodes (7): BoardDetailSelection, .id, BoardStats, .averageRadius, .averageScore, .total, .matchCovers

### Community 91 - "NormPoint"
Cohesion: 0.08
Nodes (13): BoardAnchors, .outers, .anchors, NormPoint, .isUsable, BoardGrid, DartAxis, Pose (+5 more)

### Community 92 - "View"
Cohesion: 0.09
Nodes (8): MatchColors, MatchSavedSplash, .backdrop, .badge, .body, .card, .meshPoints, VisitHoldSummaryCard

### Community 93 - ".tapHaptic"
Cohesion: 0.06
Nodes (31): samples, CommentaryLibraryView, .body, .owner, .progressCard, .progressFraction, .progressTitle, .progressValue (+23 more)

### Community 95 - "RankedLadder"
Cohesion: 0.15
Nodes (10): RankedLadder, .body, .chart, .currentStep, .detail, .journey, .journeyDone, .journeyTotal (+2 more)

### Community 96 - "CareerSkill"
Cohesion: 0.10
Nodes (27): CareerMatchAnalyzer, CareerMatchSample, .checkoutPct, CareerSkill, .id, CareerSkillDetailSheet, .body, .current (+19 more)

### Community 98 - "TargetSeriesStats"
Cohesion: 0.11
Nodes (13): TargetSeriesStats, .goalReachable, .goalReached, .hitsNeeded, .left, .rate, HitMissPad, .body (+5 more)

### Community 99 - "BoardReference"
Cohesion: 0.21
Nodes (4): BoardReference, ModelFixtures, Anchor, .bundle

### Community 100 - "Foundation"
Cohesion: 0.10
Nodes (9): ActivityKit, CoreML, Notification.Name, DartiqoTests, FirebaseCore, FirebaseMessaging, Foundation, Testing (+1 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "MatchUpload"
Cohesion: 0.26
Nodes (10): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+2 more)

### Community 103 - ".project"
Cohesion: 0.12
Nodes (4): BoardPointModel, Found, .isAvailable, BoardPointTests

### Community 104 - "DateRangeSheet"
Cohesion: 0.16
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - "ScoreEntryError"
Cohesion: 0.14
Nodes (13): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+5 more)

### Community 106 - "RankedRulesSheet"
Cohesion: 0.08
Nodes (25): RankedBonusRules, RankedOverview, RankedPoints, RankedRules, RankedSeason, RankedRulesSheet, .body, .bonus180 (+17 more)

### Community 107 - "HeadToHead"
Cohesion: 0.12
Nodes (16): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+8 more)

### Community 108 - ".cardStroke"
Cohesion: 0.18
Nodes (6): .levelScrubber, BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 109 - "AvatarPicker"
Cohesion: 0.06
Nodes (25): CodePasteControl, PasteTarget, .joinBar, AvatarArtwork, AvatarFace, .body, .content, AvatarMorph (+17 more)

### Community 110 - "FriendRecordView"
Cohesion: 0.12
Nodes (16): FriendRecord, Career, .winRate, Mutual, .played, FriendCardModifier, .radius, FriendRecordView (+8 more)

### Community 111 - "MatchCompletionLedger"
Cohesion: 0.15
Nodes (12): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+4 more)

### Community 112 - "FrameRelay"
Cohesion: 0.13
Nodes (5): VisionMode, calibrate, score, FrameRelay, SnapshotBox

### Community 113 - ".render"
Cohesion: 0.28
Nodes (3): BoardImage, FrameWarp, Planes

### Community 114 - "CareerCalendarView"
Cohesion: 0.14
Nodes (12): CareerCalendarView, .body, .emptyText, .emptyTitle, Filter, all, .id, mine (+4 more)

### Community 116 - "Int"
Cohesion: 0.20
Nodes (6): .summary, .cricketNumbersGroup, .playConfig, .rulesSummary, .scorePadNumbers, .config

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "MatchHistoryRow"
Cohesion: 0.25
Nodes (9): RecentGamesCard, .allRow, .body, .countLine, Entry, .date, .id, match (+1 more)

### Community 119 - "Commentator"
Cohesion: 0.11
Nodes (17): Commentator, custom, .id, system, .title, .body, CommentaryCopy, CommentaryStudioLink (+9 more)

### Community 120 - "TrainingXPBreakdown"
Cohesion: 0.14
Nodes (10): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak (+2 more)

### Community 121 - "Opening"
Cohesion: 0.14
Nodes (11): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+3 more)

### Community 122 - "Dartiqo"
Cohesion: 0.13
Nodes (6): CoreGraphics, CoreVideo, Dartiqo, ImageIO, simd, XCTest

### Community 123 - "ZoomableDartboard"
Cohesion: 0.48
Nodes (3): ZoomableDartboard, .body, .controls

### Community 124 - "RankedLeague"
Cohesion: 0.05
Nodes (47): RankedChange, .after, .afterTitle, .before, .beforeTitle, .changedLeague, RankedEvent, promoted (+39 more)

### Community 125 - "ProfileView.swift"
Cohesion: 0.09
Nodes (29): Milestone, .id, MilestonesView, .body, ProfileCardButtonStyle, ProfileChrome, ProfileGroup, .body (+21 more)

### Community 126 - "BotLevel"
Cohesion: 0.13
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "OnlineMatch"
Cohesion: 0.07
Nodes (22): AccountUser, .fullName, AccountXP, APIError, badServer, .errorDescription, network, server (+14 more)

### Community 128 - "CommentaryCue"
Cohesion: 0.08
Nodes (19): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+11 more)

### Community 129 - "RankedResultView"
Cohesion: 0.08
Nodes (25): RankedBonus, Kind, checkout, oneEighty, RankedHistoryEntry, .change, .percentText, .shortTitle (+17 more)

### Community 130 - "MatchTabAccessory"
Cohesion: 0.17
Nodes (10): MainTabView, .body, MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore (+2 more)

### Community 131 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 132 - "BoardRefiner"
Cohesion: 0.19
Nodes (7): BoardRefiner, Crossing, Result, Run, .mid, .thickness, Sampler

### Community 133 - "FriendDirectory"
Cohesion: 0.08
Nodes (31): Response, DirectoryPerson, .fullName, FriendLink, FriendActionButton, .body, FriendBanner, .body (+23 more)

### Community 134 - "LaunchDust"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "LegCeremonyView"
Cohesion: 0.08
Nodes (29): OneEightyCelebrationOverlay, .body, CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background (+21 more)

### Community 136 - "RivalSummary"
Cohesion: 0.40
Nodes (4): ProfileHeadToHeadCard, .body, .total, RivalSummary

### Community 137 - "PlayTimeActivityCalendar"
Cohesion: 0.27
Nodes (7): PlayTimeActivityCalendar, .body, .monthBars, MonthGroup, .visibleHint, .yearMonthTotals, .names

### Community 138 - ".data"
Cohesion: 0.14
Nodes (3): APIConnection, DartiqoAPI, RankedQueueResult

### Community 139 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 140 - "CareerRoute"
Cohesion: 0.07
Nodes (24): CareerNextMatchCard, .body, .format, .header, .versus, .when, CareerText, CareerUpNextCard (+16 more)

### Community 142 - "CodingKeys"
Cohesion: 0.04
Nodes (47): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+39 more)

### Community 145 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 146 - "PreviewView"
Cohesion: 0.18
Nodes (5): .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer

### Community 147 - "PlayTimeLabel"
Cohesion: 0.14
Nodes (11): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight (+3 more)

### Community 148 - "ProfileDotPulse"
Cohesion: 0.20
Nodes (4): AvatarPressStyle, ProfileDotPulse, .body, .body

### Community 149 - "VisionNetwork"
Cohesion: 0.22
Nodes (3): VisionNetwork, .isAvailable, Output

### Community 150 - "RankedSearchView"
Cohesion: 0.04
Nodes (44): RankedVersus, Form, Mutual, RankedSearchFeedback, RankedSearchPulse, .body, RankedSearchSweep, .body (+36 more)

### Community 151 - "TrainingInfoSheet"
Cohesion: 0.17
Nodes (14): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingInfoSheet (+6 more)

### Community 152 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 154 - "GameOutcome"
Cohesion: 0.09
Nodes (24): .score, GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill (+16 more)

### Community 155 - "View"
Cohesion: 0.13
Nodes (16): HistoryDetailHeader, .body, HistorySection, .body, HistoryStatCell, .body, HistoryTabs, .body (+8 more)

### Community 156 - "TrainingDefinition"
Cohesion: 0.17
Nodes (9): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingDefinition, .soloTrainingIDs (+1 more)

### Community 158 - "CodingKeys"
Cohesion: 0.20
Nodes (10): CodingKeys, doubleIn, format, handicaps, legsToWin, mode, options, outRule (+2 more)

### Community 159 - "AppIconPicker"
Cohesion: 0.22
Nodes (13): AppIconPicker, .body, .dots, .icons, .selected, DartiqoIcon, .current, .preview (+5 more)

### Community 160 - "InactivityLockTests"
Cohesion: 0.21
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 162 - "MatchView"
Cohesion: 0.04
Nodes (35): MatchView, .appIsActive, .body, .botIsThrowing, .botTaskKey, .ceremonyChromeGap, .clockRuns, .correctionCover (+27 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - ".caption"
Cohesion: 0.11
Nodes (12): .expanded, AppFont, .score, .header, .header, .missing, .progressSheet, .body (+4 more)

### Community 165 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 166 - "Configuration"
Cohesion: 0.14
Nodes (5): BlockLabelStyle, AnyPrimitiveButtonStyle, HomeRowPressStyle, OnlineToastLabel, .body

### Community 168 - "DartTipTests"
Cohesion: 0.12
Nodes (5): both, first, heat, DartTipTests, .handAtTheBoard

### Community 169 - "HeadToHeadProfileEntry"
Cohesion: 0.10
Nodes (26): h2hCount(), h2hOutcomeColor(), H2HPanelLabel, .body, H2HPanelMeter, .body, H2HStandingBadge, .body (+18 more)

### Community 170 - ".parse"
Cohesion: 0.17
Nodes (5): VoiceScoreCommand, bust, darts, total, VoiceScoreParserTests

### Community 171 - "QuickPlaySheet"
Cohesion: 0.39
Nodes (4): QuickPlayOption, QuickPlaySheet, .body, .options

### Community 172 - "TrainingModels.swift"
Cohesion: 0.06
Nodes (45): TrainingPlans, AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare (+37 more)

### Community 173 - "CGFloat"
Cohesion: 0.29
Nodes (6): BracketConnectors, .animatableData, BracketMetrics, .unit, BracketPlacement, .animatableData

### Community 174 - "PairDataset"
Cohesion: 0.11
Nodes (8): apply(), dart_style(), PairDataset, pose(), read_image(), DetailedPairs, pairs(), random_pose()

### Community 175 - "DuelRow"
Cohesion: 0.33
Nodes (4): DuelRow, .id, .leader, .split

### Community 177 - "LiveBoard"
Cohesion: 0.14
Nodes (12): CareerLiveSimView, .api, .content, .footer, .logSheet, LogVisit, .logVisits, .progressDivider (+4 more)

### Community 178 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 179 - "HistoryResultFilter"
Cohesion: 0.14
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 180 - "CameraSession"
Cohesion: 0.12
Nodes (8): CameraSession, .maxZoom, Status, denied, idle, ready, requesting, unavailable

### Community 181 - "SettingsView.swift"
Cohesion: 0.04
Nodes (61): AccountView, .body, CalibrationPage, .body, .calibration, .mapped, .statusCard, CalibrationSettingsSection (+53 more)

### Community 182 - "RootView"
Cohesion: 0.17
Nodes (9): RootView, .content, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, LockView, .body (+1 more)

### Community 183 - "pairs.py"
Cohesion: 0.19
Nodes (7): os, main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 184 - "CGFloat"
Cohesion: 0.15
Nodes (15): FriendFace, .body, .tint, ProfileBadge, .body, .initials, ProfileBadgeRays, .body (+7 more)

### Community 185 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 186 - "Color"
Cohesion: 0.25
Nodes (8): MapState, .color, lost, off, rough, .spoken, starting, tracked

### Community 188 - "GameOutcome"
Cohesion: 0.13
Nodes (16): DartChip, .body, .tint, HistoryHeroStyle, RateRing, .body, .text, scoreBandColor() (+8 more)

### Community 189 - "Kind"
Cohesion: 0.29
Nodes (7): Kind, consistency, deciding, finishing, mental, pressure, scoring

### Community 190 - "SwiftUI"
Cohesion: 0.14
Nodes (9): AVFoundation, Combine, EnvironmentValues, StudioPressStyle, TrainingColors, .resultXPBanner, Speech, SwiftUI (+1 more)

### Community 191 - ".body"
Cohesion: 0.31
Nodes (5): CareerMovement, .body, CareerRankingRow, CareerRankingsView, .body

### Community 192 - "CareerBracketCanvas"
Cohesion: 0.12
Nodes (17): Array, BracketCard, .body, CareerBracket, Column, .id, .startColumn, CareerBracketCanvas (+9 more)

### Community 193 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 194 - "CodingKeys"
Cohesion: 0.25
Nodes (8): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds

### Community 195 - "DartVision"
Cohesion: 0.29
Nodes (6): DartVision, Data, Naměřeno (3. 12. 2026, testovací část), Opravy z aplikace, Postup, Proč dvojice snímků

### Community 196 - "CareerLiveSimView"
Cohesion: 0.18
Nodes (6): Array, .body, .stage, LiveBanner, LivePop, .color

### Community 197 - "Pick"
Cohesion: 0.23
Nodes (6): Pick, .sure, Source, model, shape, TipCandidate

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 200 - ".apply"
Cohesion: 0.25
Nodes (5): Event, bust, dart, leg, visit

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 202 - "SeatDraft"
Cohesion: 0.14
Nodes (7): ResolvedBot, .isCustom, GamePreset, Match, SeatDraft, .ghostSeat, SeatFace

### Community 204 - "Setting"
Cohesion: 0.25
Nodes (8): Setting, accuracy, checkoutHint, darts, descent, level, rounds, target

### Community 205 - "Phase"
Cohesion: 0.29
Nodes (7): Phase, askingPermission, idle, listening, preparing, recognizing, unavailable

### Community 206 - "PlayTime"
Cohesion: 0.11
Nodes (24): PlayTime, .activeDays, .busiestDay, Components, ContributionCell, .id, ContributionGrid, ContributionWeek (+16 more)

### Community 209 - "VoiceListenError"
Cohesion: 0.40
Nodes (5): VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable, recordFailed

### Community 210 - "CalibrationDemo"
Cohesion: 0.32
Nodes (3): CalibrationDemo, Frame, .isOn

### Community 211 - "JSONDocument"
Cohesion: 0.12
Nodes (5): DartiqoPersonHit, JSONDocument, .readableContentTypes, StorageRecoveryView, .body

### Community 212 - "ViewModifier"
Cohesion: 0.07
Nodes (19): DartboardArt, .body, EmptyCard, .body, Eyebrow, .body, HeroCardBackground, .body (+11 more)

### Community 214 - ".tasks"
Cohesion: 0.18
Nodes (11): DailyChallengeSheet, .body, HomePressStyle, HomeRankedCard, .body, HomeRing, .body, .dailyToolbarButton (+3 more)

### Community 215 - "ClipFilter"
Cohesion: 0.29
Nodes (7): ClipFilter, all, .id, missing, ready, .symbol, .title

### Community 216 - "AppSection"
Cohesion: 0.50
Nodes (4): AppSection, home, play, training

### Community 217 - "Probe"
Cohesion: 0.12
Nodes (3): LocalServerDiscovery, Probe, Network

### Community 219 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 220 - "Phase"
Cohesion: 0.25
Nodes (8): Phase, accepted, found, missed, opponentMissed, queueing, searching, starting

### Community 222 - "Context"
Cohesion: 0.27
Nodes (3): TapOrHoldOverlay, PlayerStatsSheetController, PlayerStatsSheetLock

### Community 223 - "StreakSheet"
Cohesion: 0.22
Nodes (10): .dateText, .streakToolbarButton, StreakSheet, .body, .days, .hero, .streak, .summary (+2 more)

### Community 224 - "MatchDetailPage"
Cohesion: 0.15
Nodes (12): HistoryOrder, .id, newest, oldest, .symbol, .title, MatchDetailPage, board (+4 more)

### Community 227 - "Mode"
Cohesion: 0.29
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

### Community 228 - "AverageScope"
Cohesion: 0.09
Nodes (21): AverageScope, .detail, hidden, .id, leg, match, perLeg, .symbol (+13 more)

### Community 231 - "SmoothExpand"
Cohesion: 0.13
Nodes (7): Shake, .animatableData, ShakeEffect, .animatableData, SmoothExpand, .body, SmoothExpandHeightKey

### Community 232 - ".chart"
Cohesion: 0.23
Nodes (8): TrainingChartsView, .body, .points, TrainingDayPoint, .id, TrainingPlanView, .body, .form

### Community 233 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

### Community 235 - ".body"
Cohesion: 0.14
Nodes (15): AnimatedLogo, .body, HomeHeroBackground, .body, HomeView, .actionGrid, .averageText, .averageTrend (+7 more)

### Community 236 - "HomeAverageTrend"
Cohesion: 0.39
Nodes (3): HomeAverageTrend, .body, .statsPanel

### Community 238 - "Phase"
Cohesion: 0.50
Nodes (4): Phase, dragged, held, pressing

### Community 241 - "ClockStyle"
Cohesion: 0.16
Nodes (9): ClockStyle, any, doubles, .id, .title, .config, .rulesStep, .scoreOnlyCard (+1 more)

### Community 242 - "BiometryKind"
Cohesion: 0.14
Nodes (13): .body, BiometryKind, .current, deviceCode, faceID, opticID, .symbol, touchID (+5 more)

### Community 244 - "Theme"
Cohesion: 0.15
Nodes (11): .body, Theme, .body, .body, .body, HomeActivityCard, .body, .body (+3 more)

### Community 246 - "SkillChart"
Cohesion: 0.53
Nodes (5): SkillChart, .body, .low, Point, .top

### Community 251 - "ModeInfoSheet"
Cohesion: 0.67
Nodes (4): ModeInfoSheet, .beats, .body, .rules

## Knowledge Gaps
- **1308 isolated node(s):** `search`, `room`, `league`, `overall`, `.api` (+1303 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1795 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **27 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `BoardCalibration`, `AppStore`, `Dart`, `Path`, `Aim`, `SetupView`, `LiveMatchState`, `GhostOffer`, `Identifiable`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingConfig`, `TrainingGoal`, `BotPlayingStyle`, `CareerSummary`, `OnlineSession`, `VisitLog`, `Level`, `Color`, `RankedHomeView`, `CareerAvatar`, `OnlineRules`, `BoardCalibrationTests`, `CareerMoneyView`, `VoiceScoreListener`, `SetupView.swift`, `CareerStore`, `TrainingHomeView`, `TrainingKind`, `Theme`, `.make`, `TrainingPlayView`, `.progress`, `CareerProfileView`, `.award`, `ContentState`, `CoinTossView`, `MatchDetailView`, `OnlineMatchLink`, `GameConfig`, `Sendable`, `.route`, `OnlineRoomView`, `BoardCalibrationView`, `DartShot`, `HistoryView`, `Profile`, `RivalRow`, `HeadToHeadStandingView`, `LoginView`, `ScoringSurface`, `BotPickerSheet`, `PlayerStatsView`, `XCTestCase`, `RankedBadge`, `View`, `CareerMatchResult`, `ClassicTrainingSetupView`, `CaseIterable`, `PushRegistrar`, `GhostKind`, `CareerTimeTravelView`, `CelebrationFillGIF`, `CheckoutStats`, `DoubleInsight`, `HomeView.swift`, `CommentaryTakeRecorder`, `DartiqoAccount`, `PlayTime`, `BotChoice`, `FriendFindView`, `TrainingSession`, `HeadToHeadPregameView`, `CareerTournamentDetail`, `TrainingCenterView`, `RankedOverallBoardView`, `Int`, `Match`, `NormPoint`, `View`, `.tapHaptic`, `RankedLadder`, `CareerSkill`, `MatchLiveActivity`, `TargetSeriesStats`, `BoardReference`, `MatchLiveActivityWidget.swift`, `MatchUpload`, `.project`, `DateRangeSheet`, `ScoreEntryError`, `RankedRulesSheet`, `HeadToHead`, `AvatarPicker`, `FriendRecordView`, `MatchCompletionLedger`, `CareerCalendarView`, `Int`, `MakersNoteView.swift`, `MatchHistoryRow`, `Commentator`, `TrainingXPBreakdown`, `Opening`, `RankedLeague`, `ProfileView.swift`, `BotLevel`, `OnlineMatch`, `CommentaryCue`, `RankedResultView`, `MatchTabAccessory`, `.player`, `FriendDirectory`, `LegCeremonyView`, `RivalSummary`, `PlayTimeActivityCalendar`, `.data`, `CareerRoute`, `DartTipModel`, `CodingKeys`, `.adoptLocalServer`, `Int`, `PlayTimeLabel`, `VisionNetwork`, `RankedSearchView`, `TrainingInfoSheet`, `MatchLiveActivityViews.swift`, `GameOutcome`, `View`, `TrainingDefinition`, `CodingKeys`, `AppIconPicker`, `VoiceScoreParser`, `MatchView`, `StatsPeriod`, `.caption`, `HeadToHeadProfileEntry`, `.parse`, `QuickPlaySheet`, `TrainingModels.swift`, `DuelRow`, `LiveBoard`, `HistoryResultFilter`, `SettingsView.swift`, `CGFloat`, `CheckoutStatsView`, `Color`, `GameOutcome`, `Kind`, `.body`, `CareerBracketCanvas`, `HistoryModeFilter`, `CodingKeys`, `CareerLiveSimView`, `SeatDraft`, `Phase`, `PlayTime`, `.init`, `VoiceListenError`, `JSONDocument`, `ViewModifier`, `HeatmapView`, `.tasks`, `ClipFilter`, `Probe`, `ProfileFriendsCard`, `StreakSheet`, `MatchDetailPage`, `Mode`, `AverageScope`, `.chart`, `MatchScoreboard`, `.body`, `HomeAverageTrend`, `MatchClock`, `ClockStyle`, `BiometryKind`, `Theme`, `SkillChart`, `ModeInfoSheet`?**
  _High betweenness centrality (0.483) - this node is a cross-community bridge._
- **Are the 26 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 26 INFERRED edges - model-reasoned connections that need verification._
- **What connects `search`, `room`, `league` to the rest of the system?**
  _1308 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `BoardCalibration` be split into smaller, more focused modules?**
  _Cohesion score 0.07832167832167833 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `BoardCalibration`, `String`, `AppStore`, `Dart`, `Path`, `Aim`, `LiveMatchState`, `GhostOffer`, `Identifiable`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingConfig`, `BotPlayingStyle`, `CareerSummary`, `Level`, `Color`, `CareerAvatar`, `BoardCalibrationTests`, `CareerMoneyView`, `.simulateDart`, `SetupView.swift`, `TrainingKind`, `.make`, `TrainingPlayView`, `.progress`, `CareerProfileView`, `.award`, `CoinTossView`, `MatchDetailView`, `GameConfig`, `Sendable`, `OnlineRoomView`, `BoardCalibrationView`, `DartShot`, `HeadToHeadStandingView`, `LoginView`, `BoardFrameAnalyzer`, `BotPickerSheet`, `PlayerStatsView`, `XCTestCase`, `View`, `CareerMatchResult`, `ClassicTrainingSetupView`, `CareerTimeTravelView`, `CheckoutStats`, `DoubleInsight`, `HomeView.swift`, `PlayTime`, `BotChoice`, `HeadToHeadPregameView`, `CareerTournamentDetail`, `Match`, `NormPoint`, `.tapHaptic`, `ScoringSetup`, `RankedLadder`, `CareerSkill`, `TargetSeriesStats`, `BoardReference`, `MatchUpload`, `.project`, `HeadToHead`, `FriendRecordView`, `MatchCompletionLedger`, `FrameRelay`, `.render`, `Commentator`, `RankedLeague`, `ProfileView.swift`, `BotLevel`, `RankedResultView`, `BoardRefiner`, `FriendDirectory`, `LaunchDust`, `LegCeremonyView`, `.reading`, `CareerRoute`, `DartTipModel`, `ProfileDotPulse`, `RankedSearchView`, `DartSample`, `MatchView`, `.caption`, `DartTipTests`, `HeadToHeadProfileEntry`, `TrainingModels.swift`, `CGFloat`, `DuelRow`, `LiveBoard`, `CameraSession`, `SettingsView.swift`, `GameOutcome`, `CareerBracketCanvas`, `Pick`, `SeatDraft`, `.likelyFixes`, `CalibrationDemo`, `.tasks`, `BotStatistics`, `.chart`, `.body`, `HomeAverageTrend`, `SkillChart`?**
  _High betweenness centrality (0.155) - this node is a cross-community bridge._
- **Are the 104 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 104 INFERRED edges - model-reasoned connections that need verification._
- **Should `String` be split into smaller, more focused modules?**
  _Cohesion score 0.048115477145148355 - nodes in this community are weakly interconnected._