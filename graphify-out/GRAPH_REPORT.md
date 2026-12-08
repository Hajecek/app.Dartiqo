# Graph Report - design-league-search-5e0ce4  (2026-12-08)

## Corpus Check
- 234 files · ~362,013 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 17 file(s) not represented in the graph (top: .plist 6, (none) 2, .mlmodel 2)

## Summary
- 7133 nodes · 21761 edges · 225 communities (200 shown, 25 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 2070 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `f8307916`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- CameraScoreView
- Identifiable
- AppStore
- Dart
- SegmentRoseChart
- Aim
- SetupView
- LiveMatchState
- Painter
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
- OnlineMatch
- NormPoint
- CareerMoneyView
- Foundation
- BoardTrack
- VoiceScoreListener
- SetupView.swift
- CareerStore
- dataset.py
- TrainingHomeView
- TrainingKind
- Int
- PlayTime
- TrainingPlayView
- .make
- CareerProfileView
- .award
- ContentState
- CoinTossView
- View
- OnlineMatchLink
- GameConfig
- DartPhotoSheet
- Checkout
- OnlineRoomView
- TouchDownControl
- .body
- HistoryView
- OnlineRules
- RivalRow
- Color
- LoginView
- Double
- OnlineHistoryRecord
- IslandRefresh.swift
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- XCTestCase
- MatchCompletionLedger
- Avatar
- CareerMatchResult
- ClassicTrainingSetupView
- TrainingDefinition
- .data
- GhostPickerSheet
- Equatable
- TrainingSetupView
- CelebrationFillGIF
- CheckoutStats
- DoubleInsight
- HomeView.swift
- CommentaryTakeRecorder
- train.py
- DartiqoAccount
- GameMode
- PlayerStatsSheetController
- .dismiss
- CaseIterable
- HeadToHeadPregameView
- CareerTournamentView
- GameMode
- StatsView.swift
- BullOffView
- evaluate.py
- Bool
- CareerState
- SettingsView.swift
- Bool
- ScoringSetup
- CommentaryCue
- CareerSkill
- MatchLiveActivity
- CommentaryStudioView.swift
- MatchUpload
- ProfileDotPulse
- MatchLiveActivityWidget.swift
- LogoutConfirmation
- CheckoutStatsView
- DateRangeSheet
- ScoreEntryError
- RankedRulesSheet
- Configuration
- BotPortrait
- AvatarPicker
- CareerTimeTravelView
- ButtonStyle
- CommentaryRecordView
- ProfileView
- CareerCalendarItem
- TapOrHoldControl
- .fighterSide
- MakersNoteView.swift
- RecentGamesCard
- SIMD2
- TrainingXPBreakdown
- Opening
- Dartiqo
- .body
- RankedLeague
- ProfileView.swift
- FriendRecordView
- Equatable
- ShakeView
- RankedResultView
- MatchTabAccessory
- .player
- NormPoint
- FriendDirectory
- LaunchView
- LegCeremonyView
- ProfileBadge
- PlayTimeActivityCalendar
- CGFloat
- .reading
- CareerRoute
- RankedLeagueBoardView
- .tasks
- CommentaryCue
- CareerDefendingDecodeTests
- Int
- CodingKeys
- PlayTimeLabel
- Mode
- Match
- RankedSearchView
- RankedStanding
- MatchLiveActivityViews.swift
- RivalKey
- Color
- Kind
- LoginView
- .render
- .data
- RankedBadge
- InactivityLockTests
- .aim
- MatchView
- StatsPeriod
- View
- PreviewSupport
- StreakSheet
- TargetSeriesStatsSheet
- VisionNetwork
- HeadToHeadProfileEntry
- CodingKeys
- ZoomableDartboard
- Theme
- Match
- PairDataset
- DuelRow
- AppStore.swift
- LiveBoard
- MatchLiveActivityWidget
- HistoryResultFilter
- CameraSession
- PreviewView
- ViewModifier
- pairs.py
- .adoptLocalServer
- HomeAverageTrend
- MapState
- SkillRadar
- CareerRankingPage
- SkillChart
- SwiftUI
- .discoverLocalServer
- CGFloat
- DartiqoUITests
- CodingKeys
- GameConfig
- CareerSimulateSheet
- SeededRandom
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- Color
- BoardDataset
- SeatDraft
- OnlineLobbySettings
- ContributionGrid
- .isBust
- ProfileFriendsCard
- Level
- .aim
- DecidingLegStarterView
- HistoryRowPlace
- Phase
- .chart
- HomeActivityCard
- Tab
- .likelyFixes
- Kind
- Probe
- README.md
- .subscript
- HeadToHeadDetailView
- BotStatistics
- board.py
- MatchScoreboard
- MatchClock

## God Nodes (most connected - your core abstractions)
1. `AppStore` - 307 edges
2. `Dart` - 305 edges
3. `MatchView` - 244 edges
4. `SetupView` - 165 edges
5. `Theme` - 97 edges
6. `RankedSearchView` - 82 edges
7. `OutRule` - 80 edges
8. `GameConfig` - 79 edges
9. `StoredData` - 79 edges
10. `SetupDraft` - 72 edges

## Surprising Connections (you probably didn't know these)
- `Postup` --references--> `BoardPointTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/BoardPointTests.swift
- `Postup` --references--> `DartTipTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/DartTipTests.swift
- `Opravy z aplikace` --references--> `TipSamples`  [INFERRED]
  Tools/DartVision/README.md → Dartiqo/Core/Board/DartShot.swift
- `.divisions` --calls--> `RankedBadge`  [INFERRED]
  Dartiqo/Features/Ranked/RankedHomeView.swift → Dartiqo/Features/Ranked/RankedBadge.swift
- `.badges` --calls--> `RankedBadge`  [INFERRED]
  Dartiqo/Features/Ranked/RankedResultView.swift → Dartiqo/Features/Ranked/RankedBadge.swift

## Import Cycles
- None detected.

## Communities (225 total, 25 thin omitted)

### Community 0 - "CameraScoreView"
Cohesion: 0.08
Nodes (31): BoardCalibration, .cameraSpace, .isCalibrated, .isCameraMapped, .body, CameraHit, .needsCheck, CameraHitChips (+23 more)

### Community 1 - "Identifiable"
Cohesion: 0.05
Nodes (77): CareerAPI, AbilityPreview, AchievementsResponse, ArticleResponse, AutoplayResponse, Result, Empty, Failure (+69 more)

### Community 2 - "AppStore"
Cohesion: 0.05
Nodes (31): MainTabView, .content, AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .commentator (+23 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (12): Match, .currentDarts, .liveProjection, MatchOptions, .activeCricketNumbers, Dart, .id, .isValid (+4 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.06
Nodes (28): BoardGeometry, triples, singles, Path, .body, BoardFace, BoardInteractionModifier, TouchDartboard (+20 more)

### Community 5 - "Aim"
Cohesion: 0.07
Nodes (30): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+22 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (51): GameMode, .tileColors, PressScale, RuleMenuRow, SetupView, .advanceHint, .advanceSymbol, .advanceTitle (+43 more)

### Community 7 - "LiveMatchState"
Cohesion: 0.20
Nodes (5): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job

### Community 9 - "GhostOffer"
Cohesion: 0.09
Nodes (18): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+10 more)

### Community 10 - "AverageScope"
Cohesion: 0.09
Nodes (21): AverageScope, .detail, hidden, .id, leg, match, perLeg, .symbol (+13 more)

### Community 11 - "TrainingRun"
Cohesion: 0.26
Nodes (5): TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (39): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .presets (+31 more)

### Community 14 - "DartWatch"
Cohesion: 0.07
Nodes (20): Sampler, DartBlobs, Scan, Tip, DartWatch, Absorb, dart, fresh (+12 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.11
Nodes (9): DoubleTraining, TrainingEngine, TrainingConfig, TrainingSession, .trainingAccuracy, .trainingPlayed, .definition, DoubleTrainingTests (+1 more)

### Community 16 - "TrainingGoal"
Cohesion: 0.09
Nodes (16): TrainingCoach, .dailyPool, TrainingPlans, TrainingGoal, average, checkouts, complete, consistency (+8 more)

### Community 17 - "BotEngineTests"
Cohesion: 0.06
Nodes (20): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+12 more)

### Community 18 - "CareerSummary"
Cohesion: 0.08
Nodes (17): ListResponse, CareerSummary, CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body (+9 more)

### Community 19 - "OnlineSession"
Cohesion: 0.11
Nodes (8): .invitesSection, OnlineJoinView, .codeField, .complete, .joinBar, .progress, OnlineSession, .api

### Community 20 - "VisitLog"
Cohesion: 0.07
Nodes (33): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, Kind (+25 more)

### Community 21 - "Level"
Cohesion: 0.23
Nodes (4): BotDifficulty, Blend, BotThrowModel, .shownLevel

### Community 22 - "CareerState"
Cohesion: 0.04
Nodes (66): Ranking, .code, oom, protour, .short, .months, CareerDateBadge, .body (+58 more)

### Community 23 - "RankedHomeView"
Cohesion: 0.09
Nodes (17): RankedHomeView, .api, .body, .hero, .positionLine, .searchButton, .seasonTitle, .standing (+9 more)

### Community 24 - "CareerPlayerDetail"
Cohesion: 0.19
Nodes (9): CareerPlayerDetail, Attributes, Real, CareerStats, PhotoCredit, CareerMetric, .body, CareerPlayerView (+1 more)

### Community 25 - "OnlineMatch"
Cohesion: 0.08
Nodes (25): Dart, OnlineBoard, .thrownDarts, OnlineLobby, .playRules, OnlineMatch, .isHost, .isLive (+17 more)

### Community 26 - "NormPoint"
Cohesion: 0.05
Nodes (35): BoardAnchors, .outers, .anchors, .draft, BoardMapper, .isReady, .quality, BoardRings (+27 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.06
Nodes (40): CareerText, CareerFinance, PrizeMoney, Sponsor, LenientDictionary, CareerMoneyView, .body, Flow (+32 more)

### Community 28 - "Foundation"
Cohesion: 0.15
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, BotProfile, DartThrowSimulator

### Community 29 - "BoardTrack"
Cohesion: 0.08
Nodes (21): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+13 more)

### Community 30 - "VoiceScoreListener"
Cohesion: 0.05
Nodes (16): RecorderFinishProxy, VoiceScoreListener, .isListening, Phase, askingPermission, idle, listening, preparing (+8 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.06
Nodes (44): ClosedRange, .modeBar, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData, .body (+36 more)

### Community 32 - "CareerStore"
Cohesion: 0.05
Nodes (59): CareerNewsArticle, .summary, CareerNewsItem, CareerPlayersPage, ArenaScene, .body, .palette, .symbol (+51 more)

### Community 33 - "dataset.py"
Cohesion: 0.11
Nodes (17): background(), board_from_image(), dart_mask(), directional_blur(), disc(), photometric(), photometric_pair(), recolour() (+9 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.07
Nodes (32): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingHomeView (+24 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Int"
Cohesion: 0.13
Nodes (14): SetupDraft, .includesMe, QuickPlayOption, QuickPlaySheet, .body, .options, .canContinue, .coinTossPlayers (+6 more)

### Community 37 - "PlayTime"
Cohesion: 0.21
Nodes (6): MatchPoint, SoloSegment, BlockLabelStyle, .won, .playTime, .stats

### Community 38 - "TrainingPlayView"
Cohesion: 0.06
Nodes (29): AimTally, .id, .rate, TrainingAction, dart, ready, TrainingResult, TrainingXPBreakdownSheet (+21 more)

### Community 39 - ".make"
Cohesion: 0.19
Nodes (6): PlayerLevel, .growthLabel, TrainingAchievements, .level, .levelProgress, PlayerLevelTests

### Community 40 - "CareerProfileView"
Cohesion: 0.08
Nodes (15): CareerMatchView, .body, CareerProfileView, .body, .panelDivider, .body, CareerTimeBar, .action (+7 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 43 - "CoinTossView"
Cohesion: 0.11
Nodes (20): .currentPlayer, Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront() (+12 more)

### Community 44 - "View"
Cohesion: 0.08
Nodes (28): BoardLensPicker, .body, czech(), czechCount(), HeatBoard, HistoryDetailHeader, .body, HistorySection (+20 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.11
Nodes (9): .activeMatch, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .isRanked, .publicMatchID, RemoteUpdate (+1 more)

### Community 46 - "GameConfig"
Cohesion: 0.10
Nodes (20): .inputDescription, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentState, .isGhostTurn (+12 more)

### Community 47 - "DartPhotoSheet"
Cohesion: 0.04
Nodes (34): DartShot, TipSamples, .count, Found, Kind, added, corrected, Point (+26 more)

### Community 48 - "Checkout"
Cohesion: 0.13
Nodes (16): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, OutRule (+8 more)

### Community 49 - "OnlineRoomView"
Cohesion: 0.06
Nodes (31): OnlineCapsuleButton, .body, OnlineCompletion, OnlineHeader, .body, OnlineNotice, .body, OnlinePressScale (+23 more)

### Community 51 - ".body"
Cohesion: 0.08
Nodes (14): ModeInfoSheet, .beats, .body, .rules, SetupStep, game, opening, rules (+6 more)

### Community 52 - "HistoryView"
Cohesion: 0.08
Nodes (20): HistoryDeleteTarget, .id, match, training, HistoryMonth, HistoryView, .archiveEmpty, .deleteAlertMessage (+12 more)

### Community 53 - "OnlineRules"
Cohesion: 0.10
Nodes (20): ClockStyle, any, doubles, .id, .title, .summary, OnlineInvite, .rules (+12 more)

### Community 54 - "RivalRow"
Cohesion: 0.09
Nodes (20): H2HOutcome, draw, .id, loss, .short, .title, win, Kind (+12 more)

### Community 55 - "Color"
Cohesion: 0.11
Nodes (23): h2hCount(), H2HFace, H2HPanelLabel, .body, .body, H2HStandingBadge, .body, HeadToHeadPreviewCard (+15 more)

### Community 56 - "LoginView"
Cohesion: 0.14
Nodes (11): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, .body, .form (+3 more)

### Community 57 - "Double"
Cohesion: 0.07
Nodes (27): .tiltRatio, Double, Homography, BoardDetection, .score, BoardDetector, Number, Ray (+19 more)

### Community 58 - "OnlineHistoryRecord"
Cohesion: 0.23
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 59 - "IslandRefresh.swift"
Cohesion: 0.13
Nodes (14): EnvironmentValues, IslandBlob, .animatableData, .body, IslandDrop, IslandPull, IslandPullRefresh, .body (+6 more)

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
Cohesion: 0.10
Nodes (13): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+5 more)

### Community 65 - "Avatar"
Cohesion: 0.13
Nodes (20): Avatar, .header, .body, .body, CompareRow, .id, .leader, .split (+12 more)

### Community 66 - "CareerMatchResult"
Cohesion: 0.12
Nodes (12): CareerMatchResult, .background, .body, .currentScore, .detail, .footnote, .hero, .legs (+4 more)

### Community 67 - "ClassicTrainingSetupView"
Cohesion: 0.11
Nodes (22): ClassicTrainingSetupView, .body, .descent, ClassicTrainingSpec, Setting, accuracy, checkoutHint, darts (+14 more)

### Community 68 - "TrainingDefinition"
Cohesion: 0.05
Nodes (42): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, TrainingCategory, accuracy, adaptive (+34 more)

### Community 70 - "GhostPickerSheet"
Cohesion: 0.05
Nodes (39): GhostCategory, day, form, .id, match, record, smart, .title (+31 more)

### Community 71 - "Equatable"
Cohesion: 0.08
Nodes (31): AchievementUnlock, TrainingPlan, TrainingPlanItem, XPEvent, AccountUser, .fullName, AccountXP, Response (+23 more)

### Community 72 - "TrainingSetupView"
Cohesion: 0.19
Nodes (7): .playConfig, .scorePadNumbers, TrainingSetupView, .config, .cricketDefaults, .ghost, .options

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.10
Nodes (17): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+9 more)

### Community 75 - "DoubleInsight"
Cohesion: 0.07
Nodes (21): DoubleInsight, .id, .label, .percentText, .rate, TargetSeriesStats, .goalReachable, .goalReached (+13 more)

### Community 76 - "HomeView.swift"
Cohesion: 0.10
Nodes (22): CountingNumber, .animatableData, .body, FeaturePreview, .body, HomeCell, .body, HomeHero (+14 more)

### Community 78 - "train.py"
Cohesion: 0.10
Nodes (9): main(), Block, conv(), decode(), Deployed, DeployedPair, focal_loss(), PointNet (+1 more)

### Community 79 - "DartiqoAccount"
Cohesion: 0.08
Nodes (8): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, MatchSync

### Community 80 - "GameMode"
Cohesion: 0.09
Nodes (30): Charts, PlayTime, .activeDays, .busiestDay, Day, .id, Kind, .detail (+22 more)

### Community 81 - "PlayerStatsSheetController"
Cohesion: 0.15
Nodes (5): PlayerStatsSheetController, PlayerStatsSheetLock, PopGestureLock, Controller, ShareSheet

### Community 82 - ".dismiss"
Cohesion: 0.05
Nodes (31): Contacts, ContactsUI, DirectoryPerson, .fullName, ContactPicker, Coordinator, Draft, .asPicked (+23 more)

### Community 83 - "CaseIterable"
Cohesion: 0.07
Nodes (29): EntryStyle, darts, .id, .title, total, BoardLens, fields, .id (+21 more)

### Community 84 - "HeadToHeadPregameView"
Cohesion: 0.12
Nodes (14): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+6 more)

### Community 85 - "CareerTournamentView"
Cohesion: 0.07
Nodes (28): CareerPlayerRef, .isMe, CareerTournamentDetail, Reference, StandingRow, .id, Standings, Table (+20 more)

### Community 86 - "GameMode"
Cohesion: 0.17
Nodes (10): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+2 more)

### Community 87 - "StatsView.swift"
Cohesion: 0.12
Nodes (25): BarItem, .id, BarList, .body, historyDay(), .standingsCard, .detail, MatchTotals (+17 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "evaluate.py"
Cohesion: 0.13
Nodes (13): score(), boards(), main(), outcomes(), pair_line(), pair_outcomes(), phantom(), evaluate_board() (+5 more)

### Community 90 - "Bool"
Cohesion: 0.07
Nodes (14): VoiceScoreMode, darts, .id, .title, total, ScoringSurface, board, camera (+6 more)

### Community 91 - "CareerState"
Cohesion: 0.12
Nodes (15): AnyTransition, .tearOff, CalendarSheet, .body, .calendar, CareerTravelStage, .body, .pad (+7 more)

### Community 92 - "SettingsView.swift"
Cohesion: 0.04
Nodes (60): Commentator, custom, .id, system, .title, AccountView, .body, CalibrationPage (+52 more)

### Community 93 - "Bool"
Cohesion: 0.22
Nodes (6): Array, .body, .stage, LiveBanner, LivePop, .color

### Community 95 - "CommentaryCue"
Cohesion: 0.06
Nodes (26): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+18 more)

### Community 96 - "CareerSkill"
Cohesion: 0.14
Nodes (23): CareerMatchSample, .checkoutPct, CareerSkill, .id, CareerSkillDetailSheet, .body, .current, CareerSkillPage (+15 more)

### Community 98 - "CommentaryStudioView.swift"
Cohesion: 0.09
Nodes (22): .body, ClipFilter, all, .id, missing, ready, .symbol, .title (+14 more)

### Community 99 - "MatchUpload"
Cohesion: 0.18
Nodes (11): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+3 more)

### Community 100 - "ProfileDotPulse"
Cohesion: 0.14
Nodes (9): ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile, ProfileInfoRow, .body, ProfileRowLabel (+1 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 103 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 104 - "DateRangeSheet"
Cohesion: 0.14
Nodes (10): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+2 more)

### Community 105 - "ScoreEntryError"
Cohesion: 0.10
Nodes (20): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+12 more)

### Community 106 - "RankedRulesSheet"
Cohesion: 0.11
Nodes (19): RankedBonusRules, RankedEvent, promoted, relegated, shielded, void, RankedRules, RankedRulesSheet (+11 more)

### Community 107 - "Configuration"
Cohesion: 0.18
Nodes (3): AnyPrimitiveButtonStyle, HomePressStyle, HomeRowPressStyle

### Community 108 - "BotPortrait"
Cohesion: 0.17
Nodes (5): BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 109 - "AvatarPicker"
Cohesion: 0.12
Nodes (15): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+7 more)

### Community 110 - "CareerTimeTravelView"
Cohesion: 0.14
Nodes (7): CareerTimeTravelView, .body, .days, .header, .legend, Marker, .status

### Community 111 - "ButtonStyle"
Cohesion: 0.14
Nodes (12): TrainingCategory, .tileColors, TrainingCenterView, .divider, .header, .progressCard, .suggestionsSection, TrainingDaily (+4 more)

### Community 112 - "CommentaryRecordView"
Cohesion: 0.10
Nodes (18): samples, CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micButton, .micCaption (+10 more)

### Community 113 - "ProfileView"
Cohesion: 0.22
Nodes (6): AvatarPressStyle, ProfileHero, .body, .memberSince, ProfileView, .body

### Community 114 - "CareerCalendarItem"
Cohesion: 0.09
Nodes (25): CalendarResponse, .defenses, CareerCalendarItem, .defenses, .isMine, .month, CareerDefense, .id (+17 more)

### Community 115 - "TapOrHoldControl"
Cohesion: 0.16
Nodes (5): TapOrHoldControl, Phase, dragged, held, pressing

### Community 116 - ".fighterSide"
Cohesion: 0.13
Nodes (14): RankedSearchFeedback, RankedSearchPulse, .body, RankedSearchSweep, .body, .feedback, .middle, .radar (+6 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "RecentGamesCard"
Cohesion: 0.14
Nodes (13): HistoryPressStyle, .detailHero, outcome(), RecentGamesCard, .allRow, .body, .countLine, .entries (+5 more)

### Community 119 - "SIMD2"
Cohesion: 0.16
Nodes (6): BoardGrid, DartAxis, Pose, .label, .body, CameraFeed

### Community 120 - "TrainingXPBreakdown"
Cohesion: 0.14
Nodes (14): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak (+6 more)

### Community 121 - "Opening"
Cohesion: 0.20
Nodes (10): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+2 more)

### Community 122 - "Dartiqo"
Cohesion: 0.13
Nodes (6): CoreGraphics, CoreVideo, Dartiqo, ImageIO, simd, XCTest

### Community 123 - ".body"
Cohesion: 0.14
Nodes (15): AnimatedLogo, .body, HomeHeroBackground, .body, HomeView, .actionGrid, .averageText, .averageTrend (+7 more)

### Community 124 - "RankedLeague"
Cohesion: 0.07
Nodes (35): RankedChange, .after, .afterTitle, .before, .changedLeague, RankedFailure, RankedHistoryEntry, .change (+27 more)

### Community 125 - "ProfileView.swift"
Cohesion: 0.15
Nodes (18): Milestone, .id, MilestonesView, .body, ProfileCardButtonStyle, ProfileChrome, ProfileGroup, .body (+10 more)

### Community 126 - "FriendRecordView"
Cohesion: 0.14
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "Equatable"
Cohesion: 0.08
Nodes (16): APIError, badServer, .errorDescription, network, server, unauthorized, DartiqoAPI, ProfilePhotoUpdate (+8 more)

### Community 128 - "ShakeView"
Cohesion: 0.12
Nodes (5): CodePasteControl, PasteTarget, ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 129 - "RankedResultView"
Cohesion: 0.11
Nodes (17): RankedBonus, Kind, checkout, oneEighty, RankedResultView, .badges, .body, .bonuses (+9 more)

### Community 130 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 131 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 132 - "NormPoint"
Cohesion: 0.07
Nodes (7): BoardLabels, DartLearning, DartSample, .cameraAccuracy, BoardCalibrationTests, Scene, .frame

### Community 133 - "FriendDirectory"
Cohesion: 0.07
Nodes (34): FriendBook, FriendLink, FriendActionButton, .body, FriendBanner, .body, FriendCardModifier, .radius (+26 more)

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "LegCeremonyView"
Cohesion: 0.07
Nodes (31): CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body (+23 more)

### Community 136 - "ProfileBadge"
Cohesion: 0.16
Nodes (14): .body, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body, ProfileHeadToHeadCard (+6 more)

### Community 137 - "PlayTimeActivityCalendar"
Cohesion: 0.19
Nodes (9): HeatmapView, .body, PlayTimeActivityCalendar, .body, .monthBars, MonthGroup, .visibleHint, .yearMonthTotals (+1 more)

### Community 138 - "CGFloat"
Cohesion: 0.24
Nodes (13): AppIconPicker, .body, .dots, .icons, .selected, DartiqoIcon, .current, .preview (+5 more)

### Community 139 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 140 - "CareerRoute"
Cohesion: 0.11
Nodes (17): CareerNextMatchCard, .body, .format, .header, .versus, .when, CareerText, CareerUpNextCard (+9 more)

### Community 141 - "RankedLeagueBoardView"
Cohesion: 0.16
Nodes (16): RankedBoardPlayer, RankedLeaderboard, OnlinePill, .body, OnlineSectionHeader, .body, RankedBoardRows, .body (+8 more)

### Community 142 - ".tasks"
Cohesion: 0.38
Nodes (6): DailyChallengeSheet, .body, .dailyToolbarButton, .moreGroup, TrainingDailyTask, .id

### Community 144 - "CareerDefendingDecodeTests"
Cohesion: 0.18
Nodes (4): .items, CareerDefendingDecodeTests, DartiqoTests, Testing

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

### Community 149 - "Match"
Cohesion: 0.08
Nodes (9): BoardDetailSelection, .id, BoardStats, .averageRadius, .averageScore, .total, .matchCovers, TurnSnapshot (+1 more)

### Community 150 - "RankedSearchView"
Cohesion: 0.06
Nodes (29): RankedVersus, Form, Mutual, RankedSearchView, .actions, .avatarSize, .awaitingConfirm, .barWidth (+21 more)

### Community 151 - "RankedStanding"
Cohesion: 0.14
Nodes (14): .beforeTitle, RankedRank, RankedStanding, .league, .next, .peak, .peakTitle, .progress (+6 more)

### Community 152 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 153 - "RivalKey"
Cohesion: 0.12
Nodes (13): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+5 more)

### Community 154 - "Color"
Cohesion: 0.08
Nodes (27): .score, GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill (+19 more)

### Community 155 - "Kind"
Cohesion: 0.29
Nodes (7): Kind, consistency, deciding, finishing, mental, pressure, scoring

### Community 156 - "LoginView"
Cohesion: 0.13
Nodes (11): LoginView, .background, .canLogin, .divider, Field, identity, password, .footer (+3 more)

### Community 157 - ".render"
Cohesion: 0.31
Nodes (3): BoardImage, FrameWarp, Planes

### Community 158 - ".data"
Cohesion: 0.17
Nodes (3): APIConnection, DartiqoAPI, fetchedAvatar()

### Community 159 - "RankedBadge"
Cohesion: 0.20
Nodes (12): LobbyPanel, RankedBadge, .body, .emblemOffset, .style, RankedLeagueStyle, .gradient, RankedPointsBar (+4 more)

### Community 160 - "InactivityLockTests"
Cohesion: 0.21
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 162 - "MatchView"
Cohesion: 0.04
Nodes (36): .body, Transaction, .id, MatchView, .appIsActive, .body, .botIsThrowing, .botTaskKey (+28 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "View"
Cohesion: 0.06
Nodes (27): .expanded, AppFont, .score, .header, .header, .missing, DartFixChips, .body (+19 more)

### Community 165 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 166 - "StreakSheet"
Cohesion: 0.21
Nodes (11): .streakToolbarButton, StreakDay, .id, StreakSheet, .body, .days, .hero, .streak (+3 more)

### Community 167 - "TargetSeriesStatsSheet"
Cohesion: 0.18
Nodes (6): HitMissPad, .body, TargetSeriesStatsSheet, .body, .goalLine, .visitsSection

### Community 168 - "VisionNetwork"
Cohesion: 0.05
Nodes (16): BoardPointModel, Found, .isAvailable, BoardReference, DartTipModel, .isAvailable, VisionNetwork, .isAvailable (+8 more)

### Community 169 - "HeadToHeadProfileEntry"
Cohesion: 0.18
Nodes (11): h2hStandingTint(), HeadToHeadListView, .rivals, .tint, HeadToHeadProfileEntry, .accessibilityLabel, .body, .rivals (+3 more)

### Community 170 - "CodingKeys"
Cohesion: 0.20
Nodes (10): CodingKeys, doubleIn, format, handicaps, legsToWin, mode, options, outRule (+2 more)

### Community 171 - "ZoomableDartboard"
Cohesion: 0.28
Nodes (3): ZoomableDartboard, .body, .controls

### Community 172 - "Theme"
Cohesion: 0.12
Nodes (15): .body, Theme, .body, .body, .body, .hero, PlayView, .body (+7 more)

### Community 174 - "PairDataset"
Cohesion: 0.11
Nodes (8): apply(), dart_style(), PairDataset, pose(), read_image(), DetailedPairs, pairs(), random_pose()

### Community 175 - "DuelRow"
Cohesion: 0.43
Nodes (4): DuelRow, .id, .leader, .split

### Community 176 - "AppStore.swift"
Cohesion: 0.06
Nodes (26): RootView, .body, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, AppSection, home (+18 more)

### Community 177 - "LiveBoard"
Cohesion: 0.13
Nodes (12): CareerLiveSimView, .api, .content, .footer, .logSheet, LogVisit, .logVisits, .progressDivider (+4 more)

### Community 178 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 179 - "HistoryResultFilter"
Cohesion: 0.11
Nodes (20): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+12 more)

### Community 180 - "CameraSession"
Cohesion: 0.05
Nodes (17): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionMode, calibrate, score (+9 more)

### Community 181 - "PreviewView"
Cohesion: 0.18
Nodes (5): CameraPreview, PreviewView, .layerClass, .videoPreviewLayer, TapOrHoldOverlay

### Community 182 - "ViewModifier"
Cohesion: 0.11
Nodes (14): DartboardArt, .body, EmptyCard, .body, Eyebrow, .body, HeroCardBackground, .body (+6 more)

### Community 183 - "pairs.py"
Cohesion: 0.19
Nodes (7): os, main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 185 - "HomeAverageTrend"
Cohesion: 0.39
Nodes (3): HomeAverageTrend, .body, .statsPanel

### Community 186 - "MapState"
Cohesion: 0.25
Nodes (8): MapState, .color, lost, off, rough, .spoken, starting, tracked

### Community 187 - "SkillRadar"
Cohesion: 0.39
Nodes (4): .skills, .summaryBlock, SkillRadar, .body

### Community 188 - "CareerRankingPage"
Cohesion: 0.23
Nodes (9): CareerRankingPage, Row, .id, .movement, CareerMovement, .body, CareerRankingRow, CareerRankingsView (+1 more)

### Community 189 - "SkillChart"
Cohesion: 0.53
Nodes (5): SkillChart, .body, .low, Point, .top

### Community 190 - "SwiftUI"
Cohesion: 0.08
Nodes (15): ActivityKit, AVFoundation, Combine, CoreML, EnvironmentValues, Notification.Name, TrainingColors, .resultXPBanner (+7 more)

### Community 191 - ".discoverLocalServer"
Cohesion: 0.24
Nodes (3): LocalServerDiscovery, .parts, Network

### Community 192 - "CGFloat"
Cohesion: 0.11
Nodes (20): Array, BracketCard, BracketConnectors, .animatableData, BracketMetrics, .unit, BracketPlacement, .animatableData (+12 more)

### Community 194 - "CodingKeys"
Cohesion: 0.11
Nodes (15): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds (+7 more)

### Community 195 - "GameConfig"
Cohesion: 0.08
Nodes (14): GameConfig, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs, .shownSets (+6 more)

### Community 196 - "CareerSimulateSheet"
Cohesion: 0.28
Nodes (4): CareerSimulateSheet, .actions, .body, .header

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 200 - "Color"
Cohesion: 0.23
Nodes (9): DartChip, .body, .tint, HistoryHeroStyle, scoreBandColor(), VisitRowView, .body, .scoreColor (+1 more)

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 202 - "SeatDraft"
Cohesion: 0.08
Nodes (10): BotChoice, .isCustom, Gaussian, ResolvedBot, .isCustom, GamePreset, Match, SeatDraft (+2 more)

### Community 203 - "OnlineLobbySettings"
Cohesion: 0.18
Nodes (3): OnlineLobbySettings, .body, OnlineMatchDecodeTests

### Community 204 - "ContributionGrid"
Cohesion: 0.33
Nodes (6): Components, ContributionCell, .id, ContributionGrid, ContributionWeek, MonthLabel

### Community 206 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 207 - "Level"
Cohesion: 0.22
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 209 - "DecidingLegStarterView"
Cohesion: 0.09
Nodes (23): DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick, random (+15 more)

### Community 210 - "HistoryRowPlace"
Cohesion: 0.29
Nodes (5): HistoryGroupRowStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 211 - "Phase"
Cohesion: 0.25
Nodes (8): Phase, accepted, found, missed, opponentMissed, queueing, searching, starting

### Community 212 - ".chart"
Cohesion: 0.43
Nodes (5): TrainingChartsView, .body, .points, TrainingDayPoint, .id

### Community 214 - "Tab"
Cohesion: 0.33
Nodes (6): Tab, calendar, money, overview, player, rankings

### Community 216 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

### Community 220 - "HeadToHeadDetailView"
Cohesion: 0.67
Nodes (3): HeadToHeadDetailView, .body, .series

### Community 233 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

## Knowledge Gaps
- **1290 isolated node(s):** `bronze`, `silver`, `gold`, `platinum`, `diamond` (+1285 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1772 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **25 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `CareerMoneyView` to `CameraScoreView`, `Identifiable`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `SetupView`, `LiveMatchState`, `GhostOffer`, `AverageScope`, `TrainingRun`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `TrainingGoal`, `BotEngineTests`, `CareerSummary`, `OnlineSession`, `VisitLog`, `Level`, `CareerState`, `RankedHomeView`, `CareerPlayerDetail`, `OnlineMatch`, `NormPoint`, `Foundation`, `BoardTrack`, `VoiceScoreListener`, `SetupView.swift`, `CareerStore`, `TrainingHomeView`, `TrainingKind`, `Int`, `PlayTime`, `TrainingPlayView`, `.make`, `CareerProfileView`, `.award`, `ContentState`, `CoinTossView`, `View`, `OnlineMatchLink`, `GameConfig`, `DartPhotoSheet`, `Checkout`, `OnlineRoomView`, `.body`, `HistoryView`, `OnlineRules`, `RivalRow`, `Color`, `LoginView`, `OnlineHistoryRecord`, `BotPickerSheet`, `PlayerStatsView`, `MatchCompletionLedger`, `Avatar`, `CareerMatchResult`, `ClassicTrainingSetupView`, `TrainingDefinition`, `.data`, `GhostPickerSheet`, `Equatable`, `TrainingSetupView`, `CelebrationFillGIF`, `CheckoutStats`, `DoubleInsight`, `HomeView.swift`, `CommentaryTakeRecorder`, `DartiqoAccount`, `GameMode`, `.dismiss`, `CaseIterable`, `HeadToHeadPregameView`, `CareerTournamentView`, `GameMode`, `StatsView.swift`, `BullOffView`, `Bool`, `CareerState`, `SettingsView.swift`, `Bool`, `CommentaryCue`, `CareerSkill`, `MatchLiveActivity`, `CommentaryStudioView.swift`, `MatchUpload`, `ProfileDotPulse`, `MatchLiveActivityWidget.swift`, `CheckoutStatsView`, `DateRangeSheet`, `ScoreEntryError`, `RankedRulesSheet`, `AvatarPicker`, `CareerTimeTravelView`, `ButtonStyle`, `CommentaryRecordView`, `ProfileView`, `CareerCalendarItem`, `.fighterSide`, `MakersNoteView.swift`, `RecentGamesCard`, `TrainingXPBreakdown`, `Opening`, `.body`, `RankedLeague`, `ProfileView.swift`, `FriendRecordView`, `Equatable`, `ShakeView`, `RankedResultView`, `MatchTabAccessory`, `.player`, `FriendDirectory`, `LegCeremonyView`, `ProfileBadge`, `PlayTimeActivityCalendar`, `CGFloat`, `CareerRoute`, `RankedLeagueBoardView`, `.tasks`, `CommentaryCue`, `Int`, `CodingKeys`, `PlayTimeLabel`, `Mode`, `Match`, `RankedSearchView`, `RankedStanding`, `MatchLiveActivityViews.swift`, `RivalKey`, `Color`, `Kind`, `LoginView`, `.data`, `RankedBadge`, `MatchView`, `StatsPeriod`, `View`, `StreakSheet`, `TargetSeriesStatsSheet`, `VisionNetwork`, `HeadToHeadProfileEntry`, `CodingKeys`, `DuelRow`, `AppStore.swift`, `LiveBoard`, `HistoryResultFilter`, `ViewModifier`, `.adoptLocalServer`, `HomeAverageTrend`, `MapState`, `CareerRankingPage`, `SkillChart`, `.discoverLocalServer`, `CGFloat`, `CodingKeys`, `GameConfig`, `CareerSimulateSheet`, `Color`, `SeatDraft`, `OnlineLobbySettings`, `ContributionGrid`, `ProfileFriendsCard`, `Level`, `DecidingLegStarterView`, `.chart`, `HomeActivityCard`, `Kind`, `Probe`, `MatchScoreboard`, `MatchClock`?**
  _High betweenness centrality (0.503) - this node is a cross-community bridge._
- **Are the 26 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 26 INFERRED edges - model-reasoned connections that need verification._
- **What connects `bronze`, `silver`, `gold` to the rest of the system?**
  _1290 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `CameraScoreView` be split into smaller, more focused modules?**
  _Cohesion score 0.08283730158730158 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `CameraScoreView`, `Identifiable`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `LiveMatchState`, `GhostOffer`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `BotEngineTests`, `CareerSummary`, `Level`, `CareerState`, `CareerPlayerDetail`, `NormPoint`, `CareerMoneyView`, `Foundation`, `BoardTrack`, `SetupView.swift`, `TrainingKind`, `PlayTime`, `TrainingPlayView`, `.make`, `CareerProfileView`, `.award`, `CoinTossView`, `View`, `GameConfig`, `DartPhotoSheet`, `OnlineRoomView`, `RivalRow`, `Color`, `LoginView`, `BotPickerSheet`, `PlayerStatsView`, `XCTestCase`, `MatchCompletionLedger`, `Avatar`, `CareerMatchResult`, `ClassicTrainingSetupView`, `Equatable`, `CheckoutStats`, `DoubleInsight`, `HomeView.swift`, `GameMode`, `HeadToHeadPregameView`, `CareerTournamentView`, `CareerState`, `SettingsView.swift`, `ScoringSetup`, `CommentaryCue`, `CareerSkill`, `CommentaryStudioView.swift`, `MatchUpload`, `ProfileDotPulse`, `SIMD2`, `.body`, `RankedLeague`, `ProfileView.swift`, `FriendRecordView`, `RankedResultView`, `NormPoint`, `FriendDirectory`, `LaunchView`, `LegCeremonyView`, `.reading`, `CareerRoute`, `Match`, `RankedSearchView`, `RankedStanding`, `RivalKey`, `Color`, `.render`, `MatchView`, `View`, `TargetSeriesStatsSheet`, `VisionNetwork`, `DuelRow`, `LiveBoard`, `CameraSession`, `HomeAverageTrend`, `SkillRadar`, `CareerRankingPage`, `SkillChart`, `CGFloat`, `CareerSimulateSheet`, `SeatDraft`, `Level`, `.aim`, `.chart`, `.likelyFixes`, `BotStatistics`?**
  _High betweenness centrality (0.160) - this node is a cross-community bridge._
- **Are the 104 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 104 INFERRED edges - model-reasoned connections that need verification._
- **Should `Identifiable` be split into smaller, more focused modules?**
  _Cohesion score 0.04973302822273074 - nodes in this community are weakly interconnected._