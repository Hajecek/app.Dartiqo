# Graph Report - design-league-search-5e0ce4  (2026-12-08)

## Corpus Check
- 234 files · ~361,459 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 17 file(s) not represented in the graph (top: .plist 6, (none) 2, .mlmodel 2)

## Summary
- 7120 nodes · 21725 edges · 216 communities (192 shown, 24 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 2069 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `533b9340`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- CameraScoreView
- CareerAPI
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
- Identifiable
- Sendable
- NormPoint
- CareerMoneyView
- Foundation
- OnlineDesign.swift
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
- View
- .award
- ContentState
- CoinTossView
- MatchDetailView
- OnlineMatchLink
- GameConfig
- DartPhotoSheet
- Checkout
- OnlineMatch
- TouchDownControl
- .body
- HistoryView
- ClockStyle
- RivalRow
- Color
- LoginView
- Double
- String
- HeadToHead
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
- DartiqoAPI.swift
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
- GhostKind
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
- CommentaryRecordView
- CareerSkill
- MatchLiveActivity
- Commentator
- MatchUpload
- ProfileDotPulse
- MatchLiveActivityWidget.swift
- LogoutConfirmation
- CheckoutStatsView
- DateRangeSheet
- ScoreEntryError
- CodingKeys
- Configuration
- BotPortrait
- AvatarPicker
- VoiceScoreParser
- ButtonStyle
- CommentaryRecordView
- .make
- CareerCalendarItem
- TapOrHoldControl
- MatchCompletionTests
- MakersNoteView.swift
- RecentGamesCard
- BoardPointModel
- View
- Opening
- Dartiqo
- .body
- RankedLeague
- ProfileView.swift
- FriendRecordView
- Equatable
- .start
- VoiceScoreMode
- MatchTabAccessory
- .player
- NormPoint
- FriendDirectory
- LaunchView
- LegCeremonyView
- ProfileBadge
- PlayTimeActivityCalendar
- VisitScore
- .reading
- CareerRoute
- CommentaryCueTests
- .tasks
- CommentaryCue
- CareerDefendingDecodeTests
- Int
- CodingKeys
- PlayTimeLabel
- Mode
- Match
- RankedSearchView
- AvatarPressStyle
- MatchLiveActivityViews.swift
- RivalKey
- Color
- Kind
- MatchScoreBanner
- .render
- TrainingModels.swift
- HistoryModeFilter
- InactivityLockTests
- .aim
- MatchView
- StatsPeriod
- .caption
- PreviewSupport
- StreakSheet
- RivalSummary
- VisionNetwork
- HeadToHeadView.swift
- CodingKeys
- TrainingFeedback
- .parse
- Match
- PairDataset
- DuelRow
- AppStore.swift
- LiveBoard
- MatchLiveActivityWidget
- HistoryResultFilter
- CameraSession
- QuickPlaySheet
- ViewModifier
- pairs.py
- HomeHeroBackground
- HomeAverageTrend
- Color
- SkillRadar
- BiometryKind
- SkillChart
- SwiftUI
- Phase
- CGFloat
- DartiqoUITests
- Event
- GameConfig
- .fromDarts
- SeededRandom
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- PushRegistrar.swift
- BoardDataset
- SeatDraft
- Phase
- ProfileFriendsCard
- Level
- DecidingLegStarterView
- OnlineJoinView
- .chart
- Kind
- String
- README.md
- Foundation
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
- `.statsSource` --references--> `AbilityPreview`  [INFERRED]
  Dartiqo/Features/Career/CareerHomeView.swift → Dartiqo/Data/Online/CareerAPI.swift
- `.currentScore` --references--> `CareerMatch`  [INFERRED]
  Dartiqo/Features/Career/CareerSimulationViews.swift → Dartiqo/Data/Online/CareerAPI.swift

## Import Cycles
- None detected.

## Communities (216 total, 24 thin omitted)

### Community 0 - "CameraScoreView"
Cohesion: 0.07
Nodes (34): BoardCalibration, .cameraSpace, .isCalibrated, .isCameraMapped, BoardGrid, Pose, CameraHit, .needsCheck (+26 more)

### Community 1 - "CareerAPI"
Cohesion: 0.10
Nodes (49): AbilityPreview, AutoplayResponse, Result, ForecastResponse, MatchResponse, StateResponse, CareerAutoplay, CareerCreated (+41 more)

### Community 2 - "AppStore"
Cohesion: 0.05
Nodes (38): AppStore, .activeMatch, .activeTrainingSession, .average, .boardCalibration, .boardMapper, .commentator, .currentTrainingPlan (+30 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (10): BoardGeometry, MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .targets (+2 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.06
Nodes (31): BoardGeometry, triples, singles, Path, .body, BoardFace, BoardInteractionModifier, TouchDartboard (+23 more)

### Community 5 - "Aim"
Cohesion: 0.14
Nodes (15): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, TrainingContext (+7 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (47): GameMode, .tileColors, OnlineSetupMode, PressScale, SetupView, .advanceHint, .advanceSymbol, .advanceTitle (+39 more)

### Community 7 - "LiveMatchState"
Cohesion: 0.14
Nodes (6): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, LiveMatchStateTests

### Community 9 - "GhostOffer"
Cohesion: 0.08
Nodes (25): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+17 more)

### Community 10 - "AverageScope"
Cohesion: 0.09
Nodes (21): AverageScope, .detail, hidden, .id, leg, match, perLeg, .symbol (+13 more)

### Community 11 - "TrainingRun"
Cohesion: 0.18
Nodes (16): Aim, anyDouble, anySingle, anyTriple, bull, .example, innerBull, .label (+8 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.05
Nodes (43): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .presets (+35 more)

### Community 14 - "DartWatch"
Cohesion: 0.05
Nodes (33): Sampler, DartBlobs, Scan, Tip, DartWatch, Absorb, dart, fresh (+25 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.07
Nodes (16): TrainingEngine, TrainingConfig, TrainingSession, TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total (+8 more)

### Community 16 - "TrainingGoal"
Cohesion: 0.16
Nodes (4): TrainingCoach, TrainingRecommendation, .id, TrainingRNG

### Community 17 - "BotEngineTests"
Cohesion: 0.06
Nodes (20): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+12 more)

### Community 18 - "CareerSummary"
Cohesion: 0.06
Nodes (24): ListResponse, CareerSummary, CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body (+16 more)

### Community 19 - "OnlineSession"
Cohesion: 0.07
Nodes (19): OnlineInvite, .summary, OnlineLobby, OnlineLobbySettings, .body, OnlineHomeView, .body, .hall (+11 more)

### Community 20 - "VisitLog"
Cohesion: 0.08
Nodes (31): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, Kind (+23 more)

### Community 21 - "Level"
Cohesion: 0.23
Nodes (4): BotDifficulty, Blend, BotThrowModel, .shownLevel

### Community 22 - "CareerState"
Cohesion: 0.04
Nodes (51): CareerDateBadge, CareerDateSheet, .body, CareerHeroPanel, .body, .rankSide, CareerMeter, .body (+43 more)

### Community 23 - "RankedHomeView"
Cohesion: 0.04
Nodes (57): RankedBoardPlayer, RankedHistoryEntry, .change, RankedLeaderboard, LobbyPanel, OnlineNotice, .body, OnlinePill (+49 more)

### Community 24 - "Identifiable"
Cohesion: 0.05
Nodes (43): AchievementsResponse, CareerAchievement, .id, Equipment, .id, CareerHistory, Result, .id (+35 more)

### Community 25 - "Sendable"
Cohesion: 0.09
Nodes (18): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardDetection, .score (+10 more)

### Community 26 - "NormPoint"
Cohesion: 0.03
Nodes (59): BoardAnchors, .outers, .anchors, .draft, BoardMapper, .isReady, .quality, BoardRings (+51 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (29): CareerFinance, PrizeMoney, Sponsor, CareerMoneyView, .body, Flow, .id, Point (+21 more)

### Community 28 - "Foundation"
Cohesion: 0.11
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "OnlineDesign.swift"
Cohesion: 0.10
Nodes (16): OnlineCapsuleButton, .body, OnlineCompletion, OnlineHeader, .body, OnlinePressScale, OnlineTileIcon, .body (+8 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.06
Nodes (45): ClosedRange, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData, Pin, ChoiceCard (+37 more)

### Community 32 - "CareerStore"
Cohesion: 0.04
Nodes (66): ArticleResponse, NewsResponse, CareerNewsArticle, .summary, CareerNewsItem, CareerPlayersPage, ArenaScene, .body (+58 more)

### Community 33 - "dataset.py"
Cohesion: 0.11
Nodes (17): background(), board_from_image(), dart_mask(), directional_blur(), disc(), photometric(), photometric_pair(), recolour() (+9 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.07
Nodes (31): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingHomeView (+23 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (51): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+43 more)

### Community 36 - "Int"
Cohesion: 0.16
Nodes (10): SetupDraft, .includesMe, .options, .canContinue, .coinTossPlayers, .ghostOffer, .handicapOverview, .rosterHint (+2 more)

### Community 37 - "PlayTime"
Cohesion: 0.15
Nodes (12): MatchPoint, Components, ContributionCell, .id, ContributionGrid, ContributionWeek, Day, .id (+4 more)

### Community 38 - "TrainingPlayView"
Cohesion: 0.05
Nodes (30): TrainingAction, dart, ready, TrainingResult, ScoringSurface, board, camera, grid (+22 more)

### Community 39 - ".make"
Cohesion: 0.24
Nodes (5): PlayerLevel, .growthLabel, .level, .levelProgress, PlayerLevelTests

### Community 40 - "View"
Cohesion: 0.11
Nodes (11): MainTabView, .body, .content, HomeTicks, .body, PanelChip, ProfileZoomHost, .closeButton (+3 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 43 - "CoinTossView"
Cohesion: 0.06
Nodes (37): .currentPlayer, EnvironmentValues, IslandBlob, .animatableData, .body, IslandDrop, IslandPull, IslandPullRefresh (+29 more)

### Community 44 - "MatchDetailView"
Cohesion: 0.11
Nodes (15): PrimaryButton, BarItem, .id, BarList, .body, czech(), MatchDetailView, .body (+7 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.12
Nodes (9): .activeMatch, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .isRanked, .publicMatchID, RemoteUpdate (+1 more)

### Community 46 - "GameConfig"
Cohesion: 0.09
Nodes (19): .inputDescription, handicaps, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentState (+11 more)

### Community 47 - "DartPhotoSheet"
Cohesion: 0.06
Nodes (21): DartShot, TipSamples, .count, Found, Kind, added, corrected, Point (+13 more)

### Community 48 - "Checkout"
Cohesion: 0.18
Nodes (9): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, straight (+1 more)

### Community 49 - "OnlineMatch"
Cohesion: 0.06
Nodes (37): .summary, Dart, OnlineBoard, .thrownDarts, .rules, .playRules, OnlineMatch, .isHost (+29 more)

### Community 51 - ".body"
Cohesion: 0.10
Nodes (12): ModeInfoSheet, .beats, .body, .rules, SetupStep, game, opening, rules (+4 more)

### Community 52 - "HistoryView"
Cohesion: 0.10
Nodes (18): czechCount(), HistoryMonth, HistoryPressStyle, HistoryView, .archiveEmpty, .deleteAlertMessage, .deleteAlertTitle, .deleteConfirmTitle (+10 more)

### Community 53 - "ClockStyle"
Cohesion: 0.19
Nodes (8): ClockStyle, any, doubles, .id, .title, .config, .rulesStep, .tournamentFormats

### Community 54 - "RivalRow"
Cohesion: 0.15
Nodes (14): H2HOutcome, draw, .id, loss, .short, .title, win, h2hOutcomeColor() (+6 more)

### Community 55 - "Color"
Cohesion: 0.15
Nodes (13): H2HFace, HeadToHeadStandingView, .boardsSection, .body, .decided, .historyMatches, .historySection, .isAhead (+5 more)

### Community 56 - "LoginView"
Cohesion: 0.08
Nodes (22): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+14 more)

### Community 57 - "Double"
Cohesion: 0.08
Nodes (16): .tiltRatio, Double, Homography, BoardRefiner, Crossing, Result, Run, .mid (+8 more)

### Community 58 - "String"
Cohesion: 0.06
Nodes (18): CareerAPI, Empty, Failure, CareerAPIError, .errorDescription, CareerDraft, .isValid, .payload (+10 more)

### Community 59 - "HeadToHead"
Cohesion: 0.14
Nodes (14): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+6 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.11
Nodes (15): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+7 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.11
Nodes (14): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+6 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.14
Nodes (12): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+4 more)

### Community 64 - "MatchCompletionLedger"
Cohesion: 0.13
Nodes (12): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+4 more)

### Community 65 - "Avatar"
Cohesion: 0.14
Nodes (16): Avatar, .header, HeadToHeadPreviewCard, .body, .opponentPhoto, CompareRow, .id, .leader (+8 more)

### Community 66 - "CareerMatchResult"
Cohesion: 0.07
Nodes (19): sets, CareerMatchView, .body, CareerMatchResult, .background, .body, .currentScore, .detail (+11 more)

### Community 67 - "ClassicTrainingSetupView"
Cohesion: 0.14
Nodes (17): ClassicTrainingSetupView, .body, .descent, ClassicTrainingSpec, Setting, accuracy, checkoutHint, darts (+9 more)

### Community 68 - "TrainingDefinition"
Cohesion: 0.17
Nodes (10): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingDefinition, TrainingOptions (+2 more)

### Community 70 - "GhostPickerSheet"
Cohesion: 0.11
Nodes (15): GhostInfoSheet, .body, .intro, GhostPickerSheet, .body, .canConfirm, .catalogOffers, .confirmBar (+7 more)

### Community 71 - "DartiqoAPI.swift"
Cohesion: 0.14
Nodes (11): FriendRecord, Game, FriendSummary, FriendCardModifier, .radius, FriendRecordView, .body, .name (+3 more)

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
Nodes (23): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+15 more)

### Community 76 - "HomeView.swift"
Cohesion: 0.17
Nodes (13): CountingNumber, .animatableData, .body, FeaturePreview, .body, HomeRow, .body, HomeStatsButton (+5 more)

### Community 78 - "train.py"
Cohesion: 0.10
Nodes (9): main(), Block, conv(), decode(), Deployed, DeployedPair, focal_loss(), PointNet (+1 more)

### Community 79 - "DartiqoAccount"
Cohesion: 0.07
Nodes (12): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, AccountUser (+4 more)

### Community 80 - "GameMode"
Cohesion: 0.13
Nodes (19): PlayTime, .activeDays, .busiestDay, .perActiveDay, .perMatch, .total, .playTimeSoloSegments, PlayTimeCard (+11 more)

### Community 81 - "PlayerStatsSheetController"
Cohesion: 0.15
Nodes (5): PlayerStatsSheetController, PlayerStatsSheetLock, PopGestureLock, Controller, ShareSheet

### Community 82 - ".dismiss"
Cohesion: 0.06
Nodes (33): Contacts, ContactsUI, DirectoryPerson, .fullName, ContactPicker, Coordinator, Draft, fetchedAvatar() (+25 more)

### Community 83 - "GhostKind"
Cohesion: 0.05
Nodes (41): GhostCategory, day, form, .id, match, record, smart, .title (+33 more)

### Community 84 - "HeadToHeadPregameView"
Cohesion: 0.11
Nodes (16): .yearMonthTotals, HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration (+8 more)

### Community 85 - "CareerTournamentView"
Cohesion: 0.06
Nodes (33): CareerPlayerRef, .isMe, CareerTournamentDetail, Match, .isPlayed, Qualification, Reference, Round (+25 more)

### Community 86 - "GameMode"
Cohesion: 0.18
Nodes (10): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+2 more)

### Community 87 - "StatsView.swift"
Cohesion: 0.06
Nodes (47): BoardLens, fields, .id, impacts, .symbol, .title, BoardLensPicker, .body (+39 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "evaluate.py"
Cohesion: 0.13
Nodes (13): score(), boards(), main(), outcomes(), pair_line(), pair_outcomes(), phantom(), evaluate_board() (+5 more)

### Community 90 - "Bool"
Cohesion: 0.07
Nodes (6): .botIsThrowing, .dartEditCover, .holdingBotVisit, .screen, ProfileBadge, .profile

### Community 91 - "CareerState"
Cohesion: 0.07
Nodes (22): AnyTransition, .tearOff, CalendarSheet, .body, CareerTimeTravelView, .body, .calendar, .days (+14 more)

### Community 92 - "SettingsView.swift"
Cohesion: 0.05
Nodes (59): CalibrationPage, .body, .calibration, .mapped, .statusCard, CalibrationSettingsSection, .body, CommentatorPage (+51 more)

### Community 95 - "CommentaryRecordView"
Cohesion: 0.08
Nodes (21): ClipFilter, all, .id, missing, ready, .symbol, .title, CommentaryLibraryView (+13 more)

### Community 96 - "CareerSkill"
Cohesion: 0.14
Nodes (23): CareerMatchSample, .checkoutPct, CareerSkill, .id, CareerSkillDetailSheet, .body, .current, CareerSkillPage (+15 more)

### Community 98 - "Commentator"
Cohesion: 0.11
Nodes (17): Commentator, custom, .id, system, .title, .body, CommentaryCopy, CommentaryStudioLink (+9 more)

### Community 99 - "MatchUpload"
Cohesion: 0.26
Nodes (10): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+2 more)

### Community 100 - "ProfileDotPulse"
Cohesion: 0.12
Nodes (13): FriendFace, .tint, ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile, ProfileInfoRow (+5 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "LogoutConfirmation"
Cohesion: 0.25
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 103 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 104 - "DateRangeSheet"
Cohesion: 0.16
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - "ScoreEntryError"
Cohesion: 0.10
Nodes (20): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+12 more)

### Community 106 - "CodingKeys"
Cohesion: 0.08
Nodes (23): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+15 more)

### Community 107 - "Configuration"
Cohesion: 0.20
Nodes (3): AnyPrimitiveButtonStyle, HomePressStyle, HomeRowPressStyle

### Community 108 - "BotPortrait"
Cohesion: 0.14
Nodes (7): .levelScrubber, .readingSummary, BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 109 - "AvatarPicker"
Cohesion: 0.06
Nodes (24): CodePasteControl, PasteTarget, AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData (+16 more)

### Community 111 - "ButtonStyle"
Cohesion: 0.13
Nodes (14): TrainingSuggestion, .id, TrainingCategory, .tileColors, TrainingCenterView, .divider, .header, .progressCard (+6 more)

### Community 112 - "CommentaryRecordView"
Cohesion: 0.13
Nodes (14): CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micButton, .micCaption, .owner (+6 more)

### Community 113 - ".make"
Cohesion: 0.17
Nodes (8): TrainingAchievements, ProfileHero, .memberSince, ProfileHeroBackground, .body, .glow, ProfileView, .body

### Community 114 - "CareerCalendarItem"
Cohesion: 0.07
Nodes (32): CalendarResponse, .defenses, CareerCalendarItem, .defenses, .isMine, .month, CareerDefense, .id (+24 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.16
Nodes (10): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, ProfileFooter (+2 more)

### Community 118 - "RecentGamesCard"
Cohesion: 0.12
Nodes (16): HistoryDeleteTarget, .id, match, training, .detailHero, MatchTotals, .average, outcome() (+8 more)

### Community 119 - "BoardPointModel"
Cohesion: 0.12
Nodes (5): BoardPointModel, Found, .isAvailable, heat, BoardPointTests

### Community 120 - "View"
Cohesion: 0.17
Nodes (14): HistoryDetailHeader, .body, HistorySection, .body, HistoryStatCell, .body, .body, MatchScoreline (+6 more)

### Community 121 - "Opening"
Cohesion: 0.14
Nodes (11): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+3 more)

### Community 122 - "Dartiqo"
Cohesion: 0.14
Nodes (6): CoreGraphics, CoreVideo, Dartiqo, ImageIO, simd, XCTest

### Community 123 - ".body"
Cohesion: 0.16
Nodes (13): HomeActivityCard, .body, HomeView, .actionGrid, .averageText, .averageTrend, .body, .completionText (+5 more)

### Community 124 - "RankedLeague"
Cohesion: 0.04
Nodes (73): Career, .winRate, Mutual, .played, Host, DartiqoAPI, RankedChange, .after (+65 more)

### Community 125 - "ProfileView.swift"
Cohesion: 0.20
Nodes (15): Milestone, .id, MilestonesView, .body, ProfileCardButtonStyle, ProfileChrome, ProfileGroup, .body (+7 more)

### Community 126 - "FriendRecordView"
Cohesion: 0.13
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "Equatable"
Cohesion: 0.06
Nodes (18): AccountXP, APIConnection, APIError, badServer, .errorDescription, network, server, unauthorized (+10 more)

### Community 129 - "VoiceScoreMode"
Cohesion: 0.17
Nodes (9): VoiceScoreCommand, bust, darts, total, VoiceScoreMode, darts, .id, .title (+1 more)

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
Nodes (37): FriendBook, FriendLink, EmptyCard, .body, Eyebrow, .body, FriendActionButton, .body (+29 more)

### Community 134 - "LaunchView"
Cohesion: 0.09
Nodes (12): .body, LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView (+4 more)

### Community 135 - "LegCeremonyView"
Cohesion: 0.06
Nodes (37): BoardDetailSelection, .id, CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background (+29 more)

### Community 136 - "ProfileBadge"
Cohesion: 0.20
Nodes (11): .portrait, .body, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body (+3 more)

### Community 137 - "PlayTimeActivityCalendar"
Cohesion: 0.23
Nodes (7): HeatmapView, .body, PlayTimeActivityCalendar, .body, .monthBars, MonthGroup, .visibleHint

### Community 139 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 140 - "CareerRoute"
Cohesion: 0.07
Nodes (24): CareerNextMatchCard, .body, .format, .header, .versus, .when, CareerText, CareerUpNextCard (+16 more)

### Community 142 - ".tasks"
Cohesion: 0.23
Nodes (10): DailyChallengeSheet, .body, HomeCell, .body, HomeRing, .body, .dailyToolbarButton, .moreGroup (+2 more)

### Community 143 - "CommentaryCue"
Cohesion: 0.11
Nodes (18): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+10 more)

### Community 144 - "CareerDefendingDecodeTests"
Cohesion: 0.18
Nodes (4): .items, CareerDefendingDecodeTests, DartiqoTests, Testing

### Community 145 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 146 - "CodingKeys"
Cohesion: 0.07
Nodes (28): CodingKeys, activeMatchId, career, defenceOutlook, finance, nextTournament, pendingDecision, player (+20 more)

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "Mode"
Cohesion: 0.25
Nodes (8): Mode, adaptive, custom, .id, roster, .symbol, .title, .modeBar

### Community 149 - "Match"
Cohesion: 0.08
Nodes (5): MatchColors, .matchCovers, .progressSheet, TurnSnapshot, .dartTitle

### Community 150 - "RankedSearchView"
Cohesion: 0.04
Nodes (44): .style, RankedLeagueStyle, .gradient, .body, RankedSearchFeedback, RankedSearchPulse, .body, RankedSearchSweep (+36 more)

### Community 151 - "AvatarPressStyle"
Cohesion: 0.33
Nodes (3): AvatarPressStyle, .body, ProfileRowButtonStyle

### Community 152 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 153 - "RivalKey"
Cohesion: 0.20
Nodes (3): RivalKey, .id, HeadToHeadTests

### Community 154 - "Color"
Cohesion: 0.08
Nodes (27): .score, DartChip, .body, .tint, GameOutcome, .badgeSymbol, .color, draw (+19 more)

### Community 155 - "Kind"
Cohesion: 0.29
Nodes (7): Kind, consistency, deciding, finishing, mental, pressure, scoring

### Community 156 - "MatchScoreBanner"
Cohesion: 0.31
Nodes (5): HistoryTabs, .body, MatchScoreBanner, .body, .tint

### Community 157 - ".render"
Cohesion: 0.21
Nodes (3): BoardImage, FrameWarp, Planes

### Community 158 - "TrainingModels.swift"
Cohesion: 0.07
Nodes (29): TrainingPlans, AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare (+21 more)

### Community 159 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 160 - "InactivityLockTests"
Cohesion: 0.11
Nodes (8): RootView, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, .lockGrace, InactivityLock, InactivityLockTests

### Community 162 - "MatchView"
Cohesion: 0.05
Nodes (32): Transaction, .id, .body, MatchView, .appIsActive, .body, .botTaskKey, .ceremonyChromeGap (+24 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - ".caption"
Cohesion: 0.08
Nodes (23): .expanded, AppFont, .score, .header, .header, .missing, DartFixChips, .body (+15 more)

### Community 165 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 166 - "StreakSheet"
Cohesion: 0.24
Nodes (9): .streakToolbarButton, StreakSheet, .body, .days, .hero, .streak, .summary, .todayDone (+1 more)

### Community 167 - "RivalSummary"
Cohesion: 0.40
Nodes (4): ProfileHeadToHeadCard, .body, .total, RivalSummary

### Community 168 - "VisionNetwork"
Cohesion: 0.07
Nodes (13): BoardReference, DartTipModel, .isAvailable, VisionNetwork, .isAvailable, Output, ExportedFile, .id (+5 more)

### Community 169 - "HeadToHeadView.swift"
Cohesion: 0.10
Nodes (26): h2hCount(), H2HPanelLabel, .body, H2HPanelMeter, .body, H2HStandingBadge, .body, h2hStandingTint() (+18 more)

### Community 170 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, doubleIn, format, legsToWin, mode, options, outRule, setsToWin (+1 more)

### Community 171 - "TrainingFeedback"
Cohesion: 0.22
Nodes (9): TrainingFeedback, advance, bust, checkout, halved, hit, life, miss (+1 more)

### Community 173 - "Match"
Cohesion: 0.08
Nodes (8): Match, .dartLimitRounds, Match, .currentDarts, .liveProjection, Match, ScoringRules, VisitOutcome

### Community 174 - "PairDataset"
Cohesion: 0.11
Nodes (8): apply(), dart_style(), PairDataset, pose(), read_image(), DetailedPairs, pairs(), random_pose()

### Community 175 - "DuelRow"
Cohesion: 0.33
Nodes (4): DuelRow, .id, .leader, .split

### Community 176 - "AppStore.swift"
Cohesion: 0.15
Nodes (3): JSONDocument, .readableContentTypes, .body

### Community 177 - "LiveBoard"
Cohesion: 0.14
Nodes (12): CareerLiveSimView, .api, .content, .footer, .logSheet, LogVisit, .logVisits, .progressDivider (+4 more)

### Community 178 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 179 - "HistoryResultFilter"
Cohesion: 0.13
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 180 - "CameraSession"
Cohesion: 0.06
Nodes (12): VisionMode, calibrate, score, .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer (+4 more)

### Community 181 - "QuickPlaySheet"
Cohesion: 0.22
Nodes (5): HomeRankedCard, .body, QuickPlaySheet, .body, TapOrHoldOverlay

### Community 182 - "ViewModifier"
Cohesion: 0.10
Nodes (9): Surface, ResultRise, HistoryCardStyle, HistoryGroupRowStyle, HistoryHeroStyle, HistoryRowPlace, .isFirst, .isLast (+1 more)

### Community 183 - "pairs.py"
Cohesion: 0.19
Nodes (7): os, main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 184 - "HomeHeroBackground"
Cohesion: 0.36
Nodes (4): AnimatedLogo, .body, HomeHeroBackground, .body

### Community 185 - "HomeAverageTrend"
Cohesion: 0.24
Nodes (6): HomeAverageTrend, .body, HomeHero, .body, .dateText, .statsPanel

### Community 186 - "Color"
Cohesion: 0.12
Nodes (12): Array, .stage, LivePop, .color, MapState, .color, lost, off (+4 more)

### Community 187 - "SkillRadar"
Cohesion: 0.39
Nodes (4): .skills, .summaryBlock, SkillRadar, .body

### Community 188 - "BiometryKind"
Cohesion: 0.25
Nodes (8): BiometryKind, .current, deviceCode, faceID, opticID, .symbol, touchID, .unlockTitle

### Community 189 - "SkillChart"
Cohesion: 0.53
Nodes (5): SkillChart, .body, .low, Point, .top

### Community 190 - "SwiftUI"
Cohesion: 0.08
Nodes (22): AVFoundation, Combine, EnvironmentValues, AppSection, home, play, training, BlockLabelStyle (+14 more)

### Community 191 - "Phase"
Cohesion: 0.29
Nodes (7): Phase, askingPermission, idle, listening, preparing, recognizing, unavailable

### Community 192 - "CGFloat"
Cohesion: 0.08
Nodes (34): Array, BracketCard, BracketConnectors, .animatableData, BracketMetrics, .unit, BracketPlacement, .animatableData (+26 more)

### Community 194 - "Event"
Cohesion: 0.25
Nodes (5): Event, bust, dart, leg, visit

### Community 195 - "GameConfig"
Cohesion: 0.08
Nodes (14): GameConfig, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs, .shownSets (+6 more)

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 200 - "PushRegistrar.swift"
Cohesion: 0.40
Nodes (4): Notification.Name, FirebaseCore, FirebaseMessaging, UserNotifications

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 202 - "SeatDraft"
Cohesion: 0.09
Nodes (8): BotChoice, .isCustom, Gaussian, ResolvedBot, .isCustom, GamePreset, SeatDraft, .ghostSeat

### Community 203 - "Phase"
Cohesion: 0.50
Nodes (4): Phase, dragged, held, pressing

### Community 206 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 207 - "Level"
Cohesion: 0.22
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 209 - "DecidingLegStarterView"
Cohesion: 0.06
Nodes (33): .body, Theme, .body, .body, .body, DecidingLegStarterView, .body, Choice (+25 more)

### Community 211 - "OnlineJoinView"
Cohesion: 0.08
Nodes (16): OnlineJoinView, .body, .codeField, .complete, .joinBar, .progress, Shake, .animatableData (+8 more)

### Community 212 - ".chart"
Cohesion: 0.21
Nodes (9): Charts, TrainingChartsView, .body, .points, TrainingDayPoint, .id, TrainingPlanView, .body (+1 more)

### Community 216 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 217 - "String"
Cohesion: 0.08
Nodes (6): ServerConfig, LocalServerDiscovery, Probe, .parts, .months, .body

### Community 226 - "Foundation"
Cohesion: 0.11
Nodes (5): ActivityKit, CoreML, BotStatistics, Foundation, Network

### Community 233 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

## Knowledge Gaps
- **1286 isolated node(s):** `search`, `room`, `league`, `.api`, `.standing` (+1281 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1769 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **24 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `CameraScoreView`, `CareerAPI`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `SetupView`, `LiveMatchState`, `GhostOffer`, `AverageScope`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `TrainingGoal`, `BotEngineTests`, `CareerSummary`, `OnlineSession`, `VisitLog`, `Level`, `CareerState`, `RankedHomeView`, `Identifiable`, `NormPoint`, `CareerMoneyView`, `OnlineDesign.swift`, `VoiceScoreListener`, `SetupView.swift`, `CareerStore`, `TrainingHomeView`, `TrainingKind`, `Int`, `PlayTime`, `TrainingPlayView`, `.make`, `View`, `.award`, `ContentState`, `CoinTossView`, `MatchDetailView`, `OnlineMatchLink`, `GameConfig`, `DartPhotoSheet`, `Checkout`, `OnlineMatch`, `.body`, `HistoryView`, `ClockStyle`, `RivalRow`, `Color`, `LoginView`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `MatchCompletionLedger`, `Avatar`, `CareerMatchResult`, `ClassicTrainingSetupView`, `TrainingDefinition`, `.data`, `GhostPickerSheet`, `DartiqoAPI.swift`, `TrainingSetupView`, `CelebrationFillGIF`, `CheckoutStats`, `DoubleInsight`, `HomeView.swift`, `CommentaryTakeRecorder`, `DartiqoAccount`, `GameMode`, `.dismiss`, `GhostKind`, `HeadToHeadPregameView`, `CareerTournamentView`, `GameMode`, `StatsView.swift`, `BullOffView`, `Bool`, `CareerState`, `SettingsView.swift`, `Bool`, `CommentaryRecordView`, `CareerSkill`, `MatchLiveActivity`, `Commentator`, `MatchUpload`, `ProfileDotPulse`, `MatchLiveActivityWidget.swift`, `CheckoutStatsView`, `DateRangeSheet`, `ScoreEntryError`, `CodingKeys`, `BotPortrait`, `AvatarPicker`, `VoiceScoreParser`, `ButtonStyle`, `CommentaryRecordView`, `.make`, `CareerCalendarItem`, `MakersNoteView.swift`, `RecentGamesCard`, `BoardPointModel`, `View`, `Opening`, `.body`, `RankedLeague`, `ProfileView.swift`, `FriendRecordView`, `Equatable`, `VoiceScoreMode`, `MatchTabAccessory`, `.player`, `FriendDirectory`, `LegCeremonyView`, `ProfileBadge`, `PlayTimeActivityCalendar`, `CareerRoute`, `CommentaryCueTests`, `.tasks`, `CommentaryCue`, `Int`, `CodingKeys`, `PlayTimeLabel`, `Mode`, `Match`, `RankedSearchView`, `MatchLiveActivityViews.swift`, `RivalKey`, `Color`, `Kind`, `MatchScoreBanner`, `TrainingModels.swift`, `HistoryModeFilter`, `MatchView`, `StatsPeriod`, `.caption`, `StreakSheet`, `RivalSummary`, `VisionNetwork`, `HeadToHeadView.swift`, `CodingKeys`, `TrainingFeedback`, `.parse`, `DuelRow`, `LiveBoard`, `HistoryResultFilter`, `HomeAverageTrend`, `Color`, `BiometryKind`, `SkillChart`, `SwiftUI`, `Phase`, `CGFloat`, `GameConfig`, `SeatDraft`, `ProfileFriendsCard`, `Level`, `DecidingLegStarterView`, `OnlineJoinView`, `.chart`, `Kind`, `String`, `MatchScoreboard`, `MatchClock`?**
  _High betweenness centrality (0.518) - this node is a cross-community bridge._
- **Are the 26 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 26 INFERRED edges - model-reasoned connections that need verification._
- **What connects `search`, `room`, `league` to the rest of the system?**
  _1286 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `CameraScoreView` be split into smaller, more focused modules?**
  _Cohesion score 0.0675990675990676 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `CameraScoreView`, `CareerAPI`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `LiveMatchState`, `GhostOffer`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `BotEngineTests`, `CareerSummary`, `Level`, `CareerState`, `Identifiable`, `Sendable`, `NormPoint`, `CareerMoneyView`, `Foundation`, `OnlineDesign.swift`, `SetupView.swift`, `TrainingKind`, `PlayTime`, `TrainingPlayView`, `.make`, `View`, `.award`, `CoinTossView`, `MatchDetailView`, `GameConfig`, `DartPhotoSheet`, `Color`, `LoginView`, `String`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `XCTestCase`, `MatchCompletionLedger`, `Avatar`, `CareerMatchResult`, `ClassicTrainingSetupView`, `DartiqoAPI.swift`, `CheckoutStats`, `DoubleInsight`, `HomeView.swift`, `GameMode`, `HeadToHeadPregameView`, `CareerTournamentView`, `Bool`, `CareerState`, `SettingsView.swift`, `ScoringSetup`, `CommentaryRecordView`, `CareerSkill`, `Commentator`, `MatchUpload`, `ProfileDotPulse`, `CareerCalendarItem`, `BoardPointModel`, `.body`, `RankedLeague`, `ProfileView.swift`, `FriendRecordView`, `NormPoint`, `FriendDirectory`, `LaunchView`, `LegCeremonyView`, `.reading`, `CareerRoute`, `.tasks`, `Match`, `RankedSearchView`, `Color`, `.render`, `TrainingModels.swift`, `MatchView`, `.caption`, `VisionNetwork`, `HeadToHeadView.swift`, `DuelRow`, `LiveBoard`, `CameraSession`, `ViewModifier`, `HomeAverageTrend`, `SkillRadar`, `SkillChart`, `CGFloat`, `SeatDraft`, `Level`, `.chart`, `Foundation`?**
  _High betweenness centrality (0.141) - this node is a cross-community bridge._
- **Are the 104 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 104 INFERRED edges - model-reasoned connections that need verification._
- **Should `CareerAPI` be split into smaller, more focused modules?**
  _Cohesion score 0.09548022598870057 - nodes in this community are weakly interconnected._