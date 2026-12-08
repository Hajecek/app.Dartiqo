# Graph Report - design-league-search-5e0ce4  (2026-12-08)

## Corpus Check
- 234 files · ~362,255 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 17 file(s) not represented in the graph (top: .plist 6, (none) 2, .mlmodel 2)

## Summary
- 7144 nodes · 21768 edges · 234 communities (209 shown, 25 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 2072 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `6d2998bc`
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
- Int
- Int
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
- Identifiable
- .award
- String
- CoinTossView
- View
- OnlineMatchLink
- GameConfig
- DartPhotoSheet
- Checkout
- OnlineRoomView
- NormPoint
- .body
- HistoryView
- ClockStyle
- RivalRow
- HeadToHeadStandingView
- LoginView
- Double
- RankedRulesSheet
- IslandRefresh.swift
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- XCTestCase
- MatchCompletionTests
- CompareRow
- CareerMatchResult
- ClassicTrainingSetupView
- CaseIterable
- .data
- GhostPickerSheet
- Equatable
- TrainingSetupView
- CelebrationFillGIF
- CheckoutStats
- DoubleInsight
- .tapHaptic
- CommentaryTakeRecorder
- train.py
- DartiqoAccount
- GameMode
- CareerHeroPanel
- Coordinator
- HistoryOrder
- HeadToHeadPregameView
- CareerTournamentDetail
- GameMode
- StatsView.swift
- BullOffView
- evaluate.py
- Bool
- SIMD2
- SettingsView.swift
- MatchSettingsSheet
- ScoringSetup
- CommentaryCue
- CareerSkill
- MatchLiveActivity
- CommentaryLibraryView
- MatchUpload
- ProfileDotPulse
- MatchLiveActivityWidget.swift
- LogoutConfirmation
- BoardPointModel
- DateRangeSheet
- ScoreEntryError
- TrainingModels.swift
- HeadToHead
- BotPortrait
- AvatarPicker
- CareerTimeTravelView
- View
- CommentaryRecordView
- ProfileDotPulse
- CareerCalendarView
- TapOrHoldControl
- DirectoryPerson
- MakersNoteView.swift
- MatchHistoryRow
- CGFloat
- TrainingXPBreakdown
- Opening
- Dartiqo
- AppIconPicker
- RankedLeague
- ProfileView.swift
- FriendRecordView
- Equatable
- CommentaryLibrary
- RankedResultView
- MatchTabAccessory
- .player
- Double
- FriendDirectory
- LaunchView
- LegCeremonyView
- ProfileBadge
- PlayTimeActivityCalendar
- FriendEditView
- .reading
- CareerRoute
- .apply
- CodingKeys
- .data
- CareerDefendingDecodeTests
- Int
- CodingKeys
- PlayTimeLabel
- PlayTime
- Match
- RankedSearchView
- Path
- MatchLiveActivityViews.swift
- RivalKey
- Color
- Kind
- FriendPickerSheet
- GhostKind
- TouchDartboard
- ShakeView
- InactivityLockTests
- .aim
- MatchView
- StatsPeriod
- View
- PreviewSupport
- ProfileView
- GameOutcome
- VisionNetwork
- HeadToHeadProfileEntry
- CGFloat
- QuickPlaySheet
- BoardGeometry
- .isBust
- PairDataset
- DuelRow
- Commentator
- LiveBoard
- MatchLiveActivityWidget
- HistoryResultFilter
- BoardCalibrationView
- .body
- Color
- pairs.py
- CareerTimeBar
- HomeAverageTrend
- MapState
- SkillRadar
- SettingsRowLayout
- SkillChart
- SwiftUI
- .body
- CareerBracketCanvas
- HistoryModeFilter
- .fromDarts
- BiometryKind
- CareerTournamentInfoSheet
- RootView
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- TrainingFeedback
- BoardDataset
- SeatDraft
- TakeWaveform
- Match
- GhostCategory
- Level
- PopGestureLock
- DecidingLegStarterView
- CalibrationPage
- SettingsView
- .chart
- HistoryRowPlace
- Tab
- ClipFilter
- Kind
- Probe
- README.md
- CareerTournamentView.swift
- SettingsLink
- CareerAvatar
- ShareSheet
- MatchDetailPage
- .playedMatch
- RecorderFinishProxy
- BotStatistics
- .likelyFixes
- VoiceListenError
- board.py
- AppSection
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
8. `StoredData` - 79 edges
9. `GameConfig` - 79 edges
10. `SetupDraft` - 72 edges

## Surprising Connections (you probably didn't know these)
- `Postup` --references--> `BoardPointTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/BoardPointTests.swift
- `Postup` --references--> `DartTipTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/DartTipTests.swift
- `Opravy z aplikace` --references--> `TipSamples`  [INFERRED]
  Tools/DartVision/README.md → Dartiqo/Core/Board/DartShot.swift
- `.badges` --calls--> `RankedBadge`  [INFERRED]
  Dartiqo/Features/Ranked/RankedResultView.swift → Dartiqo/Features/Ranked/RankedBadge.swift
- `.statsSource` --references--> `AbilityPreview`  [INFERRED]
  Dartiqo/Features/Career/CareerHomeView.swift → Dartiqo/Data/Online/CareerAPI.swift

## Import Cycles
- None detected.

## Communities (234 total, 25 thin omitted)

### Community 0 - "CameraScoreView"
Cohesion: 0.08
Nodes (33): VisionPacket, BoardCalibration, .cameraSpace, .isCalibrated, .isCameraMapped, .tiltRatio, BoardFitCanvas, CameraHit (+25 more)

### Community 1 - "Identifiable"
Cohesion: 0.06
Nodes (54): CareerAPI, AbilityPreview, AchievementsResponse, AutoplayResponse, Result, CalendarResponse, Empty, Failure (+46 more)

### Community 2 - "AppStore"
Cohesion: 0.04
Nodes (34): AppStore, .activeMatch, .activeTrainingSession, .average, .boardCalibration, .boardMapper, .commentator, .currentTrainingPlan (+26 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (9): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .targets, .usingCustomLimit, GameEngineTests (+1 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.13
Nodes (18): triples, singles, RGB, .color, SegmentRoseChart, .accessibilitySummary, .body, .bullBadge (+10 more)

### Community 5 - "Aim"
Cohesion: 0.09
Nodes (26): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+18 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (56): GameMode, .tileColors, PlayView, .body, PressScale, RuleRowLayout, .body, SetupStep (+48 more)

### Community 7 - "LiveMatchState"
Cohesion: 0.16
Nodes (6): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, LiveMatchStateTests

### Community 9 - "GhostOffer"
Cohesion: 0.08
Nodes (18): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+10 more)

### Community 10 - "AverageScope"
Cohesion: 0.12
Nodes (16): AverageScope, .detail, hidden, .id, leg, match, perLeg, .symbol (+8 more)

### Community 11 - "TrainingRun"
Cohesion: 0.26
Nodes (5): TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult

### Community 12 - "OutRule"
Cohesion: 0.22
Nodes (9): BotCheckoutEngine, BotProfile, OutRule, .detail, double, .id, master, .shortTitle (+1 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (40): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .presets (+32 more)

### Community 14 - "DartWatch"
Cohesion: 0.06
Nodes (20): Sampler, DartBlobs, Scan, Tip, DartWatch, Absorb, dart, fresh (+12 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.08
Nodes (18): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingEngine, TrainingConfig (+10 more)

### Community 16 - "TrainingGoal"
Cohesion: 0.16
Nodes (4): TrainingCoach, TrainingRecommendation, .id, TrainingRNG

### Community 17 - "BotEngineTests"
Cohesion: 0.06
Nodes (19): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+11 more)

### Community 18 - "CareerSummary"
Cohesion: 0.09
Nodes (14): ListResponse, CareerSummary, CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body (+6 more)

### Community 19 - "OnlineSession"
Cohesion: 0.05
Nodes (32): OnlineInvite, .summary, OnlineLobby, OnlineLobbySettings, .body, OnlineSectionHeader, .body, OnlineHomeView (+24 more)

### Community 20 - "VisitLog"
Cohesion: 0.07
Nodes (31): .shown, czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine (+23 more)

### Community 21 - "Level"
Cohesion: 0.18
Nodes (4): BotDifficulty, Blend, BotThrowModel, .shownLevel

### Community 22 - "CareerState"
Cohesion: 0.05
Nodes (54): CareerNewsSheet, .buttons, CareerDateSheet, .body, CareerDecisionCard, .body, CareerDefenseChips, .body (+46 more)

### Community 23 - "RankedHomeView"
Cohesion: 0.08
Nodes (19): OnlineNotice, .body, RankedHomeView, .api, .body, .content, .positionLine, .searchButton (+11 more)

### Community 24 - "Int"
Cohesion: 0.17
Nodes (11): CareerPlayerDetail, Attributes, Real, CareerStats, HeadToHead, PhotoCredit, Ranking, CareerMetric (+3 more)

### Community 25 - "Int"
Cohesion: 0.23
Nodes (6): Match, .summary, .playConfig, .rulesSummary, .scorePadNumbers, .config

### Community 26 - "NormPoint"
Cohesion: 0.05
Nodes (17): CalibrationPoints, BoardLabels, VisionFrame, .bufferAspect, .cropsSides, .previewAspect, DartLearning, DartSample (+9 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (30): CareerFinance, PrizeMoney, Sponsor, CareerMoneyView, .body, Flow, .id, Point (+22 more)

### Community 28 - "Foundation"
Cohesion: 0.13
Nodes (5): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartThrowSimulator

### Community 29 - "BoardTrack"
Cohesion: 0.11
Nodes (18): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+10 more)

### Community 30 - "VoiceScoreListener"
Cohesion: 0.05
Nodes (16): RecorderFinishProxy, VoiceScoreListener, .isListening, Phase, askingPermission, idle, listening, preparing (+8 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.05
Nodes (44): ClosedRange, .newCareerCard, CareerRowPressStyle, CareerTilePressStyle, .modeBar, AddPlayerTile, .body, AddTilePressStyle (+36 more)

### Community 32 - "CareerStore"
Cohesion: 0.05
Nodes (56): ArticleResponse, NewsResponse, CareerNewsArticle, .summary, CareerNewsItem, CareerPlayersPage, ArenaScene, .body (+48 more)

### Community 33 - "dataset.py"
Cohesion: 0.11
Nodes (17): background(), board_from_image(), dart_mask(), directional_blur(), disc(), photometric(), photometric_pair(), recolour() (+9 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.07
Nodes (32): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingHomeView (+24 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (46): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+38 more)

### Community 36 - "Int"
Cohesion: 0.19
Nodes (9): ResolvedBot, .isCustom, SetupDraft, .includesMe, .canContinue, .coinTossPlayers, .handicapOverview, SeatFace (+1 more)

### Community 37 - "PlayTime"
Cohesion: 0.12
Nodes (15): MatchPoint, Day, .id, Kind, .detail, friends, .id, online (+7 more)

### Community 38 - "TrainingPlayView"
Cohesion: 0.05
Nodes (33): TrainingAction, dart, ready, ScoringSurface, board, camera, grid, .icon (+25 more)

### Community 39 - ".make"
Cohesion: 0.19
Nodes (6): PlayerLevel, .growthLabel, TrainingAchievements, .level, .levelProgress, PlayerLevelTests

### Community 40 - "Identifiable"
Cohesion: 0.06
Nodes (48): .defenses, CareerAchievement, .id, CareerCalendarItem, .defenses, .isMine, .month, CareerDefending (+40 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "String"
Cohesion: 0.06
Nodes (21): CareerText, OnlineHistoryRecord, Person, Turn, .body, String, .nilIfEmpty, ProfileSectionHeader (+13 more)

### Community 43 - "CoinTossView"
Cohesion: 0.11
Nodes (20): .currentPlayer, Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront() (+12 more)

### Community 44 - "View"
Cohesion: 0.10
Nodes (19): PrimaryButton, HeatmapView, .body, BarItem, .id, BarList, .body, czech() (+11 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.12
Nodes (9): .activeMatch, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .isRanked, .publicMatchID, RemoteUpdate (+1 more)

### Community 46 - "GameConfig"
Cohesion: 0.06
Nodes (34): .inputDescription, GameConfig, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs (+26 more)

### Community 47 - "DartPhotoSheet"
Cohesion: 0.04
Nodes (35): DartShot, TipSamples, .count, Found, Kind, added, corrected, Point (+27 more)

### Community 48 - "Checkout"
Cohesion: 0.12
Nodes (11): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+3 more)

### Community 49 - "OnlineRoomView"
Cohesion: 0.05
Nodes (36): .rules, .playRules, .playRules, .you, OnlinePlayer, OnlineRuleChip, .id, OnlineRules (+28 more)

### Community 50 - "NormPoint"
Cohesion: 0.05
Nodes (27): BoardAnchors, .outers, .anchors, .draft, BoardMapper, .isReady, .quality, BoardRings (+19 more)

### Community 51 - ".body"
Cohesion: 0.13
Nodes (7): ModeInfoSheet, .beats, .body, .rules, .body, .flow, .setupBar

### Community 52 - "HistoryView"
Cohesion: 0.07
Nodes (23): HistoryDeleteTarget, .id, match, training, HistoryMonth, HistoryPressStyle, HistoryView, .archiveEmpty (+15 more)

### Community 53 - "ClockStyle"
Cohesion: 0.15
Nodes (12): ClockStyle, any, doubles, .id, .title, .config, RuleMenuRow, .lengthRules (+4 more)

### Community 54 - "RivalRow"
Cohesion: 0.15
Nodes (13): H2HOutcome, draw, .id, loss, .short, .title, win, RivalRow (+5 more)

### Community 55 - "HeadToHeadStandingView"
Cohesion: 0.08
Nodes (34): HomeDots, .body, h2hCount(), H2HFace, h2hOutcomeColor(), H2HPanelLabel, .body, H2HPanelMeter (+26 more)

### Community 56 - "LoginView"
Cohesion: 0.08
Nodes (22): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+14 more)

### Community 57 - "Double"
Cohesion: 0.06
Nodes (20): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, BoardDetection, .score, BoardDetector (+12 more)

### Community 58 - "RankedRulesSheet"
Cohesion: 0.10
Nodes (20): RankedEvent, promoted, relegated, shielded, void, RankedPoints, RankedRulesSheet, .bonusRules (+12 more)

### Community 59 - "IslandRefresh.swift"
Cohesion: 0.13
Nodes (14): EnvironmentValues, IslandBlob, .animatableData, .body, IslandDrop, IslandPull, IslandPullRefresh, .body (+6 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.11
Nodes (17): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+9 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.11
Nodes (16): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+8 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.14
Nodes (12): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+4 more)

### Community 64 - "MatchCompletionTests"
Cohesion: 0.15
Nodes (3): Profile, .body, MatchCompletionTests

### Community 65 - "CompareRow"
Cohesion: 0.24
Nodes (10): CompareRow, .id, .leader, .split, CompareTable, .body, DuelCard, .body (+2 more)

### Community 66 - "CareerMatchResult"
Cohesion: 0.07
Nodes (18): sets, CareerMatchView, .body, CareerMatchResult, .background, .body, .currentScore, .detail (+10 more)

### Community 67 - "ClassicTrainingSetupView"
Cohesion: 0.12
Nodes (20): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, Setting, accuracy, checkoutHint (+12 more)

### Community 68 - "CaseIterable"
Cohesion: 0.08
Nodes (24): EntryStyle, darts, .id, .title, total, TrainingCategory, accuracy, adaptive (+16 more)

### Community 70 - "GhostPickerSheet"
Cohesion: 0.10
Nodes (16): .toolbar, .actions, GhostInfoSheet, .body, .intro, GhostPickerSheet, .body, .canConfirm (+8 more)

### Community 71 - "Equatable"
Cohesion: 0.06
Nodes (56): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+48 more)

### Community 72 - "TrainingSetupView"
Cohesion: 0.29
Nodes (4): TrainingSetupView, .cricketDefaults, .ghost, .options

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.07
Nodes (28): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+20 more)

### Community 75 - "DoubleInsight"
Cohesion: 0.06
Nodes (30): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+22 more)

### Community 76 - ".tapHaptic"
Cohesion: 0.04
Nodes (64): MainTabView, .body, AnimatedLogo, .body, CountingNumber, .animatableData, .body, DailyChallengeSheet (+56 more)

### Community 78 - "train.py"
Cohesion: 0.10
Nodes (9): main(), Block, conv(), decode(), Deployed, DeployedPair, focal_loss(), PointNet (+1 more)

### Community 79 - "DartiqoAccount"
Cohesion: 0.06
Nodes (10): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, TokenStore (+2 more)

### Community 80 - "GameMode"
Cohesion: 0.13
Nodes (17): Charts, BlockLabelStyle, .playTime, .monthBars, PlayTimeCard, .body, PlayTimeDetailView, .body (+9 more)

### Community 81 - "CareerHeroPanel"
Cohesion: 0.11
Nodes (18): Ranking, .code, oom, protour, .short, CareerHeroPanel, .body, .rankSide (+10 more)

### Community 82 - "Coordinator"
Cohesion: 0.18
Nodes (4): ContactPicker, Coordinator, Draft, ImportedContact

### Community 83 - "HistoryOrder"
Cohesion: 0.33
Nodes (6): HistoryOrder, .id, newest, oldest, .symbol, .title

### Community 84 - "HeadToHeadPregameView"
Cohesion: 0.11
Nodes (16): .yearMonthTotals, HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration (+8 more)

### Community 85 - "CareerTournamentDetail"
Cohesion: 0.19
Nodes (5): CareerTournamentDetail, Reference, .userResult, CareerTournamentView, .body

### Community 86 - "GameMode"
Cohesion: 0.17
Nodes (10): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+2 more)

### Community 87 - "StatsView.swift"
Cohesion: 0.11
Nodes (27): BoardLens, fields, .id, impacts, .symbol, .title, BoardLensPicker, .body (+19 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "evaluate.py"
Cohesion: 0.13
Nodes (13): score(), boards(), main(), outcomes(), pair_line(), pair_outcomes(), phantom(), evaluate_board() (+5 more)

### Community 90 - "Bool"
Cohesion: 0.08
Nodes (7): VoiceScoreMode, darts, .id, .title, total, TurnSnapshot, .dartTitle

### Community 91 - "SIMD2"
Cohesion: 0.16
Nodes (6): BoardGrid, DartAxis, Pose, .label, .body, CameraFeed

### Community 92 - "SettingsView.swift"
Cohesion: 0.23
Nodes (11): MatchXPBreakdownSheet, .body, SettingsFormPage, .body, TrainingXPBreakdownSheet, .body, XPBreakdownRow, .signedText (+3 more)

### Community 93 - "MatchSettingsSheet"
Cohesion: 0.10
Nodes (17): MatchSettingsSheet, .averageSection, .body, .extraNumbersSection, .scope, .settingsSheet, CommentaryCopy, CommentaryStudioLink (+9 more)

### Community 95 - "CommentaryCue"
Cohesion: 0.08
Nodes (17): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+9 more)

### Community 96 - "CareerSkill"
Cohesion: 0.13
Nodes (25): .body, CareerMatchSample, .checkoutPct, CareerSkill, .id, CareerSkillDetailSheet, .body, .current (+17 more)

### Community 98 - "CommentaryLibraryView"
Cohesion: 0.12
Nodes (12): CommentaryLibraryView, .body, .owner, .progressCard, .progressFraction, .progressTitle, .progressValue, .recorded (+4 more)

### Community 99 - "MatchUpload"
Cohesion: 0.26
Nodes (10): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+2 more)

### Community 100 - "ProfileDotPulse"
Cohesion: 0.19
Nodes (8): FriendFace, .tint, ProfileDotGrid, .body, ProfileDotTile, ProfileFriendsCard, .body, .empty

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "LogoutConfirmation"
Cohesion: 0.25
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 103 - "BoardPointModel"
Cohesion: 0.12
Nodes (5): BoardPointModel, Found, .isAvailable, heat, BoardPointTests

### Community 104 - "DateRangeSheet"
Cohesion: 0.14
Nodes (10): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+2 more)

### Community 105 - "ScoreEntryError"
Cohesion: 0.14
Nodes (13): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+5 more)

### Community 106 - "TrainingModels.swift"
Cohesion: 0.06
Nodes (36): TrainingPlans, AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare (+28 more)

### Community 107 - "HeadToHead"
Cohesion: 0.12
Nodes (14): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+6 more)

### Community 108 - "BotPortrait"
Cohesion: 0.17
Nodes (6): .levelScrubber, BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 109 - "AvatarPicker"
Cohesion: 0.13
Nodes (14): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+6 more)

### Community 110 - "CareerTimeTravelView"
Cohesion: 0.07
Nodes (24): AnyTransition, .tearOff, CalendarSheet, .body, CareerTimeTravelView, .body, .calendar, .days (+16 more)

### Community 111 - "View"
Cohesion: 0.05
Nodes (15): .content, Surface, AnyPrimitiveButtonStyle, ResultDetailCard, ResultRise, ProfileBadge, .body, ProfileBadgeRays (+7 more)

### Community 112 - "CommentaryRecordView"
Cohesion: 0.13
Nodes (14): CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micButton, .micCaption, .owner (+6 more)

### Community 113 - "ProfileDotPulse"
Cohesion: 0.22
Nodes (4): AvatarPressStyle, ProfileDotPulse, .body, .body

### Community 114 - "CareerCalendarView"
Cohesion: 0.12
Nodes (15): CareerCalendarView, .body, .emptyText, .emptyTitle, Filter, all, .id, mine (+7 more)

### Community 115 - "TapOrHoldControl"
Cohesion: 0.05
Nodes (13): TapOrHoldControl, Phase, dragged, held, pressing, TapOrHoldOverlay, PlayerStatsSheetController, PlayerStatsSheetLock (+5 more)

### Community 116 - "DirectoryPerson"
Cohesion: 0.20
Nodes (6): DirectoryPerson, .fullName, FriendFindView, .body, .localHits, .ready

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "MatchHistoryRow"
Cohesion: 0.14
Nodes (15): MatchHistoryRow, .body, .me, .rivals, .rowStatus, .title, RecentGamesCard, .allRow (+7 more)

### Community 120 - "TrainingXPBreakdown"
Cohesion: 0.20
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 121 - "Opening"
Cohesion: 0.18
Nodes (10): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+2 more)

### Community 122 - "Dartiqo"
Cohesion: 0.09
Nodes (9): CoreGraphics, CoreML, CoreVideo, Dartiqo, DartiqoTests, ImageIO, simd, Testing (+1 more)

### Community 123 - "AppIconPicker"
Cohesion: 0.21
Nodes (14): AppIconPicker, .body, .dots, .icons, .selected, DartiqoIcon, .current, .preview (+6 more)

### Community 124 - "RankedLeague"
Cohesion: 0.04
Nodes (61): .after, .afterTitle, .before, .beforeTitle, RankedLeague, bronze, diamond, gold (+53 more)

### Community 125 - "ProfileView.swift"
Cohesion: 0.15
Nodes (18): Milestone, .id, MilestonesView, .body, ProfileCardButtonStyle, ProfileChrome, ProfileGroup, .body (+10 more)

### Community 126 - "FriendRecordView"
Cohesion: 0.13
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "Equatable"
Cohesion: 0.07
Nodes (25): APIError, badServer, .errorDescription, network, server, unauthorized, DartiqoAPI, ProfilePhotoUpdate (+17 more)

### Community 129 - "RankedResultView"
Cohesion: 0.13
Nodes (13): RankedResultView, .badges, .body, .bonuses, .breakdown, .detail, .headline, .moved (+5 more)

### Community 130 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 131 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 132 - "Double"
Cohesion: 0.11
Nodes (13): Double, Homography, BoardRefiner, Crossing, Result, Run, .mid, .thickness (+5 more)

### Community 133 - "FriendDirectory"
Cohesion: 0.05
Nodes (41): EmptyCard, .body, Eyebrow, .body, FriendActionButton, .body, FriendBanner, .body (+33 more)

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "LegCeremonyView"
Cohesion: 0.07
Nodes (33): CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body (+25 more)

### Community 136 - "ProfileBadge"
Cohesion: 0.21
Nodes (9): .body, .initials, .body, ProfileHeadToHeadCard, .body, .total, ProfilePhoto, RivalSummary (+1 more)

### Community 137 - "PlayTimeActivityCalendar"
Cohesion: 0.40
Nodes (4): PlayTimeActivityCalendar, .body, MonthGroup, .visibleHint

### Community 138 - "FriendEditView"
Cohesion: 0.12
Nodes (14): FriendCreateView, .body, .canSave, Field, email, name, username, FriendEditView (+6 more)

### Community 139 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 140 - "CareerRoute"
Cohesion: 0.11
Nodes (17): CareerNextMatchCard, .body, .format, .header, .versus, .when, CareerText, CareerUpNextCard (+9 more)

### Community 141 - ".apply"
Cohesion: 0.20
Nodes (7): LogVisit, .logVisits, Event, bust, dart, leg, visit

### Community 142 - "CodingKeys"
Cohesion: 0.11
Nodes (19): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+11 more)

### Community 143 - ".data"
Cohesion: 0.17
Nodes (3): APIConnection, DartiqoAPI, fetchedAvatar()

### Community 145 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 146 - "CodingKeys"
Cohesion: 0.05
Nodes (38): CodingKeys, doubleIn, format, handicaps, legsToWin, mode, options, outRule (+30 more)

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "PlayTime"
Cohesion: 0.20
Nodes (13): PlayTime, .activeDays, .busiestDay, Components, ContributionCell, .id, ContributionGrid, ContributionWeek (+5 more)

### Community 149 - "Match"
Cohesion: 0.13
Nodes (7): BoardDetailSelection, .id, BoardStats, .averageRadius, .averageScore, .total, .matchCovers

### Community 150 - "RankedSearchView"
Cohesion: 0.04
Nodes (52): RankedVersus, Form, Game, Mutual, RankedSearchFeedback, RankedSearchPulse, .body, RankedSearchSweep (+44 more)

### Community 151 - "Path"
Cohesion: 0.30
Nodes (3): Path, .body, RankedBadgeShape

### Community 152 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 153 - "RivalKey"
Cohesion: 0.20
Nodes (3): RivalKey, .id, HeadToHeadTests

### Community 154 - "Color"
Cohesion: 0.09
Nodes (29): DartChip, .body, .tint, HistoryDetailHeader, .body, HistoryHeroStyle, HistorySection, .body (+21 more)

### Community 155 - "Kind"
Cohesion: 0.29
Nodes (7): Kind, consistency, deciding, finishing, mental, pressure, scoring

### Community 156 - "FriendPickerSheet"
Cohesion: 0.26
Nodes (7): Contacts, ContactsUI, .asPicked, FriendPickerSheet, .body, .full, PickedFriend

### Community 157 - "GhostKind"
Cohesion: 0.12
Nodes (16): GhostKind, beatPB, best, .catalog, .category, .detail, .id, last (+8 more)

### Community 158 - "TouchDartboard"
Cohesion: 0.19
Nodes (3): BoardInteractionModifier, TouchDartboard, .body

### Community 159 - "ShakeView"
Cohesion: 0.25
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 160 - "InactivityLockTests"
Cohesion: 0.21
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 162 - "MatchView"
Cohesion: 0.04
Nodes (34): Transaction, .id, MatchView, .appIsActive, .body, .botIsThrowing, .botTaskKey, .ceremonyChromeGap (+26 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "View"
Cohesion: 0.07
Nodes (24): .expanded, AppFont, .score, .header, .header, .missing, DartFixChips, .body (+16 more)

### Community 165 - "PreviewSupport"
Cohesion: 0.18
Nodes (6): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, View

### Community 166 - "ProfileView"
Cohesion: 0.16
Nodes (11): ProfileHero, .memberSince, ProfileHeroBackground, .body, .glow, ProfileInfoRow, .body, ProfileRowLabel (+3 more)

### Community 167 - "GameOutcome"
Cohesion: 0.09
Nodes (22): .score, GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill (+14 more)

### Community 168 - "VisionNetwork"
Cohesion: 0.06
Nodes (14): BoardImage, FrameWarp, Planes, BoardReference, DartTipModel, .isAvailable, VisionNetwork, .isAvailable (+6 more)

### Community 169 - "HeadToHeadProfileEntry"
Cohesion: 0.20
Nodes (10): h2hStandingTint(), HeadToHeadPreviewCard, .opponentPhoto, .tint, HeadToHeadProfileEntry, .accessibilityLabel, .rivals, .standingTint (+2 more)

### Community 170 - "CGFloat"
Cohesion: 0.29
Nodes (6): BracketConnectors, .animatableData, BracketMetrics, .unit, BracketPlacement, .animatableData

### Community 171 - "QuickPlaySheet"
Cohesion: 0.39
Nodes (4): QuickPlayOption, QuickPlaySheet, .body, .options

### Community 174 - "PairDataset"
Cohesion: 0.11
Nodes (8): apply(), dart_style(), PairDataset, pose(), read_image(), DetailedPairs, pairs(), random_pose()

### Community 175 - "DuelRow"
Cohesion: 0.29
Nodes (4): DuelRow, .id, .leader, .split

### Community 176 - "Commentator"
Cohesion: 0.22
Nodes (11): Commentator, custom, .id, system, .title, CommentatorPage, .body, .count (+3 more)

### Community 177 - "LiveBoard"
Cohesion: 0.12
Nodes (12): CareerLiveSimView, .api, .body, .content, .footer, .logSheet, .progressDivider, .toolbar (+4 more)

### Community 178 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 179 - "HistoryResultFilter"
Cohesion: 0.13
Nodes (16): .label, HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips (+8 more)

### Community 180 - "BoardCalibrationView"
Cohesion: 0.06
Nodes (18): VisionMode, calibrate, score, .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer (+10 more)

### Community 181 - ".body"
Cohesion: 0.23
Nodes (7): .body, CalibrationSettingsSection, .body, SettingsGroup, .body, SettingsHeader, .body

### Community 182 - "Color"
Cohesion: 0.32
Nodes (5): HeroCardBackground, .body, DefenceBar, .body, Color

### Community 183 - "pairs.py"
Cohesion: 0.19
Nodes (7): os, main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 184 - "CareerTimeBar"
Cohesion: 0.23
Nodes (7): CareerTimeBar, .action, .bar, .body, .dateText, .icon, .status

### Community 185 - "HomeAverageTrend"
Cohesion: 0.39
Nodes (3): HomeAverageTrend, .body, .statsPanel

### Community 186 - "MapState"
Cohesion: 0.16
Nodes (11): .stage, LivePop, .color, MapState, .color, lost, off, rough (+3 more)

### Community 187 - "SkillRadar"
Cohesion: 0.48
Nodes (3): .skills, SkillRadar, .body

### Community 188 - "SettingsRowLayout"
Cohesion: 0.18
Nodes (10): SettingsButtonRow, .body, SettingsDivider, .body, SettingsInfoRow, .body, SettingsRowLayout, .body (+2 more)

### Community 189 - "SkillChart"
Cohesion: 0.53
Nodes (5): SkillChart, .body, .low, Point, .top

### Community 190 - "SwiftUI"
Cohesion: 0.07
Nodes (20): ActivityKit, AVFoundation, Combine, EnvironmentValues, Notification.Name, DartboardArt, .body, StatTile (+12 more)

### Community 191 - ".body"
Cohesion: 0.20
Nodes (10): RulesView, .body, SettingsFootnote, .body, .body, XPInfoSheet, .body, XPInfoView (+2 more)

### Community 192 - "CareerBracketCanvas"
Cohesion: 0.13
Nodes (16): Array, BracketCard, .body, CareerBracket, Column, .id, .startColumn, CareerBracketCanvas (+8 more)

### Community 193 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 195 - "BiometryKind"
Cohesion: 0.25
Nodes (8): BiometryKind, .current, deviceCode, faceID, opticID, .symbol, touchID, .unlockTitle

### Community 197 - "RootView"
Cohesion: 0.22
Nodes (8): RootView, .body, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, PrivacyCover, .body

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 200 - "TrainingFeedback"
Cohesion: 0.22
Nodes (9): TrainingFeedback, advance, bust, checkout, halved, hit, life, miss (+1 more)

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 202 - "SeatDraft"
Cohesion: 0.08
Nodes (9): BotChoice, .isCustom, Gaussian, GamePreset, SeatDraft, .ghostSeat, BotPickerTarget, .ghostOffer (+1 more)

### Community 204 - "TakeWaveform"
Cohesion: 0.32
Nodes (4): samples, .stageCard, TakeWaveform, .body

### Community 205 - "Match"
Cohesion: 0.25
Nodes (3): Match, .currentDarts, .liveProjection

### Community 206 - "GhostCategory"
Cohesion: 0.25
Nodes (8): GhostCategory, day, form, .id, match, record, smart, .title

### Community 207 - "Level"
Cohesion: 0.25
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 209 - "DecidingLegStarterView"
Cohesion: 0.06
Nodes (34): Avatar, .body, Theme, DecidingLegStarterView, .body, Choice, bull, .id (+26 more)

### Community 210 - "CalibrationPage"
Cohesion: 0.32
Nodes (6): CalibrationPage, .calibration, .mapped, .statusCard, ExportedFile, .id

### Community 211 - "SettingsView"
Cohesion: 0.25
Nodes (6): SettingsView, .accountValue, .appearanceTitle, .calibrationValue, .graceTitle, .lockGraceSelection

### Community 212 - ".chart"
Cohesion: 0.23
Nodes (8): TrainingChartsView, .body, .points, TrainingDayPoint, .id, TrainingPlanView, .body, .form

### Community 213 - "HistoryRowPlace"
Cohesion: 0.29
Nodes (5): HistoryGroupRowStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 214 - "Tab"
Cohesion: 0.33
Nodes (6): Tab, calendar, money, overview, player, rankings

### Community 215 - "ClipFilter"
Cohesion: 0.29
Nodes (7): ClipFilter, all, .id, missing, ready, .symbol, .title

### Community 216 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

### Community 217 - "Probe"
Cohesion: 0.09
Nodes (4): ServerConfig, LocalServerDiscovery, Probe, .parts

### Community 219 - "CareerTournamentView.swift"
Cohesion: 0.13
Nodes (10): Array, Array, CareerMatchRow, .body, InfoTile, .body, TournamentSheet, .id (+2 more)

### Community 220 - "SettingsLink"
Cohesion: 0.33
Nodes (6): SettingsLink, .body, SettingsMenuRow, .body, SettingsValue, .body

### Community 221 - "CareerAvatar"
Cohesion: 0.33
Nodes (4): CareerAvatar, .body, .hue, .initials

### Community 223 - "MatchDetailPage"
Cohesion: 0.33
Nodes (6): MatchDetailPage, board, .id, overview, stats, .title

### Community 228 - "VoiceListenError"
Cohesion: 0.40
Nodes (5): VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable, recordFailed

### Community 230 - "AppSection"
Cohesion: 0.50
Nodes (4): AppSection, home, play, training

### Community 233 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

## Knowledge Gaps
- **1296 isolated node(s):** `bronze`, `silver`, `gold`, `platinum`, `diamond` (+1291 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1783 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **25 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `CameraScoreView`, `Identifiable`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `SetupView`, `LiveMatchState`, `GhostOffer`, `AverageScope`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `TrainingGoal`, `BotEngineTests`, `CareerSummary`, `OnlineSession`, `VisitLog`, `Level`, `CareerState`, `RankedHomeView`, `Int`, `Int`, `NormPoint`, `CareerMoneyView`, `BoardTrack`, `VoiceScoreListener`, `SetupView.swift`, `CareerStore`, `TrainingHomeView`, `TrainingKind`, `Int`, `PlayTime`, `TrainingPlayView`, `.make`, `Identifiable`, `.award`, `CoinTossView`, `View`, `OnlineMatchLink`, `GameConfig`, `DartPhotoSheet`, `Checkout`, `OnlineRoomView`, `NormPoint`, `.body`, `HistoryView`, `ClockStyle`, `RivalRow`, `HeadToHeadStandingView`, `LoginView`, `RankedRulesSheet`, `BotPickerSheet`, `PlayerStatsView`, `MatchCompletionTests`, `CompareRow`, `CareerMatchResult`, `ClassicTrainingSetupView`, `CaseIterable`, `.data`, `GhostPickerSheet`, `Equatable`, `TrainingSetupView`, `CelebrationFillGIF`, `CheckoutStats`, `DoubleInsight`, `.tapHaptic`, `CommentaryTakeRecorder`, `DartiqoAccount`, `GameMode`, `CareerHeroPanel`, `Coordinator`, `HistoryOrder`, `HeadToHeadPregameView`, `CareerTournamentDetail`, `GameMode`, `StatsView.swift`, `BullOffView`, `Bool`, `SettingsView.swift`, `MatchSettingsSheet`, `CommentaryCue`, `CareerSkill`, `MatchLiveActivity`, `CommentaryLibraryView`, `MatchUpload`, `ProfileDotPulse`, `MatchLiveActivityWidget.swift`, `BoardPointModel`, `DateRangeSheet`, `ScoreEntryError`, `TrainingModels.swift`, `HeadToHead`, `AvatarPicker`, `CareerTimeTravelView`, `View`, `CommentaryRecordView`, `CareerCalendarView`, `TapOrHoldControl`, `DirectoryPerson`, `MakersNoteView.swift`, `MatchHistoryRow`, `TrainingXPBreakdown`, `Opening`, `AppIconPicker`, `RankedLeague`, `ProfileView.swift`, `FriendRecordView`, `Equatable`, `CommentaryLibrary`, `RankedResultView`, `MatchTabAccessory`, `.player`, `FriendDirectory`, `LegCeremonyView`, `ProfileBadge`, `PlayTimeActivityCalendar`, `CareerRoute`, `.apply`, `CodingKeys`, `.data`, `Int`, `CodingKeys`, `PlayTimeLabel`, `PlayTime`, `Match`, `RankedSearchView`, `Path`, `MatchLiveActivityViews.swift`, `RivalKey`, `Color`, `Kind`, `FriendPickerSheet`, `GhostKind`, `TouchDartboard`, `MatchView`, `StatsPeriod`, `View`, `ProfileView`, `GameOutcome`, `VisionNetwork`, `HeadToHeadProfileEntry`, `QuickPlaySheet`, `DuelRow`, `Commentator`, `LiveBoard`, `HistoryResultFilter`, `.body`, `CareerTimeBar`, `HomeAverageTrend`, `MapState`, `SettingsRowLayout`, `SkillChart`, `SwiftUI`, `.body`, `CareerBracketCanvas`, `HistoryModeFilter`, `BiometryKind`, `CareerTournamentInfoSheet`, `TrainingFeedback`, `SeatDraft`, `.init`, `GhostCategory`, `Level`, `DecidingLegStarterView`, `CalibrationPage`, `SettingsView`, `.chart`, `ClipFilter`, `Kind`, `Probe`, `CareerTournamentView.swift`, `SettingsLink`, `CareerAvatar`, `MatchDetailPage`, `VoiceListenError`, `MatchScoreboard`, `MatchClock`?**
  _High betweenness centrality (0.457) - this node is a cross-community bridge._
- **Are the 26 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 26 INFERRED edges - model-reasoned connections that need verification._
- **What connects `bronze`, `silver`, `gold` to the rest of the system?**
  _1296 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `CameraScoreView` be split into smaller, more focused modules?**
  _Cohesion score 0.07972027972027972 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `CameraScoreView`, `Identifiable`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `LiveMatchState`, `GhostOffer`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `BotEngineTests`, `CareerSummary`, `Level`, `CareerState`, `Int`, `NormPoint`, `CareerMoneyView`, `Foundation`, `BoardTrack`, `SetupView.swift`, `TrainingKind`, `Int`, `PlayTime`, `.make`, `Identifiable`, `.award`, `String`, `CoinTossView`, `View`, `GameConfig`, `DartPhotoSheet`, `OnlineRoomView`, `NormPoint`, `HeadToHeadStandingView`, `LoginView`, `Double`, `BotPickerSheet`, `PlayerStatsView`, `XCTestCase`, `CompareRow`, `CareerMatchResult`, `ClassicTrainingSetupView`, `Equatable`, `CheckoutStats`, `DoubleInsight`, `.tapHaptic`, `GameMode`, `CareerHeroPanel`, `HeadToHeadPregameView`, `CareerTournamentDetail`, `SIMD2`, `MatchSettingsSheet`, `ScoringSetup`, `CareerSkill`, `CommentaryLibraryView`, `MatchUpload`, `ProfileDotPulse`, `BoardPointModel`, `TrainingModels.swift`, `HeadToHead`, `CareerTimeTravelView`, `View`, `ProfileDotPulse`, `CGFloat`, `RankedLeague`, `ProfileView.swift`, `FriendRecordView`, `FriendDirectory`, `LaunchView`, `LegCeremonyView`, `.reading`, `CareerRoute`, `Match`, `RankedSearchView`, `Path`, `Color`, `MatchView`, `View`, `VisionNetwork`, `CGFloat`, `BoardGeometry`, `DuelRow`, `LiveBoard`, `BoardCalibrationView`, `.body`, `Color`, `HomeAverageTrend`, `SkillRadar`, `SkillChart`, `CareerBracketCanvas`, `SeatDraft`, `Level`, `CalibrationPage`, `.chart`, `CareerTournamentView.swift`, `CareerAvatar`, `BotStatistics`, `.likelyFixes`?**
  _High betweenness centrality (0.164) - this node is a cross-community bridge._
- **Are the 104 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 104 INFERRED edges - model-reasoned connections that need verification._
- **Should `Identifiable` be split into smaller, more focused modules?**
  _Cohesion score 0.0630673674151935 - nodes in this community are weakly interconnected._