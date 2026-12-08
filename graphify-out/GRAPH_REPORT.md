# Graph Report - design-league-search-5e0ce4  (2026-12-08)

## Corpus Check
- 234 files · ~362,191 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 17 file(s) not represented in the graph (top: .plist 6, (none) 2, .mlmodel 2)

## Summary
- 7137 nodes · 21766 edges · 219 communities (193 shown, 26 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 2072 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `e36eb248`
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
- ModeInfoSheet
- HistoryView
- ClockStyle
- Color
- Color
- LoginView
- Double
- OnlineHistoryRecord
- IslandRefresh.swift
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- XCTestCase
- MatchCompletionTests
- Avatar
- CareerMatchResult
- ClassicTrainingSetupView
- TrainingDefinition
- .data
- GhostPickerSheet
- Equatable
- TrainingLevel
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
- .tapHaptic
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
- ButtonStyle
- CommentaryRecordView
- ProfileCardButtonStyle
- CareerCalendarItem
- TapOrHoldControl
- MatchXPBreakdown
- MakersNoteView.swift
- ViewModifier
- CGFloat
- .commitTraining
- Opening
- Dartiqo
- HomeHeroBackground
- RankedLeague
- ProfileView.swift
- FriendRecordView
- Equatable
- CodePasteControl
- RankedResultView
- MatchTabAccessory
- .player
- .project
- FriendDirectory
- LaunchView
- LegCeremonyView
- ProfileBadge
- PlayTimeActivityCalendar
- ScoringSurface
- .reading
- CareerRoute
- LiveBoard
- .tasks
- TrainingInfoSheet
- CareerDefendingDecodeTests
- Int
- CodingKeys
- PlayTimeLabel
- Mode
- Match
- RankedSearchView
- Path
- MatchLiveActivityViews.swift
- RivalKey
- Color
- Kind
- LoginView
- .render
- TouchDartboard
- ShakeView
- InactivityLockTests
- .aim
- MatchView
- StatsPeriod
- View
- PreviewSupport
- StreakSheet
- MatchScoreBanner
- VisionNetwork
- HeadToHeadView.swift
- CodingKeys
- QuickPlaySheet
- Kind
- .stride
- PairDataset
- DuelRow
- JSONDocument
- LiveBoard
- MatchLiveActivityWidget
- HistoryResultFilter
- BoardCalibrationView
- PreviewView
- ViewModifier
- pairs.py
- .adoptLocalServer
- HomeAverageTrend
- MapState
- SkillRadar
- CountingNumber
- SkillChart
- SwiftUI
- .discoverLocalServer
- CGFloat
- DartiqoUITests
- CodingKeys
- BiometryKind
- MatchHistoryRow
- SeededRandom
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- Venue
- BoardDataset
- SeatDraft
- .scoreboard
- ProfileFriendsCard
- Level
- DecidingLegStarterView
- .chart
- HomeActivityCard
- Tab
- Kind
- Probe
- README.md
- .subscript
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
- `Postup` --references--> `DartTipTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/DartTipTests.swift
- `Postup` --references--> `BoardPointTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/BoardPointTests.swift
- `Opravy z aplikace` --references--> `TipSamples`  [INFERRED]
  Tools/DartVision/README.md → Dartiqo/Core/Board/DartShot.swift
- `.badges` --calls--> `RankedBadge`  [INFERRED]
  Dartiqo/Features/Ranked/RankedResultView.swift → Dartiqo/Features/Ranked/RankedBadge.swift
- `.statsSource` --references--> `AbilityPreview`  [INFERRED]
  Dartiqo/Features/Career/CareerHomeView.swift → Dartiqo/Data/Online/CareerAPI.swift

## Import Cycles
- None detected.

## Communities (219 total, 26 thin omitted)

### Community 0 - "CameraScoreView"
Cohesion: 0.07
Nodes (32): BoardCalibration, .cameraSpace, .isCalibrated, .isCameraMapped, CameraHit, .needsCheck, CameraHitChips, .body (+24 more)

### Community 1 - "Identifiable"
Cohesion: 0.05
Nodes (65): CareerAPI, AbilityPreview, ArticleResponse, AutoplayResponse, Result, Empty, Failure, ForecastResponse (+57 more)

### Community 2 - "AppStore"
Cohesion: 0.05
Nodes (42): .content, AppStore, .activeMatch, .activeTrainingSession, .average, .boardCalibration, .boardMapper, .commentator (+34 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (10): BoardGeometry, MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .targets (+2 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.12
Nodes (19): BoardGeometry, triples, singles, RGB, .color, SegmentRoseChart, .accessibilitySummary, .body (+11 more)

### Community 5 - "Aim"
Cohesion: 0.13
Nodes (12): TrainingDeals, Aim, anyDouble, anySingle, anyTriple, bull, .example, innerBull (+4 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (49): GameMode, .tileColors, OnlineSetupMode, SetupStep, game, opening, rules, .title (+41 more)

### Community 7 - "LiveMatchState"
Cohesion: 0.15
Nodes (6): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, LiveMatchStateTests

### Community 9 - "GhostOffer"
Cohesion: 0.08
Nodes (18): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+10 more)

### Community 10 - "AverageScope"
Cohesion: 0.09
Nodes (21): AverageScope, .detail, hidden, .id, leg, match, perLeg, .symbol (+13 more)

### Community 11 - "TrainingRun"
Cohesion: 0.16
Nodes (17): TrainingAssignment, TrainingFeedback, advance, bust, checkout, halved, hit, life (+9 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.05
Nodes (41): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .presets (+33 more)

### Community 14 - "DartWatch"
Cohesion: 0.07
Nodes (20): BoardGrid, Sampler, DartAxis, Pose, DartBlobs, Scan, Tip, DartWatch (+12 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.09
Nodes (11): TrainingEngine, TrainingAction, dart, ready, TrainingConfig, TrainingSession, .definition, .hitOrMiss (+3 more)

### Community 16 - "TrainingGoal"
Cohesion: 0.16
Nodes (5): TrainingCoach, TrainingContext, TrainingRecommendation, .id, TrainingRNG

### Community 17 - "BotEngineTests"
Cohesion: 0.06
Nodes (19): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+11 more)

### Community 18 - "CareerSummary"
Cohesion: 0.08
Nodes (17): ListResponse, CareerSummary, CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body (+9 more)

### Community 19 - "OnlineSession"
Cohesion: 0.06
Nodes (18): OnlineLobbySettings, .invitesSection, OnlineJoinView, .codeField, .complete, .progress, OnlineSession, .api (+10 more)

### Community 20 - "VisitLog"
Cohesion: 0.07
Nodes (33): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, Kind (+25 more)

### Community 21 - "Level"
Cohesion: 0.23
Nodes (4): BotDifficulty, Blend, BotThrowModel, .shownLevel

### Community 22 - "CareerState"
Cohesion: 0.04
Nodes (62): CareerDefense, .id, Ranking, .code, oom, protour, .short, CareerDateBadge (+54 more)

### Community 23 - "RankedHomeView"
Cohesion: 0.06
Nodes (40): RankedBoardPlayer, RankedLeaderboard, LobbyPanel, OnlinePill, .body, OnlineRowDivider, .body, RankedBadge (+32 more)

### Community 24 - "Int"
Cohesion: 0.09
Nodes (23): CareerPlayerDetail, Attributes, Real, CareerStats, HeadToHead, PhotoCredit, Player, Ranking (+15 more)

### Community 25 - "OnlineMatch"
Cohesion: 0.05
Nodes (41): .summary, Dart, OnlineBoard, .thrownDarts, OnlineFailure, .errorDescription, OnlineInvite, .rules (+33 more)

### Community 26 - "NormPoint"
Cohesion: 0.05
Nodes (26): BoardAnchors, .outers, .anchors, .draft, BoardMapper, .isReady, .quality, CalibrationPoints (+18 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.06
Nodes (37): CareerText, CareerFinance, PrizeMoney, Sponsor, CareerMoneyView, .body, Flow, .id (+29 more)

### Community 28 - "Foundation"
Cohesion: 0.11
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "BoardTrack"
Cohesion: 0.12
Nodes (17): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+9 more)

### Community 30 - "VoiceScoreListener"
Cohesion: 0.05
Nodes (16): RecorderFinishProxy, VoiceScoreListener, .isListening, Phase, askingPermission, idle, listening, preparing (+8 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.05
Nodes (46): ClosedRange, .modeBar, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData, Pin (+38 more)

### Community 32 - "CareerStore"
Cohesion: 0.04
Nodes (61): CareerNewsItem, CareerPlayersPage, Row, ArenaScene, .body, .palette, .symbol, .symbolStyle (+53 more)

### Community 33 - "dataset.py"
Cohesion: 0.11
Nodes (17): background(), board_from_image(), dart_mask(), directional_blur(), disc(), photometric(), photometric_pair(), recolour() (+9 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.11
Nodes (18): TrainingHomeView, .body, .canAdvance, .games, .gameStep, .hasRulesStep, .headline, .isLastStep (+10 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (51): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+43 more)

### Community 36 - "Int"
Cohesion: 0.17
Nodes (9): SetupDraft, .includesMe, .canContinue, .coinTossPlayers, .ghostOffer, .handicapOverview, .rosterHint, SeatFace (+1 more)

### Community 37 - "PlayTime"
Cohesion: 0.16
Nodes (11): MatchPoint, Components, ContributionCell, .id, ContributionGrid, ContributionWeek, Day, .id (+3 more)

### Community 38 - "TrainingPlayView"
Cohesion: 0.08
Nodes (19): TrainingResult, .hero, TrainingPlayView, .body, .bottomBar, .cameraReady, .canEditThrownDarts, .canUndo (+11 more)

### Community 39 - ".make"
Cohesion: 0.19
Nodes (6): PlayerLevel, .growthLabel, TrainingAchievements, .level, .levelProgress, PlayerLevelTests

### Community 40 - "CareerProfileView"
Cohesion: 0.15
Nodes (10): AchievementsResponse, CareerAchievement, .id, CareerHistory, Rival, .id, CareerProfileView, .body (+2 more)

### Community 41 - ".award"
Cohesion: 0.12
Nodes (10): MatchRewards, .averageBands, .checkoutBands, MatchXPAward, .breakdown, MatchXPBook, MatchXPConfig, MatchXPLine (+2 more)

### Community 42 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 43 - "CoinTossView"
Cohesion: 0.11
Nodes (20): .currentPlayer, Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront() (+12 more)

### Community 44 - "View"
Cohesion: 0.13
Nodes (15): PrimaryButton, BarItem, .id, BarList, .body, czech(), MatchDetailView, .body (+7 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.10
Nodes (11): CareerMatchView, .body, .activeMatch, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .isRanked (+3 more)

### Community 46 - "GameConfig"
Cohesion: 0.06
Nodes (31): .inputDescription, GameConfig, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs (+23 more)

### Community 47 - "DartPhotoSheet"
Cohesion: 0.05
Nodes (29): DartShot, TipSamples, .count, Found, Kind, added, corrected, Point (+21 more)

### Community 48 - "Checkout"
Cohesion: 0.15
Nodes (15): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, OutRule (+7 more)

### Community 49 - "OnlineRoomView"
Cohesion: 0.05
Nodes (34): OnlineCapsuleButton, .body, OnlineCompletion, OnlineHeader, .body, OnlineNotice, .body, OnlinePressScale (+26 more)

### Community 51 - "ModeInfoSheet"
Cohesion: 0.67
Nodes (4): ModeInfoSheet, .beats, .body, .rules

### Community 52 - "HistoryView"
Cohesion: 0.08
Nodes (23): czechCount(), HistoryDeleteTarget, .id, match, training, HistoryMonth, HistoryView, .archiveEmpty (+15 more)

### Community 53 - "ClockStyle"
Cohesion: 0.10
Nodes (13): ClockStyle, any, doubles, .id, .title, .config, PressScale, FriendPickerTarget (+5 more)

### Community 54 - "Color"
Cohesion: 0.12
Nodes (17): H2HOutcome, draw, .id, loss, .short, .title, win, DefenceBar (+9 more)

### Community 55 - "Color"
Cohesion: 0.13
Nodes (15): H2HFace, HeadToHeadPreviewCard, .opponentPhoto, HeadToHeadStandingView, .boardsSection, .body, .decided, .historyMatches (+7 more)

### Community 56 - "LoginView"
Cohesion: 0.15
Nodes (10): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, .body, ServerSheet (+2 more)

### Community 57 - "Double"
Cohesion: 0.05
Nodes (34): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardRings, Double (+26 more)

### Community 58 - "OnlineHistoryRecord"
Cohesion: 0.29
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 59 - "IslandRefresh.swift"
Cohesion: 0.13
Nodes (14): EnvironmentValues, IslandBlob, .animatableData, .body, IslandDrop, IslandPull, IslandPullRefresh, .body (+6 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.11
Nodes (16): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+8 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.11
Nodes (14): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+6 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.13
Nodes (13): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+5 more)

### Community 65 - "Avatar"
Cohesion: 0.13
Nodes (21): Avatar, .header, .body, CompareRow, .id, .leader, .split, CompareTable (+13 more)

### Community 66 - "CareerMatchResult"
Cohesion: 0.13
Nodes (13): CareerMatchResult, .background, .body, .currentScore, .detail, .footnote, .hero, .legs (+5 more)

### Community 67 - "ClassicTrainingSetupView"
Cohesion: 0.11
Nodes (22): ClassicTrainingSetupView, .body, .descent, ClassicTrainingSpec, Setting, accuracy, checkoutHint, darts (+14 more)

### Community 68 - "TrainingDefinition"
Cohesion: 0.09
Nodes (22): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingCategory, accuracy (+14 more)

### Community 70 - "GhostPickerSheet"
Cohesion: 0.05
Nodes (39): GhostCategory, day, form, .id, match, record, smart, .title (+31 more)

### Community 71 - "Equatable"
Cohesion: 0.07
Nodes (37): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+29 more)

### Community 72 - "TrainingLevel"
Cohesion: 0.11
Nodes (19): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), resolvedLevel(), TrainingLevel, adaptive, advanced (+11 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.08
Nodes (20): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+12 more)

### Community 75 - "DoubleInsight"
Cohesion: 0.07
Nodes (23): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+15 more)

### Community 76 - "HomeView.swift"
Cohesion: 0.10
Nodes (24): FeaturePreview, .body, HomeHero, .body, .dateText, HomePressStyle, HomeRow, .body (+16 more)

### Community 78 - "train.py"
Cohesion: 0.10
Nodes (9): main(), Block, conv(), decode(), Deployed, DeployedPair, focal_loss(), PointNet (+1 more)

### Community 79 - "DartiqoAccount"
Cohesion: 0.07
Nodes (10): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, TokenStore (+2 more)

### Community 80 - "GameMode"
Cohesion: 0.15
Nodes (20): PlayTime, .activeDays, .busiestDay, .perActiveDay, .perMatch, .total, .playTime, .monthBars (+12 more)

### Community 82 - ".dismiss"
Cohesion: 0.05
Nodes (33): Contacts, ContactsUI, DirectoryPerson, .fullName, ContactPicker, Coordinator, Draft, fetchedAvatar() (+25 more)

### Community 83 - "CaseIterable"
Cohesion: 0.06
Nodes (31): EntryStyle, darts, .id, .title, total, BoardLens, fields, .id (+23 more)

### Community 84 - "HeadToHeadPregameView"
Cohesion: 0.12
Nodes (15): .yearMonthTotals, HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration (+7 more)

### Community 85 - "CareerTournamentView"
Cohesion: 0.07
Nodes (30): CareerPlayerRef, .isMe, CareerTournamentDetail, Match, .isPlayed, Qualification, Reference, Round (+22 more)

### Community 86 - "GameMode"
Cohesion: 0.17
Nodes (10): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+2 more)

### Community 87 - "StatsView.swift"
Cohesion: 0.11
Nodes (24): historyDay(), HistoryDetailHeader, .body, HistoryRowCard, HistorySection, .body, .body, .detail (+16 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "evaluate.py"
Cohesion: 0.13
Nodes (13): score(), boards(), main(), outcomes(), pair_line(), pair_outcomes(), phantom(), evaluate_board() (+5 more)

### Community 90 - "Bool"
Cohesion: 0.09
Nodes (7): VoiceScoreMode, darts, .id, .title, total, TurnSnapshot, .dartTitle

### Community 91 - "CareerState"
Cohesion: 0.14
Nodes (13): AnyTransition, .tearOff, CalendarSheet, .body, CareerTravelStage, .body, .pad, .progress (+5 more)

### Community 92 - "SettingsView.swift"
Cohesion: 0.04
Nodes (68): TrainingRewards, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, CalibrationPage, .body (+60 more)

### Community 93 - ".tapHaptic"
Cohesion: 0.07
Nodes (5): Transaction, .id, .dartEditCover, ProfileBadge, .profile

### Community 95 - "CommentaryCue"
Cohesion: 0.08
Nodes (19): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+11 more)

### Community 96 - "CareerSkill"
Cohesion: 0.13
Nodes (24): CareerMatchSample, .checkoutPct, CareerSkill, .id, CareerSkillDetailSheet, .body, .current, CareerSkillPage (+16 more)

### Community 98 - "CommentaryLibraryView"
Cohesion: 0.05
Nodes (38): Commentator, custom, .id, system, .title, .body, ClipFilter, all (+30 more)

### Community 99 - "MatchUpload"
Cohesion: 0.18
Nodes (11): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+3 more)

### Community 100 - "ProfileDotPulse"
Cohesion: 0.17
Nodes (7): FriendFace, .tint, ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "LogoutConfirmation"
Cohesion: 0.25
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 103 - "BoardPointModel"
Cohesion: 0.09
Nodes (10): BoardPointModel, Found, .isAvailable, heat, BoardPointTests, ModelFixtures, Anchor, .bundle (+2 more)

### Community 104 - "DateRangeSheet"
Cohesion: 0.14
Nodes (10): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+2 more)

### Community 105 - "ScoreEntryError"
Cohesion: 0.12
Nodes (15): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+7 more)

### Community 106 - "TrainingModels.swift"
Cohesion: 0.09
Nodes (26): TrainingPlans, AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare (+18 more)

### Community 107 - "HeadToHead"
Cohesion: 0.12
Nodes (15): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+7 more)

### Community 108 - "BotPortrait"
Cohesion: 0.18
Nodes (6): .levelScrubber, BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 109 - "AvatarPicker"
Cohesion: 0.14
Nodes (14): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+6 more)

### Community 110 - "CareerTimeTravelView"
Cohesion: 0.12
Nodes (8): CareerTimeTravelView, .body, .calendar, .days, .header, .legend, Marker, .status

### Community 111 - "ButtonStyle"
Cohesion: 0.08
Nodes (14): AnyPrimitiveButtonStyle, HomeRowPressStyle, TrainingCategory, .tileColors, TrainingCenterView, .divider, .header, .progressCard (+6 more)

### Community 112 - "CommentaryRecordView"
Cohesion: 0.10
Nodes (18): samples, CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micButton, .micCaption (+10 more)

### Community 113 - "ProfileCardButtonStyle"
Cohesion: 0.29
Nodes (3): AvatarPressStyle, ProfileCardButtonStyle, .body

### Community 114 - "CareerCalendarItem"
Cohesion: 0.07
Nodes (28): CalendarResponse, .defenses, CareerCalendarItem, .defenses, .isMine, .month, Equipment, .id (+20 more)

### Community 115 - "TapOrHoldControl"
Cohesion: 0.16
Nodes (5): TapOrHoldControl, Phase, dragged, held, pressing

### Community 116 - "MatchXPBreakdown"
Cohesion: 0.18
Nodes (5): MatchXPBreakdown, .explanation, .hasAward, .total, MatchRewardsTests

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "ViewModifier"
Cohesion: 0.09
Nodes (17): HistoryCardStyle, HistoryGroupRowStyle, HistoryPressStyle, HistoryRowPlace, .isFirst, .isLast, .shape, RecentGamesCard (+9 more)

### Community 121 - "Opening"
Cohesion: 0.14
Nodes (11): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+3 more)

### Community 122 - "Dartiqo"
Cohesion: 0.08
Nodes (11): ActivityKit, CoreGraphics, CoreML, CoreVideo, Dartiqo, DartiqoTests, Foundation, ImageIO (+3 more)

### Community 123 - "HomeHeroBackground"
Cohesion: 0.36
Nodes (4): AnimatedLogo, .body, HomeHeroBackground, .body

### Community 124 - "RankedLeague"
Cohesion: 0.04
Nodes (63): RankedChange, .after, .afterTitle, .before, .beforeTitle, .changedLeague, RankedEvent, promoted (+55 more)

### Community 125 - "ProfileView.swift"
Cohesion: 0.11
Nodes (25): Milestone, .id, MilestonesView, .body, ProfileChrome, ProfileGroup, .body, ProfileHero (+17 more)

### Community 126 - "FriendRecordView"
Cohesion: 0.14
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "Equatable"
Cohesion: 0.06
Nodes (19): APIConnection, APIError, badServer, .errorDescription, network, server, unauthorized, DartiqoAPI (+11 more)

### Community 128 - "CodePasteControl"
Cohesion: 0.22
Nodes (3): CodePasteControl, PasteTarget, .joinBar

### Community 129 - "RankedResultView"
Cohesion: 0.09
Nodes (23): RankedBonus, Kind, checkout, oneEighty, .percentText, .shortTitle, .symbol, .title (+15 more)

### Community 130 - "MatchTabAccessory"
Cohesion: 0.14
Nodes (12): MainTabView, .body, MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore (+4 more)

### Community 131 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 132 - ".project"
Cohesion: 0.11
Nodes (7): .tiltRatio, DartLearning, DartSample, .cameraAccuracy, CalibrationDemo, Frame, .isOn

### Community 133 - "FriendDirectory"
Cohesion: 0.05
Nodes (37): FriendActionButton, .body, FriendBanner, .body, FriendCardModifier, .radius, FriendCopy, FriendDirectory (+29 more)

### Community 134 - "LaunchView"
Cohesion: 0.10
Nodes (12): .body, LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView (+4 more)

### Community 135 - "LegCeremonyView"
Cohesion: 0.06
Nodes (33): BoardDetailSelection, .id, CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background (+25 more)

### Community 136 - "ProfileBadge"
Cohesion: 0.16
Nodes (14): .body, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body, ProfileHeadToHeadCard (+6 more)

### Community 137 - "PlayTimeActivityCalendar"
Cohesion: 0.25
Nodes (6): HeatmapView, .body, PlayTimeActivityCalendar, .body, MonthGroup, .visibleHint

### Community 138 - "ScoringSurface"
Cohesion: 0.11
Nodes (12): .botIsThrowing, .holdingBotVisit, .screen, ScoringSurface, board, camera, grid, .icon (+4 more)

### Community 139 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 140 - "CareerRoute"
Cohesion: 0.07
Nodes (24): CareerNextMatchCard, .body, .format, .header, .versus, .when, CareerText, CareerUpNextCard (+16 more)

### Community 141 - "LiveBoard"
Cohesion: 0.15
Nodes (10): .logVisits, LiveBoard, Event, bust, dart, leg, visit, Player (+2 more)

### Community 142 - ".tasks"
Cohesion: 0.23
Nodes (10): DailyChallengeSheet, .body, HomeCell, .body, HomeRing, .body, .dailyToolbarButton, .moreGroup (+2 more)

### Community 143 - "TrainingInfoSheet"
Cohesion: 0.17
Nodes (14): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingInfoSheet (+6 more)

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
Cohesion: 0.10
Nodes (6): BoardStats, .averageRadius, .averageScore, .total, .matchCovers, PlayerStatsSheetLock

### Community 150 - "RankedSearchView"
Cohesion: 0.04
Nodes (47): RankedVersus, Form, Mutual, .style, RankedLeagueStyle, .gradient, .body, RankedSearchFeedback (+39 more)

### Community 151 - "Path"
Cohesion: 0.28
Nodes (4): Path, .body, RankedBadgeShape, .body

### Community 152 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 153 - "RivalKey"
Cohesion: 0.20
Nodes (3): RivalKey, .id, HeadToHeadTests

### Community 154 - "Color"
Cohesion: 0.07
Nodes (30): .score, DartChip, .body, .tint, GameOutcome, .badgeSymbol, .color, draw (+22 more)

### Community 155 - "Kind"
Cohesion: 0.29
Nodes (7): Kind, consistency, deciding, finishing, mental, pressure, scoring

### Community 156 - "LoginView"
Cohesion: 0.14
Nodes (12): LoginView, .background, .canLogin, .divider, Field, identity, password, .footer (+4 more)

### Community 157 - ".render"
Cohesion: 0.28
Nodes (3): BoardImage, FrameWarp, Planes

### Community 158 - "TouchDartboard"
Cohesion: 0.18
Nodes (4): .body, BoardInteractionModifier, TouchDartboard, .body

### Community 159 - "ShakeView"
Cohesion: 0.25
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 160 - "InactivityLockTests"
Cohesion: 0.13
Nodes (8): RootView, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, .lockGrace, InactivityLock, InactivityLockTests

### Community 162 - "MatchView"
Cohesion: 0.05
Nodes (27): MatchView, .appIsActive, .body, .botTaskKey, .ceremonyChromeGap, .clockRuns, .correctionCover, .correctionPresented (+19 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "View"
Cohesion: 0.08
Nodes (20): .expanded, AppFont, .score, .header, .header, .missing, MatchColors, .card (+12 more)

### Community 165 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 166 - "StreakSheet"
Cohesion: 0.24
Nodes (9): .streakToolbarButton, StreakSheet, .body, .days, .hero, .streak, .summary, .todayDone (+1 more)

### Community 167 - "MatchScoreBanner"
Cohesion: 0.24
Nodes (7): HistoryTabs, .body, .detailHero, MatchScoreBanner, .body, .tint, outcome()

### Community 168 - "VisionNetwork"
Cohesion: 0.05
Nodes (17): BoardReference, DartFusion, Pick, .sure, Source, model, shape, DartTipModel (+9 more)

### Community 169 - "HeadToHeadView.swift"
Cohesion: 0.08
Nodes (28): HomeDots, .body, h2hCount(), H2HStandingBadge, .body, h2hStandingTint(), HeadToHeadDetailView, .body (+20 more)

### Community 170 - "CodingKeys"
Cohesion: 0.20
Nodes (10): CodingKeys, doubleIn, format, handicaps, legsToWin, mode, options, outRule (+2 more)

### Community 171 - "QuickPlaySheet"
Cohesion: 0.33
Nodes (4): QuickPlayOption, QuickPlaySheet, .body, .options

### Community 172 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 173 - ".stride"
Cohesion: 0.08
Nodes (9): Match, .dartLimitRounds, Match, .currentDarts, .liveProjection, ScoringRules, VisitOutcome, idealScoringDart() (+1 more)

### Community 174 - "PairDataset"
Cohesion: 0.11
Nodes (8): apply(), dart_style(), PairDataset, pose(), read_image(), DetailedPairs, pairs(), random_pose()

### Community 175 - "DuelRow"
Cohesion: 0.43
Nodes (4): DuelRow, .id, .leader, .split

### Community 176 - "JSONDocument"
Cohesion: 0.15
Nodes (4): JSONDocument, .readableContentTypes, StorageRecoveryView, .body

### Community 177 - "LiveBoard"
Cohesion: 0.14
Nodes (11): CareerLiveSimView, .api, .body, .content, .footer, .logSheet, .progressDivider, .stage (+3 more)

### Community 178 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 179 - "HistoryResultFilter"
Cohesion: 0.11
Nodes (20): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+12 more)

### Community 180 - "BoardCalibrationView"
Cohesion: 0.05
Nodes (23): VisionMode, calibrate, score, BoardCalibrationView, .autoSections, .body, .cameraLayer, .canSave (+15 more)

### Community 181 - "PreviewView"
Cohesion: 0.24
Nodes (4): CameraPreview, PreviewView, .layerClass, .videoPreviewLayer

### Community 182 - "ViewModifier"
Cohesion: 0.15
Nodes (14): BlockLabelStyle, DartboardArt, .body, EmptyCard, .body, Eyebrow, .body, HeroCardBackground (+6 more)

### Community 183 - "pairs.py"
Cohesion: 0.19
Nodes (7): os, main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 185 - "HomeAverageTrend"
Cohesion: 0.39
Nodes (3): HomeAverageTrend, .body, .statsPanel

### Community 186 - "MapState"
Cohesion: 0.15
Nodes (9): .color, MapState, .color, lost, off, rough, .spoken, starting (+1 more)

### Community 187 - "SkillRadar"
Cohesion: 0.48
Nodes (3): .skills, SkillRadar, .body

### Community 188 - "CountingNumber"
Cohesion: 0.32
Nodes (6): CountingNumber, .animatableData, .body, HomeStatsDetail, .body, .recentForm

### Community 189 - "SkillChart"
Cohesion: 0.53
Nodes (5): SkillChart, .body, .low, Point, .top

### Community 190 - "SwiftUI"
Cohesion: 0.08
Nodes (23): AVFoundation, Combine, EnvironmentValues, VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable, recordFailed (+15 more)

### Community 191 - ".discoverLocalServer"
Cohesion: 0.21
Nodes (5): LocalServerDiscovery, .parts, .months, .body, Network

### Community 192 - "CGFloat"
Cohesion: 0.06
Nodes (39): Array, BracketCard, .body, BracketConnectors, .animatableData, BracketMetrics, .unit, BracketPlacement (+31 more)

### Community 194 - "CodingKeys"
Cohesion: 0.19
Nodes (10): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds (+2 more)

### Community 195 - "BiometryKind"
Cohesion: 0.25
Nodes (8): BiometryKind, .current, deviceCode, faceID, opticID, .symbol, touchID, .unlockTitle

### Community 196 - "MatchHistoryRow"
Cohesion: 0.33
Nodes (6): MatchHistoryRow, .body, .me, .rivals, .rowStatus, .title

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 200 - "Venue"
Cohesion: 0.33
Nodes (6): Venue, bot, ghost, local, online, solo

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 202 - "SeatDraft"
Cohesion: 0.08
Nodes (10): BotChoice, .isCustom, Gaussian, ResolvedBot, .isCustom, GamePreset, Match, SeatDraft (+2 more)

### Community 206 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 207 - "Level"
Cohesion: 0.22
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 209 - "DecidingLegStarterView"
Cohesion: 0.06
Nodes (34): .body, Theme, .body, .body, DecidingLegStarterView, .body, Choice, bull (+26 more)

### Community 212 - ".chart"
Cohesion: 0.21
Nodes (9): Charts, TrainingChartsView, .body, .points, TrainingDayPoint, .id, TrainingPlanView, .body (+1 more)

### Community 214 - "Tab"
Cohesion: 0.33
Nodes (6): Tab, calendar, money, overview, player, rankings

### Community 216 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

### Community 233 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

## Knowledge Gaps
- **1294 isolated node(s):** `bronze`, `silver`, `gold`, `platinum`, `diamond` (+1289 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1776 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **26 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `CareerMoneyView` to `CameraScoreView`, `Identifiable`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `SetupView`, `LiveMatchState`, `GhostOffer`, `AverageScope`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `TrainingGoal`, `BotEngineTests`, `CareerSummary`, `OnlineSession`, `VisitLog`, `Level`, `CareerState`, `RankedHomeView`, `Int`, `OnlineMatch`, `NormPoint`, `BoardTrack`, `VoiceScoreListener`, `SetupView.swift`, `CareerStore`, `TrainingHomeView`, `TrainingKind`, `Int`, `PlayTime`, `TrainingPlayView`, `.make`, `CareerProfileView`, `.award`, `ContentState`, `CoinTossView`, `View`, `OnlineMatchLink`, `GameConfig`, `DartPhotoSheet`, `Checkout`, `OnlineRoomView`, `ModeInfoSheet`, `HistoryView`, `ClockStyle`, `Color`, `Color`, `LoginView`, `OnlineHistoryRecord`, `BotPickerSheet`, `PlayerStatsView`, `Avatar`, `CareerMatchResult`, `ClassicTrainingSetupView`, `TrainingDefinition`, `.data`, `GhostPickerSheet`, `Equatable`, `TrainingLevel`, `CelebrationFillGIF`, `CheckoutStats`, `DoubleInsight`, `HomeView.swift`, `CommentaryTakeRecorder`, `DartiqoAccount`, `GameMode`, `.dismiss`, `CaseIterable`, `HeadToHeadPregameView`, `CareerTournamentView`, `GameMode`, `StatsView.swift`, `BullOffView`, `Bool`, `CareerState`, `SettingsView.swift`, `.tapHaptic`, `CommentaryCue`, `CareerSkill`, `MatchLiveActivity`, `CommentaryLibraryView`, `MatchUpload`, `ProfileDotPulse`, `MatchLiveActivityWidget.swift`, `BoardPointModel`, `DateRangeSheet`, `ScoreEntryError`, `TrainingModels.swift`, `HeadToHead`, `AvatarPicker`, `CareerTimeTravelView`, `ButtonStyle`, `CommentaryRecordView`, `CareerCalendarItem`, `MatchXPBreakdown`, `MakersNoteView.swift`, `ViewModifier`, `.commitTraining`, `Opening`, `RankedLeague`, `ProfileView.swift`, `FriendRecordView`, `Equatable`, `CodePasteControl`, `RankedResultView`, `MatchTabAccessory`, `.player`, `FriendDirectory`, `LegCeremonyView`, `ProfileBadge`, `PlayTimeActivityCalendar`, `ScoringSurface`, `CareerRoute`, `LiveBoard`, `.tasks`, `TrainingInfoSheet`, `Int`, `CodingKeys`, `PlayTimeLabel`, `Mode`, `Match`, `RankedSearchView`, `Path`, `MatchLiveActivityViews.swift`, `RivalKey`, `Color`, `Kind`, `LoginView`, `TouchDartboard`, `MatchView`, `StatsPeriod`, `View`, `StreakSheet`, `MatchScoreBanner`, `VisionNetwork`, `HeadToHeadView.swift`, `CodingKeys`, `QuickPlaySheet`, `Kind`, `DuelRow`, `LiveBoard`, `HistoryResultFilter`, `BoardCalibrationView`, `ViewModifier`, `.adoptLocalServer`, `HomeAverageTrend`, `MapState`, `CountingNumber`, `SkillChart`, `SwiftUI`, `.discoverLocalServer`, `CGFloat`, `CodingKeys`, `BiometryKind`, `MatchHistoryRow`, `SeatDraft`, `.init`, `ProfileFriendsCard`, `Level`, `DecidingLegStarterView`, `.chart`, `HomeActivityCard`, `Kind`, `Probe`, `MatchScoreboard`, `MatchClock`?**
  _High betweenness centrality (0.490) - this node is a cross-community bridge._
- **Are the 26 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 26 INFERRED edges - model-reasoned connections that need verification._
- **What connects `bronze`, `silver`, `gold` to the rest of the system?**
  _1294 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `CameraScoreView` be split into smaller, more focused modules?**
  _Cohesion score 0.07289002557544758 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `CameraScoreView`, `Identifiable`, `AppStore`, `Dart`, `SegmentRoseChart`, `LiveMatchState`, `GhostOffer`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `TrainingGoal`, `BotEngineTests`, `CareerSummary`, `Level`, `CareerState`, `Int`, `NormPoint`, `CareerMoneyView`, `Foundation`, `BoardTrack`, `SetupView.swift`, `CareerStore`, `TrainingKind`, `PlayTime`, `TrainingPlayView`, `.make`, `CareerProfileView`, `.award`, `CoinTossView`, `View`, `GameConfig`, `DartPhotoSheet`, `OnlineRoomView`, `Color`, `Color`, `LoginView`, `BotPickerSheet`, `PlayerStatsView`, `XCTestCase`, `Avatar`, `CareerMatchResult`, `ClassicTrainingSetupView`, `Equatable`, `TrainingLevel`, `CheckoutStats`, `DoubleInsight`, `HomeView.swift`, `GameMode`, `HeadToHeadPregameView`, `CareerTournamentView`, `Bool`, `CareerState`, `SettingsView.swift`, `.tapHaptic`, `ScoringSetup`, `CareerSkill`, `CommentaryLibraryView`, `MatchUpload`, `ProfileDotPulse`, `BoardPointModel`, `TrainingModels.swift`, `HeadToHead`, `CareerCalendarItem`, `MatchXPBreakdown`, `CGFloat`, `RankedLeague`, `ProfileView.swift`, `FriendRecordView`, `RankedResultView`, `.project`, `FriendDirectory`, `LaunchView`, `LegCeremonyView`, `.reading`, `CareerRoute`, `LiveBoard`, `.tasks`, `Match`, `RankedSearchView`, `Path`, `Color`, `.render`, `View`, `VisionNetwork`, `DuelRow`, `LiveBoard`, `BoardCalibrationView`, `HomeAverageTrend`, `SkillRadar`, `CountingNumber`, `SkillChart`, `CGFloat`, `SeatDraft`, `Level`, `.chart`, `BotStatistics`?**
  _High betweenness centrality (0.157) - this node is a cross-community bridge._
- **Are the 104 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 104 INFERRED edges - model-reasoned connections that need verification._
- **Should `Identifiable` be split into smaller, more focused modules?**
  _Cohesion score 0.05157493942540672 - nodes in this community are weakly interconnected._