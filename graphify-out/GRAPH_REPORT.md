# Graph Report - design-unify-app-3d4d41  (2026-12-07)

## Corpus Check
- 234 files · ~359,933 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 17 file(s) not represented in the graph (top: .plist 6, (none) 2, .mlmodel 2)

## Summary
- 7089 nodes · 21664 edges · 232 communities (207 shown, 25 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 2068 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `6c22be1e`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- CameraScoreView
- FriendRecordView
- AppStore
- Dart
- SegmentRoseChart
- Aim
- SetupView
- LiveMatchState
- Painter
- GhostOffer
- Sendable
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
- BoardFrameAnalyzer
- .find
- CareerMoneyView
- Foundation
- Path
- VoiceScoreListener
- SetupView.swift
- CareerStore
- dataset.py
- TrainingHomeView
- TrainingKind
- Int
- PlayTime
- DartShot
- .make
- Decodable
- .award
- CareerRoute
- CoinTossView
- MatchDetailView
- OnlineMatchLink
- GameConfig
- OnlineHomeView
- Checkout
- OnlineRoomView
- SIMD2
- DartiqoUITests
- HistoryView
- ClockStyle
- DartTipModel
- Color
- LoginView
- Double
- RivalKey
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- XCTestCase
- MatchCompletionLedger
- View
- CareerMatchResult
- ClassicTrainingSetupView
- TrainingDefinition
- .data
- Coordinator
- .format
- ContentState
- CelebrationFillGIF
- CheckoutStats
- DoubleInsight
- HomeView.swift
- CommentaryTakeRecorder
- train.py
- DartiqoAccount
- GameMode
- CareerTimeTravelView
- .dismiss
- GhostKind
- HeadToHeadPregameView
- CareerTournamentView
- GameMode
- ViewModifier
- BullOffView
- evaluate.py
- Match
- CareerTravelStage
- SettingsView.swift
- CommentaryCue
- ScoringSetup
- CommentaryRecordView
- CareerSkill
- MatchLiveActivity
- IslandPullRefresh
- .tapHaptic
- ProfileDotPulse
- MatchLiveActivityWidget.swift
- VisionNetwork
- .render
- DateRangeSheet
- ScoreEntryError
- Commentator
- TrainingInfoSheet
- BotPortrait
- AvatarPicker
- VoiceScoreParser
- TrainingDefinition
- BoardCalibrationView
- ShakeView
- CareerCalendarItem
- TapOrHoldControl
- .rosterStep
- MakersNoteView.swift
- RecentGamesCard
- BoardPointModel
- FriendFindView
- OnlineHistoryRecord
- Dartiqo
- View
- RankedLeague
- ProfileView.swift
- FriendRecordView
- Equatable
- Path
- TrainingXPBreakdown
- MatchTabAccessory
- CodingKeys
- NormPoint
- FriendDirectory
- LaunchView
- LegCeremonyView
- ProfileBadge
- .parse
- PlayerStatsSheetController
- .reading
- BoardReference
- PlayTimeActivityCalendar
- FriendsView
- CommentaryLibrary
- .tasks
- Int
- CodingKeys
- PlayTimeLabel
- Identifiable
- MatchView
- RankedSearchView
- FriendPickerSheet
- MatchLiveActivityViews.swift
- Profile
- Color
- View
- Color
- .data
- Identifiable
- HistoryModeFilter
- InactivityLockTests
- ZoomableDartboard
- Match
- StatsPeriod
- .caption
- PreviewSupport
- QuickPlaySheet
- SmoothExpand
- Opening
- DartTipTests
- AppIconPicker
- HomeHero
- Equatable
- TrainingSetupView
- PairDataset
- LogoutConfirmation
- AppStore.swift
- CareerLiveSimView
- CareerProfileView
- HistoryResultFilter
- CameraSession
- NormPoint
- Theme.swift
- pairs.py
- StreakSheet
- ProfileView
- Phase
- CareerDefendingDecodeTests
- DartVision
- MapState
- SwiftUI
- .start
- CGFloat
- Tab
- Bool
- MatchUpload
- VoiceScoreMode
- SkillChart
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- .clockTracking
- BoardDataset
- SeatDraft
- HeadToHead
- ModeInfoSheet
- CommentaryCueTests
- ProfileFriendsCard
- Level
- .player
- Theme
- MatchScoreBanner
- Phase
- .chart
- RivalSummary
- GameError
- SeededRandom
- Kind
- String
- README.md
- Kind
- Status
- .likelyFixes
- MatchLiveActivityWidget
- .render
- .playTime
- HomeActivityCard
- MatchScoreboard
- BotStatistics
- board.py
- MatchClock
- GameConfig

## God Nodes (most connected - your core abstractions)
1. `Dart` - 305 edges
2. `AppStore` - 303 edges
3. `MatchView` - 244 edges
4. `SetupView` - 165 edges
5. `Theme` - 97 edges
6. `RankedSearchView` - 81 edges
7. `OutRule` - 80 edges
8. `StoredData` - 79 edges
9. `GameConfig` - 79 edges
10. `TrainingPlayView` - 72 edges

## Surprising Connections (you probably didn't know these)
- `Opravy z aplikace` --references--> `TipSamples`  [INFERRED]
  Tools/DartVision/README.md → Dartiqo/Core/Board/DartShot.swift
- `Postup` --references--> `BoardPointTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/BoardPointTests.swift
- `Postup` --references--> `DartTipTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/DartTipTests.swift
- `CompactScore` --references--> `String`  [EXTRACTED]
  DartiqoLiveActivity/MatchLiveActivityWidget.swift → Dartiqo/Features/Career/CareerTournamentView.swift
- `.checkoutRemaining` --references--> `TrainingProjection`  [INFERRED]
  Dartiqo/Features/Training/TrainingPlayView.swift → Dartiqo/Core/Training/TrainingModels.swift

## Import Cycles
- None detected.

## Communities (232 total, 25 thin omitted)

### Community 0 - "CameraScoreView"
Cohesion: 0.08
Nodes (31): BoardCalibration, .cameraSpace, .isCalibrated, .isCameraMapped, .tiltRatio, CameraHit, .needsCheck, CameraHitChips (+23 more)

### Community 1 - "FriendRecordView"
Cohesion: 0.12
Nodes (14): FriendBanner, .body, FriendCardModifier, .radius, .notices, FriendRecordView, .body, .name (+6 more)

### Community 2 - "AppStore"
Cohesion: 0.06
Nodes (27): AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .commentator, .currentTrainingPlan, .favoriteTrainingIDs (+19 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (9): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .targets, GameEngineTests (+1 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (25): BoardGeometry, triples, singles, .body, BoardFace, BoardInteractionModifier, TouchDartboard, .body (+17 more)

### Community 5 - "Aim"
Cohesion: 0.10
Nodes (25): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), resolvedLevel(), TrainingDeals, Aim, anyDouble (+17 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (46): GameMode, .tileColors, OnlineSetupMode, SetupStep, game, opening, rules, .title (+38 more)

### Community 7 - "LiveMatchState"
Cohesion: 0.16
Nodes (6): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, LiveMatchStateTests

### Community 9 - "GhostOffer"
Cohesion: 0.08
Nodes (25): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+17 more)

### Community 10 - "Sendable"
Cohesion: 0.12
Nodes (9): TipSamples, .count, Found, Kind, added, corrected, Point, Record (+1 more)

### Community 11 - "TrainingRun"
Cohesion: 0.17
Nodes (17): TrainingAssignment, TrainingFeedback, advance, bust, checkout, halved, hit, life (+9 more)

### Community 12 - "OutRule"
Cohesion: 0.19
Nodes (3): BotCheckoutEngine, BotProfile, BotTargetSelector

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (42): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .presets (+34 more)

### Community 14 - "DartWatch"
Cohesion: 0.09
Nodes (16): Sampler, DartBlobs, Scan, Tip, DartWatch, Absorb, dart, fresh (+8 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.08
Nodes (21): TrainingAction, dart, ready, TrainingXPBreakdownSheet, TrainingColors, TrainingPlayView, .body, .cameraReady (+13 more)

### Community 16 - "TrainingGoal"
Cohesion: 0.16
Nodes (4): TrainingCoach, TrainingRecommendation, .id, TrainingRNG

### Community 17 - "BotEngineTests"
Cohesion: 0.05
Nodes (22): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotChoice, .isCustom, BotPlayingStyle (+14 more)

### Community 18 - "CareerSummary"
Cohesion: 0.08
Nodes (17): ListResponse, CareerSummary, CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body (+9 more)

### Community 19 - "OnlineSession"
Cohesion: 0.10
Nodes (10): OnlineLobbySettings, .body, OnlineToast, .invitesSection, OnlineJoinView, .codeField, .complete, .progress (+2 more)

### Community 20 - "VisitLog"
Cohesion: 0.07
Nodes (34): .shown, czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine (+26 more)

### Community 21 - "Level"
Cohesion: 0.19
Nodes (4): BotDifficulty, Blend, BotThrowModel, .shownLevel

### Community 22 - "CareerState"
Cohesion: 0.03
Nodes (76): CareerDefense, .id, Ranking, .code, oom, protour, .short, CareerNewsSheet (+68 more)

### Community 23 - "RankedHomeView"
Cohesion: 0.06
Nodes (31): RankedBoardPlayer, RankedLeaderboard, OnlineSectionHeader, .body, RankedBoardRows, .body, RankedHomeView, .api (+23 more)

### Community 24 - "Int"
Cohesion: 0.09
Nodes (24): CareerPlayerDetail, Attributes, Real, CareerStats, HeadToHead, PhotoCredit, Player, Ranking (+16 more)

### Community 25 - "BoardFrameAnalyzer"
Cohesion: 0.09
Nodes (9): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, VisionSpeedTests, .camera (+1 more)

### Community 26 - ".find"
Cohesion: 0.09
Nodes (11): TrainingEngine, TrainingConfig, TrainingSession, .trainingAccuracy, .trainingPlayed, TrainingHistoryMonth, .definition, .hitOrMiss (+3 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.05
Nodes (40): CareerText, CareerFinance, Equipment, .id, PrizeMoney, Sponsor, LenientDictionary, CareerMoneyView (+32 more)

### Community 28 - "Foundation"
Cohesion: 0.11
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "Path"
Cohesion: 0.08
Nodes (27): Path, .body, RankedBadge, .body, .emblemOffset, RankedBadgeShape, .style, RankedLeagueStyle (+19 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.06
Nodes (49): ClosedRange, HomeRowPressStyle, .coinPlayers, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData (+41 more)

### Community 32 - "CareerStore"
Cohesion: 0.05
Nodes (53): CareerNewsArticle, .summary, CareerNewsItem, CareerPlayersPage, Row, ArenaScene, .body, .palette (+45 more)

### Community 33 - "dataset.py"
Cohesion: 0.11
Nodes (17): background(), board_from_image(), dart_mask(), directional_blur(), disc(), photometric(), photometric_pair(), recolour() (+9 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.08
Nodes (22): .summary, TrainingHomeView, .body, .canAdvance, .games, .hasRulesStep, .headline, .isLastStep (+14 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Int"
Cohesion: 0.12
Nodes (15): SetupDraft, .includesMe, .items, .canAddSeat, .canContinue, .coinTossPlayers, .ghostOffer, .handicapGroup (+7 more)

### Community 37 - "PlayTime"
Cohesion: 0.16
Nodes (11): MatchPoint, Components, ContributionCell, .id, ContributionGrid, ContributionWeek, Day, .id (+3 more)

### Community 38 - "DartShot"
Cohesion: 0.08
Nodes (14): DartShot, DartFixChips, .body, DartPhotoPicker, .body, .pinch, DartPhotoSheet, .body (+6 more)

### Community 39 - ".make"
Cohesion: 0.19
Nodes (6): PlayerLevel, .growthLabel, TrainingAchievements, .level, .levelProgress, PlayerLevelTests

### Community 40 - "Decodable"
Cohesion: 0.05
Nodes (64): CareerAPI, AbilityPreview, AchievementsResponse, ArticleResponse, AutoplayResponse, Result, Empty, Failure (+56 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "CareerRoute"
Cohesion: 0.11
Nodes (17): CareerNextMatchCard, .body, .format, .header, .versus, .when, CareerText, CareerUpNextCard (+9 more)

### Community 43 - "CoinTossView"
Cohesion: 0.06
Nodes (34): .currentPlayer, DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick (+26 more)

### Community 44 - "MatchDetailView"
Cohesion: 0.13
Nodes (14): BarItem, .id, BarList, .body, czech(), MatchDetailView, .body, .infoCard (+6 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.10
Nodes (11): CareerMatchView, .body, .activeMatch, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .isRanked (+3 more)

### Community 46 - "GameConfig"
Cohesion: 0.10
Nodes (20): .inputDescription, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentState, .isGhostTurn (+12 more)

### Community 47 - "OnlineHomeView"
Cohesion: 0.09
Nodes (18): OnlineLobby, .playRules, .playRules, OnlinePill, .body, OnlineHomeView, .body, .completionCard (+10 more)

### Community 48 - "Checkout"
Cohesion: 0.15
Nodes (8): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, straight

### Community 49 - "OnlineRoomView"
Cohesion: 0.07
Nodes (29): .you, OnlinePlayer, LobbyPanel, OnlineCapsuleButton, .body, OnlineCompletion, OnlineHeader, .body (+21 more)

### Community 50 - "SIMD2"
Cohesion: 0.16
Nodes (6): BoardGrid, DartAxis, Pose, .label, .body, CameraFeed

### Community 52 - "HistoryView"
Cohesion: 0.08
Nodes (25): CompareTable, czechCount(), HistoryMonth, HistoryOrder, .id, newest, oldest, .symbol (+17 more)

### Community 53 - "ClockStyle"
Cohesion: 0.12
Nodes (16): ClockStyle, any, doubles, .id, .title, .config, .modeBar, OptionSwitcher (+8 more)

### Community 54 - "DartTipModel"
Cohesion: 0.27
Nodes (3): DartTipModel, .isAvailable, heat

### Community 55 - "Color"
Cohesion: 0.07
Nodes (44): DefenceBar, .body, HomeDots, LobbyState, Color, h2hCount(), H2HFace, h2hOutcomeColor() (+36 more)

### Community 56 - "LoginView"
Cohesion: 0.08
Nodes (23): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+15 more)

### Community 57 - "Double"
Cohesion: 0.07
Nodes (25): BoardRings, Double, Homography, LinearSolve, BoardDetection, .score, BoardDetector, Number (+17 more)

### Community 58 - "RivalKey"
Cohesion: 0.17
Nodes (4): RivalKey, .id, .rivals, HeadToHeadTests

### Community 59 - "HeadToHead"
Cohesion: 0.10
Nodes (22): H2HFormPoint, H2HOutcome, draw, .id, loss, .short, .title, win (+14 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.11
Nodes (17): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+9 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.11
Nodes (16): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+8 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.14
Nodes (12): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+4 more)

### Community 64 - "MatchCompletionLedger"
Cohesion: 0.13
Nodes (9): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, MatchCompletionOutcome, abandoned (+1 more)

### Community 65 - "View"
Cohesion: 0.14
Nodes (16): Avatar, .header, .body, CompareRow, .id, .leader, .split, .body (+8 more)

### Community 66 - "CareerMatchResult"
Cohesion: 0.08
Nodes (19): sets, ForecastResponse, CareerForecast, CareerMatchResult, .background, .body, .currentScore, .detail (+11 more)

### Community 67 - "ClassicTrainingSetupView"
Cohesion: 0.12
Nodes (19): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, Setting, accuracy, checkoutHint (+11 more)

### Community 68 - "TrainingDefinition"
Cohesion: 0.15
Nodes (12): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingDefinition, TrainingOptions (+4 more)

### Community 69 - ".data"
Cohesion: 0.09
Nodes (5): Notification.Name, PushRegistrar, FirebaseCore, FirebaseMessaging, UserNotifications

### Community 70 - "Coordinator"
Cohesion: 0.15
Nodes (7): Contacts, ContactsUI, ContactPicker, Coordinator, Draft, ImportedContact, PhotosUI

### Community 71 - ".format"
Cohesion: 0.10
Nodes (27): historyDay(), MatchDetailPage, board, .id, overview, stats, .title, .standingsCard (+19 more)

### Community 72 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.08
Nodes (20): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+12 more)

### Community 75 - "DoubleInsight"
Cohesion: 0.09
Nodes (18): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+10 more)

### Community 76 - "HomeView.swift"
Cohesion: 0.13
Nodes (18): AnimatedLogo, .body, FeaturePreview, .body, HomePressStyle, HomeRow, .body, HomeView (+10 more)

### Community 78 - "train.py"
Cohesion: 0.10
Nodes (9): main(), Block, conv(), decode(), Deployed, DeployedPair, focal_loss(), PointNet (+1 more)

### Community 79 - "DartiqoAccount"
Cohesion: 0.07
Nodes (9): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, TokenStore (+1 more)

### Community 80 - "GameMode"
Cohesion: 0.13
Nodes (20): Charts, PlayTime, .activeDays, .busiestDay, .perActiveDay, .perMatch, .total, .playTimeSoloSegments (+12 more)

### Community 81 - "CareerTimeTravelView"
Cohesion: 0.13
Nodes (7): CareerTimeTravelView, .body, .days, .header, .legend, Marker, .status

### Community 82 - ".dismiss"
Cohesion: 0.12
Nodes (14): FriendCreateView, .body, .canSave, Field, email, name, username, FriendEditView (+6 more)

### Community 83 - "GhostKind"
Cohesion: 0.05
Nodes (39): GhostCategory, day, form, .id, match, record, smart, .title (+31 more)

### Community 84 - "HeadToHeadPregameView"
Cohesion: 0.11
Nodes (16): .yearMonthTotals, HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration (+8 more)

### Community 85 - "CareerTournamentView"
Cohesion: 0.08
Nodes (25): CareerPlayerRef, .isMe, CareerTournamentDetail, Match, .isPlayed, Qualification, Reference, Round (+17 more)

### Community 86 - "GameMode"
Cohesion: 0.18
Nodes (10): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+2 more)

### Community 87 - "ViewModifier"
Cohesion: 0.20
Nodes (6): HistoryCardStyle, HistoryGroupRowStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "evaluate.py"
Cohesion: 0.13
Nodes (13): score(), boards(), main(), outcomes(), pair_line(), pair_outcomes(), phantom(), evaluate_board() (+5 more)

### Community 90 - "Match"
Cohesion: 0.10
Nodes (8): Match, .dartLimitRounds, Match, .currentDarts, .liveProjection, ScoringRules, VisitOutcome, idealScoringDart()

### Community 91 - "CareerTravelStage"
Cohesion: 0.12
Nodes (15): AnyTransition, .tearOff, CalendarSheet, .body, .calendar, CareerTravelStage, .body, .pad (+7 more)

### Community 92 - "SettingsView.swift"
Cohesion: 0.04
Nodes (64): Commentator, custom, .id, system, .title, CalibrationPage, .body, .calibration (+56 more)

### Community 93 - "CommentaryCue"
Cohesion: 0.08
Nodes (27): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+19 more)

### Community 95 - "CommentaryRecordView"
Cohesion: 0.10
Nodes (18): samples, CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micButton, .micCaption (+10 more)

### Community 96 - "CareerSkill"
Cohesion: 0.10
Nodes (28): CareerMatchAnalyzer, CareerMatchSample, .checkoutPct, CareerSkill, .color, .id, CareerSkillDetailSheet, .body (+20 more)

### Community 98 - "IslandPullRefresh"
Cohesion: 0.12
Nodes (16): IslandBlob, .animatableData, .body, IslandDrop, IslandPull, IslandPullRefresh, .body, .drop (+8 more)

### Community 99 - ".tapHaptic"
Cohesion: 0.08
Nodes (8): .body, Transaction, .id, .dartEditCover, .matchPrompts, .screen, .visitLogSheet, .profile

### Community 100 - "ProfileDotPulse"
Cohesion: 0.20
Nodes (5): ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "VisionNetwork"
Cohesion: 0.22
Nodes (3): VisionNetwork, .isAvailable, Output

### Community 103 - ".render"
Cohesion: 0.31
Nodes (3): BoardImage, FrameWarp, Planes

### Community 104 - "DateRangeSheet"
Cohesion: 0.18
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - "ScoreEntryError"
Cohesion: 0.29
Nodes (7): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust

### Community 106 - "Commentator"
Cohesion: 0.10
Nodes (17): MatchSettingsSheet, .averageSection, .body, .extraNumbersSection, .scope, .settingsSheet, CommentaryCopy, CommentaryStudioLink (+9 more)

### Community 107 - "TrainingInfoSheet"
Cohesion: 0.17
Nodes (14): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingInfoSheet (+6 more)

### Community 108 - "BotPortrait"
Cohesion: 0.17
Nodes (5): BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 109 - "AvatarPicker"
Cohesion: 0.10
Nodes (19): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+11 more)

### Community 111 - "TrainingDefinition"
Cohesion: 0.14
Nodes (13): TrainingLaunch, .id, TrainingSuggestion, .id, TrainingSuggestions, TrainingSetupDestination, .body, TrainingCenterView (+5 more)

### Community 112 - "BoardCalibrationView"
Cohesion: 0.04
Nodes (40): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+32 more)

### Community 113 - "ShakeView"
Cohesion: 0.11
Nodes (6): CodePasteControl, PasteTarget, .joinBar, ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 114 - "CareerCalendarItem"
Cohesion: 0.15
Nodes (13): CalendarResponse, .defenses, CareerCalendarItem, .defenses, .isMine, .month, .defenses, CareerCalendarView (+5 more)

### Community 115 - "TapOrHoldControl"
Cohesion: 0.08
Nodes (8): TapOrHoldControl, Phase, dragged, held, pressing, TapOrHoldOverlay, TouchDownCatcher, TouchDownControl

### Community 116 - ".rosterStep"
Cohesion: 0.20
Nodes (5): FriendPickerTarget, GhostPickerTarget, .openSeatTile, .rosterStep, .scoreOnlyCard

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "RecentGamesCard"
Cohesion: 0.13
Nodes (16): HistoryDeleteTarget, .id, match, training, .detailHero, outcome(), RecentGamesCard, .allRow (+8 more)

### Community 119 - "BoardPointModel"
Cohesion: 0.12
Nodes (4): BoardPointModel, Found, .isAvailable, BoardPointTests

### Community 120 - "FriendFindView"
Cohesion: 0.24
Nodes (7): DirectoryPerson, .fullName, fetchedAvatar(), FriendFindView, .body, .localHits, .ready

### Community 121 - "OnlineHistoryRecord"
Cohesion: 0.23
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 122 - "Dartiqo"
Cohesion: 0.07
Nodes (13): ActivityKit, CoreGraphics, CoreML, CoreVideo, Dartiqo, CalibrationDemo, .isOn, DartiqoTests (+5 more)

### Community 123 - "View"
Cohesion: 0.08
Nodes (5): AnyPrimitiveButtonStyle, VisitHoldSummaryCard, MatchXPBreakdownSheet, TrainingRowPressStyle, TrainingTilePressStyle

### Community 124 - "RankedLeague"
Cohesion: 0.04
Nodes (62): RankedChange, .after, .afterTitle, .before, .beforeTitle, .changedLeague, RankedEvent, promoted (+54 more)

### Community 125 - "ProfileView.swift"
Cohesion: 0.14
Nodes (18): Milestone, .id, MilestonesView, .body, ProfileCardButtonStyle, ProfileChrome, ProfileGroup, .body (+10 more)

### Community 126 - "FriendRecordView"
Cohesion: 0.14
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "Equatable"
Cohesion: 0.07
Nodes (20): APIError, badServer, .errorDescription, network, server, unauthorized, DartiqoAPI, ProfilePhotoUpdate (+12 more)

### Community 128 - "Path"
Cohesion: 0.17
Nodes (9): RankedSearchPulse, .body, .radar, RankedSlantHalf, RankedSlantLine, RankedVersusBackdrop, .body, RankedWaitingPulse (+1 more)

### Community 129 - "TrainingXPBreakdown"
Cohesion: 0.18
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 130 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 131 - "CodingKeys"
Cohesion: 0.25
Nodes (8): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds

### Community 132 - "NormPoint"
Cohesion: 0.08
Nodes (7): CalibrationPoints, DartLearning, DartSample, .cameraAccuracy, BoardCalibrationTests, Scene, .frame

### Community 133 - "FriendDirectory"
Cohesion: 0.12
Nodes (15): Eyebrow, .body, FriendActionButton, .body, FriendDirectory, .ready, FriendInboxView, .body (+7 more)

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "LegCeremonyView"
Cohesion: 0.07
Nodes (30): CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body (+22 more)

### Community 136 - "ProfileBadge"
Cohesion: 0.20
Nodes (11): AvatarPressStyle, ProfileBadge, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body (+3 more)

### Community 138 - "PlayerStatsSheetController"
Cohesion: 0.16
Nodes (5): PlayerStatsSheetController, PlayerStatsSheetLock, PopGestureLock, Controller, ShareSheet

### Community 139 - ".reading"
Cohesion: 0.27
Nodes (5): AdaptiveBotEngine, LegSample, AdaptiveReading, .readingSummary, .adaptiveReading

### Community 140 - "BoardReference"
Cohesion: 0.18
Nodes (6): BoardReference, ModelFixtures, Anchor, .bundle, Sample, Point

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.35
Nodes (5): PlayTimeActivityCalendar, .body, .monthBars, MonthGroup, .visibleHint

### Community 142 - "FriendsView"
Cohesion: 0.15
Nodes (11): FriendCopy, FriendsProfileEntry, .body, .incoming, .incomingLabel, FriendsView, .hub, .prominentInbox (+3 more)

### Community 144 - ".tasks"
Cohesion: 0.17
Nodes (13): DailyChallengeSheet, .body, HomeCell, .body, HomeRing, .body, .dailyToolbarButton, .moreGroup (+5 more)

### Community 145 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 146 - "CodingKeys"
Cohesion: 0.04
Nodes (47): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+39 more)

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "Identifiable"
Cohesion: 0.05
Nodes (37): EntryStyle, darts, .id, .title, total, TrainingCategory, accuracy, adaptive (+29 more)

### Community 149 - "MatchView"
Cohesion: 0.06
Nodes (30): BoardDetailSelection, .id, MatchView, .appIsActive, BoardStats, .averageRadius, .averageScore, .total (+22 more)

### Community 150 - "RankedSearchView"
Cohesion: 0.05
Nodes (33): RankedVersus, Form, Mutual, RankedSearchFeedback, RankedSearchView, .actions, .avatarSize, .awaitingConfirm (+25 more)

### Community 151 - "FriendPickerSheet"
Cohesion: 0.24
Nodes (6): .actions, .asPicked, FriendPickerSheet, .body, .full, PickedFriend

### Community 152 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 153 - "Profile"
Cohesion: 0.18
Nodes (4): MainTabView, .content, Profile, MatchCompletionTests

### Community 154 - "Color"
Cohesion: 0.13
Nodes (18): DartChip, .body, .tint, HistoryHeroStyle, RateRing, .body, .text, scoreBandColor() (+10 more)

### Community 155 - "View"
Cohesion: 0.11
Nodes (21): HeatmapView, .body, BoardLens, fields, .id, impacts, .symbol, .title (+13 more)

### Community 156 - "Color"
Cohesion: 0.11
Nodes (19): .score, GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill (+11 more)

### Community 158 - "Identifiable"
Cohesion: 0.07
Nodes (33): TrainingPlans, AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare (+25 more)

### Community 159 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 160 - "InactivityLockTests"
Cohesion: 0.10
Nodes (11): RootView, .body, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, .lockGrace, InactivityLock (+3 more)

### Community 161 - "ZoomableDartboard"
Cohesion: 0.29
Nodes (5): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls

### Community 162 - "Match"
Cohesion: 0.06
Nodes (14): .botIsThrowing, .holdingBotVisit, TurnSnapshot, .dartTitle, ScoringSurface, board, camera, grid (+6 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - ".caption"
Cohesion: 0.08
Nodes (23): .expanded, AppFont, .score, .header, .missing, MatchColors, .card, PanelChip (+15 more)

### Community 165 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 166 - "QuickPlaySheet"
Cohesion: 0.33
Nodes (4): QuickPlayOption, QuickPlaySheet, .body, .options

### Community 167 - "SmoothExpand"
Cohesion: 0.16
Nodes (5): Shake, .animatableData, ShakeEffect, .animatableData, SmoothExpandHeightKey

### Community 168 - "Opening"
Cohesion: 0.14
Nodes (11): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+3 more)

### Community 169 - "DartTipTests"
Cohesion: 0.09
Nodes (12): DartFusion, Pick, .sure, Source, model, shape, TipCandidate, both (+4 more)

### Community 170 - "AppIconPicker"
Cohesion: 0.24
Nodes (13): AppIconPicker, .body, .dots, .icons, .selected, DartiqoIcon, .current, .preview (+5 more)

### Community 171 - "HomeHero"
Cohesion: 0.27
Nodes (8): CountingNumber, .animatableData, .body, HomeHero, .body, .statsPanel, HomeTicks, .body

### Community 172 - "Equatable"
Cohesion: 0.08
Nodes (40): .snapshot, MatchCompletionSnapshot, .decided, AccountUser, .fullName, AccountXP, Response, FriendBook (+32 more)

### Community 173 - "TrainingSetupView"
Cohesion: 0.29
Nodes (4): TrainingSetupView, .cricketDefaults, .ghost, .options

### Community 174 - "PairDataset"
Cohesion: 0.11
Nodes (8): apply(), dart_style(), PairDataset, pose(), read_image(), DetailedPairs, pairs(), random_pose()

### Community 175 - "LogoutConfirmation"
Cohesion: 0.23
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 176 - "AppStore.swift"
Cohesion: 0.07
Nodes (19): AppSection, home, play, training, DartiqoPersonHit, JSONDocument, .readableContentTypes, BiometryKind (+11 more)

### Community 177 - "CareerLiveSimView"
Cohesion: 0.07
Nodes (24): CareerAvatar, .body, .hue, .initials, CareerLiveSimView, .api, .body, .content (+16 more)

### Community 178 - "CareerProfileView"
Cohesion: 0.22
Nodes (6): CareerHistory, Rival, .id, CareerProfileView, .panelDivider, .rivalsSection

### Community 179 - "HistoryResultFilter"
Cohesion: 0.14
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 180 - "CameraSession"
Cohesion: 0.06
Nodes (12): VisionMode, calibrate, score, .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer (+4 more)

### Community 181 - "NormPoint"
Cohesion: 0.10
Nodes (14): BoardAnchors, .outers, .anchors, .draft, BoardMapper, .isReady, .quality, CalibrationQuality (+6 more)

### Community 182 - "Theme.swift"
Cohesion: 0.17
Nodes (10): DartboardArt, .body, EmptyCard, .body, HeroCardBackground, .body, StatTile, .body (+2 more)

### Community 183 - "pairs.py"
Cohesion: 0.19
Nodes (7): os, main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 184 - "StreakSheet"
Cohesion: 0.19
Nodes (12): .dateText, .streakToolbarButton, StreakDay, .id, StreakSheet, .body, .days, .hero (+4 more)

### Community 185 - "ProfileView"
Cohesion: 0.16
Nodes (11): ProfileHero, .memberSince, ProfileHeroBackground, .body, .glow, ProfileInfoRow, .body, ProfileRowLabel (+3 more)

### Community 186 - "Phase"
Cohesion: 0.29
Nodes (7): Phase, askingPermission, idle, listening, preparing, recognizing, unavailable

### Community 188 - "DartVision"
Cohesion: 0.29
Nodes (6): DartVision, Data, Naměřeno (3. 12. 2026, testovací část), Opravy z aplikace, Postup, Proč dvojice snímků

### Community 189 - "MapState"
Cohesion: 0.25
Nodes (8): MapState, .color, lost, off, rough, .spoken, starting, tracked

### Community 190 - "SwiftUI"
Cohesion: 0.12
Nodes (12): AVFoundation, Combine, EnvironmentValues, VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable, recordFailed (+4 more)

### Community 192 - "CGFloat"
Cohesion: 0.11
Nodes (20): Array, BracketCard, BracketConnectors, .animatableData, BracketMetrics, .unit, BracketPlacement, .animatableData (+12 more)

### Community 193 - "Tab"
Cohesion: 0.33
Nodes (6): Tab, calendar, money, overview, player, rankings

### Community 194 - "Bool"
Cohesion: 0.15
Nodes (6): MatchDiskWriter, PrimaryButton, .body, LockView, .body, .lockMark

### Community 195 - "MatchUpload"
Cohesion: 0.18
Nodes (11): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+3 more)

### Community 196 - "VoiceScoreMode"
Cohesion: 0.17
Nodes (9): VoiceScoreCommand, bust, darts, total, VoiceScoreMode, darts, .id, .title (+1 more)

### Community 197 - "SkillChart"
Cohesion: 0.15
Nodes (11): Array, Event, bust, dart, leg, visit, SkillChart, .body (+3 more)

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 202 - "SeatDraft"
Cohesion: 0.08
Nodes (23): ResolvedBot, .isCustom, AverageScope, .detail, hidden, .id, leg, match (+15 more)

### Community 203 - "HeadToHead"
Cohesion: 0.17
Nodes (10): .body, HomeHeroBackground, .body, HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body (+2 more)

### Community 204 - "ModeInfoSheet"
Cohesion: 0.67
Nodes (4): ModeInfoSheet, .beats, .body, .rules

### Community 206 - "ProfileFriendsCard"
Cohesion: 0.29
Nodes (6): FriendFace, .body, .tint, ProfileFriendsCard, .body, .empty

### Community 207 - "Level"
Cohesion: 0.22
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 208 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 209 - "Theme"
Cohesion: 0.22
Nodes (7): .body, Theme, .body, .body, .body, .body, .body

### Community 210 - "MatchScoreBanner"
Cohesion: 0.31
Nodes (5): HistoryTabs, .body, MatchScoreBanner, .body, .tint

### Community 211 - "Phase"
Cohesion: 0.25
Nodes (8): Phase, accepted, found, missed, opponentMissed, queueing, searching, starting

### Community 212 - ".chart"
Cohesion: 0.43
Nodes (5): TrainingChartsView, .body, .points, TrainingDayPoint, .id

### Community 213 - "RivalSummary"
Cohesion: 0.29
Nodes (5): ProfileHeadToHeadCard, .body, .total, ProfilePhoto, RivalSummary

### Community 214 - "GameError"
Cohesion: 0.29
Nodes (6): GameError, .errorDescription, finished, invalidDarts, legEnded, unfinishedVisit

### Community 216 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 217 - "String"
Cohesion: 0.08
Nodes (7): ServerConfig, LocalServerDiscovery, Probe, .parts, .months, .body, Network

### Community 219 - "Kind"
Cohesion: 0.29
Nodes (7): Kind, consistency, deciding, finishing, mental, pressure, scoring

### Community 220 - "Status"
Cohesion: 0.33
Nodes (6): Status, denied, idle, ready, requesting, unavailable

### Community 223 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 233 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

### Community 240 - "GameConfig"
Cohesion: 0.07
Nodes (23): GameConfig, CodingKeys, doubleIn, format, handicaps, legsToWin, mode, options (+15 more)

## Knowledge Gaps
- **1282 isolated node(s):** `.drop`, `.animatableData`, `.body`, `.pullProgress`, `.cameraSpace` (+1277 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1761 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **25 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `CareerMoneyView` to `CameraScoreView`, `FriendRecordView`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `SetupView`, `LiveMatchState`, `GhostOffer`, `Sendable`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `TrainingGoal`, `BotEngineTests`, `CareerSummary`, `OnlineSession`, `VisitLog`, `Level`, `CareerState`, `RankedHomeView`, `Int`, `.find`, `Path`, `VoiceScoreListener`, `SetupView.swift`, `CareerStore`, `TrainingHomeView`, `TrainingKind`, `Int`, `PlayTime`, `DartShot`, `.make`, `Decodable`, `.award`, `CareerRoute`, `CoinTossView`, `MatchDetailView`, `OnlineMatchLink`, `GameConfig`, `OnlineHomeView`, `Checkout`, `OnlineRoomView`, `HistoryView`, `ClockStyle`, `DartTipModel`, `Color`, `LoginView`, `RivalKey`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `MatchCompletionLedger`, `View`, `CareerMatchResult`, `ClassicTrainingSetupView`, `TrainingDefinition`, `.data`, `Coordinator`, `.format`, `ContentState`, `CelebrationFillGIF`, `CheckoutStats`, `DoubleInsight`, `HomeView.swift`, `CommentaryTakeRecorder`, `DartiqoAccount`, `GameMode`, `CareerTimeTravelView`, `GhostKind`, `HeadToHeadPregameView`, `CareerTournamentView`, `GameMode`, `BullOffView`, `CareerTravelStage`, `SettingsView.swift`, `CommentaryCue`, `CommentaryRecordView`, `CareerSkill`, `MatchLiveActivity`, `.tapHaptic`, `ProfileDotPulse`, `MatchLiveActivityWidget.swift`, `VisionNetwork`, `DateRangeSheet`, `ScoreEntryError`, `Commentator`, `TrainingInfoSheet`, `AvatarPicker`, `VoiceScoreParser`, `TrainingDefinition`, `BoardCalibrationView`, `ShakeView`, `CareerCalendarItem`, `MakersNoteView.swift`, `RecentGamesCard`, `BoardPointModel`, `FriendFindView`, `OnlineHistoryRecord`, `View`, `RankedLeague`, `ProfileView.swift`, `FriendRecordView`, `Equatable`, `TrainingXPBreakdown`, `MatchTabAccessory`, `CodingKeys`, `FriendDirectory`, `LegCeremonyView`, `ProfileBadge`, `.parse`, `BoardReference`, `PlayTimeActivityCalendar`, `FriendsView`, `CommentaryLibrary`, `.tasks`, `Int`, `CodingKeys`, `PlayTimeLabel`, `Identifiable`, `MatchView`, `RankedSearchView`, `FriendPickerSheet`, `MatchLiveActivityViews.swift`, `Profile`, `Color`, `View`, `Color`, `.data`, `Identifiable`, `HistoryModeFilter`, `Match`, `StatsPeriod`, `.caption`, `QuickPlaySheet`, `Opening`, `DartTipTests`, `AppIconPicker`, `HomeHero`, `Equatable`, `TrainingSetupView`, `AppStore.swift`, `CareerLiveSimView`, `CareerProfileView`, `HistoryResultFilter`, `NormPoint`, `Theme.swift`, `StreakSheet`, `ProfileView`, `Phase`, `MapState`, `SwiftUI`, `CGFloat`, `Bool`, `MatchUpload`, `VoiceScoreMode`, `SkillChart`, `SeatDraft`, `ModeInfoSheet`, `CommentaryCueTests`, `ProfileFriendsCard`, `Level`, `.player`, `MatchScoreBanner`, `.chart`, `RivalSummary`, `GameError`, `Kind`, `String`, `Kind`, `.init`, `HomeActivityCard`, `MatchScoreboard`, `MatchClock`, `GameConfig`?**
  _High betweenness centrality (0.539) - this node is a cross-community bridge._
- **Are the 104 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 104 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.drop`, `.animatableData`, `.body` to the rest of the system?**
  _1282 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `CameraScoreView` be split into smaller, more focused modules?**
  _Cohesion score 0.08234126984126984 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `CameraScoreView`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `LiveMatchState`, `GhostOffer`, `Sendable`, `TrainingRun`, `OutRule`, `DartWatch`, `BotEngineTests`, `CareerSummary`, `Level`, `CareerState`, `Int`, `BoardFrameAnalyzer`, `.find`, `CareerMoneyView`, `Foundation`, `Path`, `SetupView.swift`, `CareerStore`, `TrainingKind`, `PlayTime`, `DartShot`, `.make`, `Decodable`, `.award`, `CareerRoute`, `CoinTossView`, `MatchDetailView`, `GameConfig`, `OnlineRoomView`, `SIMD2`, `DartTipModel`, `Color`, `LoginView`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `XCTestCase`, `MatchCompletionLedger`, `View`, `CareerMatchResult`, `ClassicTrainingSetupView`, `CheckoutStats`, `DoubleInsight`, `GameMode`, `HeadToHeadPregameView`, `CareerTournamentView`, `CareerTravelStage`, `SettingsView.swift`, `CommentaryCue`, `ScoringSetup`, `CareerSkill`, `IslandPullRefresh`, `.tapHaptic`, `ProfileDotPulse`, `.render`, `Commentator`, `BoardCalibrationView`, `BoardPointModel`, `Dartiqo`, `RankedLeague`, `ProfileView.swift`, `FriendRecordView`, `NormPoint`, `LaunchView`, `LegCeremonyView`, `.reading`, `BoardReference`, `FriendsView`, `.tasks`, `MatchView`, `RankedSearchView`, `Color`, `Identifiable`, `.caption`, `DartTipTests`, `HomeHero`, `Equatable`, `CareerLiveSimView`, `CareerProfileView`, `CameraSession`, `NormPoint`, `CGFloat`, `MatchUpload`, `SkillChart`, `SeatDraft`, `Level`, `.chart`, `.likelyFixes`, `.render`, `BotStatistics`?**
  _High betweenness centrality (0.138) - this node is a cross-community bridge._
- **Are the 24 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 24 INFERRED edges - model-reasoned connections that need verification._
- **Should `FriendRecordView` be split into smaller, more focused modules?**
  _Cohesion score 0.1225296442687747 - nodes in this community are weakly interconnected._