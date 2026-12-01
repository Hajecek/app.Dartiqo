# Graph Report - home-screen-profile-redesign-87c5d7  (2026-12-02)

## Corpus Check
- 192 files · ~268,314 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 12 file(s) not represented in the graph (top: .plist 6, (none) 1, .entitlements 1)

## Summary
- 5734 nodes · 17334 edges · 211 communities (192 shown, 19 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1675 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `80b788eb`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- AppStore
- MatchView
- Decodable
- Dart
- SegmentRoseChart
- TrainingModels.swift
- SetupView
- CareerStore
- NormPoint
- GhostOffer
- Double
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
- View
- CareerOverviewView.swift
- DartiqoAccount
- MatchDetailView
- BoardTrack
- TrainingSession
- CareerMoneyView
- Foundation
- CameraSession
- CareerMatchResult
- SetupView.swift
- .caption
- String
- TrainingHomeView
- TrainingKind
- Aim
- DartiqoAPI
- LegCeremonyView
- .multiply
- Visit
- .award
- SetupDraft
- .makePacket
- HeadToHeadStandingView
- OnlineMatchLink
- CareerText
- Int
- Checkout
- BotChoice
- CommentaryCue
- RivalRow
- HistoryView
- BotProfile
- TrainingGoal
- VoiceScoreListener
- OnlineSession
- BoardDetector
- TrainingCategory
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- PlayTime
- CareerTournamentDetail
- NormPoint
- LaunchDust
- DoubleInsight
- TapOrHoldControl
- PushRegistrar
- .body
- TrainingDefinition
- CoinTossView
- OnlineHomeView
- CheckoutStats
- Int
- ClassicTrainingSetupView
- CommentaryTakeRecorder
- .data
- CareerAvatar
- HeadToHeadPregameView
- MatchScoreBanner
- Profile
- DartSample
- OnlineRules
- FriendEditView
- GhostKind
- ContributionGrid
- BullOffView
- Theme
- OnlineRoomView
- CaseIterable
- CelebrationFillGIF
- LiveMatchState
- ScoringSetup
- MatchCompletionLedger
- TrainingXPBreakdown
- MatchLiveActivity
- View
- Commentator
- TrainingCenterView
- MatchLiveActivityWidget.swift
- MatchTabAccessory
- RivalKey
- DateRangeSheet
- DirectoryPerson
- FriendRecordView
- Coordinator
- .body
- AvatarPicker
- .feedback
- Int
- ThrowRow
- LoginView.swift
- CodingKeys
- AverageScope
- AppIconPicker
- MakersNoteView.swift
- HistoryResultFilter
- MatchLiveActivityViews.swift
- ButtonStyle
- ScoreEntryError
- ProfileSummary
- InactivityLockTests
- Theme
- Probe
- ZoomableDartboard
- .body
- CommentaryLibrary
- GameMode
- .custom
- .tapHaptic
- PlayerStatsSheetController
- SeatDraft
- LaunchView
- HistoryRowPlace
- ContentState
- .reading
- MatchSavedSplash
- VisitDetailView
- CompareRow
- PlayTimeActivityCalendar
- GameConfig
- CodingKeys
- BotLevel
- .feedback
- OnlineHistoryRecord
- PlayTimeLabel
- PreviewSupport
- Theme.swift
- .tasks
- SwiftUI
- CodingKeys
- TouchDownControl
- Commentator
- Kind
- JSONDocument
- Match
- HomeHero
- FriendPickerSheet
- Color
- ProfileBadge
- XCTestCase
- StatsPeriod
- HistoryModeFilter
- BiometryKind
- StreakSheet
- OnlineMatchDecodeTests
- CommentaryCueTests
- .player
- ClipFilter
- LogoutConfirmation
- BotStatistics
- DartiqoAPI
- .chart
- BlockLabelStyle
- .body
- CodingKeys
- SettingsRowLayout
- RivalSummary
- MatchSettingsSheet
- SettingsView.swift
- ProfileView
- AvatarPressStyle
- CheckoutStatsView
- MatchLiveActivityWidget
- Level
- CodingKeys
- .match
- ProfileDotPulse
- SettingsView
- ProfileView.swift
- ProfileFriendsCard
- H2HOutcome
- HomeActivityCard
- XPBreakdownRow
- .dismiss
- BotPortrait
- Mode
- CalibrationPage
- VoiceListenError
- .aim
- AppSection
- PushRegistrar.swift
- Status
- SocialProvider
- SettingsDivider
- StatsView.swift
- MatchScoreboard
- MatchClock
- README.md

## God Nodes (most connected - your core abstractions)
1. `Dart` - 324 edges
2. `AppStore` - 296 edges
3. `MatchView` - 232 edges
4. `SetupView` - 170 edges
5. `Theme` - 85 edges
6. `OutRule` - 80 edges
7. `StoredData` - 79 edges
8. `GameConfig` - 74 edges
9. `SetupDraft` - 72 edges
10. `TrainingPlayView` - 67 edges

## Surprising Connections (you probably didn't know these)
- `.modeMatches` --references--> `AppStore`  [INFERRED]
  Dartiqo/Features/Stats/StatsView.swift → Dartiqo/Data/AppStore.swift
- `.trainings` --references--> `AppStore`  [INFERRED]
  Dartiqo/Features/Stats/StatsView.swift → Dartiqo/Data/AppStore.swift
- `.playedDays` --references--> `AppStore`  [INFERRED]
  Dartiqo/Features/Profile/PlayerStatsView.swift → Dartiqo/Data/AppStore.swift
- `.recorded` --references--> `AppStore`  [INFERRED]
  Dartiqo/Features/Settings/CommentaryStudioView.swift → Dartiqo/Data/AppStore.swift
- `.saved` --references--> `AppStore`  [INFERRED]
  Dartiqo/Features/Settings/CommentaryStudioView.swift → Dartiqo/Data/AppStore.swift

## Import Cycles
- None detected.

## Communities (211 total, 19 thin omitted)

### Community 0 - "AppStore"
Cohesion: 0.05
Nodes (36): AppStore, .activeMatch, .activeTrainingSession, .average, .boardCalibration, .boardMapper, .cameraAccuracy, .commentator (+28 more)

### Community 1 - "MatchView"
Cohesion: 0.04
Nodes (27): MatchView, .appIsActive, .body, .botTaskKey, .ceremonyChromeGap, .clockRuns, .correctionPresented, .dartEditPresented (+19 more)

### Community 2 - "Decodable"
Cohesion: 0.08
Nodes (46): AbilityPreview, ForecastResponse, ListResponse, MatchResponse, StateResponse, CareerCreated, CareerForecast, Outcome (+38 more)

### Community 3 - "Dart"
Cohesion: 0.05
Nodes (14): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .score, .targets (+6 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (25): triples, singles, Path, .body, BoardFace, BoardInteractionModifier, TouchDartboard, .body (+17 more)

### Community 5 - "TrainingModels.swift"
Cohesion: 0.07
Nodes (33): TrainingPlans, AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare (+25 more)

### Community 6 - "SetupView"
Cohesion: 0.05
Nodes (47): OptionSwitcher, .body, .chips, SetupView, .advanceHint, .advanceSymbol, .advanceTitle, .canAdvance (+39 more)

### Community 7 - "CareerStore"
Cohesion: 0.05
Nodes (32): CareerMetric, .body, CareerProfileView, .body, .cost, .equipmentSection, .rivalsSection, .trophies (+24 more)

### Community 8 - "NormPoint"
Cohesion: 0.11
Nodes (15): BoardCalibrationView, .autoSections, .body, .canSave, .help, .manualSections, .menu, Mode (+7 more)

### Community 9 - "GhostOffer"
Cohesion: 0.09
Nodes (17): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+9 more)

### Community 10 - "Double"
Cohesion: 0.12
Nodes (12): BoardRings, Double, Homography, LinearSolve, BoardRefiner, Crossing, Result, Run (+4 more)

### Community 11 - "TrainingRun"
Cohesion: 0.16
Nodes (18): idealScoringDart(), TrainingAssignment, TrainingFeedback, advance, bust, checkout, halved, hit (+10 more)

### Community 12 - "FriendLink"
Cohesion: 0.07
Nodes (35): EmptyCard, .body, Eyebrow, .body, FriendActionButton, .body, FriendBanner, .body (+27 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.05
Nodes (42): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, .body (+34 more)

### Community 14 - "DartWatch"
Cohesion: 0.08
Nodes (11): BoardGrid, DartAxis, Pose, DartBlobs, Tip, DartWatch, .isHoldingDart, .isIdle (+3 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.06
Nodes (33): ScoringSurface, board, camera, grid, .icon, .id, .title, total (+25 more)

### Community 16 - "Decodable"
Cohesion: 0.06
Nodes (44): AchievementsResponse, CareerAchievement, .id, Equipment, .id, Transaction, .id, CareerHistory (+36 more)

### Community 17 - "BotPlayingStyle"
Cohesion: 0.06
Nodes (22): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+14 more)

### Community 18 - "Match"
Cohesion: 0.08
Nodes (7): VoiceScoreMode, darts, .id, .title, total, TurnSnapshot, .dartTitle

### Community 19 - "BoardCalibrationTests"
Cohesion: 0.08
Nodes (5): CalibrationPoints, BoardLabels, BoardCalibrationTests, Scene, .frame

### Community 20 - "VisitLog"
Cohesion: 0.14
Nodes (13): LegSheet, .id, ThrowLine, Kind, open, visit, VisitLog, .body (+5 more)

### Community 21 - "View"
Cohesion: 0.14
Nodes (17): BoardLensPicker, .body, HeatBoard, HistoryDetailHeader, .body, HistorySection, .body, HistoryStatCell (+9 more)

### Community 22 - "CareerOverviewView.swift"
Cohesion: 0.07
Nodes (38): NewsResponse, CareerNewsItem, .parts, CareerDateBadge, .body, CareerDateSheet, .body, CareerMeter (+30 more)

### Community 23 - "DartiqoAccount"
Cohesion: 0.08
Nodes (10): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, TokenStore (+2 more)

### Community 24 - "MatchDetailView"
Cohesion: 0.12
Nodes (15): PrimaryButton, czech(), MatchDetailView, .infoCard, .legList, .legs, .overview, .playerIndex (+7 more)

### Community 25 - "BoardTrack"
Cohesion: 0.11
Nodes (17): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+9 more)

### Community 26 - "TrainingSession"
Cohesion: 0.08
Nodes (12): TrainingEngine, TrainingAction, dart, ready, TrainingSession, .trainingAccuracy, .trainingPlayed, .hero (+4 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (30): CareerFinance, PrizeMoney, Sponsor, CareerMoneyView, .body, Flow, .id, Point (+22 more)

### Community 28 - "Foundation"
Cohesion: 0.10
Nodes (6): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry, DartThrowSimulator

### Community 29 - "CameraSession"
Cohesion: 0.05
Nodes (16): .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer, CameraSession, .maxZoom, FrameRelay (+8 more)

### Community 30 - "CareerMatchResult"
Cohesion: 0.09
Nodes (16): sets, CareerMatchView, .body, CareerMatchResult, .background, .body, .currentScore, .detail (+8 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.07
Nodes (34): ClosedRange, .coinPlayers, BullPins, .animatableData, .body, Pin, ChoiceCard, ChoicePill (+26 more)

### Community 32 - ".caption"
Cohesion: 0.09
Nodes (19): .expanded, AppFont, .score, .header, .missing, MatchColors, .card, PanelChip (+11 more)

### Community 33 - "String"
Cohesion: 0.10
Nodes (14): CareerAPI, Empty, Failure, CareerAPIError, .errorDescription, CareerDraft, .isValid, .payload (+6 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.07
Nodes (33): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingHomeView (+25 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Aim"
Cohesion: 0.08
Nodes (28): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), resolvedLevel(), TrainingDeals, Aim, anyDouble (+20 more)

### Community 37 - "DartiqoAPI"
Cohesion: 0.14
Nodes (6): OnlineMatch, .isHost, .isLive, .isOpen, .isPublic, OnlineSnapshot

### Community 38 - "LegCeremonyView"
Cohesion: 0.09
Nodes (27): BoardDetailSelection, .id, CeremonyFade, LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background (+19 more)

### Community 39 - ".multiply"
Cohesion: 0.15
Nodes (7): BoardVision, VisionFrame, .bufferAspect, .cropsSides, .previewAspect, CalibrationPointEditor, .body

### Community 40 - "Visit"
Cohesion: 0.11
Nodes (19): .inputDescription, GameSnapshot, Handicap, .isEmpty, Match, .countsForCompetitiveRecord, .currentPlayer, .currentState (+11 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "SetupDraft"
Cohesion: 0.12
Nodes (16): ResolvedBot, .isCustom, SetupDraft, .includesMe, .canAddSeat, .canContinue, .coinTossPlayers, .ghostOffer (+8 more)

### Community 43 - ".makePacket"
Cohesion: 0.12
Nodes (10): CoreImage, CoreVideo, ChromaPlane, FrameSnapshot, LumaGrid, VisionMode, calibrate, score (+2 more)

### Community 44 - "HeadToHeadStandingView"
Cohesion: 0.07
Nodes (29): Avatar, .body, HeadToHeadStandingView, .boardsCard, .body, .cardFill, .debutMark, .debutNote (+21 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.10
Nodes (10): .activeMatch, .botIsThrowing, .holdingBotVisit, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID (+2 more)

### Community 46 - "CareerText"
Cohesion: 0.07
Nodes (23): CalendarResponse, CareerText, CareerCalendarItem, .isMine, .month, CareerCalendarView, .body, .emptyText (+15 more)

### Community 47 - "Int"
Cohesion: 0.22
Nodes (6): Match, .summary, .playConfig, .rulesSummary, .scorePadNumbers, .config

### Community 48 - "Checkout"
Cohesion: 0.11
Nodes (11): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+3 more)

### Community 49 - "BotChoice"
Cohesion: 0.11
Nodes (9): BotChoice, .isCustom, PressScale, BotPickerTarget, FriendPickerTarget, GhostPickerTarget, .handicapCardSection, .openSeatTile (+1 more)

### Community 50 - "CommentaryCue"
Cohesion: 0.07
Nodes (27): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+19 more)

### Community 51 - "RivalRow"
Cohesion: 0.10
Nodes (26): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .standingTint (+18 more)

### Community 52 - "HistoryView"
Cohesion: 0.09
Nodes (19): czechCount(), HistoryMonth, HistoryPressStyle, HistoryView, .archiveEmpty, .deleteAlertMessage, .deleteAlertTitle, .deleteConfirmTitle (+11 more)

### Community 53 - "BotProfile"
Cohesion: 0.18
Nodes (11): BotCheckoutEngine, BotProfile, OutRule, .detail, double, .id, master, .shortTitle (+3 more)

### Community 55 - "VoiceScoreListener"
Cohesion: 0.05
Nodes (16): RecorderFinishProxy, VoiceScoreListener, .isListening, Phase, askingPermission, idle, listening, preparing (+8 more)

### Community 56 - "OnlineSession"
Cohesion: 0.10
Nodes (11): .invitesSection, OnlineJoinView, .body, .codeField, .complete, .joinBar, OnlineSession, .api (+3 more)

### Community 57 - "BoardDetector"
Cohesion: 0.13
Nodes (13): BoardFrameAnalyzer, BoardDetection, .score, BoardDetector, Number, Ray, Run, .isPure (+5 more)

### Community 58 - "TrainingCategory"
Cohesion: 0.14
Nodes (13): TrainingCategory, accuracy, adaptive, checkout, daily, doubles, endurance, .id (+5 more)

### Community 59 - "HeadToHead"
Cohesion: 0.13
Nodes (15): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+7 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.11
Nodes (17): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmedChoice, .customDials, .heroSubtitle (+9 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.10
Nodes (14): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+6 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.13
Nodes (13): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+5 more)

### Community 63 - "PlayTime"
Cohesion: 0.18
Nodes (13): .monthBars, PlayTimeCard, .body, PlayTimeDetailView, .body, .kindBreakdown, .longestList, .weekdayBreakdown (+5 more)

### Community 64 - "CareerTournamentDetail"
Cohesion: 0.16
Nodes (7): CareerTournamentDetail, Reference, Array, CareerMatchRow, .body, CareerTournamentView, .body

### Community 65 - "NormPoint"
Cohesion: 0.09
Nodes (20): BoardAnchors, .outers, BoardCalibration, .anchors, .cameraSpace, .draft, .isCalibrated, .isCameraMapped (+12 more)

### Community 66 - "LaunchDust"
Cohesion: 0.24
Nodes (3): LaunchDust, Grain, SplitMix

### Community 67 - "DoubleInsight"
Cohesion: 0.08
Nodes (18): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+10 more)

### Community 68 - "TapOrHoldControl"
Cohesion: 0.11
Nodes (6): TapOrHoldControl, Phase, dragged, held, pressing, TapOrHoldOverlay

### Community 70 - ".body"
Cohesion: 0.24
Nodes (9): CareerRankingPage, Rule, Standing, CareerMovement, .body, CareerRankingRow, .body, CareerRankingsView (+1 more)

### Community 71 - "TrainingDefinition"
Cohesion: 0.11
Nodes (13): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingDefinition, TrainingOptions (+5 more)

### Community 72 - "CoinTossView"
Cohesion: 0.12
Nodes (19): Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront(), CoinTossPlayer (+11 more)

### Community 73 - "OnlineHomeView"
Cohesion: 0.13
Nodes (10): OnlineHomeView, .body, .hall, .hallMenu, .mine, OnlineRoute, create, edit (+2 more)

### Community 74 - "CheckoutStats"
Cohesion: 0.11
Nodes (17): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+9 more)

### Community 75 - "Int"
Cohesion: 0.12
Nodes (3): BoardStats, .total, .matchCovers

### Community 76 - "ClassicTrainingSetupView"
Cohesion: 0.21
Nodes (8): ClassicTrainingSetupView, .body, .descent, ClassicTrainingSpec, TrainingSettingCard, .body, TrainingStartBar, .body

### Community 79 - "CareerAvatar"
Cohesion: 0.14
Nodes (8): CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body, .list, OpenCareer

### Community 80 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 81 - "MatchScoreBanner"
Cohesion: 0.19
Nodes (8): HistoryTabs, .body, .body, .detailHero, MatchScoreBanner, .body, .tint, outcome()

### Community 82 - "Profile"
Cohesion: 0.13
Nodes (3): .content, Profile, MatchCompletionTests

### Community 83 - "DartSample"
Cohesion: 0.11
Nodes (7): CoreGraphics, DartLearning, DartSample, CalibrationDemo, Frame, .isOn, simd

### Community 84 - "OnlineRules"
Cohesion: 0.09
Nodes (34): AccountXP, FriendBook, FriendLink, FriendRecord, Career, .winRate, Game, Mutual (+26 more)

### Community 85 - "FriendEditView"
Cohesion: 0.10
Nodes (17): Contacts, ContactsUI, FriendCreateView, .body, .canSave, Field, email, name (+9 more)

### Community 86 - "GhostKind"
Cohesion: 0.05
Nodes (38): GhostCategory, day, form, .id, match, record, smart, .title (+30 more)

### Community 87 - "ContributionGrid"
Cohesion: 0.13
Nodes (19): MatchPoint, PlayTime, .activeDays, .busiestDay, Components, ContributionCell, .id, ContributionGrid (+11 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "Theme"
Cohesion: 0.12
Nodes (14): DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick, random (+6 more)

### Community 90 - "OnlineRoomView"
Cohesion: 0.12
Nodes (6): OnlineRoomView, .leaveAction, .leaveTitle, .lobbyChrome, .match, .title

### Community 91 - "CaseIterable"
Cohesion: 0.08
Nodes (24): EntryStyle, darts, .id, .title, total, BoardLens, fields, heat (+16 more)

### Community 92 - "CelebrationFillGIF"
Cohesion: 0.13
Nodes (4): CelebrationFillGIF, Coordinator, OneEightyCelebration, ImageIO

### Community 93 - "LiveMatchState"
Cohesion: 0.05
Nodes (26): Dartiqo, PlayerLevel, .growthLabel, .level, .levelProgress, LiveMatchState, PlayerLine, VisitLine (+18 more)

### Community 95 - "MatchCompletionLedger"
Cohesion: 0.15
Nodes (12): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+4 more)

### Community 96 - "TrainingXPBreakdown"
Cohesion: 0.14
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 98 - "View"
Cohesion: 0.10
Nodes (10): OneEightyCelebrationOverlay, .body, .matchCanvas, .lobbyList, LobbyPanel, MatchXPBreakdownSheet, TrainingXPBreakdownSheet, .body (+2 more)

### Community 99 - "Commentator"
Cohesion: 0.16
Nodes (12): .body, CommentaryCopy, CommentaryStudioLink, .body, .count, .fraction, .total, CommentatorOptionRow (+4 more)

### Community 100 - "TrainingCenterView"
Cohesion: 0.13
Nodes (14): TrainingLaunch, .id, TrainingSuggestion, .id, TrainingSuggestions, TrainingSetupDestination, .body, TrainingCenterView (+6 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 103 - "RivalKey"
Cohesion: 0.17
Nodes (5): RivalKey, .id, .rivals, .rivals, HeadToHeadTests

### Community 104 - "DateRangeSheet"
Cohesion: 0.16
Nodes (9): DateRangeSheet, .body, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today (+1 more)

### Community 105 - "DirectoryPerson"
Cohesion: 0.22
Nodes (7): DirectoryPerson, .fullName, fetchedAvatar(), FriendFindView, .body, .localHits, .ready

### Community 106 - "FriendRecordView"
Cohesion: 0.17
Nodes (7): FriendCardModifier, .radius, FriendRecordView, .body, .name, .theirFirst, View

### Community 107 - "Coordinator"
Cohesion: 0.19
Nodes (4): ContactPicker, Coordinator, Draft, ImportedContact

### Community 108 - ".body"
Cohesion: 0.09
Nodes (11): Opening, bull, .id, pick, random, OpeningInfoSheet, .body, .rules (+3 more)

### Community 109 - "AvatarPicker"
Cohesion: 0.08
Nodes (22): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+14 more)

### Community 110 - ".feedback"
Cohesion: 0.11
Nodes (17): samples, CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micCaption, .owner (+9 more)

### Community 111 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 112 - "ThrowRow"
Cohesion: 0.23
Nodes (12): czechWord(), DartTile, .body, .tileFill, ThrowRow, .body, .darts, .isOpen (+4 more)

### Community 113 - "LoginView.swift"
Cohesion: 0.09
Nodes (21): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+13 more)

### Community 114 - "CodingKeys"
Cohesion: 0.11
Nodes (18): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+10 more)

### Community 115 - "AverageScope"
Cohesion: 0.08
Nodes (22): AverageScope, both, .detail, hidden, .id, leg, match, perLeg (+14 more)

### Community 116 - "AppIconPicker"
Cohesion: 0.19
Nodes (15): AppIconPicker, .body, .dots, .icons, .selected, .status, DartiqoIcon, .current (+7 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "HistoryResultFilter"
Cohesion: 0.14
Nodes (15): HistoryResultFilter, all, .id, losses, .symbol, wins, LegChips, .body (+7 more)

### Community 119 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 120 - "ButtonStyle"
Cohesion: 0.15
Nodes (8): HomeCell, .body, HomePressStyle, HomeRing, .body, HomeRowPressStyle, .moreGroup, StudioPressStyle

### Community 121 - "ScoreEntryError"
Cohesion: 0.12
Nodes (15): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+7 more)

### Community 122 - "ProfileSummary"
Cohesion: 0.18
Nodes (13): TrainingAchievements, Milestone, .id, MilestonesView, .body, ProfileGroup, .body, .body (+5 more)

### Community 123 - "InactivityLockTests"
Cohesion: 0.21
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 124 - "Theme"
Cohesion: 0.13
Nodes (13): Theme, .hero, .body, SetupStep, game, opening, rules, .title (+5 more)

### Community 125 - "Probe"
Cohesion: 0.08
Nodes (4): ServerConfig, LocalServerDiscovery, Probe, .body

### Community 126 - "ZoomableDartboard"
Cohesion: 0.29
Nodes (5): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls

### Community 127 - ".body"
Cohesion: 0.23
Nodes (7): .body, CalibrationSettingsSection, .body, SettingsGroup, .body, SettingsHeader, .body

### Community 129 - "GameMode"
Cohesion: 0.12
Nodes (12): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+4 more)

### Community 130 - ".custom"
Cohesion: 0.18
Nodes (4): BotDifficulty, Blend, BotThrowModel, .shownLevel

### Community 131 - ".tapHaptic"
Cohesion: 0.15
Nodes (14): AnimatedLogo, .body, HomeHeroBackground, .body, HomeView, .actionGrid, .averageText, .body (+6 more)

### Community 132 - "PlayerStatsSheetController"
Cohesion: 0.21
Nodes (4): PlayerStatsSheetController, PlayerStatsSheetLock, PopGestureLock, Controller

### Community 133 - "SeatDraft"
Cohesion: 0.14
Nodes (7): GamePreset, SeatDraft, .ghostSeat, QuickPlayOption, QuickPlaySheet, .body, .options

### Community 134 - "LaunchView"
Cohesion: 0.14
Nodes (9): .body, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body, PrivacyCover (+1 more)

### Community 135 - "HistoryRowPlace"
Cohesion: 0.17
Nodes (6): HistoryCardStyle, HistoryGroupRowStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 136 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 137 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 138 - "MatchSavedSplash"
Cohesion: 0.15
Nodes (8): CameraHit, MatchSavedSplash, .backdrop, .badge, .body, .meshPoints, .correctionCover, .dartEditCover

### Community 139 - "VisitDetailView"
Cohesion: 0.16
Nodes (9): VisitDetailView, .body, .header, .index, .player, .round, VisitLogPreview, VisitScore (+1 more)

### Community 140 - "CompareRow"
Cohesion: 0.27
Nodes (9): CompareRow, .id, .leader, .split, CompareTable, .body, DuelCard, .body (+1 more)

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.23
Nodes (7): HeatmapView, .body, PlayTimeActivityCalendar, .body, MonthGroup, .visibleHint, .yearMonthTotals

### Community 142 - "GameConfig"
Cohesion: 0.08
Nodes (14): GameConfig, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs, .shownSets (+6 more)

### Community 143 - "CodingKeys"
Cohesion: 0.12
Nodes (15): CodingKeys, email, id, last, matchCompletion, photo, profileRevision, username (+7 more)

### Community 144 - "BotLevel"
Cohesion: 0.15
Nodes (12): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+4 more)

### Community 145 - ".feedback"
Cohesion: 0.10
Nodes (13): EnvironmentValues, MainTabView, .body, RootView, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate (+5 more)

### Community 146 - "OnlineHistoryRecord"
Cohesion: 0.23
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 149 - "Theme.swift"
Cohesion: 0.18
Nodes (6): DartboardArt, .body, StatTile, .body, Surface, View

### Community 150 - ".tasks"
Cohesion: 0.21
Nodes (6): DailyChallengeSheet, .body, .dailyToolbarButton, TrainingDaily, TrainingDailyTask, .id

### Community 151 - "SwiftUI"
Cohesion: 0.13
Nodes (10): ActivityKit, AVFoundation, Combine, Foundation, LocalAuthentication, Network, Speech, SwiftUI (+2 more)

### Community 152 - "CodingKeys"
Cohesion: 0.18
Nodes (10): CodingKeys, doubleIn, format, handicaps, legsToWin, mode, options, outRule (+2 more)

### Community 154 - "Commentator"
Cohesion: 0.17
Nodes (11): Commentator, custom, .id, system, .title, CommentatorPage, .body, .count (+3 more)

### Community 155 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 156 - "JSONDocument"
Cohesion: 0.14
Nodes (4): JSONDocument, .readableContentTypes, StorageRecoveryView, .body

### Community 157 - "Match"
Cohesion: 0.25
Nodes (3): Match, .currentDarts, .liveProjection

### Community 158 - "HomeHero"
Cohesion: 0.16
Nodes (15): CountingNumber, .animatableData, .body, FeaturePreview, .body, HomeDots, .body, HomeHero (+7 more)

### Community 159 - "FriendPickerSheet"
Cohesion: 0.35
Nodes (5): .asPicked, FriendPickerSheet, .body, .full, PickedFriend

### Community 160 - "Color"
Cohesion: 0.15
Nodes (13): BarItem, .id, BarList, .body, DartChip, .body, .tint, HistoryHeroStyle (+5 more)

### Community 161 - "ProfileBadge"
Cohesion: 0.26
Nodes (9): ProfileBadge, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body, ProfilePhoto (+1 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "HistoryModeFilter"
Cohesion: 0.18
Nodes (11): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+3 more)

### Community 165 - "BiometryKind"
Cohesion: 0.25
Nodes (8): BiometryKind, .current, deviceCode, faceID, opticID, .symbol, touchID, .unlockTitle

### Community 166 - "StreakSheet"
Cohesion: 0.16
Nodes (12): .dateText, .streakToolbarButton, StreakDay, .id, StreakSheet, .body, .days, .hero (+4 more)

### Community 169 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 170 - "ClipFilter"
Cohesion: 0.29
Nodes (7): ClipFilter, all, .id, missing, ready, .symbol, .title

### Community 171 - "LogoutConfirmation"
Cohesion: 0.23
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 173 - "DartiqoAPI"
Cohesion: 0.10
Nodes (14): AccountUser, .fullName, APIError, badServer, .errorDescription, network, server, unauthorized (+6 more)

### Community 174 - ".chart"
Cohesion: 0.21
Nodes (9): Charts, TrainingChartsView, .body, .points, TrainingDayPoint, .id, TrainingPlanView, .body (+1 more)

### Community 176 - ".body"
Cohesion: 0.18
Nodes (7): SettingsButtonRow, .body, SettingsFootnote, .body, SettingsInfoRow, .body, .body

### Community 177 - "CodingKeys"
Cohesion: 0.18
Nodes (11): CodingKeys, activeMatchId, career, finance, nextTournament, pendingDecision, player, rankings (+3 more)

### Community 178 - "SettingsRowLayout"
Cohesion: 0.25
Nodes (9): SettingsLink, .body, SettingsMenuRow, .body, SettingsRowLayout, SettingsToggleRow, .body, SettingsValue (+1 more)

### Community 179 - "RivalSummary"
Cohesion: 0.40
Nodes (4): ProfileHeadToHeadCard, .body, .total, RivalSummary

### Community 180 - "MatchSettingsSheet"
Cohesion: 0.27
Nodes (5): MatchSettingsSheet, .averageSection, .extraNumbersSection, .scope, .settingsSheet

### Community 181 - "SettingsView.swift"
Cohesion: 0.24
Nodes (9): RulesView, .body, SettingsFormPage, .body, XPInfoSheet, .body, XPInfoView, .body (+1 more)

### Community 182 - "ProfileView"
Cohesion: 0.28
Nodes (5): ProfileHero, .memberSince, ProfileRows, ProfileView, .body

### Community 183 - "AvatarPressStyle"
Cohesion: 0.25
Nodes (4): AvatarPressStyle, ProfileCardButtonStyle, .body, ProfileRowButtonStyle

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

### Community 190 - "SettingsView"
Cohesion: 0.25
Nodes (6): SettingsView, .accountValue, .appearanceTitle, .calibrationValue, .graceTitle, .lockGraceSelection

### Community 191 - "ProfileView.swift"
Cohesion: 0.15
Nodes (16): FriendFace, .body, .tint, ProfileChrome, ProfileDotGrid, .body, ProfileDotTile, ProfileHeroBackground (+8 more)

### Community 192 - "ProfileFriendsCard"
Cohesion: 0.46
Nodes (3): ProfileFriendsCard, .body, .empty

### Community 193 - "H2HOutcome"
Cohesion: 0.29
Nodes (7): H2HOutcome, draw, .id, loss, .short, .title, win

### Community 195 - "XPBreakdownRow"
Cohesion: 0.43
Nodes (6): .body, .body, XPBreakdownRow, .signedText, XPBreakdownSheet, .body

### Community 196 - ".dismiss"
Cohesion: 0.40
Nodes (3): .toolbar, .body, .confirmBar

### Community 197 - "BotPortrait"
Cohesion: 0.29
Nodes (5): .hero, BotPortrait, .body, .corner, .info

### Community 198 - "Mode"
Cohesion: 0.29
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

### Community 199 - "CalibrationPage"
Cohesion: 0.47
Nodes (4): CalibrationPage, .calibration, .mapped, .statusCard

### Community 200 - "VoiceListenError"
Cohesion: 0.40
Nodes (5): VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable, recordFailed

### Community 202 - "AppSection"
Cohesion: 0.40
Nodes (5): AppSection, games, home, play, training

### Community 203 - "PushRegistrar.swift"
Cohesion: 0.40
Nodes (4): Notification.Name, FirebaseCore, FirebaseMessaging, UserNotifications

### Community 204 - "Status"
Cohesion: 0.33
Nodes (6): Status, denied, idle, ready, requesting, unavailable

### Community 205 - "SocialProvider"
Cohesion: 0.50
Nodes (4): SocialProvider, apple, google, .title

### Community 206 - "SettingsDivider"
Cohesion: 0.67
Nodes (3): SettingsDivider, .body, .body

### Community 207 - "StatsView.swift"
Cohesion: 0.06
Nodes (45): GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill, practice (+37 more)

### Community 213 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

## Knowledge Gaps
- **1078 isolated node(s):** `all`, `wins`, `losses`, `.id`, `.symbol` (+1073 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1464 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **19 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `AppStore`, `MatchView`, `Decodable`, `Dart`, `SegmentRoseChart`, `TrainingModels.swift`, `SetupView`, `CareerStore`, `NormPoint`, `GhostOffer`, `TrainingRun`, `FriendLink`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `Decodable`, `BotPlayingStyle`, `Match`, `VisitLog`, `View`, `CareerOverviewView.swift`, `DartiqoAccount`, `MatchDetailView`, `BoardTrack`, `TrainingSession`, `CareerMoneyView`, `CameraSession`, `CareerMatchResult`, `SetupView.swift`, `.caption`, `TrainingHomeView`, `TrainingKind`, `Aim`, `DartiqoAPI`, `LegCeremonyView`, `Visit`, `.award`, `SetupDraft`, `HeadToHeadStandingView`, `OnlineMatchLink`, `CareerText`, `Int`, `Checkout`, `BotChoice`, `CommentaryCue`, `RivalRow`, `HistoryView`, `BotProfile`, `TrainingGoal`, `VoiceScoreListener`, `OnlineSession`, `TrainingCategory`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `PlayTime`, `CareerTournamentDetail`, `NormPoint`, `DoubleInsight`, `PushRegistrar`, `.body`, `TrainingDefinition`, `CoinTossView`, `OnlineHomeView`, `CheckoutStats`, `Int`, `ClassicTrainingSetupView`, `CommentaryTakeRecorder`, `CareerAvatar`, `HeadToHeadPregameView`, `MatchScoreBanner`, `Profile`, `OnlineRules`, `GhostKind`, `ContributionGrid`, `BullOffView`, `Theme`, `OnlineRoomView`, `CaseIterable`, `CelebrationFillGIF`, `LiveMatchState`, `MatchCompletionLedger`, `TrainingXPBreakdown`, `MatchLiveActivity`, `View`, `Commentator`, `TrainingCenterView`, `MatchLiveActivityWidget.swift`, `MatchTabAccessory`, `RivalKey`, `DateRangeSheet`, `DirectoryPerson`, `FriendRecordView`, `Coordinator`, `.body`, `AvatarPicker`, `.feedback`, `Int`, `ThrowRow`, `LoginView.swift`, `CodingKeys`, `AverageScope`, `AppIconPicker`, `MakersNoteView.swift`, `HistoryResultFilter`, `MatchLiveActivityViews.swift`, `ButtonStyle`, `ScoreEntryError`, `ProfileSummary`, `Theme`, `Probe`, `.body`, `CommentaryLibrary`, `GameMode`, `.custom`, `.tapHaptic`, `SeatDraft`, `ContentState`, `VisitDetailView`, `CompareRow`, `PlayTimeActivityCalendar`, `GameConfig`, `CodingKeys`, `BotLevel`, `.feedback`, `OnlineHistoryRecord`, `PlayTimeLabel`, `Theme.swift`, `.tasks`, `CodingKeys`, `Commentator`, `Kind`, `HomeHero`, `FriendPickerSheet`, `Color`, `ProfileBadge`, `StatsPeriod`, `HistoryModeFilter`, `BiometryKind`, `StreakSheet`, `CommentaryCueTests`, `.player`, `ClipFilter`, `DartiqoAPI`, `.chart`, `.body`, `CodingKeys`, `SettingsRowLayout`, `RivalSummary`, `SettingsView.swift`, `ProfileView`, `CheckoutStatsView`, `Level`, `CodingKeys`, `SettingsView`, `ProfileView.swift`, `ProfileFriendsCard`, `H2HOutcome`, `HomeActivityCard`, `XPBreakdownRow`, `Mode`, `CalibrationPage`, `VoiceListenError`, `SocialProvider`, `StatsView.swift`, `MatchScoreboard`, `MatchClock`?**
  _High betweenness centrality (0.511) - this node is a cross-community bridge._
- **Are the 114 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 114 INFERRED edges - model-reasoned connections that need verification._
- **What connects `all`, `wins`, `losses` to the rest of the system?**
  _1078 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `AppStore` be split into smaller, more focused modules?**
  _Cohesion score 0.04929292929292929 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `Double` to `AppStore`, `MatchView`, `Decodable`, `Dart`, `SegmentRoseChart`, `TrainingModels.swift`, `NormPoint`, `GhostOffer`, `TrainingRun`, `FriendLink`, `ManualScorePad`, `DartWatch`, `Decodable`, `BotPlayingStyle`, `BoardCalibrationTests`, `View`, `MatchDetailView`, `BoardTrack`, `CareerMoneyView`, `Foundation`, `CameraSession`, `CareerMatchResult`, `SetupView.swift`, `.caption`, `TrainingKind`, `Aim`, `LegCeremonyView`, `.multiply`, `Visit`, `.award`, `SetupDraft`, `.makePacket`, `HeadToHeadStandingView`, `BotChoice`, `CommentaryCue`, `BotProfile`, `BoardDetector`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `PlayTime`, `CareerTournamentDetail`, `NormPoint`, `LaunchDust`, `DoubleInsight`, `.body`, `CoinTossView`, `CheckoutStats`, `Int`, `ClassicTrainingSetupView`, `CareerAvatar`, `HeadToHeadPregameView`, `DartSample`, `OnlineRules`, `ContributionGrid`, `LiveMatchState`, `ScoringSetup`, `MatchCompletionLedger`, `Commentator`, `LoginView.swift`, `ButtonStyle`, `ProfileSummary`, `.body`, `.custom`, `SeatDraft`, `LaunchView`, `.reading`, `MatchSavedSplash`, `CompareRow`, `BotLevel`, `HomeHero`, `BotStatistics`, `.chart`, `Level`, `ProfileDotPulse`, `CalibrationPage`, `StatsView.swift`?**
  _High betweenness centrality (0.153) - this node is a cross-community bridge._
- **Are the 23 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 23 INFERRED edges - model-reasoned connections that need verification._
- **Should `MatchView` be split into smaller, more focused modules?**
  _Cohesion score 0.043670886075949364 - nodes in this community are weakly interconnected._