# Graph Report - home-screen-profile-redesign-87c5d7  (2026-12-02)

## Corpus Check
- 192 files · ~267,068 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 12 file(s) not represented in the graph (top: .plist 6, (none) 1, .entitlements 1)

## Summary
- 5722 nodes · 17291 edges · 219 communities (195 shown, 24 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1681 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `d7458935`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- AppStore
- MatchView
- String
- Dart
- SegmentRoseChart
- Equatable
- SetupView
- CareerStore
- NormPoint
- OutRule
- BoardDetector
- TrainingRun
- FriendLink
- ManualScorePad
- DartWatch
- TrainingPlayView
- Decodable
- BotPlayingStyle
- Match
- BoardCalibrationTests
- VisitLog
- Double
- CareerOverviewView.swift
- DartiqoAccount
- View
- BoardTrack
- TrainingSession
- CareerMoneyView
- Foundation
- CameraSession
- CareerMatchResult
- SetupView.swift
- .caption
- VoiceScoreListener
- TrainingHomeView
- TrainingKind
- Aim
- DartiqoAPI
- LegCeremonyView
- BoardCalibration
- Visit
- .award
- SetupDraft
- GameConfig
- HeadToHeadStandingView
- OnlineMatchLink
- CareerText
- SeatDraft
- Checkout
- MatchRewards
- CommentaryCue
- RivalRow
- HistoryView
- BotProfile
- TrainingGoal
- VoiceScoreParser
- OnlineSession
- StatsView.swift
- CaseIterable
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- PlayTime
- CareerTournamentDetail
- View
- LaunchDust
- DoubleInsight
- TapOrHoldControl
- PushRegistrar
- Match
- TrainingCenterView
- CoinTossView
- OnlineHomeView
- CheckoutStats
- Bool
- ClassicTrainingSetupView
- CommentaryTakeRecorder
- Theme
- CareerAvatar
- HeadToHeadPregameView
- GameOutcome
- SwiftUI
- DartSample
- OnlineMatch
- FriendEditView
- GhostKind
- ContributionGrid
- BullOffView
- BotChoice
- OnlineRoomView
- GhostPickerSheet
- CelebrationFillGIF
- Dartiqo
- ScoringSetup
- MatchCompletionLedger
- TrainingXPBreakdown
- MatchLiveActivity
- Coordinator
- .body
- ProfileView.swift
- MatchLiveActivityWidget.swift
- MatchTabAccessory
- RivalKey
- DateRangeSheet
- Color
- CommentaryLibrary
- MatchUpload
- AppIconPicker
- AvatarPicker
- CommentaryRecordView
- Int
- LoginView
- LoginView.swift
- CodingKeys
- AverageScope
- Commentator
- MakersNoteView.swift
- HistoryResultFilter
- MatchLiveActivityViews.swift
- HomeView.swift
- ScoreEntryError
- ProfileSummary
- InactivityLockTests
- DirectoryPerson
- Probe
- ZoomableDartboard
- CalibrationPage
- .custom
- GameMode
- TrainingDefinition
- .tapHaptic
- .adoptLocalServer
- QuickPlaySheet
- FriendRecordView
- HistoryRowPlace
- ContentState
- .reading
- .progress
- MatchCompletionTests
- LiveMatchState
- PlayTimeActivityCalendar
- CompareRow
- TrainingPlanView
- BotLevel
- JSONDocument
- OnlineHistoryRecord
- PlayTimeLabel
- PreviewSupport
- Theme.swift
- .tasks
- CommentatorOptionRow
- OptionSwitcher
- TouchDownControl
- .body
- TrainingSetupView
- PopGestureLock
- .discoverLocalServer
- HomeHero
- .progressThrowCard
- FriendPickerSheet
- ProfileBadge
- XCTestCase
- StatsPeriod
- .body
- LiveMatchSync
- StreakSheet
- Opening
- ShakeView
- .player
- CommentaryCueTests
- LogoutConfirmation
- CodingKeys
- SettingsView.swift
- HistoryModeFilter
- AnimatedLogo
- MatchSettingsSheet
- TouchDownCatcher
- OnlineJoinView
- RivalSummary
- CodingKeys
- Kind
- CodingKeys
- ProfileView
- CheckoutStatsView
- MatchLiveActivityWidget
- Level
- CodingKeys
- TrainingSessionDetailView
- PlayerStatsSheetController
- ProfileCardButtonStyle
- ProfileDotPulse
- ProfileFriendsCard
- SettingsView
- BiometryKind
- CodingKeys
- .dismiss
- BotPortrait
- Mode
- ClipFilter
- .match
- BotStatistics
- Venue
- PrimaryButton
- Status
- AvatarFace
- SettingsPressStyle
- MatchDetailPage
- VoiceListenError
- AppSection
- AvatarMorph
- Kind
- HistoryLabelStyle
- MatchScoreboard
- SocialProvider
- BlockLabelStyle
- MatchClock
- README.md

## God Nodes (most connected - your core abstractions)
1. `Dart` - 324 edges
2. `AppStore` - 295 edges
3. `MatchView` - 231 edges
4. `SetupView` - 170 edges
5. `Theme` - 85 edges
6. `OutRule` - 80 edges
7. `StoredData` - 79 edges
8. `GameConfig` - 74 edges
9. `SetupDraft` - 72 edges
10. `TrainingPlayView` - 67 edges

## Surprising Connections (you probably didn't know these)
- `DartiqoApp` --references--> `Scene`  [EXTRACTED]
  Dartiqo/App/DartiqoApp.swift → DartiqoTests/BoardCalibrationTests.swift
- `Scene` --references--> `Double`  [EXTRACTED]
  DartiqoTests/BoardCalibrationTests.swift → Dartiqo/Core/Board/BoardCalibration.swift
- `Scene` --references--> `VisionFrame`  [EXTRACTED]
  DartiqoTests/BoardCalibrationTests.swift → Dartiqo/Core/Board/BoardVision.swift
- `.header` --references--> `CheckoutStats`  [INFERRED]
  Dartiqo/Features/Stats/CheckoutStatsView.swift → Dartiqo/Core/Game/CheckoutStats.swift
- `.selectedOffer` --references--> `GhostOffer`  [INFERRED]
  Dartiqo/Features/Play/GhostPickerSheet.swift → Dartiqo/Core/Game/GhostMode.swift

## Import Cycles
- None detected.

## Communities (219 total, 24 thin omitted)

### Community 0 - "AppStore"
Cohesion: 0.05
Nodes (36): .content, AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .commentator, .currentTrainingPlan (+28 more)

### Community 1 - "MatchView"
Cohesion: 0.04
Nodes (33): Transaction, .id, CameraHit, MatchView, .appIsActive, .body, .botTaskKey, .ceremonyChromeGap (+25 more)

### Community 2 - "String"
Cohesion: 0.07
Nodes (47): CareerAPI, AbilityPreview, Failure, ListResponse, MatchResponse, StateResponse, CareerAPIError, .errorDescription (+39 more)

### Community 3 - "Dart"
Cohesion: 0.05
Nodes (14): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .score, .targets (+6 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (25): triples, singles, Path, BoardFace, BoardInteractionModifier, TouchDartboard, .body, .body (+17 more)

### Community 5 - "Equatable"
Cohesion: 0.06
Nodes (56): H2HFormPoint, ClockStyle, any, .id, .title, AchievementUnlock, AimTally, .id (+48 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (49): SetupStep, game, opening, rules, .title, SetupView, .advanceHint, .advanceSymbol (+41 more)

### Community 7 - "CareerStore"
Cohesion: 0.04
Nodes (38): Ranking, .body, CareerProfileView, .body, .cost, .equipmentSection, .rivalsSection, .trophies (+30 more)

### Community 8 - "NormPoint"
Cohesion: 0.06
Nodes (27): BoardAnchors, .outers, .anchors, .quality, BoardRings, CalibrationPoints, CalibrationQuality, LinearSolve (+19 more)

### Community 9 - "OutRule"
Cohesion: 0.08
Nodes (26): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+18 more)

### Community 10 - "BoardDetector"
Cohesion: 0.07
Nodes (20): CoreImage, CoreVideo, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, samples (+12 more)

### Community 11 - "TrainingRun"
Cohesion: 0.17
Nodes (15): idealScoringDart(), TrainingAssignment, TrainingFeedback, advance, bust, checkout, halved, hit (+7 more)

### Community 12 - "FriendLink"
Cohesion: 0.07
Nodes (32): FriendBook, FriendLink, FriendActionButton, .body, FriendBanner, .body, FriendCopy, FriendDirectory (+24 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (34): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, InstantPressButton (+26 more)

### Community 14 - "DartWatch"
Cohesion: 0.07
Nodes (11): BoardGrid, DartAxis, Pose, DartBlobs, Tip, DartWatch, .isHoldingDart, .isIdle (+3 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.06
Nodes (29): TrainingAction, dart, ready, ScoringSurface, board, camera, grid, .icon (+21 more)

### Community 16 - "Decodable"
Cohesion: 0.08
Nodes (45): AchievementsResponse, Empty, CareerAchievement, .id, CareerFinance, Equipment, .id, PrizeMoney (+37 more)

### Community 17 - "BotPlayingStyle"
Cohesion: 0.06
Nodes (20): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+12 more)

### Community 18 - "Match"
Cohesion: 0.10
Nodes (7): BoardDetailSelection, .id, MatchColors, BoardStats, .total, .matchCovers, .progressSheet

### Community 19 - "BoardCalibrationTests"
Cohesion: 0.11
Nodes (8): BoardMapper, .isReady, BoardLabels, BoardGeometry, .body, BoardCalibrationTests, Scene, .frame

### Community 20 - "VisitLog"
Cohesion: 0.07
Nodes (33): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, Kind (+25 more)

### Community 21 - "Double"
Cohesion: 0.11
Nodes (11): Double, Homography, PlaneFit, BoardRefiner, Crossing, Result, Run, .mid (+3 more)

### Community 22 - "CareerOverviewView.swift"
Cohesion: 0.07
Nodes (36): NewsResponse, CareerNewsItem, CareerDateBadge, .body, CareerDateSheet, .body, CareerMeter, .body (+28 more)

### Community 23 - "DartiqoAccount"
Cohesion: 0.07
Nodes (10): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, TokenStore (+2 more)

### Community 24 - "View"
Cohesion: 0.10
Nodes (20): BarItem, .id, BarList, .body, czech(), HeatBoard, HistorySection, HistoryStatCell (+12 more)

### Community 25 - "BoardTrack"
Cohesion: 0.07
Nodes (24): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+16 more)

### Community 26 - "TrainingSession"
Cohesion: 0.10
Nodes (10): TrainingEngine, TrainingConfig, TrainingRecommendation, .id, TrainingSession, TrainingHistoryMonth, .hitOrMiss, .seriesStats (+2 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (27): CareerMoneyView, .body, Flow, .id, Point, .id, .results, CareerTransactionRow (+19 more)

### Community 28 - "Foundation"
Cohesion: 0.07
Nodes (9): ActivityKit, BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, Gaussian, DartboardGeometry, DartThrowSimulator (+1 more)

### Community 29 - "CameraSession"
Cohesion: 0.07
Nodes (12): VisionMode, calibrate, score, .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer (+4 more)

### Community 30 - "CareerMatchResult"
Cohesion: 0.07
Nodes (21): sets, ForecastResponse, CareerForecast, CareerMatchView, .body, CareerMatchResult, .background, .body (+13 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.08
Nodes (31): ClosedRange, BullPins, .animatableData, Pin, ChoiceCard, .body, ChoicePill, .body (+23 more)

### Community 32 - ".caption"
Cohesion: 0.09
Nodes (20): .expanded, AppFont, .score, .header, .missing, .card, .body, .body (+12 more)

### Community 33 - "VoiceScoreListener"
Cohesion: 0.08
Nodes (10): RecorderFinishProxy, VoiceScoreListener, .isListening, Phase, askingPermission, idle, listening, preparing (+2 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.07
Nodes (32): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingHomeView (+24 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Aim"
Cohesion: 0.08
Nodes (25): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), resolvedLevel(), TrainingDeals, Aim, anyDouble (+17 more)

### Community 37 - "DartiqoAPI"
Cohesion: 0.08
Nodes (14): .payload, APIConnection, APIError, badServer, .errorDescription, network, server, unauthorized (+6 more)

### Community 38 - "LegCeremonyView"
Cohesion: 0.07
Nodes (31): CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body (+23 more)

### Community 39 - "BoardCalibration"
Cohesion: 0.09
Nodes (14): BoardCalibration, .cameraSpace, .draft, .isCalibrated, .isCameraMapped, .tiltRatio, BoardFitCanvas, CameraHitChips (+6 more)

### Community 40 - "Visit"
Cohesion: 0.11
Nodes (21): .inputDescription, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentPlayer, .currentState (+13 more)

### Community 41 - ".award"
Cohesion: 0.11
Nodes (10): MatchXPAward, .breakdown, MatchXPBook, MatchXPBreakdown, .explanation, .hasAward, .total, MatchXPLine (+2 more)

### Community 42 - "SetupDraft"
Cohesion: 0.14
Nodes (15): SetupDraft, .includesMe, Avatar, .header, .hero, .canContinue, .coinTossPlayers, .ghostOffer (+7 more)

### Community 43 - "GameConfig"
Cohesion: 0.07
Nodes (15): GameConfig, handicaps, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs (+7 more)

### Community 44 - "HeadToHeadStandingView"
Cohesion: 0.08
Nodes (26): HeadToHeadStandingView, .boardsCard, .body, .cardFill, .debutMark, .debutNote, .header, .headerStroke (+18 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.11
Nodes (10): .activeMatch, .botIsThrowing, .holdingBotVisit, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID (+2 more)

### Community 46 - "CareerText"
Cohesion: 0.09
Nodes (17): CalendarResponse, CareerText, CareerCalendarItem, .isMine, .month, CareerCalendarView, .body, .emptyText (+9 more)

### Community 47 - "SeatDraft"
Cohesion: 0.10
Nodes (12): ResolvedBot, .isCustom, GamePreset, Match, SeatDraft, .ghostSeat, .summary, .cricketNumbersGroup (+4 more)

### Community 48 - "Checkout"
Cohesion: 0.17
Nodes (8): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, straight

### Community 49 - "MatchRewards"
Cohesion: 0.18
Nodes (5): MatchRewards, .averageBands, .checkoutBands, MatchXPConfig, MatchXPRange

### Community 50 - "CommentaryCue"
Cohesion: 0.07
Nodes (27): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+19 more)

### Community 51 - "RivalRow"
Cohesion: 0.09
Nodes (27): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .rivals (+19 more)

### Community 52 - "HistoryView"
Cohesion: 0.09
Nodes (22): czechCount(), HistoryMonth, HistoryOrder, .id, newest, oldest, .symbol, .title (+14 more)

### Community 53 - "BotProfile"
Cohesion: 0.20
Nodes (3): BotCheckoutEngine, BotProfile, BotTargetSelector

### Community 54 - "TrainingGoal"
Cohesion: 0.12
Nodes (13): TrainingCoach, TrainingPlans, TrainingGoal, average, checkouts, complete, consistency, doubles (+5 more)

### Community 55 - "VoiceScoreParser"
Cohesion: 0.14
Nodes (6): VoiceScoreCommand, bust, darts, total, VoiceScoreParser, VoiceScoreParserTests

### Community 56 - "OnlineSession"
Cohesion: 0.12
Nodes (7): OnlineLobbySettings, .invitesSection, OnlineSession, .api, OnlineLiveMatch, .body, .body

### Community 57 - "StatsView.swift"
Cohesion: 0.08
Nodes (30): BoardLens, fields, heat, .id, impacts, .title, historyDay(), HistoryDeleteTarget (+22 more)

### Community 58 - "CaseIterable"
Cohesion: 0.06
Nodes (30): EntryStyle, darts, .id, .title, total, TrainingCategory, accuracy, adaptive (+22 more)

### Community 59 - "HeadToHead"
Cohesion: 0.09
Nodes (21): H2HOutcome, draw, .id, loss, .short, .title, win, H2HSide (+13 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.10
Nodes (18): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmBar, .confirmedChoice, .customDials (+10 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.10
Nodes (16): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+8 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.12
Nodes (14): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+6 more)

### Community 63 - "PlayTime"
Cohesion: 0.13
Nodes (22): PlayTime, .activeDays, .busiestDay, Components, .perActiveDay, .perMatch, .total, .parts (+14 more)

### Community 64 - "CareerTournamentDetail"
Cohesion: 0.13
Nodes (11): CareerTournamentDetail, Reference, StandingRow, .id, Standings, Table, Array, CareerMatchRow (+3 more)

### Community 65 - "View"
Cohesion: 0.10
Nodes (5): PanelChip, ScoringDartboard, .body, LockView, .lockMark

### Community 66 - "LaunchDust"
Cohesion: 0.09
Nodes (12): .body, LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView (+4 more)

### Community 67 - "DoubleInsight"
Cohesion: 0.09
Nodes (16): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+8 more)

### Community 68 - "TapOrHoldControl"
Cohesion: 0.11
Nodes (6): TapOrHoldControl, Phase, dragged, held, pressing, TapOrHoldOverlay

### Community 69 - "PushRegistrar"
Cohesion: 0.09
Nodes (5): Notification.Name, PushRegistrar, FirebaseCore, FirebaseMessaging, UserNotifications

### Community 70 - "Match"
Cohesion: 0.10
Nodes (7): Match, .dartLimitRounds, Match, .currentDarts, .liveProjection, ScoringRules, VisitOutcome

### Community 71 - "TrainingCenterView"
Cohesion: 0.11
Nodes (17): TrainingLaunch, .id, TrainingSuggestion, .id, TrainingSuggestions, .streakToolbarButton, .hero, .summary (+9 more)

### Community 72 - "CoinTossView"
Cohesion: 0.12
Nodes (19): Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront(), CoinTossPlayer (+11 more)

### Community 73 - "OnlineHomeView"
Cohesion: 0.11
Nodes (12): OnlineHomeView, .body, .hall, .hallMenu, .lobbyList, .mine, OnlineRoute, create (+4 more)

### Community 74 - "CheckoutStats"
Cohesion: 0.11
Nodes (17): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+9 more)

### Community 75 - "Bool"
Cohesion: 0.13
Nodes (7): VoiceScoreMode, darts, .id, .title, total, TurnSnapshot, .dartTitle

### Community 76 - "ClassicTrainingSetupView"
Cohesion: 0.12
Nodes (18): ClassicTrainingSetupView, .body, .descent, ClassicTrainingSpec, Setting, accuracy, checkoutHint, descent (+10 more)

### Community 78 - "Theme"
Cohesion: 0.08
Nodes (20): .body, Theme, DecidingLegStarterView, .body, Choice, bull, .id, matchOpener (+12 more)

### Community 79 - "CareerAvatar"
Cohesion: 0.11
Nodes (12): CareerAvatar, .body, .hue, .initials, CareerCreateView, .body, .rangeChooser, .statsSource (+4 more)

### Community 80 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 81 - "GameOutcome"
Cohesion: 0.09
Nodes (23): GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill, practice (+15 more)

### Community 82 - "SwiftUI"
Cohesion: 0.13
Nodes (11): AVFoundation, Combine, StudioPressStyle, TrainingColors, .resultXPBanner, ImageIO, LocalAuthentication, Speech (+3 more)

### Community 83 - "DartSample"
Cohesion: 0.11
Nodes (8): CoreGraphics, DartLearning, DartSample, .cameraAccuracy, CalibrationDemo, Frame, .isOn, simd

### Community 84 - "OnlineMatch"
Cohesion: 0.14
Nodes (7): OnlineMatch, .isHost, .isLive, .isOpen, .isPublic, .you, OnlineSnapshot

### Community 85 - "FriendEditView"
Cohesion: 0.10
Nodes (18): Contacts, ContactsUI, fetchedAvatar(), FriendCreateView, .body, .canSave, Field, email (+10 more)

### Community 86 - "GhostKind"
Cohesion: 0.08
Nodes (24): GhostCategory, day, form, .id, match, record, smart, .title (+16 more)

### Community 87 - "ContributionGrid"
Cohesion: 0.17
Nodes (10): MatchPoint, ContributionCell, .id, ContributionGrid, ContributionWeek, Day, .id, MonthLabel (+2 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "BotChoice"
Cohesion: 0.13
Nodes (7): BotChoice, .isCustom, PressScale, BotPickerTarget, FriendPickerTarget, .openSeatTile, .rosterStep

### Community 90 - "OnlineRoomView"
Cohesion: 0.13
Nodes (6): OnlineRoomView, .leaveAction, .leaveTitle, .lobbyChrome, .match, .title

### Community 91 - "GhostPickerSheet"
Cohesion: 0.11
Nodes (14): GhostInfoSheet, .body, .intro, GhostPickerSheet, .body, .canConfirm, .catalogOffers, .confirmBar (+6 more)

### Community 92 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (5): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body

### Community 93 - "Dartiqo"
Cohesion: 0.15
Nodes (4): Dartiqo, DartiqoTests, Testing, XCTest

### Community 95 - "MatchCompletionLedger"
Cohesion: 0.15
Nodes (12): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+4 more)

### Community 96 - "TrainingXPBreakdown"
Cohesion: 0.15
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 98 - "Coordinator"
Cohesion: 0.16
Nodes (4): ContactPicker, Coordinator, Draft, ImportedContact

### Community 100 - "ProfileView.swift"
Cohesion: 0.15
Nodes (16): FriendFace, .body, .tint, ProfileChrome, ProfileDotGrid, .body, ProfileDotTile, ProfileHeroBackground (+8 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "MatchTabAccessory"
Cohesion: 0.10
Nodes (16): EnvironmentValues, MainTabView, .body, MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline (+8 more)

### Community 103 - "RivalKey"
Cohesion: 0.20
Nodes (3): RivalKey, .id, HeadToHeadTests

### Community 104 - "DateRangeSheet"
Cohesion: 0.16
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - "Color"
Cohesion: 0.13
Nodes (18): DartChip, .body, .tint, RateRing, .body, .text, scoreBandColor(), SummaryHero (+10 more)

### Community 107 - "MatchUpload"
Cohesion: 0.26
Nodes (10): Array, MatchUpload, Bot, Config, DartLine, Final, Ghost, Handicap (+2 more)

### Community 108 - "AppIconPicker"
Cohesion: 0.19
Nodes (15): AppIconPicker, .body, .dots, .icons, .selected, .status, DartiqoIcon, .current (+7 more)

### Community 109 - "AvatarPicker"
Cohesion: 0.19
Nodes (8): AvatarArtwork, AvatarOption, AvatarPicker, .body, .index, .options, .selected, .startIndex

### Community 110 - "CommentaryRecordView"
Cohesion: 0.13
Nodes (15): CommentaryRecordView, .canPlay, .clockText, .cueHeader, .micCaption, .owner, .phaseDetail, .recordControl (+7 more)

### Community 111 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 112 - "LoginView"
Cohesion: 0.14
Nodes (12): LoginView, .background, .canLogin, .divider, Field, identity, password, .footer (+4 more)

### Community 113 - "LoginView.swift"
Cohesion: 0.15
Nodes (10): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, .body, ServerSheet (+2 more)

### Community 114 - "CodingKeys"
Cohesion: 0.11
Nodes (18): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+10 more)

### Community 115 - "AverageScope"
Cohesion: 0.11
Nodes (17): AverageScope, both, .detail, hidden, .id, leg, match, perLeg (+9 more)

### Community 116 - "Commentator"
Cohesion: 0.14
Nodes (15): Commentator, custom, .id, system, .title, CommentatorPage, .body, .count (+7 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "HistoryResultFilter"
Cohesion: 0.14
Nodes (14): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+6 more)

### Community 119 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 120 - "HomeView.swift"
Cohesion: 0.15
Nodes (12): FeaturePreview, .body, HomeCell, .body, HomePressStyle, HomeRing, .body, HomeRow (+4 more)

### Community 121 - "ScoreEntryError"
Cohesion: 0.12
Nodes (15): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+7 more)

### Community 122 - "ProfileSummary"
Cohesion: 0.18
Nodes (13): TrainingAchievements, Milestone, .id, MilestonesView, .body, ProfileGroup, .body, .body (+5 more)

### Community 123 - "InactivityLockTests"
Cohesion: 0.21
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 124 - "DirectoryPerson"
Cohesion: 0.26
Nodes (6): DirectoryPerson, .fullName, FriendFindView, .body, .localHits, .ready

### Community 126 - "ZoomableDartboard"
Cohesion: 0.29
Nodes (5): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls

### Community 127 - "CalibrationPage"
Cohesion: 0.17
Nodes (13): CalibrationPage, .calibration, .mapped, .statusCard, SettingsLink, .body, SettingsMenuRow, .body (+5 more)

### Community 128 - ".custom"
Cohesion: 0.22
Nodes (4): BotDifficulty, Blend, BotThrowModel, .shownLevel

### Community 129 - "GameMode"
Cohesion: 0.13
Nodes (15): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+7 more)

### Community 130 - "TrainingDefinition"
Cohesion: 0.18
Nodes (9): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingDefinition, TrainingOptions (+1 more)

### Community 131 - ".tapHaptic"
Cohesion: 0.18
Nodes (12): HomeView, .actionGrid, .averageText, .body, .completionText, .profileRow, .wideCards, LobbyCard (+4 more)

### Community 133 - "QuickPlaySheet"
Cohesion: 0.23
Nodes (6): HomeActivityCard, .body, QuickPlayOption, QuickPlaySheet, .body, .options

### Community 134 - "FriendRecordView"
Cohesion: 0.17
Nodes (7): FriendCardModifier, .radius, FriendRecordView, .body, .name, .theirFirst, View

### Community 135 - "HistoryRowPlace"
Cohesion: 0.15
Nodes (7): HistoryCardStyle, HistoryGroupRowStyle, HistoryHeroStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 136 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 137 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 138 - ".progress"
Cohesion: 0.24
Nodes (5): PlayerLevel, .growthLabel, .level, .levelProgress, PlayerLevelTests

### Community 140 - "LiveMatchState"
Cohesion: 0.27
Nodes (4): LiveMatchState, PlayerLine, VisitLine, LiveMatchStateTests

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.23
Nodes (7): HeatmapView, .body, PlayTimeActivityCalendar, .body, MonthGroup, .visibleHint, .yearMonthTotals

### Community 142 - "CompareRow"
Cohesion: 0.27
Nodes (9): CompareRow, .id, .leader, .split, CompareTable, .body, DuelCard, .body (+1 more)

### Community 143 - "TrainingPlanView"
Cohesion: 0.21
Nodes (9): Charts, TrainingChartsView, .body, .points, TrainingDayPoint, .id, TrainingPlanView, .body (+1 more)

### Community 144 - "BotLevel"
Cohesion: 0.14
Nodes (12): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+4 more)

### Community 145 - "JSONDocument"
Cohesion: 0.15
Nodes (4): JSONDocument, .readableContentTypes, StorageRecoveryView, .body

### Community 146 - "OnlineHistoryRecord"
Cohesion: 0.21
Nodes (4): Response, OnlineHistoryRecord, Person, Turn

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 149 - "Theme.swift"
Cohesion: 0.20
Nodes (11): DartboardArt, .body, EmptyCard, .body, Eyebrow, .body, StatTile, .body (+3 more)

### Community 150 - ".tasks"
Cohesion: 0.24
Nodes (5): DailyChallengeSheet, .body, .dailyToolbarButton, TrainingDailyTask, .id

### Community 151 - "CommentatorOptionRow"
Cohesion: 0.16
Nodes (12): .body, CommentaryCopy, CommentaryStudioLink, .body, .count, .fraction, .total, CommentatorOptionRow (+4 more)

### Community 152 - "OptionSwitcher"
Cohesion: 0.22
Nodes (12): OptionSwitcher, .body, .chips, .clockGroup, .countUpGroup, .cricketScoringGroup, .inGroup, .lengthGroup (+4 more)

### Community 154 - ".body"
Cohesion: 0.17
Nodes (10): RulesView, .body, SettingsFootnote, .body, .body, XPInfoSheet, .body, XPInfoView (+2 more)

### Community 155 - "TrainingSetupView"
Cohesion: 0.21
Nodes (5): TrainingSetupView, .body, .cricketDefaults, .ghost, .options

### Community 156 - "PopGestureLock"
Cohesion: 0.24
Nodes (3): .body, PopGestureLock, Controller

### Community 158 - "HomeHero"
Cohesion: 0.19
Nodes (11): CountingNumber, .animatableData, .body, HomeDots, .body, HomeHero, .body, .dateText (+3 more)

### Community 160 - "FriendPickerSheet"
Cohesion: 0.35
Nodes (5): .asPicked, FriendPickerSheet, .body, .full, PickedFriend

### Community 161 - "ProfileBadge"
Cohesion: 0.26
Nodes (9): ProfileBadge, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body, ProfilePhoto (+1 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.17
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - ".body"
Cohesion: 0.23
Nodes (7): .body, CalibrationSettingsSection, .body, SettingsHeader, .body, SettingsInfoRow, .body

### Community 166 - "StreakSheet"
Cohesion: 0.26
Nodes (7): StreakDay, .id, StreakSheet, .body, .days, .streak, .todayDone

### Community 167 - "Opening"
Cohesion: 0.18
Nodes (10): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+2 more)

### Community 168 - "ShakeView"
Cohesion: 0.23
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 169 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 171 - "LogoutConfirmation"
Cohesion: 0.25
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 172 - "CodingKeys"
Cohesion: 0.18
Nodes (11): CodingKeys, activeMatchId, career, finance, nextTournament, pendingDecision, player, rankings (+3 more)

### Community 173 - "SettingsView.swift"
Cohesion: 0.29
Nodes (9): MatchXPBreakdownSheet, .body, SettingsFormPage, .body, TrainingXPBreakdownSheet, .body, XPBreakdownRow, .signedText (+1 more)

### Community 174 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 175 - "AnimatedLogo"
Cohesion: 0.31
Nodes (4): AnimatedLogo, .body, HomeHeroBackground, .body

### Community 176 - "MatchSettingsSheet"
Cohesion: 0.27
Nodes (5): MatchSettingsSheet, .averageSection, .extraNumbersSection, .scope, .settingsSheet

### Community 177 - "TouchDownCatcher"
Cohesion: 0.24
Nodes (3): .body, TouchDownCatcher, .label

### Community 178 - "OnlineJoinView"
Cohesion: 0.22
Nodes (5): OnlineJoinView, .body, .codeField, .complete, .joinBar

### Community 179 - "RivalSummary"
Cohesion: 0.40
Nodes (4): ProfileHeadToHeadCard, .body, .total, RivalSummary

### Community 180 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, doubleIn, format, legsToWin, mode, options, outRule, setsToWin (+1 more)

### Community 181 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 182 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, email, id, last, matchCompletion, photo, profileRevision, username (+1 more)

### Community 183 - "ProfileView"
Cohesion: 0.28
Nodes (5): ProfileHero, .memberSince, ProfileRows, ProfileView, .body

### Community 184 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 185 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 186 - "Level"
Cohesion: 0.25
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 187 - "CodingKeys"
Cohesion: 0.25
Nodes (8): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds

### Community 188 - "TrainingSessionDetailView"
Cohesion: 0.39
Nodes (4): .body, TrainingSessionDetailView, .body, .definition

### Community 190 - "ProfileCardButtonStyle"
Cohesion: 0.25
Nodes (4): AvatarPressStyle, ProfileCardButtonStyle, .body, ProfileRowButtonStyle

### Community 192 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 193 - "SettingsView"
Cohesion: 0.25
Nodes (6): SettingsView, .accountValue, .appearanceTitle, .calibrationValue, .graceTitle, .lockGraceSelection

### Community 194 - "BiometryKind"
Cohesion: 0.25
Nodes (8): BiometryKind, .current, deviceCode, faceID, opticID, .symbol, touchID, .unlockTitle

### Community 195 - "CodingKeys"
Cohesion: 0.29
Nodes (6): CodingKeys, invites, lobbies, lobbyInvites, match, message

### Community 196 - ".dismiss"
Cohesion: 0.33
Nodes (4): .toolbar, .body, .actions, .body

### Community 197 - "BotPortrait"
Cohesion: 0.29
Nodes (5): .hero, BotPortrait, .body, .corner, .info

### Community 198 - "Mode"
Cohesion: 0.29
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

### Community 199 - "ClipFilter"
Cohesion: 0.29
Nodes (7): ClipFilter, all, .id, missing, ready, .symbol, .title

### Community 202 - "Venue"
Cohesion: 0.33
Nodes (6): Venue, bot, ghost, local, online, solo

### Community 204 - "Status"
Cohesion: 0.33
Nodes (6): Status, denied, idle, ready, requesting, unavailable

### Community 205 - "AvatarFace"
Cohesion: 0.47
Nodes (3): AvatarFace, .body, .content

### Community 206 - "SettingsPressStyle"
Cohesion: 0.33
Nodes (3): SettingsButtonRow, .body, SettingsPressStyle

### Community 207 - "MatchDetailPage"
Cohesion: 0.33
Nodes (6): MatchDetailPage, board, .id, overview, stats, .title

### Community 208 - "VoiceListenError"
Cohesion: 0.40
Nodes (5): VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable, recordFailed

### Community 209 - "AppSection"
Cohesion: 0.40
Nodes (5): AppSection, games, home, play, training

### Community 210 - "AvatarMorph"
Cohesion: 0.50
Nodes (3): AvatarMorph, .animatableData, .body

### Community 211 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

### Community 213 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

### Community 214 - "SocialProvider"
Cohesion: 0.50
Nodes (4): SocialProvider, apple, google, .title

## Knowledge Gaps
- **1071 isolated node(s):** `.contentReady`, `.guestBound`, `.hidesContentInBackground`, `.body`, `.matchup` (+1066 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1459 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **24 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `AppStore`, `MatchView`, `Dart`, `SegmentRoseChart`, `Equatable`, `SetupView`, `CareerStore`, `NormPoint`, `OutRule`, `TrainingRun`, `FriendLink`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `Decodable`, `BotPlayingStyle`, `Match`, `BoardCalibrationTests`, `VisitLog`, `CareerOverviewView.swift`, `DartiqoAccount`, `View`, `BoardTrack`, `TrainingSession`, `CareerMoneyView`, `CareerMatchResult`, `SetupView.swift`, `.caption`, `VoiceScoreListener`, `TrainingHomeView`, `TrainingKind`, `Aim`, `DartiqoAPI`, `LegCeremonyView`, `BoardCalibration`, `Visit`, `.award`, `SetupDraft`, `GameConfig`, `HeadToHeadStandingView`, `OnlineMatchLink`, `CareerText`, `SeatDraft`, `Checkout`, `MatchRewards`, `CommentaryCue`, `RivalRow`, `HistoryView`, `BotProfile`, `TrainingGoal`, `VoiceScoreParser`, `OnlineSession`, `StatsView.swift`, `CaseIterable`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `PlayTime`, `CareerTournamentDetail`, `View`, `DoubleInsight`, `PushRegistrar`, `TrainingCenterView`, `CoinTossView`, `OnlineHomeView`, `CheckoutStats`, `Bool`, `ClassicTrainingSetupView`, `CommentaryTakeRecorder`, `Theme`, `CareerAvatar`, `HeadToHeadPregameView`, `GameOutcome`, `OnlineMatch`, `FriendEditView`, `GhostKind`, `ContributionGrid`, `BullOffView`, `BotChoice`, `OnlineRoomView`, `GhostPickerSheet`, `CelebrationFillGIF`, `MatchCompletionLedger`, `TrainingXPBreakdown`, `MatchLiveActivity`, `Coordinator`, `.body`, `ProfileView.swift`, `MatchLiveActivityWidget.swift`, `MatchTabAccessory`, `RivalKey`, `DateRangeSheet`, `Color`, `CommentaryLibrary`, `MatchUpload`, `AppIconPicker`, `AvatarPicker`, `CommentaryRecordView`, `Int`, `LoginView`, `LoginView.swift`, `CodingKeys`, `AverageScope`, `Commentator`, `MakersNoteView.swift`, `HistoryResultFilter`, `MatchLiveActivityViews.swift`, `HomeView.swift`, `ScoreEntryError`, `ProfileSummary`, `DirectoryPerson`, `Probe`, `CalibrationPage`, `.custom`, `GameMode`, `TrainingDefinition`, `.tapHaptic`, `.adoptLocalServer`, `QuickPlaySheet`, `FriendRecordView`, `ContentState`, `.progress`, `LiveMatchState`, `PlayTimeActivityCalendar`, `CompareRow`, `TrainingPlanView`, `BotLevel`, `OnlineHistoryRecord`, `PlayTimeLabel`, `Theme.swift`, `.tasks`, `CommentatorOptionRow`, `OptionSwitcher`, `.body`, `TrainingSetupView`, `.discoverLocalServer`, `HomeHero`, `.progressThrowCard`, `FriendPickerSheet`, `ProfileBadge`, `StatsPeriod`, `.body`, `LiveMatchSync`, `StreakSheet`, `Opening`, `.player`, `CommentaryCueTests`, `CodingKeys`, `SettingsView.swift`, `HistoryModeFilter`, `OnlineJoinView`, `RivalSummary`, `CodingKeys`, `Kind`, `CodingKeys`, `ProfileView`, `CheckoutStatsView`, `Level`, `CodingKeys`, `ProfileFriendsCard`, `SettingsView`, `BiometryKind`, `CodingKeys`, `Mode`, `ClipFilter`, `AvatarFace`, `SettingsPressStyle`, `MatchDetailPage`, `VoiceListenError`, `Kind`, `MatchScoreboard`, `SocialProvider`, `MatchClock`?**
  _High betweenness centrality (0.494) - this node is a cross-community bridge._
- **Are the 114 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 114 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.contentReady`, `.guestBound`, `.hidesContentInBackground` to the rest of the system?**
  _1071 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `AppStore` be split into smaller, more focused modules?**
  _Cohesion score 0.04833782569631626 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `.custom`, `AppStore`, `String`, `Dart`, `MatchView`, `Equatable`, `SegmentRoseChart`, `CareerStore`, `NormPoint`, `.reading`, `BoardDetector`, `OutRule`, `.progress`, `TrainingRun`, `DartWatch`, `LiveMatchState`, `BotLevel`, `BotPlayingStyle`, `Decodable`, `BoardCalibrationTests`, `Match`, `ManualScorePad`, `CompareRow`, `CommentatorOptionRow`, `View`, `BoardTrack`, `TrainingSession`, `CareerMoneyView`, `Foundation`, `CameraSession`, `CareerMatchResult`, `SetupView.swift`, `HomeHero`, `.caption`, `TrainingKind`, `Aim`, `.body`, `LegCeremonyView`, `BoardCalibration`, `Visit`, `.award`, `SetupDraft`, `HeadToHeadStandingView`, `SeatDraft`, `MatchRewards`, `CommentaryCue`, `BotProfile`, `Level`, `HeadToHead`, `BotPickerSheet`, `FriendLink`, `PlayerStatsView`, `PlayTime`, `CareerTournamentDetail`, `View`, `ProfileDotPulse`, `DoubleInsight`, `LaunchDust`, `CoinTossView`, `BotStatistics`, `CheckoutStats`, `ClassicTrainingSetupView`, `CareerAvatar`, `HeadToHeadPregameView`, `TrainingPlanView`, `DartSample`, `ContributionGrid`, `BotChoice`, `ScoringSetup`, `MatchCompletionLedger`, `Color`, `MatchUpload`, `LoginView.swift`, `HomeView.swift`, `ProfileSummary`, `CalibrationPage`?**
  _High betweenness centrality (0.144) - this node is a cross-community bridge._
- **Are the 23 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 23 INFERRED edges - model-reasoned connections that need verification._
- **Should `MatchView` be split into smaller, more focused modules?**
  _Cohesion score 0.03751803751803752 - nodes in this community are weakly interconnected._