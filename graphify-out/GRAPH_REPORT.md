# Graph Report - home-screen-profile-redesign-87c5d7  (2026-12-02)

## Corpus Check
- 192 files · ~269,160 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 12 file(s) not represented in the graph (top: .plist 6, (none) 1, .entitlements 1)

## Summary
- 5739 nodes · 17370 edges · 194 communities (174 shown, 20 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1679 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `31ab59f3`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- TrainingCenterView
- .applyVisitHold
- AppStore
- Dart
- SegmentRoseChart
- Equatable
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
- CareerPlayerDetail
- BotPlayingStyle
- Int
- BoardCalibrationTests
- VisitLog
- CoinTossView
- CareerOverviewView.swift
- DartiqoAccount
- Int
- BoardTrack
- TrainingPlayView
- CareerMoneyView
- Foundation
- CameraSession
- CareerMatchResult
- SetupView.swift
- .caption
- CareerAPI
- TrainingHomeView
- TrainingKind
- Aim
- .body
- LegCeremonyView
- .make
- GameConfig
- .award
- MatchSavedSplash
- FriendsView
- HeadToHeadStandingView
- OnlineMatchLink
- CareerText
- Int
- Checkout
- CareerCreateView
- ClipFilter
- RivalRow
- HistoryView
- BotProfile
- TrainingGoal
- VoiceScoreListener
- OnlineMatch
- BoardDetector
- SetupStep
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- PlayTime
- CareerTournamentDetail
- BoardCalibration
- GhostKind
- DoubleInsight
- TapOrHoldControl
- PushRegistrar
- Decodable
- Dartiqo
- DecidingLegStarterView
- CelebrationFillGIF
- CheckoutStats
- View
- ClassicTrainingSetupView
- CommentaryTakeRecorder
- .data
- Coordinator
- HeadToHeadPregameView
- Transaction
- Profile
- DartSample
- OnlineHomeView
- FriendEditView
- GhostKind
- ContributionGrid
- BullOffView
- TrainingGoal
- OnlineRoomView
- .adoptLocalServer
- OptionSwitcher
- LiveMatchState
- ScoringSetup
- MatchCompletionLedger
- TrainingXPBreakdown
- MatchLiveActivity
- DirectoryPerson
- Commentator
- CareerRankingPage
- MatchLiveActivityWidget.swift
- MatchTabAccessory
- RivalKey
- DateRangeSheet
- TrainingCatalog
- FriendRecordView
- .pauseHero
- CommentaryCueTests
- AvatarPicker
- .feedback
- Int
- VoiceScoreListener.swift
- LoginView.swift
- CodingKeys
- AverageScope
- AppIconPicker
- MakersNoteView.swift
- CodingKeys
- MatchLiveActivityViews.swift
- .tapHaptic
- ScoreEntryError
- ProfileSummary
- InactivityLockTests
- TrainingSetupView
- Probe
- TrainingFeedback
- SettingsView.swift
- CommentaryLibrary
- GameMode
- .custom
- LobbyCard
- PopGestureLock
- CheckoutStatsView
- LaunchView
- HistoryRowPlace
- ContentState
- .reading
- OnlineHistoryRecord
- .match
- AvatarFace
- PlayTimeActivityCalendar
- CodingKeys
- CodingKeys
- BotLevel
- PlayerStatsSheetController
- String
- PlayTimeLabel
- PreviewSupport
- Theme.swift
- .tasks
- SwiftUI
- FriendPickerSheet
- TouchDownControl
- Match
- Kind
- SwiftUI
- H2HOutcome
- HomeHero
- QuickPlaySheet
- Status
- ProfileBadge
- AvatarMorph
- StatsPeriod
- Kind
- ButtonStyle
- StreakSheet
- ShakeView
- CommentaryCue
- OnlineSession
- OnlineMatchDecodeTests.swift
- LogoutConfirmation
- Equatable
- .chart
- PlayerStatsView.swift
- MatchDetailPage
- CodingKeys
- .player
- RivalSummary
- SettingsView
- Level
- MatchSettingsSheet
- ProfileView
- MatchLiveActivityWidget
- CodingKeys
- ProfileDotPulse
- ProfileFriendsCard
- CaseIterable
- Phase
- BotPortrait
- GameOutcome
- MatchScoreboard
- MatchClock
- README.md

## God Nodes (most connected - your core abstractions)
1. `Dart` - 324 edges
2. `AppStore` - 295 edges
3. `MatchView` - 232 edges
4. `SetupView` - 170 edges
5. `Theme` - 86 edges
6. `OutRule` - 80 edges
7. `StoredData` - 79 edges
8. `GameConfig` - 74 edges
9. `SetupDraft` - 72 edges
10. `TrainingPlayView` - 67 edges

## Surprising Connections (you probably didn't know these)
- `.body` --calls--> `Transaction`  [INFERRED]
  Dartiqo/Features/Career/CareerAvatar.swift → Dartiqo/Data/Online/CareerModels.swift
- `.body` --calls--> `Transaction`  [INFERRED]
  Dartiqo/Features/Play/SetupView.swift → Dartiqo/Data/Online/CareerModels.swift
- `.body` --calls--> `MatchView`  [INFERRED]
  Dartiqo/Features/Online/OnlineRoomView.swift → Dartiqo/Features/Match/MatchView.swift
- `CompactScore` --references--> `String`  [EXTRACTED]
  DartiqoLiveActivity/MatchLiveActivityWidget.swift → Dartiqo/Features/Career/CareerTournamentView.swift
- `.winnerMark` --calls--> `Avatar`  [INFERRED]
  Dartiqo/Features/Match/MatchView.swift → Dartiqo/Design/Theme.swift

## Import Cycles
- None detected.

## Communities (194 total, 20 thin omitted)

### Community 0 - "TrainingCenterView"
Cohesion: 0.14
Nodes (13): TrainingSuggestion, .id, TrainingCategory, .tileColors, TrainingCenterView, .divider, .header, .progressCard (+5 more)

### Community 1 - ".applyVisitHold"
Cohesion: 0.11
Nodes (4): .body, .matchPrompts, .matchToolbar, .screen

### Community 2 - "AppStore"
Cohesion: 0.05
Nodes (30): MainTabView, .content, AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .commentator (+22 more)

### Community 3 - "Dart"
Cohesion: 0.06
Nodes (13): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .score, .targets (+5 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.07
Nodes (25): triples, singles, Path, .body, BoardFace, BoardInteractionModifier, TouchDartboard, .body (+17 more)

### Community 5 - "Equatable"
Cohesion: 0.07
Nodes (53): H2HFormPoint, ClockStyle, any, .id, .title, AchievementUnlock, AimTally, .id (+45 more)

### Community 6 - "SetupView"
Cohesion: 0.03
Nodes (64): BotChoice, .isCustom, ResolvedBot, .isCustom, GamePreset, SeatDraft, .ghostSeat, SetupDraft (+56 more)

### Community 7 - "CareerStore"
Cohesion: 0.06
Nodes (25): CareerProfileView, .body, .cost, .equipmentSection, .trophies, CareerShellView, .body, Tab (+17 more)

### Community 8 - "NormPoint"
Cohesion: 0.06
Nodes (25): CalibrationPoints, NormPoint, .isUsable, VisionFrame, .bufferAspect, .cropsSides, .previewAspect, BoardCalibrationView (+17 more)

### Community 9 - "GhostOffer"
Cohesion: 0.08
Nodes (25): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+17 more)

### Community 10 - "Double"
Cohesion: 0.09
Nodes (14): BoardRings, Double, Homography, LinearSolve, PlaneFit, BoardLabels, BoardRefiner, Crossing (+6 more)

### Community 11 - "TrainingRun"
Cohesion: 0.23
Nodes (6): idealScoringDart(), TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult

### Community 12 - "FriendLink"
Cohesion: 0.13
Nodes (16): FriendBook, FriendLink, FriendActionButton, .body, FriendDirectory, .ready, FriendInboxView, .body (+8 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (40): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, InstantPressButton (+32 more)

### Community 14 - "DartWatch"
Cohesion: 0.08
Nodes (10): BoardGrid, DartAxis, Pose, DartBlobs, Tip, DartWatch, .isHoldingDart, .isIdle (+2 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.05
Nodes (32): VoiceScoreMode, darts, .id, .title, total, ScoringSurface, board, camera (+24 more)

### Community 16 - "CareerPlayerDetail"
Cohesion: 0.14
Nodes (13): CareerPlayerDetail, Attributes, Real, CareerStats, PhotoCredit, CareerAvatar, .body, .hue (+5 more)

### Community 17 - "BotPlayingStyle"
Cohesion: 0.06
Nodes (20): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotPlayingStyle, aggressive, balanced (+12 more)

### Community 18 - "Int"
Cohesion: 0.17
Nodes (5): BoardDetailSelection, .id, BoardStats, .total, PanelChip

### Community 19 - "BoardCalibrationTests"
Cohesion: 0.10
Nodes (10): BoardMapper, .isReady, .quality, CalibrationQuality, BoardGeometry, .verifySections, .body, BoardCalibrationTests (+2 more)

### Community 20 - "VisitLog"
Cohesion: 0.07
Nodes (32): czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine, Kind (+24 more)

### Community 21 - "CoinTossView"
Cohesion: 0.12
Nodes (19): Coin3D, .animatableData, .body, .showFront, CoinMedal, .body, coinShowsFront(), CoinTossPlayer (+11 more)

### Community 22 - "CareerOverviewView.swift"
Cohesion: 0.06
Nodes (38): NewsResponse, CareerNewsItem, .parts, CareerDateBadge, .body, CareerDateSheet, .body, CareerMeter (+30 more)

### Community 23 - "DartiqoAccount"
Cohesion: 0.12
Nodes (6): DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, MatchSync

### Community 24 - "Int"
Cohesion: 0.04
Nodes (73): BarItem, .id, BarList, .body, BoardLens, fields, heat, .id (+65 more)

### Community 25 - "BoardTrack"
Cohesion: 0.09
Nodes (19): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+11 more)

### Community 26 - "TrainingPlayView"
Cohesion: 0.08
Nodes (11): TrainingEngine, TrainingConfig, TrainingRecommendation, .id, TrainingSession, .trainingAccuracy, .trainingPlayed, TrainingHistoryMonth (+3 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (30): CareerFinance, PrizeMoney, Sponsor, CareerMoneyView, .body, Flow, .id, Point (+22 more)

### Community 28 - "Foundation"
Cohesion: 0.10
Nodes (7): BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, Gaussian, DartboardGeometry, DartThrowSimulator

### Community 29 - "CameraSession"
Cohesion: 0.06
Nodes (13): VisionMode, calibrate, score, .body, .cameraLayer, CameraPreview, PreviewView, .layerClass (+5 more)

### Community 30 - "CareerMatchResult"
Cohesion: 0.07
Nodes (20): sets, ForecastResponse, CareerForecast, CareerMatchView, .body, CareerMatchResult, .background, .body (+12 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.05
Nodes (45): ClosedRange, BullPins, .animatableData, .body, Pin, ChoiceCard, ChoicePill, .body (+37 more)

### Community 32 - ".caption"
Cohesion: 0.08
Nodes (25): .expanded, AppFont, .score, PrimaryButton, .header, .missing, .card, .body (+17 more)

### Community 33 - "CareerAPI"
Cohesion: 0.10
Nodes (9): CareerAPI, Empty, Failure, CareerAPIError, .errorDescription, CareerDraft, .isValid, .payload (+1 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.07
Nodes (33): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingHomeView (+25 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Aim"
Cohesion: 0.10
Nodes (25): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), resolvedLevel(), TrainingDeals, Aim, anyDouble (+17 more)

### Community 38 - "LegCeremonyView"
Cohesion: 0.08
Nodes (29): LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body, .checkoutCard (+21 more)

### Community 39 - ".make"
Cohesion: 0.19
Nodes (6): PlayerLevel, .growthLabel, TrainingAchievements, .level, .levelProgress, PlayerLevelTests

### Community 40 - "GameConfig"
Cohesion: 0.04
Nodes (39): .inputDescription, GameConfig, handicaps, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings (+31 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "MatchSavedSplash"
Cohesion: 0.12
Nodes (11): OneEightyCelebrationOverlay, .body, CameraHit, MatchSavedSplash, .backdrop, .badge, .body, .meshPoints (+3 more)

### Community 43 - "FriendsView"
Cohesion: 0.13
Nodes (12): FriendCopy, .subtitle, FriendsProfileEntry, .body, .incoming, .incomingLabel, FriendsView, .hub (+4 more)

### Community 44 - "HeadToHeadStandingView"
Cohesion: 0.07
Nodes (27): HeadToHeadStandingView, .body, .cardFill, .debutMark, .debutNote, .header, .headerStroke, .isAhead (+19 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.11
Nodes (10): .activeMatch, .botIsThrowing, .holdingBotVisit, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID (+2 more)

### Community 46 - "CareerText"
Cohesion: 0.07
Nodes (24): CalendarResponse, CareerText, CareerCalendarItem, .isMine, .month, CareerCalendarView, .body, .emptyText (+16 more)

### Community 47 - "Int"
Cohesion: 0.22
Nodes (6): Match, .summary, .playConfig, .rulesSummary, .scorePadNumbers, .config

### Community 48 - "Checkout"
Cohesion: 0.16
Nodes (8): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, straight

### Community 49 - "CareerCreateView"
Cohesion: 0.15
Nodes (8): CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body, .list, OpenCareer

### Community 50 - "ClipFilter"
Cohesion: 0.29
Nodes (7): ClipFilter, all, .id, missing, ready, .symbol, .title

### Community 51 - "RivalRow"
Cohesion: 0.09
Nodes (27): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .rivals (+19 more)

### Community 52 - "HistoryView"
Cohesion: 0.04
Nodes (50): .title, HistoryDeleteTarget, .id, match, training, HistoryModeFilter, all, game (+42 more)

### Community 53 - "BotProfile"
Cohesion: 0.20
Nodes (3): BotCheckoutEngine, BotProfile, BotTargetSelector

### Community 55 - "VoiceScoreListener"
Cohesion: 0.10
Nodes (3): RecorderFinishProxy, VoiceScoreListener, .isListening

### Community 56 - "OnlineMatch"
Cohesion: 0.11
Nodes (11): OnlineBoard, .thrownDarts, OnlineMatch, .isHost, .isLive, .isOpen, .isPublic, .you (+3 more)

### Community 57 - "BoardDetector"
Cohesion: 0.08
Nodes (19): CoreImage, CoreVideo, BoardFrameAnalyzer, ChromaPlane, FrameSnapshot, LumaGrid, VisionPacket, BoardDetection (+11 more)

### Community 58 - "SetupStep"
Cohesion: 0.22
Nodes (6): SetupStep, game, opening, rules, .title, .matchSummary

### Community 59 - "HeadToHead"
Cohesion: 0.12
Nodes (15): H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played, .recordLine (+7 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.11
Nodes (17): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmedChoice, .customDials, .heroSubtitle (+9 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.08
Nodes (20): .body, .actions, .confirmBar, .dismissDrag, ProfileZoom, .fullRect, Source, card (+12 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.12
Nodes (14): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, MatchPoint, .winRate, PlayerStatsView (+6 more)

### Community 63 - "PlayTime"
Cohesion: 0.20
Nodes (10): .monthBars, PlayTimeDetailView, .body, .kindBreakdown, .longestList, .weekdayBreakdown, .weekdayRows, .window (+2 more)

### Community 64 - "CareerTournamentDetail"
Cohesion: 0.15
Nodes (8): CareerTournamentDetail, Qualification, Reference, Array, CareerMatchRow, .body, CareerTournamentView, .body

### Community 65 - "BoardCalibration"
Cohesion: 0.08
Nodes (16): BoardAnchors, .outers, BoardCalibration, .anchors, .cameraSpace, .draft, .isCalibrated, .isCameraMapped (+8 more)

### Community 66 - "GhostKind"
Cohesion: 0.08
Nodes (24): GhostCategory, day, form, .id, match, record, smart, .title (+16 more)

### Community 67 - "DoubleInsight"
Cohesion: 0.07
Nodes (23): DoubleInsight, .id, .label, .percentText, .rate, DoubleTraining, TargetSeriesStats, .goalReachable (+15 more)

### Community 68 - "TapOrHoldControl"
Cohesion: 0.11
Nodes (6): TapOrHoldControl, Phase, dragged, held, pressing, TapOrHoldOverlay

### Community 69 - "PushRegistrar"
Cohesion: 0.09
Nodes (5): Notification.Name, PushRegistrar, FirebaseCore, FirebaseMessaging, UserNotifications

### Community 70 - "Decodable"
Cohesion: 0.07
Nodes (67): AbilityPreview, AchievementsResponse, ListResponse, MatchResponse, StateResponse, CareerCreated, Outcome, .isWin (+59 more)

### Community 72 - "DecidingLegStarterView"
Cohesion: 0.07
Nodes (26): Avatar, .body, Theme, DecidingLegStarterView, .body, Choice, bull, .id (+18 more)

### Community 74 - "CheckoutStats"
Cohesion: 0.11
Nodes (17): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+9 more)

### Community 75 - "View"
Cohesion: 0.05
Nodes (27): MatchColors, MatchView, .appIsActive, .botTaskKey, .ceremonyChromeGap, .clockRuns, .correctionPresented, .dartEditPresented (+19 more)

### Community 76 - "ClassicTrainingSetupView"
Cohesion: 0.12
Nodes (16): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, Setting, accuracy, checkoutHint (+8 more)

### Community 79 - "Coordinator"
Cohesion: 0.16
Nodes (4): ContactPicker, Coordinator, Draft, ImportedContact

### Community 80 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 81 - "Transaction"
Cohesion: 0.15
Nodes (4): Transaction, .id, TrainingStartBar, .body

### Community 83 - "DartSample"
Cohesion: 0.12
Nodes (8): CoreGraphics, DartLearning, DartSample, .cameraAccuracy, CalibrationDemo, Frame, .isOn, simd

### Community 84 - "OnlineHomeView"
Cohesion: 0.11
Nodes (14): OnlineLobby, .playRules, .playRules, OnlineHomeView, .body, .hall, .hallMenu, .lobbyList (+6 more)

### Community 85 - "FriendEditView"
Cohesion: 0.10
Nodes (18): Contacts, ContactsUI, fetchedAvatar(), FriendCreateView, .body, .canSave, Field, email (+10 more)

### Community 86 - "GhostKind"
Cohesion: 0.11
Nodes (14): GhostInfoSheet, .body, .intro, GhostPickerSheet, .body, .canConfirm, .catalogOffers, .confirmBar (+6 more)

### Community 87 - "ContributionGrid"
Cohesion: 0.16
Nodes (17): PlayTime, .activeDays, .busiestDay, Components, ContributionCell, .id, ContributionGrid, ContributionWeek (+9 more)

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "TrainingGoal"
Cohesion: 0.16
Nodes (11): TrainingPlans, TrainingGoal, average, checkouts, complete, consistency, doubles, .id (+3 more)

### Community 90 - "OnlineRoomView"
Cohesion: 0.09
Nodes (10): LobbyPanel, OnlineLiveMatch, .body, OnlineRoomView, .body, .leaveAction, .leaveTitle, .lobbyChrome (+2 more)

### Community 92 - "OptionSwitcher"
Cohesion: 0.18
Nodes (13): OptionSwitcher, .body, .chips, .clockGroup, .countUpGroup, .cricketNumbersGroup, .cricketScoringGroup, .inGroup (+5 more)

### Community 93 - "LiveMatchState"
Cohesion: 0.12
Nodes (15): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, Array, MatchUpload, Bot (+7 more)

### Community 95 - "MatchCompletionLedger"
Cohesion: 0.15
Nodes (12): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+4 more)

### Community 96 - "TrainingXPBreakdown"
Cohesion: 0.20
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 98 - "DirectoryPerson"
Cohesion: 0.26
Nodes (6): DirectoryPerson, .fullName, FriendFindView, .body, .localHits, .ready

### Community 99 - "Commentator"
Cohesion: 0.10
Nodes (17): .body, CommentaryCopy, CommentaryStudioLink, .body, .count, .fraction, .total, CommentatorOptionRow (+9 more)

### Community 100 - "CareerRankingPage"
Cohesion: 0.23
Nodes (10): CareerRankingPage, Row, .id, .movement, CareerMovement, .body, CareerRankingRow, .body (+2 more)

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 103 - "RivalKey"
Cohesion: 0.20
Nodes (3): RivalKey, .id, HeadToHeadTests

### Community 104 - "DateRangeSheet"
Cohesion: 0.17
Nodes (8): DateRangeSheet, .body, .calendarCard, .dayCount, .presets, .summary, .today, .weekdaySymbols

### Community 105 - "TrainingCatalog"
Cohesion: 0.19
Nodes (7): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, .soloTrainingIDs

### Community 106 - "FriendRecordView"
Cohesion: 0.13
Nodes (11): FriendBanner, .body, FriendCardModifier, .radius, .notices, FriendRecordView, .body, .name (+3 more)

### Community 107 - ".pauseHero"
Cohesion: 0.19
Nodes (3): CeremonyFade, .matchCovers, .pauseCoverPresented

### Community 109 - "AvatarPicker"
Cohesion: 0.24
Nodes (7): AvatarOption, AvatarPicker, .body, .index, .options, .selected, .startIndex

### Community 110 - ".feedback"
Cohesion: 0.10
Nodes (18): samples, CommentaryRecordView, .body, .canPlay, .clockText, .cueHeader, .micButton, .micCaption (+10 more)

### Community 111 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 112 - "VoiceScoreListener.swift"
Cohesion: 0.22
Nodes (7): AVFoundation, VoiceListenError, activationFailed, .errorDescription, recognizerUnavailable, recordFailed, Speech

### Community 113 - "LoginView.swift"
Cohesion: 0.08
Nodes (22): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+14 more)

### Community 114 - "CodingKeys"
Cohesion: 0.11
Nodes (18): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+10 more)

### Community 115 - "AverageScope"
Cohesion: 0.09
Nodes (22): AverageScope, both, .detail, hidden, .id, leg, match, perLeg (+14 more)

### Community 116 - "AppIconPicker"
Cohesion: 0.19
Nodes (15): AppIconPicker, .body, .dots, .icons, .selected, .status, DartiqoIcon, .current (+7 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.15
Nodes (11): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, .portrait (+3 more)

### Community 118 - "CodingKeys"
Cohesion: 0.22
Nodes (9): CodingKeys, doubleIn, format, legsToWin, mode, options, outRule, setsToWin (+1 more)

### Community 119 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 120 - ".tapHaptic"
Cohesion: 0.19
Nodes (12): .body, HomeView, .actionGrid, .averageText, .body, .completionText, .profileRow, .streakToolbarButton (+4 more)

### Community 121 - "ScoreEntryError"
Cohesion: 0.12
Nodes (15): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+7 more)

### Community 122 - "ProfileSummary"
Cohesion: 0.15
Nodes (18): Milestone, .id, MilestonesView, .body, ProfileCardButtonStyle, ProfileChrome, ProfileGroup, .body (+10 more)

### Community 123 - "InactivityLockTests"
Cohesion: 0.11
Nodes (11): RootView, .body, .contentReady, .guestBound, .hidesContentInBackground, .needsBiometricGate, .lockGrace, InactivityLock (+3 more)

### Community 124 - "TrainingSetupView"
Cohesion: 0.29
Nodes (4): TrainingSetupView, .cricketDefaults, .ghost, .options

### Community 125 - "Probe"
Cohesion: 0.12
Nodes (3): LocalServerDiscovery, Probe, Network

### Community 126 - "TrainingFeedback"
Cohesion: 0.22
Nodes (9): TrainingFeedback, advance, bust, checkout, halved, hit, life, miss (+1 more)

### Community 127 - "SettingsView.swift"
Cohesion: 0.05
Nodes (57): Commentator, custom, .id, system, .title, CalibrationPage, .body, .calibration (+49 more)

### Community 129 - "GameMode"
Cohesion: 0.17
Nodes (11): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+3 more)

### Community 130 - ".custom"
Cohesion: 0.18
Nodes (4): BotDifficulty, Blend, BotThrowModel, .shownLevel

### Community 131 - "LobbyCard"
Cohesion: 0.23
Nodes (7): AnimatedLogo, .body, HomeHeroBackground, .body, .wideCards, LobbyCard, .body

### Community 133 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 134 - "LaunchView"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 135 - "HistoryRowPlace"
Cohesion: 0.17
Nodes (6): HistoryCardStyle, HistoryGroupRowStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 136 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 137 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 138 - "OnlineHistoryRecord"
Cohesion: 0.26
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 140 - "AvatarFace"
Cohesion: 0.36
Nodes (4): AvatarArtwork, AvatarFace, .body, .content

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.40
Nodes (4): PlayTimeActivityCalendar, .body, MonthGroup, .visibleHint

### Community 142 - "CodingKeys"
Cohesion: 0.29
Nodes (6): CodingKeys, invites, lobbies, lobbyInvites, match, message

### Community 143 - "CodingKeys"
Cohesion: 0.20
Nodes (10): CodingKeys, email, first, id, last, matchCompletion, photo, profileRevision (+2 more)

### Community 144 - "BotLevel"
Cohesion: 0.15
Nodes (12): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+4 more)

### Community 146 - "String"
Cohesion: 0.13
Nodes (10): VoiceScoreCommand, bust, darts, total, VoiceScoreParser, String, .nilIfEmpty, ProfileSectionHeader (+2 more)

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "PreviewSupport"
Cohesion: 0.16
Nodes (7): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, .sampleTraining, View

### Community 149 - "Theme.swift"
Cohesion: 0.14
Nodes (11): DartboardArt, .body, EmptyCard, .body, Eyebrow, .body, StatTile, .body (+3 more)

### Community 150 - ".tasks"
Cohesion: 0.23
Nodes (9): DailyChallengeSheet, .body, HomeCell, .body, .dailyToolbarButton, .moreGroup, TrainingDaily, TrainingDailyTask (+1 more)

### Community 151 - "SwiftUI"
Cohesion: 0.16
Nodes (8): Combine, EnvironmentValues, OneEightyCelebration, TrainingColors, .resultXPBanner, ImageIO, SwiftUI, UIKit

### Community 152 - "FriendPickerSheet"
Cohesion: 0.35
Nodes (5): .asPicked, FriendPickerSheet, .body, .full, PickedFriend

### Community 154 - "Match"
Cohesion: 0.06
Nodes (10): ActivityKit, BotStatistics, Match, .dartLimitRounds, Match, .currentDarts, .liveProjection, ScoringRules (+2 more)

### Community 155 - "Kind"
Cohesion: 0.13
Nodes (11): Kind, .detail, friends, .id, online, .symbol, .title, training (+3 more)

### Community 156 - "SwiftUI"
Cohesion: 0.07
Nodes (20): AppSection, games, home, play, training, DartiqoPersonHit, JSONDocument, .readableContentTypes (+12 more)

### Community 157 - "H2HOutcome"
Cohesion: 0.29
Nodes (7): H2HOutcome, draw, .id, loss, .short, .title, win

### Community 158 - "HomeHero"
Cohesion: 0.14
Nodes (17): CountingNumber, .animatableData, .body, FeaturePreview, .body, HomeDots, .body, HomeHero (+9 more)

### Community 159 - "QuickPlaySheet"
Cohesion: 0.21
Nodes (6): HomeActivityCard, .body, QuickPlayOption, QuickPlaySheet, .body, .options

### Community 160 - "Status"
Cohesion: 0.33
Nodes (6): Status, denied, idle, ready, requesting, unavailable

### Community 161 - "ProfileBadge"
Cohesion: 0.22
Nodes (10): AvatarPressStyle, ProfileBadge, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body (+2 more)

### Community 162 - "AvatarMorph"
Cohesion: 0.47
Nodes (3): AvatarMorph, .animatableData, .body

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 164 - "Kind"
Cohesion: 0.40
Nodes (5): Kind, gallery, initials, photo, symbol

### Community 166 - "StreakSheet"
Cohesion: 0.24
Nodes (8): .dateText, StreakDay, .id, StreakSheet, .body, .days, .streak, .todayDone

### Community 167 - "ShakeView"
Cohesion: 0.21
Nodes (3): ShakeDetector, ShakeView, .canBecomeFirstResponder

### Community 168 - "CommentaryCue"
Cohesion: 0.08
Nodes (25): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+17 more)

### Community 169 - "OnlineSession"
Cohesion: 0.11
Nodes (9): OnlineLobbySettings, .invitesSection, OnlineJoinView, .body, .codeField, .complete, .joinBar, OnlineSession (+1 more)

### Community 171 - "LogoutConfirmation"
Cohesion: 0.23
Nodes (4): AccountView, .body, LogoutConfirmation, View

### Community 173 - "Equatable"
Cohesion: 0.08
Nodes (20): AccountUser, .fullName, AccountXP, APIError, badServer, .errorDescription, network, server (+12 more)

### Community 174 - ".chart"
Cohesion: 0.43
Nodes (5): TrainingChartsView, .body, .points, TrainingDayPoint, .id

### Community 175 - "PlayerStatsView.swift"
Cohesion: 0.19
Nodes (8): Charts, BlockLabelStyle, HeatmapView, .body, .playTime, PlayTimeCard, .body, playTimeFact()

### Community 176 - "MatchDetailPage"
Cohesion: 0.33
Nodes (6): MatchDetailPage, board, .id, overview, stats, .title

### Community 177 - "CodingKeys"
Cohesion: 0.18
Nodes (11): CodingKeys, activeMatchId, career, finance, nextTournament, pendingDecision, player, rankings (+3 more)

### Community 178 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 179 - "RivalSummary"
Cohesion: 0.29
Nodes (5): ProfileHeadToHeadCard, .body, .total, ProfilePhoto, RivalSummary

### Community 180 - "SettingsView"
Cohesion: 0.20
Nodes (7): SettingsView, .accountValue, .appearanceTitle, .calibrationValue, .graceTitle, .lockGraceSelection, .profile

### Community 181 - "Level"
Cohesion: 0.25
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 182 - "MatchSettingsSheet"
Cohesion: 0.27
Nodes (5): MatchSettingsSheet, .averageSection, .extraNumbersSection, .scope, .settingsSheet

### Community 184 - "ProfileView"
Cohesion: 0.16
Nodes (11): ProfileHero, .memberSince, ProfileHeroBackground, .body, .glow, ProfileInfoRow, .body, ProfileRowLabel (+3 more)

### Community 185 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 187 - "CodingKeys"
Cohesion: 0.18
Nodes (8): CodingKeys, clockTarget, legs, marks, opened, points, remaining, rounds

### Community 191 - "ProfileDotPulse"
Cohesion: 0.16
Nodes (8): FriendFace, .body, .tint, ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile

### Community 192 - "ProfileFriendsCard"
Cohesion: 0.39
Nodes (4): .yearMonthTotals, ProfileFriendsCard, .body, .empty

### Community 195 - "CaseIterable"
Cohesion: 0.05
Nodes (37): TrainingCategory, accuracy, adaptive, checkout, daily, doubles, endurance, .id (+29 more)

### Community 196 - "Phase"
Cohesion: 0.29
Nodes (7): Phase, askingPermission, idle, listening, preparing, recognizing, unavailable

### Community 197 - "BotPortrait"
Cohesion: 0.29
Nodes (5): .hero, BotPortrait, .body, .corner, .info

### Community 207 - "GameOutcome"
Cohesion: 0.06
Nodes (40): GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill, practice (+32 more)

### Community 213 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

## Knowledge Gaps
- **1081 isolated node(s):** `target`, `accuracy`, `level`, `checkoutHint`, `descent` (+1076 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1461 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **20 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `TrainingCenterView`, `AppStore`, `Dart`, `SegmentRoseChart`, `Equatable`, `SetupView`, `CareerStore`, `NormPoint`, `GhostOffer`, `TrainingRun`, `FriendLink`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `CareerPlayerDetail`, `BotPlayingStyle`, `Int`, `BoardCalibrationTests`, `VisitLog`, `CoinTossView`, `CareerOverviewView.swift`, `DartiqoAccount`, `Int`, `BoardTrack`, `TrainingPlayView`, `CareerMoneyView`, `CareerMatchResult`, `SetupView.swift`, `.caption`, `CareerAPI`, `TrainingHomeView`, `TrainingKind`, `Aim`, `.body`, `LegCeremonyView`, `.make`, `GameConfig`, `.award`, `FriendsView`, `HeadToHeadStandingView`, `OnlineMatchLink`, `CareerText`, `Int`, `Checkout`, `CareerCreateView`, `ClipFilter`, `RivalRow`, `HistoryView`, `BotProfile`, `TrainingGoal`, `VoiceScoreListener`, `OnlineMatch`, `SetupStep`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `PlayTime`, `CareerTournamentDetail`, `BoardCalibration`, `GhostKind`, `DoubleInsight`, `PushRegistrar`, `Decodable`, `DecidingLegStarterView`, `CelebrationFillGIF`, `CheckoutStats`, `View`, `ClassicTrainingSetupView`, `CommentaryTakeRecorder`, `.data`, `Coordinator`, `HeadToHeadPregameView`, `Transaction`, `Profile`, `OnlineHomeView`, `FriendEditView`, `GhostKind`, `ContributionGrid`, `BullOffView`, `TrainingGoal`, `OnlineRoomView`, `.adoptLocalServer`, `OptionSwitcher`, `LiveMatchState`, `MatchCompletionLedger`, `TrainingXPBreakdown`, `MatchLiveActivity`, `DirectoryPerson`, `Commentator`, `CareerRankingPage`, `MatchLiveActivityWidget.swift`, `MatchTabAccessory`, `RivalKey`, `DateRangeSheet`, `TrainingCatalog`, `FriendRecordView`, `.pauseHero`, `CommentaryCueTests`, `AvatarPicker`, `.feedback`, `Int`, `VoiceScoreListener.swift`, `LoginView.swift`, `CodingKeys`, `AverageScope`, `AppIconPicker`, `MakersNoteView.swift`, `CodingKeys`, `MatchLiveActivityViews.swift`, `.tapHaptic`, `ScoreEntryError`, `ProfileSummary`, `TrainingSetupView`, `Probe`, `TrainingFeedback`, `SettingsView.swift`, `CommentaryLibrary`, `GameMode`, `.custom`, `LobbyCard`, `CheckoutStatsView`, `ContentState`, `OnlineHistoryRecord`, `AvatarFace`, `PlayTimeActivityCalendar`, `CodingKeys`, `CodingKeys`, `BotLevel`, `PlayTimeLabel`, `Theme.swift`, `.tasks`, `FriendPickerSheet`, `Kind`, `SwiftUI`, `H2HOutcome`, `HomeHero`, `QuickPlaySheet`, `ProfileBadge`, `StatsPeriod`, `Kind`, `StreakSheet`, `CommentaryCue`, `OnlineSession`, `Equatable`, `.chart`, `PlayerStatsView.swift`, `MatchDetailPage`, `CodingKeys`, `.player`, `RivalSummary`, `SettingsView`, `Level`, `ProfileView`, `CodingKeys`, `ProfileDotPulse`, `ProfileFriendsCard`, `CaseIterable`, `Phase`, `GameOutcome`, `MatchScoreboard`, `MatchClock`?**
  _High betweenness centrality (0.557) - this node is a cross-community bridge._
- **Are the 114 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 114 INFERRED edges - model-reasoned connections that need verification._
- **What connects `target`, `accuracy`, `level` to the rest of the system?**
  _1081 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `TrainingCenterView` be split into smaller, more focused modules?**
  _Cohesion score 0.1383399209486166 - nodes in this community are weakly interconnected._
- **Why does `Dart` connect `Dart` to `.applyVisitHold`, `SegmentRoseChart`, `Equatable`, `NormPoint`, `GhostOffer`, `Double`, `TrainingRun`, `OnlineHistoryRecord`, `ManualScorePad`, `.match`, `TrainingPlayView`, `BotPlayingStyle`, `String`, `BoardCalibrationTests`, `Int`, `VisitLog`, `Int`, `TrainingPlayView`, `Match`, `Foundation`, `SetupView.swift`, `TrainingHomeView`, `Aim`, `LegCeremonyView`, `GameConfig`, `.award`, `MatchSavedSplash`, `Equatable`, `OnlineMatchLink`, `Int`, `Checkout`, `PlayerStatsView.swift`, `BotProfile`, `OnlineMatch`, `HeadToHead`, `PlayerStatsView`, `BoardCalibration`, `Decodable`, `View`, `HeadToHeadPregameView`, `BullOffView`, `ScoringSetup`, `RivalKey`, `TrainingSetupView`?**
  _High betweenness centrality (0.116) - this node is a cross-community bridge._
- **Are the 23 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 23 INFERRED edges - model-reasoned connections that need verification._
- **Should `.applyVisitHold` be split into smaller, more focused modules?**
  _Cohesion score 0.10666666666666667 - nodes in this community are weakly interconnected._