# Graph Report - Dartiqo  (2026-12-07)

## Corpus Check
- 233 files · ~350,700 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 16 file(s) not represented in the graph (top: .plist 6, .mlmodel 2, .bin 2)

## Summary
- 6979 nodes · 21229 edges · 244 communities (211 shown, 33 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 2035 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `1cc27930`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- CameraScoreView
- TrainingGoal
- AppStore
- Dart
- SegmentRoseChart
- Aim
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
- RankedBadge
- BotPlayingStyle
- CareerCreateView
- FriendRecordView
- VisitLog
- Equatable
- CareerStore
- MatchDetailView
- Decodable
- HeadToHeadStandingView
- TrainingDefinition
- CareerMoneyView
- Foundation
- Int
- CareerMatchResult
- SetupView.swift
- CareerStore
- dataset.py
- TrainingHomeView
- TrainingKind
- RivalRow
- ContributionGrid
- Match
- .make
- BoardGeometry
- .award
- CareerRoute
- RankedHomeView
- VoiceScoreListener
- OnlineMatchLink
- Visit
- Sendable
- Checkout
- NormPoint
- MatchCompletionLedger
- BoardPointModel
- HistoryView
- HeadToHeadPregameView
- ClassicTrainingSetupView
- TrainingSetupView
- LoginView
- Double
- DartPhotoSheet
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- XCTestCase
- CareerSkill
- View
- CareerTravelStage
- TrainingCenterView
- TapOrHoldControl
- .data
- TouchDartboard
- SetupDraft
- TrainingCenterView
- CelebrationFillGIF
- CheckoutStats
- CareerTimeTravelView
- Level
- CommentaryTakeRecorder
- train.py
- DartiqoAccount
- .format
- FriendDirectory
- Color
- GhostKind
- ButtonStyle
- CareerTournamentView
- OnlineRoomView
- AppStore.swift
- BullOffView
- evaluate.py
- .body
- SIMD2
- SettingsView.swift
- CodingKeys
- ScoringSetup
- CGFloat
- PlayTime
- MatchLiveActivity
- IslandPullRefresh
- HomeView.swift
- ProfileDotPulse
- MatchLiveActivityWidget.swift
- TrainingCatalog
- MatchSettingsSheet
- DateRangeSheet
- .commitTraining
- CommentaryRecordView
- CommentaryLibrary
- ScoreEntryError
- AvatarPicker
- VisionNetwork
- Int
- NormPoint
- CodePasteControl
- CareerPlayerDetail
- TrainingCoach
- LiveMatchState
- MakersNoteView.swift
- CommentaryCue
- QuickPlaySheet
- RecentGamesCard
- DartTipModel
- Foundation
- InactivityLockTests
- BoardLens
- CareerAPI
- BotLevel
- OnlineMatch
- FriendEditView
- DartShot
- CoinTossView
- NormPoint
- ScoreEntryField
- RivalKey
- LaunchView
- LegCeremonyView
- RankedResultView
- Coordinator
- CareerRankingPage
- .reading
- DartTipTests
- PlayTimeActivityCalendar
- ProfileView.swift
- .currentThrowStrip
- .caption
- MatchLiveActivityViews.swift
- SwiftUI
- PlayTimeLabel
- StreakSheet
- CareerCalendarView
- Profile
- GameMode
- TrainingInfoSheet
- LogoutConfirmation
- Probe
- View
- GameOutcome
- ViewModifier
- Opening
- BoardReference
- SmoothExpand
- .player
- TouchDownControl
- StatsPeriod
- MatchView
- ContentState
- FriendFindView
- MatchTabAccessory
- VoiceScoreParser
- SeatDraft
- .data
- ProfileSummary
- HistoryModeFilter
- CodingKeys
- PairDataset
- Kind
- StarterPick
- CareerLiveSimView
- DecidingLegStarterView
- FriendPickerSheet
- BotPortrait
- Bool
- MatchScoreBanner
- pairs.py
- HistoryResultFilter
- VoiceScoreMode
- ProfileSummary
- .render
- Path
- MapState
- .chart
- ShakeView
- BiometryKind
- AverageScope
- ViewModifier
- Phase
- CareerProfileView
- BoardGeometry
- 06375DA6-345E-4E62-BECE-00D6F3E882D0
- 24D27433-6880-4F90-B04D-C76F95A926C8
- Kind
- BoardDataset
- ProfileFriendsCard
- TrainingLength
- .tasks
- TrainingFeedback
- MatchClock
- CommentaryCueTests
- .board
- .image
- ClipFilter
- .parse
- OnlineRules
- OnlineHistoryRecord
- MatchLiveActivityWidget
- DartVision
- .isBust
- README.md
- HomeActivityCard
- DuelRow
- TapOrHoldOverlay
- .recommend
- SkillRadar
- PlayerStatsSheetController
- CodingKeys
- MatchScoreboard
- Mode
- BotStatistics
- Setting
- MatchDetailPage
- .likelyFixes
- PopGestureLock
- BoardInteractionModifier
- SkillChart
- board.py
- HistoryOrder
- TrainingPhase
- TrainingReplay.swift
- Kind
- .fromDarts
- Phase

## God Nodes (most connected - your core abstractions)
1. `Dart` - 348 edges
2. `AppStore` - 302 edges
3. `MatchView` - 244 edges
4. `SetupView` - 165 edges
5. `Theme` - 95 edges
6. `OutRule` - 80 edges
7. `GameConfig` - 79 edges
8. `StoredData` - 79 edges
9. `TrainingPlayView` - 72 edges
10. `SetupDraft` - 72 edges

## Surprising Connections (you probably didn't know these)
- `Opravy z aplikace` --references--> `TipSamples`  [INFERRED]
  Tools/DartVision/README.md → Dartiqo/Core/Board/DartShot.swift
- `Postup` --references--> `DartTipTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/DartTipTests.swift
- `Postup` --references--> `BoardPointTests`  [INFERRED]
  Tools/DartVision/README.md → DartiqoTests/BoardPointTests.swift
- `.body` --calls--> `Path`  [INFERRED]
  Dartiqo/Design/IslandRefresh.swift → Dartiqo/Data/Online/CareerModels.swift
- `.body` --calls--> `Path`  [INFERRED]
  Dartiqo/Design/Theme.swift → Dartiqo/Data/Online/CareerModels.swift

## Import Cycles
- None detected.

## Communities (244 total, 33 thin omitted)

### Community 0 - "CameraScoreView"
Cohesion: 0.08
Nodes (31): BoardCalibration, .cameraSpace, .isCalibrated, .isCameraMapped, BoardFitCanvas, CameraHit, .needsCheck, CameraHitChips (+23 more)

### Community 1 - "TrainingGoal"
Cohesion: 0.20
Nodes (10): TrainingGoal, average, checkouts, complete, consistency, doubles, .id, scoring (+2 more)

### Community 2 - "AppStore"
Cohesion: 0.05
Nodes (31): AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .commentator, .currentTrainingPlan, .favoriteTrainingIDs (+23 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (14): Match, .currentDarts, .liveProjection, MatchOptions, .activeCricketNumbers, Dart, .id, .isValid (+6 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.15
Nodes (15): RGB, .color, SegmentRoseChart, .accessibilitySummary, .body, .bullBadge, .card, .heatPeak (+7 more)

### Community 5 - "Aim"
Cohesion: 0.08
Nodes (27): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+19 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (52): GameMode, .tileColors, OnlineSetupMode, PressScale, SetupStep, game, opening, rules (+44 more)

### Community 7 - "CameraSession"
Cohesion: 0.05
Nodes (18): VisionMode, calibrate, score, .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer (+10 more)

### Community 9 - "GhostOffer"
Cohesion: 0.09
Nodes (18): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+10 more)

### Community 10 - "OnlineSession"
Cohesion: 0.05
Nodes (26): OnlineInvite, .summary, OnlineLobby, OnlineHomeView, .body, .completionCard, .hall, .hallMenu (+18 more)

### Community 11 - "TrainingRun"
Cohesion: 0.26
Nodes (5): TrainingAssignment, TrainingProjection, TrainingRun, LeaveResult, .checkoutRemaining

### Community 12 - "OutRule"
Cohesion: 0.22
Nodes (9): BotCheckoutEngine, BotProfile, OutRule, .detail, double, .id, master, .shortTitle (+1 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (40): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .body (+32 more)

### Community 14 - "DartWatch"
Cohesion: 0.09
Nodes (16): Sampler, DartBlobs, Scan, Tip, DartWatch, Absorb, dart, fresh (+8 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.05
Nodes (44): AchievementUnlock, AimTally, .id, .rate, TrainingAction, dart, ready, TrainingPlan (+36 more)

### Community 16 - "RankedBadge"
Cohesion: 0.21
Nodes (7): RankedBadge, .body, RankedLeagueStyle, .gradient, RankedPointsBar, .body, .pointsCard

### Community 17 - "BotPlayingStyle"
Cohesion: 0.05
Nodes (20): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+12 more)

### Community 18 - "CareerCreateView"
Cohesion: 0.06
Nodes (25): ListResponse, CareerSummary, CareerAvatar, .body, .hue, .initials, CareerCreateView, .body (+17 more)

### Community 19 - "FriendRecordView"
Cohesion: 0.12
Nodes (13): FriendBanner, .body, FriendCardModifier, .radius, .notices, FriendPersonRow, .body, FriendRecordView (+5 more)

### Community 20 - "VisitLog"
Cohesion: 0.07
Nodes (33): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, Kind (+25 more)

### Community 21 - "Equatable"
Cohesion: 0.06
Nodes (55): SegmentPick, list, rare, weak, AccountXP, FriendRecord, Career, .winRate (+47 more)

### Community 22 - "CareerStore"
Cohesion: 0.05
Nodes (54): CareerDateSheet, .body, CareerDecisionCard, .body, .title, CareerDefendingLabel, .body, CareerHeroPanel (+46 more)

### Community 23 - "MatchDetailView"
Cohesion: 0.15
Nodes (10): czech(), MatchDetailView, .body, .legList, .legs, .overview, .playerIndex, .playerStrip (+2 more)

### Community 24 - "Decodable"
Cohesion: 0.11
Nodes (43): AbilityPreview, AchievementsResponse, AutoplayResponse, Result, Empty, ForecastResponse, StateResponse, CareerAutoplay (+35 more)

### Community 25 - "HeadToHeadStandingView"
Cohesion: 0.07
Nodes (27): HeadToHeadStandingView, .body, .cardFill, .debutMark, .debutNote, .header, .headerStroke, .isAhead (+19 more)

### Community 26 - "TrainingDefinition"
Cohesion: 0.12
Nodes (6): TrainingEngine, TrainingConfig, .definition, .projection, DoubleTrainingTests, TrainingEngineTests

### Community 27 - "CareerMoneyView"
Cohesion: 0.07
Nodes (31): CareerText, CareerFinance, PrizeMoney, LenientDictionary, CareerMoneyView, .body, Flow, .id (+23 more)

### Community 28 - "Foundation"
Cohesion: 0.11
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "Int"
Cohesion: 0.23
Nodes (6): Match, .summary, .playConfig, .rulesSummary, .scorePadNumbers, .config

### Community 30 - "CareerMatchResult"
Cohesion: 0.07
Nodes (22): MatchResponse, CareerMatch, .finished, .isUserTurn, CareerMatchView, .body, CareerMatchResult, .background (+14 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.07
Nodes (41): HomeRowPressStyle, .modeBar, AddPlayerTile, .body, AddTilePressStyle, BullPins, .animatableData, Pin (+33 more)

### Community 32 - "CareerStore"
Cohesion: 0.04
Nodes (65): ArticleResponse, NewsResponse, CareerNewsArticle, .summary, CareerNewsItem, CareerPlayersPage, ArenaScene, .body (+57 more)

### Community 33 - "dataset.py"
Cohesion: 0.11
Nodes (17): background(), board_from_image(), dart_mask(), directional_blur(), disc(), photometric(), photometric_pair(), recolour() (+9 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.11
Nodes (18): TrainingHomeView, .body, .canAdvance, .games, .gameStep, .hasRulesStep, .headline, .isLastStep (+10 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "RivalRow"
Cohesion: 0.09
Nodes (27): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .rivals (+19 more)

### Community 37 - "ContributionGrid"
Cohesion: 0.12
Nodes (20): MatchPoint, PlayTime, .activeDays, .busiestDay, Components, ContributionCell, .id, ContributionGrid (+12 more)

### Community 38 - "Match"
Cohesion: 0.08
Nodes (8): BoardDetailSelection, .id, MatchColors, BoardStats, .total, .matchCovers, PanelChip, .progressSheet

### Community 39 - ".make"
Cohesion: 0.19
Nodes (6): PlayerLevel, .growthLabel, TrainingAchievements, .level, .levelProgress, PlayerLevelTests

### Community 40 - "BoardGeometry"
Cohesion: 0.07
Nodes (20): CoreImage, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardDetection, .score (+12 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "CareerRoute"
Cohesion: 0.07
Nodes (24): CareerNextMatchCard, .body, .format, .header, .versus, .when, CareerText, CareerUpNextCard (+16 more)

### Community 43 - "RankedHomeView"
Cohesion: 0.05
Nodes (45): LobbyPanel, OnlineCapsuleButton, .body, OnlineHeader, .body, OnlineNotice, .body, OnlinePill (+37 more)

### Community 44 - "VoiceScoreListener"
Cohesion: 0.10
Nodes (3): RecorderFinishProxy, VoiceScoreListener, .isListening

### Community 45 - "OnlineMatchLink"
Cohesion: 0.12
Nodes (8): .activeMatch, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID, RemoteUpdate, .yourTurn

### Community 46 - "Visit"
Cohesion: 0.06
Nodes (33): .inputDescription, GameConfig, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs (+25 more)

### Community 47 - "Sendable"
Cohesion: 0.12
Nodes (9): TipSamples, .count, Found, Kind, added, corrected, Point, Record (+1 more)

### Community 48 - "Checkout"
Cohesion: 0.10
Nodes (11): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+3 more)

### Community 49 - "NormPoint"
Cohesion: 0.11
Nodes (12): BoardAnchors, .outers, .anchors, .draft, .quality, BoardRings, CalibrationQuality, LinearSolve (+4 more)

### Community 50 - "MatchCompletionLedger"
Cohesion: 0.13
Nodes (12): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+4 more)

### Community 51 - "BoardPointModel"
Cohesion: 0.12
Nodes (4): BoardPointModel, Found, .isAvailable, BoardPointTests

### Community 52 - "HistoryView"
Cohesion: 0.09
Nodes (19): czechCount(), HistoryMonth, HistoryPressStyle, HistoryView, .archiveEmpty, .deleteAlertMessage, .deleteAlertTitle, .deleteConfirmTitle (+11 more)

### Community 53 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 54 - "ClassicTrainingSetupView"
Cohesion: 0.20
Nodes (12): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, TrainingSettingCard, .body, TrainingSetupHeader (+4 more)

### Community 55 - "TrainingSetupView"
Cohesion: 0.33
Nodes (4): TrainingSetupView, .cricketDefaults, .ghost, .options

### Community 56 - "LoginView"
Cohesion: 0.08
Nodes (22): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+14 more)

### Community 57 - "Double"
Cohesion: 0.06
Nodes (20): .tiltRatio, CalibrationPoints, Double, Homography, PlaneFit, BoardRefiner, Crossing, Result (+12 more)

### Community 58 - "DartPhotoSheet"
Cohesion: 0.11
Nodes (12): DartFixChips, .body, DartPhotoPicker, .body, .pinch, DartPhotoSheet, .manualBoard, .offersMiss (+4 more)

### Community 59 - "HeadToHead"
Cohesion: 0.09
Nodes (23): H2HFormPoint, H2HOutcome, draw, .id, loss, .short, .title, win (+15 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.11
Nodes (16): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+8 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.11
Nodes (16): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+8 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.13
Nodes (13): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+5 more)

### Community 64 - "CareerSkill"
Cohesion: 0.13
Nodes (24): CareerMatchSample, .checkoutPct, CareerSkill, .id, CareerSkillDetailSheet, .body, .current, CareerSkillPage (+16 more)

### Community 65 - "View"
Cohesion: 0.15
Nodes (18): CompareRow, .id, .leader, .split, CompareTable, .body, DuelCard, .body (+10 more)

### Community 66 - "CareerTravelStage"
Cohesion: 0.12
Nodes (15): AnyTransition, .tearOff, CalendarSheet, .body, .calendar, CareerTravelStage, .body, .pad (+7 more)

### Community 67 - "TrainingCenterView"
Cohesion: 0.08
Nodes (18): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+10 more)

### Community 70 - "TouchDartboard"
Cohesion: 0.20
Nodes (4): BoardFace, TouchDartboard, .body, .body

### Community 71 - "SetupDraft"
Cohesion: 0.10
Nodes (21): SetupDraft, .includesMe, Avatar, .body, .header, .hero, .body, .canAddSeat (+13 more)

### Community 72 - "TrainingCenterView"
Cohesion: 0.14
Nodes (13): TrainingLaunch, .id, TrainingSuggestion, .id, TrainingSuggestions, TrainingSetupDestination, .body, TrainingCenterView (+5 more)

### Community 73 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body

### Community 74 - "CheckoutStats"
Cohesion: 0.08
Nodes (21): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+13 more)

### Community 75 - "CareerTimeTravelView"
Cohesion: 0.13
Nodes (7): CareerTimeTravelView, .body, .days, .header, .legend, Marker, .status

### Community 76 - "Level"
Cohesion: 0.25
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 78 - "train.py"
Cohesion: 0.10
Nodes (9): main(), Block, conv(), decode(), Deployed, DeployedPair, focal_loss(), PointNet (+1 more)

### Community 79 - "DartiqoAccount"
Cohesion: 0.08
Nodes (11): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, AccountUser (+3 more)

### Community 80 - ".format"
Cohesion: 0.12
Nodes (20): historyDay(), .infoCard, .standingsCard, .detail, trainingCategory(), trainingDuration(), TrainingHero, .body (+12 more)

### Community 81 - "FriendDirectory"
Cohesion: 0.08
Nodes (26): FriendBook, FriendLink, FriendActionButton, .body, FriendCopy, FriendDirectory, .ready, FriendInboxView (+18 more)

### Community 82 - "Color"
Cohesion: 0.10
Nodes (25): BarItem, .id, BarList, .body, DartChip, .body, .tint, HistoryHeroStyle (+17 more)

### Community 83 - "GhostKind"
Cohesion: 0.05
Nodes (38): GhostCategory, day, form, .id, match, record, smart, .title (+30 more)

### Community 84 - "ButtonStyle"
Cohesion: 0.12
Nodes (8): AnyPrimitiveButtonStyle, TrainingCategory, .tileColors, TrainingDaily, TrainingGameTile, .body, TrainingRowPressStyle, TrainingTilePressStyle

### Community 85 - "CareerTournamentView"
Cohesion: 0.06
Nodes (44): Equipment, .id, Sponsor, CareerHistory, Result, .id, Rival, .id (+36 more)

### Community 86 - "OnlineRoomView"
Cohesion: 0.11
Nodes (9): .you, OnlinePlayer, OnlineCompletion, OnlineRoomView, .leaveAction, .leaveTitle, .lobbyChrome, .match (+1 more)

### Community 87 - "AppStore.swift"
Cohesion: 0.06
Nodes (27): EnvironmentValues, MainTabView, .body, RootView, .body, .content, .contentReady, .guestBound (+19 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "evaluate.py"
Cohesion: 0.13
Nodes (13): score(), boards(), main(), outcomes(), pair_line(), pair_outcomes(), phantom(), evaluate_board() (+5 more)

### Community 90 - ".body"
Cohesion: 0.13
Nodes (15): AnimatedLogo, .body, HomeHeroBackground, .body, HomePressStyle, HomeView, .actionGrid, .averageText (+7 more)

### Community 91 - "SIMD2"
Cohesion: 0.17
Nodes (4): BoardGrid, DartAxis, Pose, CameraFeed

### Community 92 - "SettingsView.swift"
Cohesion: 0.05
Nodes (60): Commentator, custom, .id, system, .title, AccountView, .body, CalibrationPage (+52 more)

### Community 93 - "CodingKeys"
Cohesion: 0.04
Nodes (46): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+38 more)

### Community 95 - "CGFloat"
Cohesion: 0.06
Nodes (39): Array, BracketCard, .body, BracketConnectors, .animatableData, BracketMetrics, .unit, BracketPlacement (+31 more)

### Community 96 - "PlayTime"
Cohesion: 0.16
Nodes (13): Charts, BlockLabelStyle, .playTime, PlayTimeCard, .body, PlayTimeDetailView, .body, .kindBreakdown (+5 more)

### Community 98 - "IslandPullRefresh"
Cohesion: 0.15
Nodes (12): IslandBlob, .animatableData, .body, IslandPull, IslandPullRefresh, .ballCenter, .body, .drop (+4 more)

### Community 99 - "HomeView.swift"
Cohesion: 0.14
Nodes (17): CountingNumber, .animatableData, .body, FeaturePreview, .body, HomeDots, .body, HomeHero (+9 more)

### Community 100 - "ProfileDotPulse"
Cohesion: 0.17
Nodes (6): ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile, ProfileLink

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "TrainingCatalog"
Cohesion: 0.11
Nodes (15): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingDefinition, TrainingOptions (+7 more)

### Community 103 - "MatchSettingsSheet"
Cohesion: 0.11
Nodes (17): MatchSettingsSheet, .averageSection, .body, .extraNumbersSection, .scope, .settingsSheet, CommentaryCopy, CommentaryStudioLink (+9 more)

### Community 104 - "DateRangeSheet"
Cohesion: 0.16
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - ".commitTraining"
Cohesion: 0.15
Nodes (10): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak (+2 more)

### Community 106 - "CommentaryRecordView"
Cohesion: 0.07
Nodes (26): samples, .body, CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micButton (+18 more)

### Community 108 - "ScoreEntryError"
Cohesion: 0.11
Nodes (18): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+10 more)

### Community 109 - "AvatarPicker"
Cohesion: 0.14
Nodes (14): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+6 more)

### Community 110 - "VisionNetwork"
Cohesion: 0.22
Nodes (3): VisionNetwork, .isAvailable, Output

### Community 111 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 112 - "NormPoint"
Cohesion: 0.07
Nodes (15): BoardMapper, .isReady, BoardLabels, BoardVision, VisionFrame, .bufferAspect, .cropsSides, .previewAspect (+7 more)

### Community 113 - "CodePasteControl"
Cohesion: 0.22
Nodes (3): CodePasteControl, PasteTarget, .joinBar

### Community 114 - "CareerPlayerDetail"
Cohesion: 0.17
Nodes (11): CareerPlayerDetail, Attributes, Real, CareerStats, HeadToHead, PhotoCredit, Ranking, CareerMetric (+3 more)

### Community 115 - "TrainingCoach"
Cohesion: 0.20
Nodes (3): TrainingCoach, TrainingPlans, TrainingRNG

### Community 116 - "LiveMatchState"
Cohesion: 0.07
Nodes (18): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, Array, MatchUpload, Bot (+10 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "CommentaryCue"
Cohesion: 0.08
Nodes (24): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+16 more)

### Community 119 - "QuickPlaySheet"
Cohesion: 0.31
Nodes (4): QuickPlayOption, QuickPlaySheet, .body, .options

### Community 120 - "RecentGamesCard"
Cohesion: 0.10
Nodes (19): HistoryDeleteTarget, .id, match, training, .detailHero, MatchScoreline, .body, .order (+11 more)

### Community 121 - "DartTipModel"
Cohesion: 0.13
Nodes (7): DartTipModel, .isAvailable, ModelFixtures, Anchor, .bundle, Sample, Point

### Community 122 - "Foundation"
Cohesion: 0.09
Nodes (9): CoreGraphics, CoreVideo, Dartiqo, CareerDefendingDecodeTests, DartiqoTests, ImageIO, simd, Testing (+1 more)

### Community 123 - "InactivityLockTests"
Cohesion: 0.16
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 124 - "BoardLens"
Cohesion: 0.20
Nodes (9): BoardLens, fields, .id, impacts, .symbol, .title, BoardLensPicker, .body (+1 more)

### Community 125 - "CareerAPI"
Cohesion: 0.07
Nodes (15): CareerAPI, Failure, CareerAPIError, .errorDescription, CareerDraft, .isValid, .payload, .body (+7 more)

### Community 126 - "BotLevel"
Cohesion: 0.14
Nodes (13): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+5 more)

### Community 127 - "OnlineMatch"
Cohesion: 0.06
Nodes (25): APIError, badServer, .errorDescription, network, server, unauthorized, DartiqoAPI, ProfilePhotoUpdate (+17 more)

### Community 128 - "FriendEditView"
Cohesion: 0.10
Nodes (16): .toolbar, .actions, FriendCreateView, .body, .canSave, Field, email, name (+8 more)

### Community 129 - "DartShot"
Cohesion: 0.18
Nodes (6): DartShot, DartFusion, Source, model, shape, .body

### Community 130 - "CoinTossView"
Cohesion: 0.11
Nodes (20): .currentPlayer, Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront() (+12 more)

### Community 131 - "NormPoint"
Cohesion: 0.05
Nodes (33): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+25 more)

### Community 132 - "ScoreEntryField"
Cohesion: 0.38
Nodes (5): ClosedRange, ScoreEntryField, .body, .invalid, .range

### Community 133 - "RivalKey"
Cohesion: 0.20
Nodes (3): RivalKey, .id, HeadToHeadTests

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "LegCeremonyView"
Cohesion: 0.06
Nodes (32): CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body (+24 more)

### Community 136 - "RankedResultView"
Cohesion: 0.17
Nodes (9): RankedBurst, .body, RankedResultView, .backdrop, .body, .detail, .eyebrow, .headline (+1 more)

### Community 137 - "Coordinator"
Cohesion: 0.14
Nodes (8): Contacts, ContactsUI, ContactPicker, Coordinator, Draft, fetchedAvatar(), ImportedContact, PhotosUI

### Community 138 - "CareerRankingPage"
Cohesion: 0.26
Nodes (8): CareerRankingPage, Rule, Standing, CareerMovement, .body, CareerRankingRow, CareerRankingsView, .body

### Community 139 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 140 - "DartTipTests"
Cohesion: 0.12
Nodes (7): Pick, .sure, TipCandidate, both, first, DartTipTests, .handAtTheBoard

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.23
Nodes (7): HeatmapView, .body, PlayTimeActivityCalendar, .body, .monthBars, MonthGroup, .visibleHint

### Community 142 - "ProfileView.swift"
Cohesion: 0.16
Nodes (11): ProfileHero, .memberSince, ProfileHeroBackground, .body, .glow, ProfileInfoRow, .body, ProfileRowLabel (+3 more)

### Community 144 - ".caption"
Cohesion: 0.10
Nodes (18): .expanded, AppFont, .score, .header, .header, .missing, .card, .header (+10 more)

### Community 145 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 146 - "SwiftUI"
Cohesion: 0.07
Nodes (19): ActivityKit, AVFoundation, Combine, CoreML, BotThrowModel, Notification.Name, StudioGroup, .body (+11 more)

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "StreakSheet"
Cohesion: 0.18
Nodes (12): .dateText, .streakToolbarButton, StreakDay, .id, StreakSheet, .body, .days, .hero (+4 more)

### Community 149 - "CareerCalendarView"
Cohesion: 0.07
Nodes (28): CalendarResponse, .defenses, CareerCalendarItem, .defenses, .isMine, .month, CareerDefending, CareerDefense (+20 more)

### Community 151 - "GameMode"
Cohesion: 0.17
Nodes (10): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+2 more)

### Community 152 - "TrainingInfoSheet"
Cohesion: 0.17
Nodes (14): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingInfoSheet (+6 more)

### Community 154 - "Probe"
Cohesion: 0.09
Nodes (6): ServerConfig, LocalServerDiscovery, Probe, .parts, CareerDateBadge, .body

### Community 155 - "View"
Cohesion: 0.09
Nodes (4): .matchCanvas, ScoringDartboard, .body, VisitHoldSummaryCard

### Community 156 - "GameOutcome"
Cohesion: 0.10
Nodes (20): .score, GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill (+12 more)

### Community 157 - "ViewModifier"
Cohesion: 0.13
Nodes (11): DartboardArt, .body, EmptyCard, .body, Eyebrow, .body, StatTile, .body (+3 more)

### Community 158 - "Opening"
Cohesion: 0.14
Nodes (11): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+3 more)

### Community 160 - "SmoothExpand"
Cohesion: 0.13
Nodes (7): Shake, .animatableData, ShakeEffect, .animatableData, SmoothExpand, .body, SmoothExpandHeightKey

### Community 161 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 162 - "TouchDownControl"
Cohesion: 0.16
Nodes (4): .label, .body, TouchDownCatcher, TouchDownControl

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "MatchView"
Cohesion: 0.04
Nodes (33): Transaction, .id, MatchView, .appIsActive, .body, .botIsThrowing, .botTaskKey, .ceremonyChromeGap (+25 more)

### Community 165 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 166 - "FriendFindView"
Cohesion: 0.24
Nodes (6): DirectoryPerson, .fullName, FriendFindView, .body, .localHits, .ready

### Community 167 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 169 - "SeatDraft"
Cohesion: 0.12
Nodes (8): BotChoice, .isCustom, Gaussian, ResolvedBot, .isCustom, GamePreset, SeatDraft, .ghostSeat

### Community 171 - "ProfileSummary"
Cohesion: 0.40
Nodes (4): ProfileHeadToHeadCard, .body, .total, RivalSummary

### Community 172 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 173 - "CodingKeys"
Cohesion: 0.20
Nodes (10): CodingKeys, doubleIn, format, handicaps, legsToWin, mode, options, outRule (+2 more)

### Community 174 - "PairDataset"
Cohesion: 0.11
Nodes (8): apply(), dart_style(), PairDataset, pose(), read_image(), DetailedPairs, pairs(), random_pose()

### Community 175 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 176 - "StarterPick"
Cohesion: 0.18
Nodes (9): .coinPlayers, StarterPick, StarterPickerView, .backdrop, .body, .chosen, .confirm, .header (+1 more)

### Community 177 - "CareerLiveSimView"
Cohesion: 0.13
Nodes (12): CareerLiveSimView, .api, .content, .footer, .logSheet, LogVisit, .logVisits, .progressDivider (+4 more)

### Community 178 - "DecidingLegStarterView"
Cohesion: 0.07
Nodes (23): Theme, .newCareerCard, CareerRowPressStyle, CareerTilePressStyle, DecidingLegStarterView, .body, Choice, bull (+15 more)

### Community 179 - "FriendPickerSheet"
Cohesion: 0.35
Nodes (5): .asPicked, FriendPickerSheet, .body, .full, PickedFriend

### Community 180 - "BotPortrait"
Cohesion: 0.13
Nodes (7): .levelScrubber, .readingSummary, BotPortrait, .body, .corner, .info, TrailingIconLabelStyle

### Community 181 - "Bool"
Cohesion: 0.24
Nodes (5): .body, .stage, LiveBanner, LivePop, .color

### Community 182 - "MatchScoreBanner"
Cohesion: 0.29
Nodes (5): HistoryTabs, .body, MatchScoreBanner, .body, .tint

### Community 183 - "pairs.py"
Cohesion: 0.19
Nodes (7): os, main(), SafeUnpickler, extends(), group_key(), main(), same()

### Community 184 - "HistoryResultFilter"
Cohesion: 0.13
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 185 - "VoiceScoreMode"
Cohesion: 0.17
Nodes (9): VoiceScoreCommand, bust, darts, total, VoiceScoreMode, darts, .id, .title (+1 more)

### Community 186 - "ProfileSummary"
Cohesion: 0.14
Nodes (18): AvatarPressStyle, Milestone, .id, MilestonesView, .body, ProfileCardButtonStyle, ProfileChrome, ProfileGroup (+10 more)

### Community 187 - ".render"
Cohesion: 0.31
Nodes (3): BoardImage, FrameWarp, Planes

### Community 188 - "Path"
Cohesion: 0.41
Nodes (4): Path, .body, RankedBadgeShape, .body

### Community 189 - "MapState"
Cohesion: 0.25
Nodes (8): MapState, .color, lost, off, rough, .spoken, starting, tracked

### Community 190 - ".chart"
Cohesion: 0.43
Nodes (5): TrainingChartsView, .body, .points, TrainingDayPoint, .id

### Community 191 - "ShakeView"
Cohesion: 0.25
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 192 - "BiometryKind"
Cohesion: 0.25
Nodes (8): BiometryKind, .current, deviceCode, faceID, opticID, .symbol, touchID, .unlockTitle

### Community 193 - "AverageScope"
Cohesion: 0.06
Nodes (33): AverageScope, .detail, hidden, .id, leg, match, perLeg, .symbol (+25 more)

### Community 194 - "ViewModifier"
Cohesion: 0.18
Nodes (6): HistoryCardStyle, HistoryGroupRowStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 195 - "Phase"
Cohesion: 0.29
Nodes (7): Phase, askingPermission, idle, listening, preparing, recognizing, unavailable

### Community 196 - "CareerProfileView"
Cohesion: 0.29
Nodes (3): CareerProfileView, .body, .panelDivider

### Community 197 - "BoardGeometry"
Cohesion: 0.28
Nodes (4): BoardGeometry, triples, singles, .spread

### Community 198 - "06375DA6-345E-4E62-BECE-00D6F3E882D0"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 199 - "24D27433-6880-4F90-B04D-C76F95A926C8"
Cohesion: 0.14
Nodes (13): author, description, name, path, author, description, name, path (+5 more)

### Community 200 - "Kind"
Cohesion: 0.29
Nodes (7): Kind, consistency, deciding, finishing, mental, pressure, scoring

### Community 201 - "BoardDataset"
Cohesion: 0.14
Nodes (5): BoardDataset, load_rows(), targets(), TipDataset, to_tensor()

### Community 202 - "ProfileFriendsCard"
Cohesion: 0.39
Nodes (4): .yearMonthTotals, ProfileFriendsCard, .body, .empty

### Community 203 - "TrainingLength"
Cohesion: 0.22
Nodes (6): TrainingLength, .id, long, medium, short, .title

### Community 204 - ".tasks"
Cohesion: 0.25
Nodes (10): DailyChallengeSheet, .body, HomeCell, .body, HomeRankedCell, .body, .dailyToolbarButton, .moreGroup (+2 more)

### Community 205 - "TrainingFeedback"
Cohesion: 0.22
Nodes (9): TrainingFeedback, advance, bust, checkout, halved, hit, life, miss (+1 more)

### Community 210 - ".image"
Cohesion: 0.22
Nodes (11): .body, ProfileBadge, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body (+3 more)

### Community 211 - "ClipFilter"
Cohesion: 0.29
Nodes (7): ClipFilter, all, .id, missing, ready, .symbol, .title

### Community 213 - "OnlineRules"
Cohesion: 0.06
Nodes (24): ClockStyle, any, .id, .title, Dart, OnlineBoard, .thrownDarts, .rules (+16 more)

### Community 214 - "OnlineHistoryRecord"
Cohesion: 0.21
Nodes (4): Response, OnlineHistoryRecord, Person, Turn

### Community 215 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 216 - "DartVision"
Cohesion: 0.29
Nodes (6): DartVision, Data, Naměřeno (3. 12. 2026, testovací část), Opravy z aplikace, Postup, Proč dvojice snímků

### Community 220 - "DuelRow"
Cohesion: 0.33
Nodes (4): DuelRow, .id, .leader, .split

### Community 223 - "SkillRadar"
Cohesion: 0.48
Nodes (3): .skills, SkillRadar, .body

### Community 224 - "PlayerStatsSheetController"
Cohesion: 0.22
Nodes (3): PlayerStatsSheetController, PlayerStatsSheetLock, ShareSheet

### Community 225 - "CodingKeys"
Cohesion: 0.12
Nodes (14): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds (+6 more)

### Community 226 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

### Community 227 - "Mode"
Cohesion: 0.29
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

### Community 230 - "Setting"
Cohesion: 0.25
Nodes (8): Setting, accuracy, checkoutHint, darts, descent, level, rounds, target

### Community 231 - "MatchDetailPage"
Cohesion: 0.33
Nodes (6): MatchDetailPage, board, .id, overview, stats, .title

### Community 235 - "SkillChart"
Cohesion: 0.53
Nodes (5): SkillChart, .body, .low, Point, .top

### Community 237 - "HistoryOrder"
Cohesion: 0.33
Nodes (6): HistoryOrder, .id, newest, oldest, .symbol, .title

### Community 238 - "TrainingPhase"
Cohesion: 0.67
Nodes (3): TrainingPhase, memorize, scoring

### Community 240 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

### Community 244 - "Phase"
Cohesion: 0.50
Nodes (4): Phase, dragged, held, pressing

## Knowledge Gaps
- **1246 isolated node(s):** `.isMe`, `.id`, `.id`, `.movement`, `oom` (+1241 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1734 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **33 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `CareerAPI` to `CameraScoreView`, `TrainingGoal`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `SetupView`, `GhostOffer`, `OnlineSession`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `RankedBadge`, `BotPlayingStyle`, `CareerCreateView`, `FriendRecordView`, `VisitLog`, `Equatable`, `CareerStore`, `MatchDetailView`, `Decodable`, `HeadToHeadStandingView`, `TrainingDefinition`, `CareerMoneyView`, `Int`, `CareerMatchResult`, `SetupView.swift`, `CareerStore`, `TrainingHomeView`, `TrainingKind`, `RivalRow`, `ContributionGrid`, `Match`, `.make`, `.award`, `CareerRoute`, `RankedHomeView`, `VoiceScoreListener`, `OnlineMatchLink`, `Visit`, `Sendable`, `Checkout`, `NormPoint`, `MatchCompletionLedger`, `BoardPointModel`, `HistoryView`, `HeadToHeadPregameView`, `ClassicTrainingSetupView`, `LoginView`, `DartPhotoSheet`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `CareerSkill`, `View`, `CareerTravelStage`, `TrainingCenterView`, `.data`, `TouchDartboard`, `SetupDraft`, `TrainingCenterView`, `CelebrationFillGIF`, `CheckoutStats`, `CareerTimeTravelView`, `Level`, `CommentaryTakeRecorder`, `DartiqoAccount`, `.format`, `FriendDirectory`, `Color`, `GhostKind`, `CareerTournamentView`, `OnlineRoomView`, `BullOffView`, `.body`, `SettingsView.swift`, `CodingKeys`, `CGFloat`, `PlayTime`, `MatchLiveActivity`, `HomeView.swift`, `ProfileDotPulse`, `MatchLiveActivityWidget.swift`, `TrainingCatalog`, `MatchSettingsSheet`, `DateRangeSheet`, `.commitTraining`, `CommentaryRecordView`, `CommentaryLibrary`, `ScoreEntryError`, `AvatarPicker`, `VisionNetwork`, `Int`, `CodePasteControl`, `CareerPlayerDetail`, `TrainingCoach`, `LiveMatchState`, `MakersNoteView.swift`, `CommentaryCue`, `QuickPlaySheet`, `RecentGamesCard`, `DartTipModel`, `BoardLens`, `BotLevel`, `OnlineMatch`, `CoinTossView`, `NormPoint`, `RivalKey`, `LegCeremonyView`, `RankedResultView`, `Coordinator`, `CareerRankingPage`, `PlayTimeActivityCalendar`, `ProfileView.swift`, `.currentThrowStrip`, `.caption`, `MatchLiveActivityViews.swift`, `PlayTimeLabel`, `StreakSheet`, `CareerCalendarView`, `GameMode`, `TrainingInfoSheet`, `Probe`, `View`, `GameOutcome`, `ViewModifier`, `Opening`, `.player`, `StatsPeriod`, `MatchView`, `ContentState`, `FriendFindView`, `MatchTabAccessory`, `VoiceScoreParser`, `SeatDraft`, `.data`, `ProfileSummary`, `HistoryModeFilter`, `CodingKeys`, `Kind`, `StarterPick`, `CareerLiveSimView`, `DecidingLegStarterView`, `FriendPickerSheet`, `BotPortrait`, `Bool`, `MatchScoreBanner`, `HistoryResultFilter`, `VoiceScoreMode`, `ProfileSummary`, `Path`, `MapState`, `.chart`, `BiometryKind`, `AverageScope`, `Phase`, `CareerProfileView`, `Kind`, `ProfileFriendsCard`, `TrainingLength`, `.tasks`, `TrainingFeedback`, `.commitRecording`, `MatchClock`, `CommentaryCueTests`, `.image`, `ClipFilter`, `.parse`, `OnlineRules`, `OnlineHistoryRecord`, `HomeActivityCard`, `DuelRow`, `.recommend`, `CodingKeys`, `MatchScoreboard`, `Mode`, `.init`, `MatchDetailPage`, `SkillChart`, `HistoryOrder`, `TrainingPhase`, `Kind`?**
  _High betweenness centrality (0.523) - this node is a cross-community bridge._
- **Are the 124 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 124 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.isMe`, `.id`, `.id` to the rest of the system?**
  _1246 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `CameraScoreView` be split into smaller, more focused modules?**
  _Cohesion score 0.08283730158730158 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `CameraScoreView`, `AppStore`, `Dart`, `SegmentRoseChart`, `Aim`, `CameraSession`, `GhostOffer`, `TrainingRun`, `OutRule`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `RankedBadge`, `BotPlayingStyle`, `CareerCreateView`, `Equatable`, `CareerStore`, `MatchDetailView`, `Decodable`, `HeadToHeadStandingView`, `TrainingDefinition`, `CareerMoneyView`, `Foundation`, `CareerMatchResult`, `SetupView.swift`, `TrainingKind`, `ContributionGrid`, `Match`, `.make`, `BoardGeometry`, `.award`, `CareerRoute`, `Visit`, `Sendable`, `NormPoint`, `MatchCompletionLedger`, `BoardPointModel`, `HeadToHeadPregameView`, `ClassicTrainingSetupView`, `LoginView`, `DartPhotoSheet`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `XCTestCase`, `CareerSkill`, `View`, `CareerTravelStage`, `TrainingCenterView`, `TouchDartboard`, `SetupDraft`, `CheckoutStats`, `Level`, `FriendDirectory`, `Color`, `CareerTournamentView`, `OnlineRoomView`, `SIMD2`, `SettingsView.swift`, `ScoringSetup`, `CGFloat`, `PlayTime`, `HomeView.swift`, `ProfileDotPulse`, `MatchSettingsSheet`, `NormPoint`, `CareerPlayerDetail`, `LiveMatchState`, `CommentaryCue`, `DartTipModel`, `CareerAPI`, `BotLevel`, `DartShot`, `CoinTossView`, `NormPoint`, `ScoreEntryField`, `LaunchView`, `LegCeremonyView`, `CareerRankingPage`, `.reading`, `DartTipTests`, `.caption`, `CareerCalendarView`, `View`, `BoardReference`, `MatchView`, `SeatDraft`, `CareerLiveSimView`, `ProfileSummary`, `.render`, `Path`, `.chart`, `CareerProfileView`, `BoardGeometry`, `.board`, `DuelRow`, `SkillRadar`, `BotStatistics`, `.likelyFixes`, `SkillChart`?**
  _High betweenness centrality (0.124) - this node is a cross-community bridge._
- **Are the 24 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 24 INFERRED edges - model-reasoned connections that need verification._
- **Should `AppStore` be split into smaller, more focused modules?**
  _Cohesion score 0.047148082915594094 - nodes in this community are weakly interconnected._