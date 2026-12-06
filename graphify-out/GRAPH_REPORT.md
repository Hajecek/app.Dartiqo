# Graph Report - hrat-online-lobby-design-26ffad  (2026-12-06)

## Corpus Check
- 228 files · ~342,691 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 17 file(s) not represented in the graph (top: .plist 6, (none) 2, .mlmodel 2)

## Summary
- 6780 nodes · 20677 edges · 232 communities (201 shown, 31 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1995 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `bf8ac7e5`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- CameraScoreView
- CareerHeroPanel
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
- OnlineRoomView
- CareerStore
- View
- HistoryResultFilter
- HeadToHeadStandingView
- TrainingDefinition
- CareerMoneyView
- Foundation
- Path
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
- FriendsView
- RivalRow
- OnlineMatchLink
- GameConfig
- Sendable
- Checkout
- RootView
- MatchCompletionLedger
- GhostPickerSheet
- HistoryView
- CoinTossView
- Aim
- RivalKey
- .body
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
- Decodable
- CelebrationFillGIF
- CheckoutStats
- View
- .adoptLocalServer
- CommentaryTakeRecorder
- train.py
- DartSample
- DartTipTests
- LoginView
- Friend
- Identifiable
- GameMode
- CareerTournamentView
- OnlineRoomView
- Commentator
- BullOffView
- evaluate.py
- HomeView.swift
- SIMD2
- SettingsView.swift
- DartiqoAccount
- ScoringSetup
- IslandPullRefresh
- PlayTime
- MatchLiveActivity
- FriendRecordView
- StatsView.swift
- ProfileDotPulse
- MatchLiveActivityWidget.swift
- .pixel
- MatchUpload
- DateRangeSheet
- TrainingXPBreakdown
- BotChoice
- CommentaryLibrary
- OnlineJoinView
- AvatarPicker
- ClassicTrainingSetupView
- Int
- BoardCalibrationTests
- LiveMatchState
- TouchDartboard
- TrainingCoach
- CommentaryCue
- MakersNoteView.swift
- TrainingCenterView
- QuickPlaySheet
- .rulesStep
- CodingKeys
- Foundation
- InactivityLockTests
- GameOutcome
- CareerAPI
- BotLevel
- OnlineMatch
- FriendEditView
- BoardGeometry
- RecentGamesCard
- NormPoint
- Configuration
- Color
- LaunchView
- LegCeremonyView
- MatchCompletionTests
- Coordinator
- CodingKeys
- .reading
- .custom
- PlayTimeActivityCalendar
- BoardLens
- CareerBracketCanvas
- .caption
- MatchLiveActivityViews.swift
- Phase
- PlayTimeLabel
- CodingKeys
- CareerCalendarView
- MatchScoreBanner
- GhostKind
- Match
- Setting
- Probe
- SkillChart
- HistoryModeFilter
- PreviewSupport
- MatchDetailPage
- CodingKeys
- CodingKeys
- Opening
- Transaction
- StatsPeriod
- MatchView
- Mode
- FriendFindView
- ProfileCardButtonStyle
- VoiceScoreListener
- MatchSettingsSheet
- APIConnection
- CareerAvatar
- HomeActivityCard
- TouchDownControl
- PairDataset
- Kind
- PopGestureLock
- Event
- DecidingLegStarterView
- FriendPickerSheet
- BotPortrait
- View
- CommentaryCueTests
- pairs.py
- CareerRowPressStyle
- ClipFilter
- ProfileView.swift
- ContentState
- CalibrationDemo
- .playedMatch
- Theme.swift
- ShakeView
- .player
- MatchTabAccessory
- TrainingSetupView
- SeededRandom
- RivalSummary
- .parse
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- Bool
- BoardDataset
- ProfileFriendsCard
- GhostCategory
- .likelyFixes
- FriendLink
- board.py
- ShareSheet
- String
- ProfileView.swift
- MatchScoreline
- OnlineHistoryRecord
- Equatable
- CodingKeys
- MatchLiveActivityWidget
- ProfilePhotoUpdate
- .percentSlider
- README.md
- SwiftUI
- MapState
- BotStatistics
- .subscript
- PlayerStatsView.swift
- MatchScoreboard
- Kind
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
- `Postup` --references--> `BoardPointTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/BoardPointTests.swift
- `Postup` --references--> `DartTipTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/DartTipTests.swift
- `.body` --calls--> `MatchView`  [INFERRED]
  Dartiqo/Features/Online/OnlineRoomView.swift → Dartiqo/Features/Match/MatchView.swift
- `CompactScore` --references--> `String`  [EXTRACTED]
  DartiqoLiveActivity/MatchLiveActivityWidget.swift → Dartiqo/Features/Career/CareerTournamentView.swift

## Import Cycles
- None detected.

## Communities (232 total, 31 thin omitted)

### Community 0 - "CameraScoreView"
Cohesion: 0.07
Nodes (31): BoardCalibration, .cameraSpace, .isCalibrated, .isCameraMapped, BoardFitCanvas, CameraHit, .needsCheck, CameraHitChips (+23 more)

### Community 1 - "CareerHeroPanel"
Cohesion: 0.11
Nodes (16): CareerHeroPanel, .body, .rankSide, MoneyCounter, .animatableData, .body, .text, RankCounter (+8 more)

### Community 2 - "AppStore"
Cohesion: 0.05
Nodes (31): .content, AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .cameraAccuracy, .commentator (+23 more)

### Community 3 - "Dart"
Cohesion: 0.05
Nodes (14): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .targets, .summary, .thrownDarts (+6 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.13
Nodes (18): triples, singles, RGB, .color, SegmentRoseChart, .accessibilitySummary, .body, .bullBadge (+10 more)

### Community 5 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 6 - "SetupView"
Cohesion: 0.05
Nodes (45): GameMode, .tileColors, OnlineSetupMode, SetupStep, game, opening, rules, .title (+37 more)

### Community 7 - "CameraSession"
Cohesion: 0.08
Nodes (9): VisionMode, calibrate, score, .body, .cameraLayer, CameraSession, .maxZoom, FrameRelay (+1 more)

### Community 9 - "GhostOffer"
Cohesion: 0.08
Nodes (25): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+17 more)

### Community 10 - "OnlineSession"
Cohesion: 0.14
Nodes (6): OnlineLobbySettings, OnlineSession, .api, OnlineLiveMatch, .body, .body

### Community 11 - "TrainingRun"
Cohesion: 0.18
Nodes (14): TrainingAssignment, TrainingFeedback, advance, bust, checkout, halved, hit, life (+6 more)

### Community 12 - "OutRule"
Cohesion: 0.19
Nodes (3): BotCheckoutEngine, BotProfile, BotTargetSelector

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (40): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .presets (+32 more)

### Community 14 - "DartWatch"
Cohesion: 0.10
Nodes (16): Sampler, DartBlobs, Scan, Tip, DartWatch, Absorb, dart, fresh (+8 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.06
Nodes (29): TrainingAction, dart, ready, ScoringSurface, board, camera, grid, .icon (+21 more)

### Community 16 - "CareerLiveSimView"
Cohesion: 0.09
Nodes (18): CareerLiveSimView, .api, .body, .content, DuelRow, .id, .leader, .split (+10 more)

### Community 17 - "BotPlayingStyle"
Cohesion: 0.05
Nodes (21): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+13 more)

### Community 18 - "CareerCreateView"
Cohesion: 0.09
Nodes (14): ListResponse, CareerSummary, CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body (+6 more)

### Community 19 - "BoardCalibrationView"
Cohesion: 0.04
Nodes (36): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+28 more)

### Community 20 - "VisitLog"
Cohesion: 0.08
Nodes (29): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, ThrowRow (+21 more)

### Community 21 - "OnlineRoomView"
Cohesion: 0.10
Nodes (7): OnlineCompletion, OnlineRoomView, .leaveAction, .leaveTitle, .lobbyChrome, .match, .title

### Community 22 - "CareerStore"
Cohesion: 0.04
Nodes (63): .months, CareerNewsSheet, .buttons, CareerDateBadge, .body, CareerDateSheet, .body, CareerDecisionCard (+55 more)

### Community 23 - "View"
Cohesion: 0.12
Nodes (14): BarItem, .id, BarList, .body, czech(), MatchDetailView, .body, .detailToolbar (+6 more)

### Community 24 - "HistoryResultFilter"
Cohesion: 0.13
Nodes (16): .label, HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips (+8 more)

### Community 25 - "HeadToHeadStandingView"
Cohesion: 0.07
Nodes (28): HeadToHeadStandingView, .boardsCard, .body, .cardFill, .debutMark, .debutNote, .header, .headerStroke (+20 more)

### Community 26 - "TrainingDefinition"
Cohesion: 0.10
Nodes (11): TrainingEngine, TrainingConfig, TrainingSession, .trainingAccuracy, .trainingPlayed, TrainingHistoryMonth, .hitOrMiss, .projection (+3 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (30): CareerFinance, PrizeMoney, Sponsor, CareerMoneyView, .body, Flow, .id, Point (+22 more)

### Community 28 - "Foundation"
Cohesion: 0.12
Nodes (5): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartThrowSimulator

### Community 29 - "Path"
Cohesion: 0.25
Nodes (5): Path, .body, BoardFace, .body, .body

### Community 30 - "CareerMatchResult"
Cohesion: 0.09
Nodes (15): sets, CareerMatchView, .body, CareerMatchResult, .background, .body, .currentScore, .detail (+7 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.05
Nodes (52): ClosedRange, .modeBar, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData, Pin (+44 more)

### Community 32 - "CareerStore"
Cohesion: 0.05
Nodes (51): NewsResponse, CareerNewsItem, ArenaScene, .body, .palette, .symbol, .symbolStyle, CareerArticle (+43 more)

### Community 33 - "dataset.py"
Cohesion: 0.11
Nodes (17): background(), board_from_image(), dart_mask(), directional_blur(), disc(), photometric(), photometric_pair(), recolour() (+9 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.07
Nodes (32): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingHomeView (+24 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "SeatDraft"
Cohesion: 0.19
Nodes (4): GamePreset, Match, SeatDraft, .ghostSeat

### Community 37 - "ContributionGrid"
Cohesion: 0.12
Nodes (19): PlayTime, .activeDays, .busiestDay, Components, ContributionCell, .id, ContributionGrid, ContributionWeek (+11 more)

### Community 38 - "Int"
Cohesion: 0.09
Nodes (6): BoardDetailSelection, .id, MatchColors, .matchCovers, .pauseCoverPresented, .progressSheet

### Community 39 - ".make"
Cohesion: 0.26
Nodes (5): PlayerLevel, .growthLabel, .level, .levelProgress, PlayerLevelTests

### Community 40 - "BoardGeometry"
Cohesion: 0.06
Nodes (16): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardDetection, .score (+8 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "CareerRoute"
Cohesion: 0.14
Nodes (13): CareerNextMatchCard, .body, .format, .header, .versus, .when, CareerText, CareerUpNextCard (+5 more)

### Community 43 - "FriendsView"
Cohesion: 0.13
Nodes (13): FriendCopy, .subtitle, FriendsProfileEntry, .body, .incoming, .incomingLabel, FriendsView, .hub (+5 more)

### Community 44 - "RivalRow"
Cohesion: 0.09
Nodes (27): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .rivals (+19 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.12
Nodes (8): .activeMatch, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID, RemoteUpdate, .yourTurn

### Community 46 - "GameConfig"
Cohesion: 0.05
Nodes (36): .inputDescription, GameConfig, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs (+28 more)

### Community 47 - "Sendable"
Cohesion: 0.14
Nodes (9): TipSamples, .count, Found, Kind, added, corrected, Point, Record (+1 more)

### Community 48 - "Checkout"
Cohesion: 0.11
Nodes (12): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+4 more)

### Community 49 - "RootView"
Cohesion: 0.07
Nodes (19): AppSection, home, play, training, DartiqoPersonHit, JSONDocument, .readableContentTypes, BiometryKind (+11 more)

### Community 50 - "MatchCompletionLedger"
Cohesion: 0.15
Nodes (12): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+4 more)

### Community 51 - "GhostPickerSheet"
Cohesion: 0.11
Nodes (14): GhostInfoSheet, .body, .intro, GhostPickerSheet, .body, .canConfirm, .catalogOffers, .confirmBar (+6 more)

### Community 52 - "HistoryView"
Cohesion: 0.10
Nodes (18): czechCount(), HistoryMonth, HistoryPressStyle, HistoryView, .archiveEmpty, .deleteAlertMessage, .deleteAlertTitle, .deleteConfirmTitle (+10 more)

### Community 53 - "CoinTossView"
Cohesion: 0.11
Nodes (20): .currentPlayer, Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront() (+12 more)

### Community 54 - "Aim"
Cohesion: 0.08
Nodes (29): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+21 more)

### Community 55 - "RivalKey"
Cohesion: 0.20
Nodes (3): RivalKey, .id, HeadToHeadTests

### Community 56 - ".body"
Cohesion: 0.08
Nodes (6): DartiqoApp, .body, TokenStore, MatchSync, LogoutConfirmation, View

### Community 57 - "Double"
Cohesion: 0.08
Nodes (20): .tiltRatio, Double, Homography, BoardDetector, Number, Ray, Run, .isPure (+12 more)

### Community 58 - "DartShot"
Cohesion: 0.12
Nodes (10): DartPhotoPicker, .body, .pinch, DartPhotoSheet, .manualBoard, .offersMiss, .showsPresets, .tip (+2 more)

### Community 59 - "HeadToHead"
Cohesion: 0.10
Nodes (21): H2HOutcome, draw, .id, loss, .short, .title, win, H2HSide (+13 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.10
Nodes (17): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .hero (+9 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.11
Nodes (14): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+6 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.12
Nodes (14): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, MatchPoint, .winRate, PlayerStatsView (+6 more)

### Community 64 - "CareerSkill"
Cohesion: 0.10
Nodes (28): CareerMatchAnalyzer, CareerMatchSample, .checkoutPct, CareerSkill, .id, CareerSkillDetailSheet, .body, .current (+20 more)

### Community 65 - "TapOrHoldControl"
Cohesion: 0.14
Nodes (7): .actionGrid, TapOrHoldControl, Phase, dragged, held, pressing, TapOrHoldOverlay

### Community 66 - "CareerTimeTravelView"
Cohesion: 0.07
Nodes (22): AnyTransition, .tearOff, CalendarSheet, .body, CareerTimeTravelView, .body, .calendar, .days (+14 more)

### Community 67 - "TrainingCenterView"
Cohesion: 0.09
Nodes (18): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+10 more)

### Community 70 - "FriendRecordView"
Cohesion: 0.20
Nodes (3): VisionNetwork, .isAvailable, Output

### Community 71 - "SetupDraft"
Cohesion: 0.09
Nodes (26): SetupDraft, .includesMe, Avatar, .body, Theme, .header, .hero, PlayView (+18 more)

### Community 72 - "Decodable"
Cohesion: 0.06
Nodes (63): AchievementsResponse, ArticleResponse, Empty, Player, SimLeg, SimStats, Simulation, Thrown (+55 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.06
Nodes (29): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+21 more)

### Community 75 - "View"
Cohesion: 0.14
Nodes (19): CompareRow, .id, .leader, .split, CompareTable, .body, DuelCard, .body (+11 more)

### Community 76 - ".adoptLocalServer"
Cohesion: 0.17
Nodes (5): ServerConfig, SocialProvider, apple, google, .title

### Community 78 - "train.py"
Cohesion: 0.10
Nodes (9): main(), Block, conv(), decode(), Deployed, DeployedPair, focal_loss(), PointNet (+1 more)

### Community 80 - "DartTipTests"
Cohesion: 0.05
Nodes (25): BoardReference, DartFusion, Pick, .sure, Source, model, shape, DartTipModel (+17 more)

### Community 81 - "LoginView"
Cohesion: 0.08
Nodes (22): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+14 more)

### Community 82 - "Friend"
Cohesion: 0.19
Nodes (12): .dateText, .streakToolbarButton, StreakDay, .id, StreakSheet, .body, .days, .hero (+4 more)

### Community 83 - "Identifiable"
Cohesion: 0.04
Nodes (60): CalibrationGauge, .id, .isGood, H2HFormPoint, EntryStyle, darts, .id, .title (+52 more)

### Community 84 - "GameMode"
Cohesion: 0.17
Nodes (10): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+2 more)

### Community 85 - "CareerTournamentView"
Cohesion: 0.07
Nodes (17): CareerText, CareerText, Array, CareerMatchRow, .body, CareerTournamentDetail, .userResult, CareerTournamentInfoSheet (+9 more)

### Community 86 - "OnlineRoomView"
Cohesion: 0.09
Nodes (25): LobbyPanel, OnlineCapsuleButton, .body, OnlineHeader, .body, OnlineNotice, .body, OnlinePill (+17 more)

### Community 87 - "Commentator"
Cohesion: 0.11
Nodes (17): Commentator, custom, .id, system, .title, .body, CommentaryCopy, CommentaryStudioLink (+9 more)

### Community 88 - "BullOffView"
Cohesion: 0.17
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "evaluate.py"
Cohesion: 0.13
Nodes (13): score(), boards(), main(), outcomes(), pair_line(), pair_outcomes(), phantom(), evaluate_board() (+5 more)

### Community 90 - "HomeView.swift"
Cohesion: 0.07
Nodes (32): .body, AnimatedLogo, .body, CountingNumber, .animatableData, .body, FeaturePreview, .body (+24 more)

### Community 91 - "SIMD2"
Cohesion: 0.16
Nodes (6): BoardGrid, DartAxis, Pose, .label, .body, CameraFeed

### Community 92 - "SettingsView.swift"
Cohesion: 0.04
Nodes (64): .hallMenu, AccountView, .body, CalibrationPage, .body, .calibration, .mapped, .statusCard (+56 more)

### Community 93 - "DartiqoAccount"
Cohesion: 0.15
Nodes (5): DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing

### Community 95 - "IslandPullRefresh"
Cohesion: 0.15
Nodes (12): IslandBlob, .animatableData, .body, IslandPull, IslandPullRefresh, .ballCenter, .body, .drop (+4 more)

### Community 96 - "PlayTime"
Cohesion: 0.17
Nodes (12): .monthBars, PlayTimeDetailView, .body, .kindBreakdown, .longestList, .weekdayBreakdown, .weekdayRows, .window (+4 more)

### Community 98 - "FriendRecordView"
Cohesion: 0.17
Nodes (7): FriendCardModifier, .radius, FriendRecordView, .body, .name, .theirFirst, View

### Community 99 - "StatsView.swift"
Cohesion: 0.07
Nodes (30): historyDay(), HistoryGroupRowStyle, HistoryOrder, .id, newest, oldest, .symbol, .title (+22 more)

### Community 100 - "ProfileDotPulse"
Cohesion: 0.10
Nodes (16): FriendFace, .body, .tint, ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile (+8 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - ".pixel"
Cohesion: 0.14
Nodes (5): BoardImage, FrameWarp, Planes, DartShot, .body

### Community 103 - "MatchUpload"
Cohesion: 0.26
Nodes (10): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+2 more)

### Community 104 - "DateRangeSheet"
Cohesion: 0.17
Nodes (8): DateRangeSheet, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today, .weekdaySymbols

### Community 105 - "TrainingXPBreakdown"
Cohesion: 0.21
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 106 - "BotChoice"
Cohesion: 0.10
Nodes (9): BotChoice, .isCustom, Gaussian, ResolvedBot, .isCustom, BotPickerTarget, FriendPickerTarget, .openSeatTile (+1 more)

### Community 107 - "CommentaryLibrary"
Cohesion: 0.13
Nodes (8): MainTabView, .body, CommentaryLibrary, .commentaryCount, ProfileZoomHost, .closeButton, .micButton, .profile

### Community 108 - "OnlineJoinView"
Cohesion: 0.14
Nodes (9): OnlineJoinView, .codeField, .complete, .joinBar, OnlineRoute, create, edit, join (+1 more)

### Community 109 - "AvatarPicker"
Cohesion: 0.12
Nodes (15): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+7 more)

### Community 110 - "ClassicTrainingSetupView"
Cohesion: 0.17
Nodes (13): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, TrainingSettingCard, .body, TrainingSetupDestination (+5 more)

### Community 111 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 112 - "BoardCalibrationTests"
Cohesion: 0.08
Nodes (10): BoardMapper, .isReady, .quality, CalibrationPoints, CalibrationQuality, BoardLabels, .verifySections, BoardCalibrationTests (+2 more)

### Community 113 - "LiveMatchState"
Cohesion: 0.14
Nodes (6): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, LiveMatchStateTests

### Community 114 - "TouchDartboard"
Cohesion: 0.18
Nodes (4): .body, BoardInteractionModifier, TouchDartboard, .body

### Community 115 - "TrainingCoach"
Cohesion: 0.16
Nodes (4): TrainingCoach, TrainingRecommendation, .id, TrainingRNG

### Community 116 - "CommentaryCue"
Cohesion: 0.05
Nodes (42): samples, CommentaryCue, .all, bust, celebration180, checkout, .detail, .id (+34 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "TrainingCenterView"
Cohesion: 0.08
Nodes (22): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingDefinition, TrainingOptions (+14 more)

### Community 119 - "QuickPlaySheet"
Cohesion: 0.39
Nodes (4): QuickPlayOption, QuickPlaySheet, .body, .options

### Community 120 - ".rulesStep"
Cohesion: 0.32
Nodes (3): .rulesStep, .scoreOnlyCard, .tournamentFormats

### Community 121 - "CodingKeys"
Cohesion: 0.18
Nodes (9): VoiceScoreCommand, bust, darts, total, VoiceScoreMode, darts, .id, .title (+1 more)

### Community 122 - "Foundation"
Cohesion: 0.09
Nodes (9): CoreGraphics, CoreML, CoreVideo, Dartiqo, DartiqoTests, ImageIO, simd, Testing (+1 more)

### Community 123 - "InactivityLockTests"
Cohesion: 0.11
Nodes (11): RootView, .body, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, .lockGrace, InactivityLock (+3 more)

### Community 124 - "GameOutcome"
Cohesion: 0.08
Nodes (26): .score, GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill (+18 more)

### Community 125 - "CareerAPI"
Cohesion: 0.06
Nodes (47): CareerAPI, AbilityPreview, AutoplayResponse, Result, Failure, ForecastResponse, MatchResponse, StateResponse (+39 more)

### Community 126 - "BotLevel"
Cohesion: 0.17
Nodes (12): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+4 more)

### Community 127 - "OnlineMatch"
Cohesion: 0.09
Nodes (9): APIError, badServer, .errorDescription, network, server, unauthorized, DartiqoAPI, Response (+1 more)

### Community 128 - "FriendEditView"
Cohesion: 0.11
Nodes (16): Contacts, ContactsUI, FriendCreateView, .body, .canSave, Field, email, name (+8 more)

### Community 130 - "RecentGamesCard"
Cohesion: 0.13
Nodes (16): HistoryDeleteTarget, .id, match, training, .detailHero, outcome(), RecentGamesCard, .allRow (+8 more)

### Community 131 - "NormPoint"
Cohesion: 0.13
Nodes (10): BoardAnchors, .outers, .anchors, .draft, BoardRings, LinearSolve, NormPoint, .isUsable (+2 more)

### Community 132 - "Configuration"
Cohesion: 0.18
Nodes (3): AnyPrimitiveButtonStyle, TrainingRowPressStyle, TrainingTilePressStyle

### Community 133 - "Color"
Cohesion: 0.13
Nodes (14): DartChip, .body, .tint, HistoryHeroStyle, HistoryStatCell, .body, RateRing, .body (+6 more)

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "LegCeremonyView"
Cohesion: 0.06
Nodes (34): LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body, .checkoutCard (+26 more)

### Community 136 - "MatchCompletionTests"
Cohesion: 0.16
Nodes (3): Profile, .body, MatchCompletionTests

### Community 137 - "Coordinator"
Cohesion: 0.19
Nodes (4): ContactPicker, Coordinator, Draft, ImportedContact

### Community 138 - "CodingKeys"
Cohesion: 0.18
Nodes (11): CodingKeys, activeMatchId, career, finance, nextTournament, pendingDecision, player, rankings (+3 more)

### Community 139 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 140 - ".custom"
Cohesion: 0.13
Nodes (11): .averageText, .tuning, BotDifficulty, Blend, Level, .horizontalDispersion, .id, .singleSigma (+3 more)

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.35
Nodes (5): PlayTimeActivityCalendar, .body, MonthGroup, .visibleHint, .yearMonthTotals

### Community 142 - "BoardLens"
Cohesion: 0.20
Nodes (9): BoardLens, fields, .id, impacts, .symbol, .title, BoardLensPicker, .body (+1 more)

### Community 143 - "CareerBracketCanvas"
Cohesion: 0.05
Nodes (44): CameraPreview, PreviewView, .layerClass, .videoPreviewLayer, Array, BracketCard, .body, BracketConnectors (+36 more)

### Community 144 - ".caption"
Cohesion: 0.07
Nodes (25): .expanded, AppFont, .score, PrimaryButton, .header, .header, .missing, DartFixChips (+17 more)

### Community 145 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 146 - "Phase"
Cohesion: 0.29
Nodes (7): Phase, askingPermission, idle, listening, preparing, recognizing, unavailable

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, email, id, last, matchCompletion, photo, profileRevision, username (+1 more)

### Community 149 - "CareerCalendarView"
Cohesion: 0.17
Nodes (12): CalendarResponse, CareerCalendarItem, .isMine, .month, CareerCalendarView, .body, .emptyText, .emptyTitle (+4 more)

### Community 150 - "MatchScoreBanner"
Cohesion: 0.31
Nodes (5): HistoryTabs, .body, MatchScoreBanner, .body, .tint

### Community 151 - "GhostKind"
Cohesion: 0.12
Nodes (16): GhostKind, beatPB, best, .catalog, .category, .detail, .id, last (+8 more)

### Community 152 - "Match"
Cohesion: 0.25
Nodes (3): Match, .currentDarts, .liveProjection

### Community 153 - "Setting"
Cohesion: 0.25
Nodes (8): Setting, accuracy, checkoutHint, darts, descent, level, rounds, target

### Community 154 - "Probe"
Cohesion: 0.11
Nodes (3): LocalServerDiscovery, Probe, Network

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
Cohesion: 0.11
Nodes (19): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+11 more)

### Community 160 - "CodingKeys"
Cohesion: 0.29
Nodes (6): CodingKeys, invites, lobbies, lobbyInvites, match, message

### Community 161 - "Opening"
Cohesion: 0.14
Nodes (11): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+3 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "MatchView"
Cohesion: 0.04
Nodes (32): MatchView, .appIsActive, .body, .botIsThrowing, .botTaskKey, .ceremonyChromeGap, .clockRuns, .correctionCover (+24 more)

### Community 165 - "Mode"
Cohesion: 0.29
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

### Community 166 - "FriendFindView"
Cohesion: 0.24
Nodes (7): DirectoryPerson, .fullName, fetchedAvatar(), FriendFindView, .body, .localHits, .ready

### Community 167 - "ProfileCardButtonStyle"
Cohesion: 0.29
Nodes (3): ProfileCardButtonStyle, .body, ProfileRowButtonStyle

### Community 168 - "VoiceScoreListener"
Cohesion: 0.10
Nodes (3): RecorderFinishProxy, VoiceScoreListener, .isListening

### Community 169 - "MatchSettingsSheet"
Cohesion: 0.09
Nodes (21): AverageScope, .detail, hidden, .id, leg, match, perLeg, .symbol (+13 more)

### Community 171 - "CareerAvatar"
Cohesion: 0.17
Nodes (6): CareerAvatar, .body, .hue, .initials, CareerProfileView, .panelDivider

### Community 174 - "PairDataset"
Cohesion: 0.11
Nodes (8): apply(), dart_style(), PairDataset, pose(), read_image(), DetailedPairs, pairs(), random_pose()

### Community 175 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 177 - "Event"
Cohesion: 0.40
Nodes (5): Event, bust, dart, leg, visit

### Community 178 - "DecidingLegStarterView"
Cohesion: 0.09
Nodes (23): DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick, random (+15 more)

### Community 179 - "FriendPickerSheet"
Cohesion: 0.22
Nodes (7): .actions, .asPicked, FriendPickerSheet, .body, .full, PickedFriend, .body

### Community 180 - "BotPortrait"
Cohesion: 0.13
Nodes (7): .levelScrubber, .readingSummary, BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 183 - "pairs.py"
Cohesion: 0.19
Nodes (7): os, main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 184 - "CareerRowPressStyle"
Cohesion: 0.33
Nodes (3): .newCareerCard, CareerRowPressStyle, CareerTilePressStyle

### Community 185 - "ClipFilter"
Cohesion: 0.29
Nodes (7): ClipFilter, all, .id, missing, ready, .symbol, .title

### Community 186 - "ProfileView.swift"
Cohesion: 0.17
Nodes (14): TrainingAchievements, Milestone, .id, MilestonesView, .body, ProfileRows, .body, ProfileStatsCard (+6 more)

### Community 187 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 188 - "CalibrationDemo"
Cohesion: 0.32
Nodes (3): CalibrationDemo, Frame, .isOn

### Community 190 - "Theme.swift"
Cohesion: 0.14
Nodes (10): DartboardArt, EmptyCard, .body, Eyebrow, .body, StatTile, .body, Surface (+2 more)

### Community 191 - "ShakeView"
Cohesion: 0.23
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 192 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 193 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 194 - "TrainingSetupView"
Cohesion: 0.15
Nodes (11): TrainingChartsView, .body, .points, TrainingDayPoint, .id, TrainingPlanView, .body, .form (+3 more)

### Community 196 - "RivalSummary"
Cohesion: 0.29
Nodes (5): ProfileHeadToHeadCard, .body, .total, ProfilePhoto, RivalSummary

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 200 - "Bool"
Cohesion: 0.16
Nodes (14): .stage, LivePop, .color, DailyChallengeSheet, .body, HomeRing, .body, .dailyToolbarButton (+6 more)

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 202 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 203 - "GhostCategory"
Cohesion: 0.25
Nodes (8): GhostCategory, day, form, .id, match, record, smart, .title

### Community 205 - "FriendLink"
Cohesion: 0.12
Nodes (19): FriendBook, FriendLink, FriendActionButton, .body, FriendBanner, .body, FriendDirectory, .ready (+11 more)

### Community 210 - "ProfileView.swift"
Cohesion: 0.15
Nodes (16): AvatarPressStyle, ProfileBadge, .body, .initials, ProfileBadgeRays, .body, ProfileChrome, ProfileGlassBadge (+8 more)

### Community 211 - "MatchScoreline"
Cohesion: 0.60
Nodes (3): MatchScoreline, .body, .order

### Community 212 - "OnlineHistoryRecord"
Cohesion: 0.33
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 213 - "Equatable"
Cohesion: 0.06
Nodes (54): ClockStyle, any, .id, .title, TrainingPhase, memorize, scoring, AccountUser (+46 more)

### Community 214 - "CodingKeys"
Cohesion: 0.20
Nodes (10): CodingKeys, doubleIn, format, handicaps, legsToWin, mode, options, outRule (+2 more)

### Community 215 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 216 - "ProfilePhotoUpdate"
Cohesion: 0.50
Nodes (4): ProfilePhotoUpdate, clear, dataURL, unchanged

### Community 219 - "SwiftUI"
Cohesion: 0.08
Nodes (17): ActivityKit, AVFoundation, Combine, EnvironmentValues, Notification.Name, StudioGroup, .body, StudioPressStyle (+9 more)

### Community 220 - "MapState"
Cohesion: 0.25
Nodes (8): MapState, .color, lost, off, rough, .spoken, starting, tracked

### Community 225 - "PlayerStatsView.swift"
Cohesion: 0.21
Nodes (8): Charts, BlockLabelStyle, HeatmapView, .body, .playTime, PlayTimeCard, .body, playTimeFact()

### Community 226 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

### Community 227 - "Kind"
Cohesion: 0.29
Nodes (7): Kind, consistency, deciding, finishing, mental, pressure, scoring

### Community 231 - "ScoreEntryError"
Cohesion: 0.11
Nodes (18): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+10 more)

### Community 232 - "Tab"
Cohesion: 0.33
Nodes (6): Tab, calendar, money, overview, player, rankings

### Community 240 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

## Knowledge Gaps
- **1203 isolated node(s):** `.body`, `.body`, `.body`, `.body`, `.body` (+1198 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1681 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **31 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `CareerAPI` to `CameraScoreView`, `CareerHeroPanel`, `AppStore`, `Dart`, `SegmentRoseChart`, `HeadToHeadPregameView`, `SetupView`, `GhostOffer`, `OnlineSession`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `CareerLiveSimView`, `BotPlayingStyle`, `CareerCreateView`, `BoardCalibrationView`, `VisitLog`, `OnlineRoomView`, `CareerStore`, `View`, `HistoryResultFilter`, `HeadToHeadStandingView`, `TrainingDefinition`, `CareerMoneyView`, `Path`, `CareerMatchResult`, `SetupView.swift`, `CareerStore`, `TrainingHomeView`, `TrainingKind`, `SeatDraft`, `ContributionGrid`, `Int`, `.make`, `BoardGeometry`, `.award`, `CareerRoute`, `FriendsView`, `RivalRow`, `OnlineMatchLink`, `GameConfig`, `Sendable`, `Checkout`, `RootView`, `MatchCompletionLedger`, `GhostPickerSheet`, `HistoryView`, `CoinTossView`, `Aim`, `RivalKey`, `.body`, `DartShot`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `CareerSkill`, `CareerTimeTravelView`, `TrainingCenterView`, `.data`, `FriendRecordView`, `SetupDraft`, `Decodable`, `CelebrationFillGIF`, `CheckoutStats`, `View`, `.adoptLocalServer`, `CommentaryTakeRecorder`, `DartTipTests`, `LoginView`, `Friend`, `Identifiable`, `GameMode`, `CareerTournamentView`, `OnlineRoomView`, `Commentator`, `BullOffView`, `HomeView.swift`, `SettingsView.swift`, `DartiqoAccount`, `PlayTime`, `MatchLiveActivity`, `FriendRecordView`, `StatsView.swift`, `ProfileDotPulse`, `MatchLiveActivityWidget.swift`, `MatchUpload`, `DateRangeSheet`, `TrainingXPBreakdown`, `BotChoice`, `CommentaryLibrary`, `OnlineJoinView`, `AvatarPicker`, `ClassicTrainingSetupView`, `Int`, `BoardCalibrationTests`, `LiveMatchState`, `TouchDartboard`, `TrainingCoach`, `CommentaryCue`, `MakersNoteView.swift`, `TrainingCenterView`, `QuickPlaySheet`, `.rulesStep`, `CodingKeys`, `GameOutcome`, `BotLevel`, `OnlineMatch`, `RecentGamesCard`, `NormPoint`, `Color`, `LegCeremonyView`, `MatchCompletionTests`, `Coordinator`, `CodingKeys`, `.custom`, `PlayTimeActivityCalendar`, `BoardLens`, `CareerBracketCanvas`, `.caption`, `MatchLiveActivityViews.swift`, `Phase`, `PlayTimeLabel`, `CodingKeys`, `CareerCalendarView`, `MatchScoreBanner`, `GhostKind`, `Probe`, `SkillChart`, `HistoryModeFilter`, `MatchDetailPage`, `CodingKeys`, `CodingKeys`, `Opening`, `Transaction`, `StatsPeriod`, `MatchView`, `Mode`, `FriendFindView`, `VoiceScoreListener`, `MatchSettingsSheet`, `CareerAvatar`, `HomeActivityCard`, `Kind`, `DecidingLegStarterView`, `FriendPickerSheet`, `BotPortrait`, `View`, `CommentaryCueTests`, `ClipFilter`, `ProfileView.swift`, `ContentState`, `Theme.swift`, `.player`, `MatchTabAccessory`, `TrainingSetupView`, `RivalSummary`, `.parse`, `Bool`, `ProfileFriendsCard`, `GhostCategory`, `FriendLink`, `String`, `ProfileView.swift`, `MatchScoreline`, `OnlineHistoryRecord`, `Equatable`, `CodingKeys`, `ProfilePhotoUpdate`, `.percentSlider`, `MapState`, `PlayerStatsView.swift`, `MatchScoreboard`, `Kind`, `MatchClock`, `ScoreEntryError`, `.init`, `Kind`?**
  _High betweenness centrality (0.466) - this node is a cross-community bridge._
- **Are the 124 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 124 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.body`, `.body`, `.body` to the rest of the system?**
  _1203 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `CameraScoreView` be split into smaller, more focused modules?**
  _Cohesion score 0.07462686567164178 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `CameraScoreView`, `CareerHeroPanel`, `AppStore`, `Dart`, `SegmentRoseChart`, `HeadToHeadPregameView`, `CameraSession`, `GhostOffer`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `CareerLiveSimView`, `BotPlayingStyle`, `CareerCreateView`, `BoardCalibrationView`, `OnlineRoomView`, `View`, `HeadToHeadStandingView`, `TrainingDefinition`, `CareerMoneyView`, `Foundation`, `Path`, `CareerMatchResult`, `SetupView.swift`, `TrainingKind`, `SeatDraft`, `Int`, `.make`, `BoardGeometry`, `.award`, `CareerRoute`, `FriendsView`, `GameConfig`, `Sendable`, `MatchCompletionLedger`, `CoinTossView`, `Aim`, `DartShot`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `XCTestCase`, `CareerSkill`, `CareerTimeTravelView`, `TrainingCenterView`, `SetupDraft`, `Decodable`, `CheckoutStats`, `View`, `DartSample`, `DartTipTests`, `LoginView`, `Identifiable`, `CareerTournamentView`, `Commentator`, `HomeView.swift`, `SIMD2`, `SettingsView.swift`, `ScoringSetup`, `PlayTime`, `ProfileDotPulse`, `.pixel`, `MatchUpload`, `BotChoice`, `ClassicTrainingSetupView`, `BoardCalibrationTests`, `LiveMatchState`, `CommentaryCue`, `GameOutcome`, `CareerAPI`, `BotLevel`, `BoardGeometry`, `NormPoint`, `Color`, `LaunchView`, `LegCeremonyView`, `.reading`, `.custom`, `CareerBracketCanvas`, `.caption`, `SkillChart`, `Transaction`, `MatchView`, `CareerAvatar`, `View`, `ProfileView.swift`, `CalibrationDemo`, `TrainingSetupView`, `Bool`, `.likelyFixes`, `Equatable`, `.percentSlider`, `BotStatistics`?**
  _High betweenness centrality (0.194) - this node is a cross-community bridge._
- **Are the 24 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 24 INFERRED edges - model-reasoned connections that need verification._
- **Should `CareerHeroPanel` be split into smaller, more focused modules?**
  _Cohesion score 0.11076923076923077 - nodes in this community are weakly interconnected._