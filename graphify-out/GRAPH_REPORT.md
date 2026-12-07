# Graph Report - design-unify-app-3d4d41  (2026-12-07)

## Corpus Check
- 234 files · ~359,548 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 17 file(s) not represented in the graph (top: .plist 6, (none) 2, .mlmodel 2)

## Summary
- 7091 nodes · 21653 edges · 228 communities (203 shown, 25 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 2069 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `cb621f94`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- CameraScoreView
- Equatable
- AppStore
- Dart
- SegmentRoseChart
- Aim
- SetupView
- LiveMatchState
- Painter
- GhostOffer
- OnlineHomeView
- TrainingRun
- OutRule
- ManualScorePad
- DartWatch
- TrainingPlayView
- TrainingGoal
- BotPlayingStyle
- CareerHomeView
- OnlineHomeView
- VisitLog
- VoiceScoreMode
- CareerState
- RankedHomeView
- Identifiable
- BoardFrameAnalyzer
- .find
- CareerMoneyView
- Foundation
- SeatDraft
- VoiceScoreParser
- SetupView.swift
- CareerStore
- dataset.py
- TrainingHomeView
- TrainingKind
- Int
- PlayTime
- DartShot
- .make
- NormPoint
- .award
- CareerRoute
- CoinTossView
- RankedBadge
- OnlineMatchLink
- GameConfig
- VoiceScoreListener
- Checkout
- OnlineRoomView
- MatchCompletionTests
- CommentaryCue
- HistoryView
- BoardReference
- FriendRecordView
- HeadToHeadStandingView
- LoginView
- Double
- SIMD2
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- XCTestCase
- MatchCompletionLedger
- View
- CareerMatchResult
- Setting
- OnlineJoinView
- .data
- Sendable
- StatsView.swift
- ContentState
- CelebrationFillGIF
- CheckoutStats
- DoubleInsight
- HomeView.swift
- CommentaryTakeRecorder
- train.py
- AccountUser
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
- CareerTimeTravelView
- SettingsView.swift
- CommentaryLibrary
- ScoringSetup
- DartiqoAccount
- CareerSkill
- MatchLiveActivity
- IslandPullRefresh
- MatchView
- ProfileDotPulse
- MatchLiveActivityWidget.swift
- VisionNetwork
- .render
- DateRangeSheet
- ScoreEntryError
- Commentator
- TrainingInfoSheet
- OnlineDesign.swift
- AvatarPicker
- .pixel
- TrainingCenterView
- BoardCalibrationView
- CodePasteControl
- CareerCalendarItem
- TapOrHoldControl
- ProfileBadge
- MakersNoteView.swift
- MatchDetailView
- BoardPointModel
- DirectoryPerson
- OnlineHistoryRecord
- Dartiqo
- CareerRankingPage
- RankedLeague
- .make
- FriendRecordView
- DartiqoAPI
- Path
- TrainingXPBreakdown
- MatchTabAccessory
- .start
- NormPoint
- BotLevel
- LaunchView
- LegCeremonyView
- Coordinator
- ModeInfoSheet
- RivalRow
- .reading
- RivalKey
- PlayTimeActivityCalendar
- ProfileCardButtonStyle
- ClockStyle
- .tasks
- Int
- CodingKeys
- PlayTimeLabel
- CaseIterable
- Match
- RankedSearchView
- ProfileView
- MatchLiveActivityViews.swift
- .data
- DartiqoAPI.swift
- MatchHistoryRow
- Color
- FriendLink
- FriendPickerSheet
- HistoryModeFilter
- InactivityLockTests
- OnlineLobbySettings
- .currentThrowStrip
- StatsPeriod
- View
- PreviewSupport
- QuickPlaySheet
- SmoothExpand
- Opening
- DartTipTests
- Theme
- HomeHero
- OnlineRules
- TrainingSetupView
- PairDataset
- LogoutConfirmation
- AppStore.swift
- CareerLiveSimView
- .chart
- .rankedRequest
- CameraSession
- TrainingSessionDetailView
- Theme.swift
- pairs.py
- StreakSheet
- DartiqoUITests
- CheckoutStatsView
- Level
- .aim
- MapState
- SwiftUI
- CalibrationDemo
- CGFloat
- Kind
- Phase
- MatchUpload
- CareerDefendingDecodeTests
- Mode
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- MatchScoreBanner
- BoardDataset
- ClipFilter
- LegChips
- HistoryResultFilter
- CareerTimeBar
- NSObject
- HistoryOrder
- .player
- ShakeView
- .dismiss
- Kind
- RivalSummary
- ProfilePhotoUpdate
- HomeHeroBackground
- Kind
- Probe
- README.md
- ProfileFriendsCard
- MatchLiveActivityWidget
- Hashable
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
- `Postup` --references--> `DartTipTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/DartTipTests.swift
- `Postup` --references--> `BoardPointTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/BoardPointTests.swift
- `.historyMatches` --references--> `HeadToHead`  [INFERRED]
  Dartiqo/Features/Stats/HeadToHeadView.swift → Dartiqo/Core/Game/HeadToHead.swift
- `.totalWins` --references--> `HeadToHead`  [INFERRED]
  Dartiqo/Features/Stats/HeadToHeadView.swift → Dartiqo/Core/Game/HeadToHead.swift

## Import Cycles
- None detected.

## Communities (228 total, 25 thin omitted)

### Community 0 - "CameraScoreView"
Cohesion: 0.08
Nodes (31): BoardCalibration, .cameraSpace, .isCalibrated, .isCameraMapped, BoardFitCanvas, CameraHit, .needsCheck, CameraHitChips (+23 more)

### Community 1 - "Equatable"
Cohesion: 0.06
Nodes (52): TrainingPlans, AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare (+44 more)

### Community 2 - "AppStore"
Cohesion: 0.05
Nodes (31): .content, AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .commentator, .currentTrainingPlan (+23 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (9): BoardGeometry, MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .targets (+1 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (24): triples, singles, .body, BoardFace, BoardInteractionModifier, TouchDartboard, .body, RGB (+16 more)

### Community 5 - "Aim"
Cohesion: 0.09
Nodes (26): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+18 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (49): SetupStep, game, opening, rules, .title, SetupView, .advanceHint, .advanceSymbol (+41 more)

### Community 7 - "LiveMatchState"
Cohesion: 0.14
Nodes (6): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, LiveMatchStateTests

### Community 9 - "GhostOffer"
Cohesion: 0.08
Nodes (18): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+10 more)

### Community 10 - "OnlineHomeView"
Cohesion: 0.14
Nodes (6): OnlineToast, OnlineSession, .api, OnlineLiveMatch, .body, .body

### Community 11 - "TrainingRun"
Cohesion: 0.26
Nodes (5): TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (40): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .presets (+32 more)

### Community 14 - "DartWatch"
Cohesion: 0.10
Nodes (16): Sampler, DartBlobs, Scan, Tip, DartWatch, Absorb, dart, fresh (+8 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.06
Nodes (29): ScoringSurface, board, camera, grid, .icon, .id, .title, total (+21 more)

### Community 16 - "TrainingGoal"
Cohesion: 0.16
Nodes (4): TrainingCoach, TrainingRecommendation, .id, TrainingRNG

### Community 17 - "BotPlayingStyle"
Cohesion: 0.06
Nodes (20): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+12 more)

### Community 18 - "CareerHomeView"
Cohesion: 0.06
Nodes (21): ListResponse, CareerSummary, CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body (+13 more)

### Community 19 - "OnlineHomeView"
Cohesion: 0.09
Nodes (20): OnlineLobby, OnlinePill, .body, OnlineSectionHeader, .body, OnlineHomeView, .body, .completionCard (+12 more)

### Community 20 - "VisitLog"
Cohesion: 0.07
Nodes (33): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, Kind (+25 more)

### Community 21 - "VoiceScoreMode"
Cohesion: 0.14
Nodes (6): VoiceScoreMode, darts, .id, .title, total, .screen

### Community 22 - "CareerState"
Cohesion: 0.04
Nodes (72): CareerState, Decision, Opponent, Option, PendingMatch, Ranking, CareerDefense, .id (+64 more)

### Community 23 - "RankedHomeView"
Cohesion: 0.07
Nodes (31): RankedBoardPlayer, RankedHistoryEntry, RankedLeaderboard, OnlineRowDivider, .body, RankedBoardRows, .body, RankedHomeView (+23 more)

### Community 24 - "Identifiable"
Cohesion: 0.06
Nodes (50): AchievementsResponse, ArticleResponse, DefenceOutlook, Event, Finance, Tournament, CareerAchievement, .id (+42 more)

### Community 25 - "BoardFrameAnalyzer"
Cohesion: 0.09
Nodes (11): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardDetection, .score (+3 more)

### Community 26 - ".find"
Cohesion: 0.07
Nodes (20): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingEngine, TrainingConfig (+12 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.06
Nodes (34): CareerText, CareerMoneyView, .body, Flow, .id, Point, .id, .results (+26 more)

### Community 28 - "Foundation"
Cohesion: 0.11
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "SeatDraft"
Cohesion: 0.12
Nodes (8): BotChoice, .isCustom, ResolvedBot, .isCustom, Match, SeatDraft, .ghostSeat, SeatFace

### Community 30 - "VoiceScoreParser"
Cohesion: 0.14
Nodes (6): VoiceScoreCommand, bust, darts, total, VoiceScoreParser, VoiceScoreParserTests

### Community 31 - "SetupView.swift"
Cohesion: 0.06
Nodes (49): ClosedRange, .coinPlayers, .modeBar, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData (+41 more)

### Community 32 - "CareerStore"
Cohesion: 0.04
Nodes (65): NewsResponse, CareerNewsItem, ArticleSummary, ArenaScene, .body, .palette, .symbol, .symbolStyle (+57 more)

### Community 33 - "dataset.py"
Cohesion: 0.11
Nodes (17): background(), board_from_image(), dart_mask(), directional_blur(), disc(), photometric(), photometric_pair(), recolour() (+9 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.12
Nodes (16): TrainingHomeView, .canAdvance, .games, .hasRulesStep, .headline, .isLastStep, .motion, .progress (+8 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Int"
Cohesion: 0.11
Nodes (14): GamePreset, SetupDraft, .includesMe, .canAddSeat, .canContinue, .coinTossPlayers, .ghostOffer, .handicapGroup (+6 more)

### Community 37 - "PlayTime"
Cohesion: 0.12
Nodes (19): MatchPoint, PlayTime, .activeDays, .busiestDay, Components, ContributionCell, .id, ContributionGrid (+11 more)

### Community 38 - "DartShot"
Cohesion: 0.10
Nodes (15): DartShot, DartFusion, DartFixChips, .body, DartPhotoPicker, .body, .pinch, DartPhotoSheet (+7 more)

### Community 39 - ".make"
Cohesion: 0.26
Nodes (5): PlayerLevel, .growthLabel, .level, .levelProgress, PlayerLevelTests

### Community 40 - "NormPoint"
Cohesion: 0.09
Nodes (12): BoardAnchors, .outers, .anchors, .draft, .quality, BoardRings, CalibrationQuality, NormPoint (+4 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "CareerRoute"
Cohesion: 0.14
Nodes (13): CareerNextMatchCard, .body, .format, .header, .versus, .when, CareerText, CareerUpNextCard (+5 more)

### Community 43 - "CoinTossView"
Cohesion: 0.06
Nodes (34): .currentPlayer, DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick (+26 more)

### Community 44 - "RankedBadge"
Cohesion: 0.09
Nodes (23): LobbyPanel, RankedBadge, .body, .emblemOffset, .style, RankedLeagueStyle, .gradient, RankedPointsBar (+15 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.12
Nodes (9): .activeMatch, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .isRanked, .publicMatchID, RemoteUpdate (+1 more)

### Community 46 - "GameConfig"
Cohesion: 0.11
Nodes (20): .inputDescription, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentState, .isGhostTurn (+12 more)

### Community 48 - "Checkout"
Cohesion: 0.14
Nodes (15): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, OutRule (+7 more)

### Community 49 - "OnlineRoomView"
Cohesion: 0.10
Nodes (18): OnlineMatch, .isHost, .isLive, .isOpen, .isPublic, .isRanked, .you, OnlinePlayer (+10 more)

### Community 51 - "CommentaryCue"
Cohesion: 0.04
Nodes (43): samples, CommentaryCue, .all, bust, celebration180, checkout, .detail, .id (+35 more)

### Community 52 - "HistoryView"
Cohesion: 0.11
Nodes (18): czechCount(), HistoryMonth, HistoryPressStyle, HistoryView, .archiveEmpty, .deleteAlertMessage, .deleteAlertTitle, .deleteConfirmTitle (+10 more)

### Community 53 - "BoardReference"
Cohesion: 0.17
Nodes (6): BoardReference, ModelFixtures, Anchor, .bundle, Sample, Point

### Community 54 - "FriendRecordView"
Cohesion: 0.11
Nodes (17): FriendBanner, .body, FriendCardModifier, .radius, .notices, FriendPersonRow, .body, FriendRecordView (+9 more)

### Community 55 - "HeadToHeadStandingView"
Cohesion: 0.06
Nodes (47): HomeDots, h2hCount(), H2HFace, H2HPanelLabel, .body, H2HPanelMeter, .body, H2HStandingBadge (+39 more)

### Community 56 - "LoginView"
Cohesion: 0.08
Nodes (22): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+14 more)

### Community 57 - "Double"
Cohesion: 0.10
Nodes (17): BoardDetector, Number, Ray, Run, .isPure, .isRed, .mid, Scan (+9 more)

### Community 58 - "SIMD2"
Cohesion: 0.10
Nodes (10): Double, Homography, LinearSolve, BoardGrid, DartAxis, Pose, Blend, .label (+2 more)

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

### Community 65 - "View"
Cohesion: 0.13
Nodes (16): Avatar, .header, .body, CompareRow, .id, .leader, .split, CompareTable (+8 more)

### Community 66 - "CareerMatchResult"
Cohesion: 0.05
Nodes (44): sets, AutoplayResponse, Result, ForecastResponse, MatchResponse, CareerForecast, Outcome, .isWin (+36 more)

### Community 67 - "Setting"
Cohesion: 0.25
Nodes (8): Setting, accuracy, checkoutHint, darts, descent, level, rounds, target

### Community 68 - "OnlineJoinView"
Cohesion: 0.13
Nodes (7): OnlineJoinView, .body, .codeField, .complete, .progress, Shake, .animatableData

### Community 69 - ".data"
Cohesion: 0.09
Nodes (5): Notification.Name, PushRegistrar, FirebaseCore, FirebaseMessaging, UserNotifications

### Community 70 - "Sendable"
Cohesion: 0.10
Nodes (12): TipSamples, .count, Found, Kind, added, corrected, Point, Record (+4 more)

### Community 71 - "StatsView.swift"
Cohesion: 0.09
Nodes (27): historyDay(), HistoryRowCard, MatchDetailPage, board, .id, overview, stats, .title (+19 more)

### Community 72 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.07
Nodes (25): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+17 more)

### Community 75 - "DoubleInsight"
Cohesion: 0.06
Nodes (32): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+24 more)

### Community 76 - "HomeView.swift"
Cohesion: 0.11
Nodes (23): AnimatedLogo, .body, FeaturePreview, .body, HomeCell, .body, HomePressStyle, HomeRing (+15 more)

### Community 78 - "train.py"
Cohesion: 0.10
Nodes (9): main(), Block, conv(), decode(), Deployed, DeployedPair, focal_loss(), PointNet (+1 more)

### Community 79 - "AccountUser"
Cohesion: 0.11
Nodes (4): DartiqoApp, .body, AccountUser, .fullName

### Community 80 - "GameMode"
Cohesion: 0.17
Nodes (14): .playTime, .monthBars, PlayTimeCard, .body, PlayTimeDetailView, .body, .kindBreakdown, .longestList (+6 more)

### Community 81 - "CareerTimeTravelView"
Cohesion: 0.13
Nodes (7): CareerTimeTravelView, .body, .days, .header, .legend, Marker, .status

### Community 82 - ".dismiss"
Cohesion: 0.10
Nodes (18): Contacts, ContactsUI, fetchedAvatar(), FriendCreateView, .body, .canSave, Field, email (+10 more)

### Community 83 - "GhostKind"
Cohesion: 0.05
Nodes (39): GhostCategory, day, form, .id, match, record, smart, .title (+31 more)

### Community 84 - "HeadToHeadPregameView"
Cohesion: 0.11
Nodes (16): .yearMonthTotals, HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration (+8 more)

### Community 85 - "CareerTournamentView"
Cohesion: 0.06
Nodes (33): CareerPlayerRef, .isMe, CareerTournamentDetail, Match, .isPlayed, Qualification, Reference, Round (+25 more)

### Community 86 - "GameMode"
Cohesion: 0.17
Nodes (10): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+2 more)

### Community 87 - "ViewModifier"
Cohesion: 0.10
Nodes (10): PrimaryButton, Surface, ResultDetailCard, HistoryCardStyle, HistoryGroupRowStyle, HistoryHeroStyle, HistoryRowPlace, .isFirst (+2 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "evaluate.py"
Cohesion: 0.13
Nodes (13): score(), boards(), main(), outcomes(), pair_line(), pair_outcomes(), phantom(), evaluate_board() (+5 more)

### Community 90 - "Match"
Cohesion: 0.10
Nodes (7): Match, .dartLimitRounds, Match, .currentDarts, .liveProjection, ScoringRules, VisitOutcome

### Community 91 - "CareerTimeTravelView"
Cohesion: 0.12
Nodes (15): AnyTransition, .tearOff, CalendarSheet, .body, .calendar, CareerTravelStage, .body, .pad (+7 more)

### Community 92 - "SettingsView.swift"
Cohesion: 0.04
Nodes (64): AccountView, .body, CalibrationPage, .body, .calibration, .mapped, .statusCard, CalibrationSettingsSection (+56 more)

### Community 93 - "CommentaryLibrary"
Cohesion: 0.13
Nodes (8): MainTabView, .body, CommentaryLibrary, .commentaryCount, ProfileZoomHost, .closeButton, .micButton, .profile

### Community 95 - "DartiqoAccount"
Cohesion: 0.13
Nodes (6): DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, MatchSync

### Community 96 - "CareerSkill"
Cohesion: 0.09
Nodes (33): CareerMatchAnalyzer, CareerMatchSample, .checkoutPct, CareerSkill, .id, CareerSkillDetailSheet, .body, .current (+25 more)

### Community 98 - "IslandPullRefresh"
Cohesion: 0.15
Nodes (12): IslandBlob, .animatableData, .body, IslandPull, IslandPullRefresh, .ballCenter, .body, .drop (+4 more)

### Community 99 - "MatchView"
Cohesion: 0.04
Nodes (32): Transaction, .id, MatchView, .appIsActive, .body, .botIsThrowing, .botTaskKey, .ceremonyChromeGap (+24 more)

### Community 100 - "ProfileDotPulse"
Cohesion: 0.10
Nodes (19): FriendFace, .body, .tint, ProfileChrome, ProfileDotGrid, .body, ProfileDotPulse, .body (+11 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "VisionNetwork"
Cohesion: 0.19
Nodes (3): VisionNetwork, .isAvailable, Output

### Community 103 - ".render"
Cohesion: 0.31
Nodes (3): BoardImage, FrameWarp, Planes

### Community 104 - "DateRangeSheet"
Cohesion: 0.18
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - "ScoreEntryError"
Cohesion: 0.14
Nodes (13): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+5 more)

### Community 106 - "Commentator"
Cohesion: 0.08
Nodes (22): Commentator, custom, .id, system, .title, MatchSettingsSheet, .averageSection, .body (+14 more)

### Community 107 - "TrainingInfoSheet"
Cohesion: 0.17
Nodes (14): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingInfoSheet (+6 more)

### Community 108 - "OnlineDesign.swift"
Cohesion: 0.13
Nodes (13): OnlineCapsuleButton, .body, OnlineHeader, .body, OnlinePressScale, OnlineTileIcon, .body, OnlineToastLabel (+5 more)

### Community 109 - "AvatarPicker"
Cohesion: 0.13
Nodes (14): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+6 more)

### Community 111 - "TrainingCenterView"
Cohesion: 0.20
Nodes (9): TrainingLaunch, .id, TrainingSuggestion, .id, TrainingCenterView, .divider, .header, .progressCard (+1 more)

### Community 112 - "BoardCalibrationView"
Cohesion: 0.04
Nodes (39): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+31 more)

### Community 113 - "CodePasteControl"
Cohesion: 0.22
Nodes (3): CodePasteControl, PasteTarget, .joinBar

### Community 114 - "CareerCalendarItem"
Cohesion: 0.10
Nodes (19): CalendarResponse, .defenses, CareerCalendarItem, .defenses, .isMine, .month, .defenses, CareerCalendarView (+11 more)

### Community 115 - "TapOrHoldControl"
Cohesion: 0.06
Nodes (11): TapOrHoldControl, Phase, dragged, held, pressing, TapOrHoldOverlay, PlayerStatsSheetController, PlayerStatsSheetLock (+3 more)

### Community 116 - "ProfileBadge"
Cohesion: 0.28
Nodes (9): ProfileBadge, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body, .body (+1 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "MatchDetailView"
Cohesion: 0.09
Nodes (28): BarItem, .id, BarList, .body, BoardLens, fields, .id, impacts (+20 more)

### Community 119 - "BoardPointModel"
Cohesion: 0.10
Nodes (11): BoardPointModel, Found, .isAvailable, heat, BoardPointTests, DartVision, Data, Naměřeno (3. 12. 2026, testovací část) (+3 more)

### Community 120 - "DirectoryPerson"
Cohesion: 0.24
Nodes (4): FriendFindView, .body, .localHits, .ready

### Community 121 - "OnlineHistoryRecord"
Cohesion: 0.23
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 122 - "Dartiqo"
Cohesion: 0.07
Nodes (12): ActivityKit, CoreGraphics, CoreML, CoreVideo, Dartiqo, BotThrowModel, DartiqoTests, Foundation (+4 more)

### Community 123 - "CareerRankingPage"
Cohesion: 0.31
Nodes (5): CareerMovement, .body, CareerRankingRow, CareerRankingsView, .body

### Community 124 - "RankedLeague"
Cohesion: 0.04
Nodes (60): RankedChange, .after, .afterTitle, .before, .beforeTitle, .changedLeague, RankedEvent, promoted (+52 more)

### Community 125 - ".make"
Cohesion: 0.28
Nodes (5): ProfileHero, .memberSince, ProfileRows, ProfileView, .body

### Community 126 - "FriendRecordView"
Cohesion: 0.13
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "DartiqoAPI"
Cohesion: 0.11
Nodes (8): APIError, badServer, .errorDescription, network, server, unauthorized, DartiqoAPI, OnlineSnapshot

### Community 128 - "Path"
Cohesion: 0.15
Nodes (11): Path, .body, .body, RankedBadgeShape, RankedSearchPulse, .body, .radar, RankedSlantHalf (+3 more)

### Community 129 - "TrainingXPBreakdown"
Cohesion: 0.21
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 130 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 132 - "NormPoint"
Cohesion: 0.07
Nodes (12): .tiltRatio, BoardMapper, .isReady, CalibrationPoints, BoardLabels, DartLearning, DartSample, .cameraAccuracy (+4 more)

### Community 133 - "BotLevel"
Cohesion: 0.18
Nodes (6): .levelScrubber, BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "LegCeremonyView"
Cohesion: 0.07
Nodes (35): CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body (+27 more)

### Community 136 - "Coordinator"
Cohesion: 0.18
Nodes (4): ContactPicker, Coordinator, Draft, ImportedContact

### Community 137 - "ModeInfoSheet"
Cohesion: 0.21
Nodes (8): GameMode, .tileColors, ModeInfoSheet, .beats, .body, .rules, PressScale, .gamePicker

### Community 138 - "RivalRow"
Cohesion: 0.17
Nodes (10): H2HOutcome, draw, .id, loss, .short, .title, win, h2hOutcomeColor() (+2 more)

### Community 139 - ".reading"
Cohesion: 0.27
Nodes (5): AdaptiveBotEngine, LegSample, AdaptiveReading, .readingSummary, .adaptiveReading

### Community 140 - "RivalKey"
Cohesion: 0.19
Nodes (3): RivalKey, .id, HeadToHeadTests

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.25
Nodes (6): HeatmapView, .body, PlayTimeActivityCalendar, .body, MonthGroup, .visibleHint

### Community 142 - "ProfileCardButtonStyle"
Cohesion: 0.33
Nodes (3): AvatarPressStyle, ProfileCardButtonStyle, .body

### Community 143 - "ClockStyle"
Cohesion: 0.19
Nodes (8): ClockStyle, any, doubles, .id, .title, .config, .rulesStep, .tournamentFormats

### Community 144 - ".tasks"
Cohesion: 0.21
Nodes (10): DailyChallengeSheet, .body, .dailyToolbarButton, TrainingCategory, .tileColors, TrainingDaily, TrainingDailyTask, .id (+2 more)

### Community 145 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 146 - "CodingKeys"
Cohesion: 0.04
Nodes (47): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+39 more)

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "CaseIterable"
Cohesion: 0.05
Nodes (39): AverageScope, .detail, hidden, .id, leg, match, perLeg, .symbol (+31 more)

### Community 149 - "Match"
Cohesion: 0.09
Nodes (9): BoardDetailSelection, .id, BoardStats, .averageRadius, .averageScore, .total, .matchCovers, TurnSnapshot (+1 more)

### Community 150 - "RankedSearchView"
Cohesion: 0.04
Nodes (42): RankedVersus, Form, Game, Mutual, RankedSearchFeedback, RankedSearchView, .actions, .avatarSize (+34 more)

### Community 151 - "ProfileView"
Cohesion: 0.18
Nodes (13): TrainingAchievements, Milestone, .id, MilestonesView, .body, ProfileGroup, .body, .body (+5 more)

### Community 152 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 154 - "DartiqoAPI.swift"
Cohesion: 0.11
Nodes (11): AccountXP, ServerConfig, SocialProvider, apple, google, .title, TokenStore, .parts (+3 more)

### Community 155 - "MatchHistoryRow"
Cohesion: 0.13
Nodes (17): MatchHistoryRow, .body, .detail, .me, .rivals, .rowStatus, .title, RecentGamesCard (+9 more)

### Community 156 - "Color"
Cohesion: 0.08
Nodes (29): .score, DartChip, .body, .tint, GameOutcome, .badgeSymbol, .color, draw (+21 more)

### Community 157 - "FriendLink"
Cohesion: 0.08
Nodes (28): Response, DirectoryPerson, .fullName, FriendBook, FriendLink, Eyebrow, .body, FriendActionButton (+20 more)

### Community 158 - "FriendPickerSheet"
Cohesion: 0.35
Nodes (5): .asPicked, FriendPickerSheet, .body, .full, PickedFriend

### Community 159 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 160 - "InactivityLockTests"
Cohesion: 0.11
Nodes (11): RootView, .body, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, .lockGrace, InactivityLock (+3 more)

### Community 161 - "OnlineLobbySettings"
Cohesion: 0.18
Nodes (3): OnlineLobbySettings, .body, OnlineMatchDecodeTests

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "View"
Cohesion: 0.06
Nodes (27): .expanded, AppFont, .score, .header, .missing, MatchColors, .card, PanelChip (+19 more)

### Community 165 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 166 - "QuickPlaySheet"
Cohesion: 0.33
Nodes (4): QuickPlayOption, QuickPlaySheet, .body, .options

### Community 167 - "SmoothExpand"
Cohesion: 0.22
Nodes (5): ShakeEffect, .animatableData, SmoothExpand, .body, SmoothExpandHeightKey

### Community 168 - "Opening"
Cohesion: 0.18
Nodes (10): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+2 more)

### Community 169 - "DartTipTests"
Cohesion: 0.11
Nodes (7): Pick, .sure, TipCandidate, both, first, DartTipTests, .handAtTheBoard

### Community 170 - "Theme"
Cohesion: 0.18
Nodes (9): .body, Theme, .header, .body, .body, .hero, .body, .body (+1 more)

### Community 171 - "HomeHero"
Cohesion: 0.24
Nodes (9): CountingNumber, .animatableData, .body, HomeHero, .body, .dateText, .statsPanel, HomeTicks (+1 more)

### Community 172 - "OnlineRules"
Cohesion: 0.10
Nodes (20): .summary, Dart, OnlineBoard, .thrownDarts, OnlineInvite, .rules, .summary, .playRules (+12 more)

### Community 173 - "TrainingSetupView"
Cohesion: 0.19
Nodes (7): .playConfig, .scorePadNumbers, TrainingSetupView, .config, .cricketDefaults, .ghost, .options

### Community 174 - "PairDataset"
Cohesion: 0.11
Nodes (8): apply(), dart_style(), PairDataset, pose(), read_image(), DetailedPairs, pairs(), random_pose()

### Community 176 - "AppStore.swift"
Cohesion: 0.07
Nodes (19): AppSection, home, play, training, DartiqoPersonHit, JSONDocument, .readableContentTypes, BiometryKind (+11 more)

### Community 177 - "CareerLiveSimView"
Cohesion: 0.07
Nodes (27): Array, CareerLiveSimView, .api, .body, .content, DuelRow, .id, .leader (+19 more)

### Community 178 - ".chart"
Cohesion: 0.36
Nodes (6): Charts, TrainingChartsView, .body, .points, TrainingDayPoint, .id

### Community 179 - ".rankedRequest"
Cohesion: 0.33
Nodes (3): OnlineFailure, .errorDescription, DartiqoAPI

### Community 180 - "CameraSession"
Cohesion: 0.06
Nodes (18): VisionMode, calibrate, score, .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer (+10 more)

### Community 181 - "TrainingSessionDetailView"
Cohesion: 0.43
Nodes (4): TrainingSessionDetailView, .body, .definition, .meta

### Community 182 - "Theme.swift"
Cohesion: 0.18
Nodes (10): BlockLabelStyle, DartboardArt, .body, EmptyCard, .body, HeroCardBackground, .body, StatTile (+2 more)

### Community 183 - "pairs.py"
Cohesion: 0.19
Nodes (7): os, main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 184 - "StreakSheet"
Cohesion: 0.21
Nodes (11): .streakToolbarButton, StreakDay, .id, StreakSheet, .body, .days, .hero, .streak (+3 more)

### Community 186 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 187 - "Level"
Cohesion: 0.16
Nodes (10): .averageText, .tuning, BotDifficulty, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion (+2 more)

### Community 189 - "MapState"
Cohesion: 0.25
Nodes (8): MapState, .color, lost, off, rough, .spoken, starting, tracked

### Community 190 - "SwiftUI"
Cohesion: 0.12
Nodes (11): AVFoundation, Combine, EnvironmentValues, StudioGroup, .body, StudioPressStyle, TrainingColors, .resultXPBanner (+3 more)

### Community 191 - "CalibrationDemo"
Cohesion: 0.32
Nodes (3): CalibrationDemo, Frame, .isOn

### Community 192 - "CGFloat"
Cohesion: 0.07
Nodes (39): Array, BracketCard, .body, BracketConnectors, .animatableData, BracketMetrics, .unit, BracketPlacement (+31 more)

### Community 193 - "Kind"
Cohesion: 0.29
Nodes (7): Kind, consistency, deciding, finishing, mental, pressure, scoring

### Community 194 - "Phase"
Cohesion: 0.29
Nodes (7): Phase, askingPermission, idle, listening, preparing, recognizing, unavailable

### Community 195 - "MatchUpload"
Cohesion: 0.18
Nodes (11): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+3 more)

### Community 197 - "Mode"
Cohesion: 0.29
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 200 - "MatchScoreBanner"
Cohesion: 0.31
Nodes (5): .detailHero, MatchScoreBanner, .body, .tint, outcome()

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 202 - "ClipFilter"
Cohesion: 0.29
Nodes (7): ClipFilter, all, .id, missing, ready, .symbol, .title

### Community 203 - "LegChips"
Cohesion: 0.11
Nodes (17): HistoryDeleteTarget, .id, match, training, LegChips, .body, .caption, LegRaceChart (+9 more)

### Community 204 - "HistoryResultFilter"
Cohesion: 0.29
Nodes (6): HistoryResultFilter, all, .id, losses, .symbol, wins

### Community 205 - "CareerTimeBar"
Cohesion: 0.17
Nodes (8): CareerTimeBar, .action, .bar, .body, .dateText, .icon, .status, PlayingMatch

### Community 207 - "HistoryOrder"
Cohesion: 0.33
Nodes (6): HistoryOrder, .id, newest, oldest, .symbol, .title

### Community 208 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 209 - "ShakeView"
Cohesion: 0.23
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 212 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

### Community 213 - "RivalSummary"
Cohesion: 0.29
Nodes (5): ProfileHeadToHeadCard, .body, .total, ProfilePhoto, RivalSummary

### Community 214 - "ProfilePhotoUpdate"
Cohesion: 0.50
Nodes (4): ProfilePhotoUpdate, clear, dataURL, unchanged

### Community 216 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 217 - "Probe"
Cohesion: 0.11
Nodes (3): LocalServerDiscovery, Probe, Network

### Community 219 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 223 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 230 - "Hashable"
Cohesion: 0.06
Nodes (26): VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable, recordFailed, CareerAPI, AbilityPreview, Empty (+18 more)

### Community 233 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

### Community 240 - "GameConfig"
Cohesion: 0.08
Nodes (23): GameConfig, CodingKeys, doubleIn, format, handicaps, legsToWin, mode, options (+15 more)

## Knowledge Gaps
- **1283 isolated node(s):** `.body`, `.isDebut`, `.duration`, `.opponentIsBot`, `.body` (+1278 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1762 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **25 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `CareerMoneyView` to `CameraScoreView`, `Equatable`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `SetupView`, `LiveMatchState`, `GhostOffer`, `OnlineHomeView`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `TrainingGoal`, `BotPlayingStyle`, `CareerHomeView`, `OnlineHomeView`, `VisitLog`, `VoiceScoreMode`, `CareerState`, `RankedHomeView`, `Identifiable`, `.find`, `SeatDraft`, `VoiceScoreParser`, `SetupView.swift`, `CareerStore`, `TrainingHomeView`, `TrainingKind`, `Int`, `PlayTime`, `DartShot`, `.make`, `NormPoint`, `.award`, `CareerRoute`, `CoinTossView`, `RankedBadge`, `OnlineMatchLink`, `GameConfig`, `VoiceScoreListener`, `Checkout`, `OnlineRoomView`, `CommentaryCue`, `HistoryView`, `BoardReference`, `FriendRecordView`, `HeadToHeadStandingView`, `LoginView`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `XCTestCase`, `MatchCompletionLedger`, `View`, `CareerMatchResult`, `OnlineJoinView`, `.data`, `Sendable`, `StatsView.swift`, `ContentState`, `CelebrationFillGIF`, `CheckoutStats`, `DoubleInsight`, `HomeView.swift`, `CommentaryTakeRecorder`, `AccountUser`, `GameMode`, `CareerTimeTravelView`, `.dismiss`, `GhostKind`, `HeadToHeadPregameView`, `CareerTournamentView`, `GameMode`, `BullOffView`, `CareerTimeTravelView`, `SettingsView.swift`, `CommentaryLibrary`, `DartiqoAccount`, `CareerSkill`, `MatchLiveActivity`, `MatchView`, `ProfileDotPulse`, `MatchLiveActivityWidget.swift`, `VisionNetwork`, `DateRangeSheet`, `ScoreEntryError`, `Commentator`, `TrainingInfoSheet`, `OnlineDesign.swift`, `AvatarPicker`, `.pixel`, `TrainingCenterView`, `BoardCalibrationView`, `CodePasteControl`, `CareerCalendarItem`, `ProfileBadge`, `MakersNoteView.swift`, `MatchDetailView`, `BoardPointModel`, `DirectoryPerson`, `OnlineHistoryRecord`, `CareerRankingPage`, `RankedLeague`, `.make`, `FriendRecordView`, `DartiqoAPI`, `Path`, `TrainingXPBreakdown`, `MatchTabAccessory`, `NormPoint`, `LegCeremonyView`, `Coordinator`, `ModeInfoSheet`, `RivalRow`, `RivalKey`, `PlayTimeActivityCalendar`, `ClockStyle`, `.tasks`, `Int`, `CodingKeys`, `PlayTimeLabel`, `CaseIterable`, `Match`, `RankedSearchView`, `ProfileView`, `MatchLiveActivityViews.swift`, `DartiqoAPI.swift`, `MatchHistoryRow`, `Color`, `FriendLink`, `FriendPickerSheet`, `HistoryModeFilter`, `OnlineLobbySettings`, `.currentThrowStrip`, `StatsPeriod`, `View`, `QuickPlaySheet`, `Opening`, `HomeHero`, `OnlineRules`, `TrainingSetupView`, `AppStore.swift`, `CareerLiveSimView`, `.chart`, `.rankedRequest`, `TrainingSessionDetailView`, `Theme.swift`, `StreakSheet`, `CheckoutStatsView`, `Level`, `MapState`, `CGFloat`, `Kind`, `Phase`, `MatchUpload`, `Mode`, `ClipFilter`, `LegChips`, `HistoryResultFilter`, `CareerTimeBar`, `HistoryOrder`, `.player`, `Kind`, `RivalSummary`, `ProfilePhotoUpdate`, `Kind`, `Probe`, `ProfileFriendsCard`, `Hashable`, `HomeActivityCard`, `MatchScoreboard`, `MatchClock`, `GameConfig`?**
  _High betweenness centrality (0.532) - this node is a cross-community bridge._
- **Are the 104 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 104 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.body`, `.isDebut`, `.duration` to the rest of the system?**
  _1283 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `CameraScoreView` be split into smaller, more focused modules?**
  _Cohesion score 0.08283730158730158 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `SIMD2` to `CameraScoreView`, `Equatable`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `LiveMatchState`, `GhostOffer`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `BotPlayingStyle`, `CareerHomeView`, `CareerState`, `Identifiable`, `BoardFrameAnalyzer`, `.find`, `CareerMoneyView`, `Foundation`, `SeatDraft`, `SetupView.swift`, `TrainingKind`, `PlayTime`, `DartShot`, `.make`, `NormPoint`, `.award`, `CareerRoute`, `CoinTossView`, `GameConfig`, `OnlineRoomView`, `CommentaryCue`, `BoardReference`, `HeadToHeadStandingView`, `LoginView`, `Double`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `XCTestCase`, `MatchCompletionLedger`, `View`, `CareerMatchResult`, `Sendable`, `CheckoutStats`, `DoubleInsight`, `HomeView.swift`, `GameMode`, `HeadToHeadPregameView`, `CareerTournamentView`, `CareerTimeTravelView`, `SettingsView.swift`, `ScoringSetup`, `CareerSkill`, `MatchView`, `ProfileDotPulse`, `.render`, `Commentator`, `.pixel`, `BoardCalibrationView`, `BoardPointModel`, `RankedLeague`, `FriendRecordView`, `Path`, `NormPoint`, `LaunchView`, `LegCeremonyView`, `.reading`, `Match`, `RankedSearchView`, `ProfileView`, `Color`, `FriendLink`, `View`, `DartTipTests`, `HomeHero`, `CareerLiveSimView`, `.chart`, `CameraSession`, `Level`, `CalibrationDemo`, `CGFloat`, `MatchUpload`, `Hashable`, `BotStatistics`?**
  _High betweenness centrality (0.132) - this node is a cross-community bridge._
- **Are the 24 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 24 INFERRED edges - model-reasoned connections that need verification._
- **Should `Equatable` be split into smaller, more focused modules?**
  _Cohesion score 0.05704365079365079 - nodes in this community are weakly interconnected._