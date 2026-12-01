# Graph Report - home-screen-profile-redesign-87c5d7  (2026-12-02)

## Corpus Check
- 192 files · ~267,263 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 12 file(s) not represented in the graph (top: .plist 6, (none) 1, .entitlements 1)

## Summary
- 5721 nodes · 17289 edges · 182 communities (161 shown, 21 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 1678 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `e3f7d729`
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
- NormPoint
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
- GameConfig
- .award
- SetupDraft
- .makePacket
- HeadToHeadStandingView
- OnlineMatchLink
- CareerText
- SeatDraft
- Checkout
- CareerPlayerDetail
- CommentaryCue
- RivalRow
- HistoryView
- BotProfile
- TrainingGoal
- VoiceScoreParser
- OnlineSession
- .start
- TrainingCategory
- HeadToHead
- BotPickerSheet
- ProfileZoom
- PlayerStatsView
- PlayTime
- CareerTournamentDetail
- CommentaryLibraryView
- LaunchDust
- DoubleInsight
- TapOrHoldControl
- PushRegistrar
- .body
- TrainingCenterView
- CoinTossView
- OnlineHomeView
- CheckoutStats
- Bool
- ClassicTrainingSetupView
- CommentaryTakeRecorder
- .data
- CareerAvatar
- HeadToHeadPregameView
- GameOutcome
- SwiftUI
- DartSample
- OnlineMatch
- .dismiss
- GhostKind
- ContributionGrid
- BullOffView
- TrainingLength
- OnlineRoomView
- .parse
- CelebrationFillGIF
- Dartiqo
- ScoringSetup
- MatchCompletionLedger
- TrainingXPBreakdown
- MatchLiveActivity
- CalibrationDemo
- H2HOutcome
- VoiceScoreCommand
- MatchLiveActivityWidget.swift
- MatchTabAccessory
- RivalKey
- DateRangeSheet
- Phase
- CommentaryLibrary
- LiveMatchState
- AvatarPicker
- CommentaryRecordView
- Int
- Field
- LoginView.swift
- CodingKeys
- AverageScope
- MakersNoteView.swift
- HistoryModeFilter
- MatchLiveActivityViews.swift
- ButtonStyle
- ScoreEntryError
- ProfileSummary
- InactivityLockTests
- Probe
- ZoomableDartboard
- SettingsView.swift
- GameMode
- TrainingDefinition
- .tapHaptic
- .adoptLocalServer
- QuickPlaySheet
- HistoryRowPlace
- ContentState
- .reading
- .progress
- PlayTimeActivityCalendar
- BotLevel
- OnlineHistoryRecord
- PlayTimeLabel
- PreviewSupport
- Theme.swift
- .tasks
- CommentatorOptionRow
- OptionSwitcher
- TouchDownControl
- .body
- PlayerStatsSheetController
- .discoverLocalServer
- HomeHero
- .progressThrowCard
- ProfileBadge
- XCTestCase
- StatsPeriod
- StreakSheet
- .player
- LogoutConfirmation
- CodingKeys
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
- ProfileDotPulse
- ProfileFriendsCard
- .feedback
- BiometryKind
- BotPortrait
- Mode
- ClipFilter
- .match
- BotStatistics
- Status
- MatchDetailPage
- MatchScoreboard
- SocialProvider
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

## Communities (182 total, 21 thin omitted)

### Community 0 - "AppStore"
Cohesion: 0.05
Nodes (33): .content, AppStore, .activeMatch, .activeTrainingSession, .boardCalibration, .boardMapper, .commentator, .currentTrainingPlan (+25 more)

### Community 1 - "MatchView"
Cohesion: 0.04
Nodes (39): Transaction, .id, CameraHit, CeremonyFade, MatchSavedSplash, .backdrop, .badge, .body (+31 more)

### Community 2 - "String"
Cohesion: 0.07
Nodes (33): CareerAPI, AbilityPreview, Empty, Failure, ForecastResponse, StateResponse, CareerAPIError, .errorDescription (+25 more)

### Community 3 - "Dart"
Cohesion: 0.05
Nodes (14): MatchOptions, .activeCricketNumbers, Dart, .id, .isValid, .label, .score, .targets (+6 more)

### Community 4 - "SegmentRoseChart"
Cohesion: 0.05
Nodes (40): triples, singles, Path, .body, BoardFace, BoardInteractionModifier, TouchDartboard, .body (+32 more)

### Community 5 - "Equatable"
Cohesion: 0.06
Nodes (51): TrainingPlans, AchievementUnlock, AimTally, .id, .rate, SegmentPick, list, rare (+43 more)

### Community 6 - "SetupView"
Cohesion: 0.04
Nodes (63): BotChoice, .isCustom, SetupDraft, .includesMe, SetupStep, game, opening, rules (+55 more)

### Community 7 - "CareerStore"
Cohesion: 0.06
Nodes (26): CareerMetric, .body, CareerProfileView, .body, .cost, .equipmentSection, .trophies, CareerShellView (+18 more)

### Community 8 - "NormPoint"
Cohesion: 0.06
Nodes (23): CalibrationPoints, VisionFrame, .bufferAspect, .cropsSides, .previewAspect, BoardCalibrationView, .body, .canSave (+15 more)

### Community 9 - "OutRule"
Cohesion: 0.09
Nodes (17): GhostMode, Row, .finishedAt, GhostOffer, .averageText, .displayName, .id, GhostStyleMemory (+9 more)

### Community 10 - "BoardDetector"
Cohesion: 0.09
Nodes (21): BoardFrameAnalyzer, Double, BoardDetection, .score, BoardDetector, Number, Ray, Run (+13 more)

### Community 11 - "TrainingRun"
Cohesion: 0.26
Nodes (5): TrainingAssignment, TrainingProjection, TrainingReplay, TrainingRun, LeaveResult

### Community 12 - "FriendLink"
Cohesion: 0.06
Nodes (38): FriendBook, FriendLink, FriendActionButton, .body, FriendBanner, .body, FriendCardModifier, .radius (+30 more)

### Community 13 - "ManualScorePad"
Cohesion: 0.06
Nodes (36): ClockProgressStrip, .accessibilityText, .body, CricketMarksCard, .body, DartEditSheet, .bedName, InstantPressButton (+28 more)

### Community 14 - "DartWatch"
Cohesion: 0.09
Nodes (10): BoardGrid, DartAxis, Pose, DartBlobs, Tip, DartWatch, .isHoldingDart, .isIdle (+2 more)

### Community 15 - "TrainingPlayView"
Cohesion: 0.09
Nodes (18): darts, TrainingPlayView, .bottomBar, .cameraReady, .canEditThrownDarts, .canUndo, .checkoutRemaining, .finished (+10 more)

### Community 16 - "Decodable"
Cohesion: 0.07
Nodes (64): AchievementsResponse, CalendarResponse, ListResponse, Outcome, .isWin, Result, Side, SimLeg (+56 more)

### Community 17 - "BotPlayingStyle"
Cohesion: 0.05
Nodes (24): Bot, BotCalibrationEngine, BotCalibrationReport, .averageError, .doubleError, BotDifficulty, Blend, BotPlayingStyle (+16 more)

### Community 18 - "Match"
Cohesion: 0.09
Nodes (7): BoardDetailSelection, .id, MatchColors, BoardStats, .total, .matchCovers, .progressSheet

### Community 19 - "BoardCalibrationTests"
Cohesion: 0.09
Nodes (5): BoardLabels, BoardGeometry, BoardCalibrationTests, Scene, .frame

### Community 20 - "VisitLog"
Cohesion: 0.07
Nodes (31): .shown, czechWord(), DartTile, .body, .tileFill, LegSheet, .id, ThrowLine (+23 more)

### Community 21 - "NormPoint"
Cohesion: 0.09
Nodes (15): BoardAnchors, .outers, .anchors, BoardMapper, .isReady, .quality, BoardRings, CalibrationQuality (+7 more)

### Community 22 - "CareerOverviewView.swift"
Cohesion: 0.06
Nodes (39): NewsResponse, CareerNewsItem, .parts, CareerDateBadge, .body, CareerDateSheet, .body, CareerDecisionCard (+31 more)

### Community 23 - "DartiqoAccount"
Cohesion: 0.06
Nodes (14): DartiqoApp, .body, DartiqoAccount, .api, .isSignedIn, Keys, .liveSharing, AccountUser (+6 more)

### Community 24 - "View"
Cohesion: 0.05
Nodes (55): BarItem, .id, BarList, .body, BoardLens, fields, heat, .id (+47 more)

### Community 25 - "BoardTrack"
Cohesion: 0.09
Nodes (20): BoardReadiness, aligned, edge, searching, BoardSolution, BoardTrack, .boardAnchors, .hasMap (+12 more)

### Community 26 - "TrainingSession"
Cohesion: 0.10
Nodes (10): DoubleTraining, TrainingEngine, TrainingConfig, TrainingSession, .trainingAccuracy, .trainingPlayed, .playTimeSoloSegments, .body (+2 more)

### Community 27 - "CareerMoneyView"
Cohesion: 0.08
Nodes (29): CareerFinance, PrizeMoney, CareerMoneyView, .body, Flow, .id, Point, .id (+21 more)

### Community 28 - "Foundation"
Cohesion: 0.06
Nodes (14): ActivityKit, CoreGraphics, BotThrowModel, BotFormEngine, BotVisitForm, BotGameController, SimulatedDart, DartboardGeometry (+6 more)

### Community 29 - "CameraSession"
Cohesion: 0.07
Nodes (9): .cameraLayer, CameraPreview, PreviewView, .layerClass, .videoPreviewLayer, CameraSession, .maxZoom, FrameRelay (+1 more)

### Community 30 - "CareerMatchResult"
Cohesion: 0.07
Nodes (24): sets, MatchResponse, CareerMatch, .finished, .isUserTurn, CareerMatchView, .body, CareerMatchResult (+16 more)

### Community 31 - "SetupView.swift"
Cohesion: 0.05
Nodes (46): ClosedRange, .coinPlayers, BullPins, .animatableData, .body, Pin, ChoiceCard, .body (+38 more)

### Community 32 - ".caption"
Cohesion: 0.05
Nodes (28): .expanded, AppFont, .score, .header, .missing, .card, PanelChip, .body (+20 more)

### Community 34 - "TrainingHomeView"
Cohesion: 0.07
Nodes (32): AVKit, TrainingClip, TrainingClipPage, .body, TrainingClipPlayer, .body, TrainingDemoBeat, TrainingHomeView (+24 more)

### Community 35 - "TrainingKind"
Cohesion: 0.04
Nodes (45): TrainingKind, around, average, bobs27, boss, bullScore, chaos, checkoutDescent (+37 more)

### Community 36 - "Aim"
Cohesion: 0.09
Nodes (25): easierAccuracy(), easierLimit(), easierLives(), easierNeed(), idealScoringDart(), resolvedLevel(), TrainingDeals, Aim (+17 more)

### Community 37 - "DartiqoAPI"
Cohesion: 0.10
Nodes (8): APIError, badServer, .errorDescription, network, server, unauthorized, DartiqoAPI, OnlineSnapshot

### Community 38 - "LegCeremonyView"
Cohesion: 0.10
Nodes (23): LegCeremony, LegCeremonyView, .accent, .averageSpoken, .background, .badge, .body, .checkoutCard (+15 more)

### Community 39 - "BoardCalibration"
Cohesion: 0.09
Nodes (13): BoardCalibration, .cameraSpace, .draft, .isCalibrated, .isCameraMapped, .tiltRatio, CameraHitChips, .body (+5 more)

### Community 40 - "GameConfig"
Cohesion: 0.05
Nodes (38): .inputDescription, GameConfig, .hasHandicap, .lengthDetail, .lengthLine, .playsSets, .settings, .shownLegs (+30 more)

### Community 41 - ".award"
Cohesion: 0.07
Nodes (21): MatchRewards, .averageBands, .checkoutBands, Venue, bot, ghost, local, online (+13 more)

### Community 42 - "SetupDraft"
Cohesion: 0.09
Nodes (23): ResolvedBot, .isCustom, Avatar, .header, .coinTossPlayers, .handicapOverview, SeatFace, .starterPicks (+15 more)

### Community 43 - ".makePacket"
Cohesion: 0.13
Nodes (11): CoreImage, CoreVideo, ChromaPlane, FrameSnapshot, LumaGrid, VisionMode, calibrate, score (+3 more)

### Community 44 - "HeadToHeadStandingView"
Cohesion: 0.07
Nodes (28): HeadToHeadStandingView, .boardsCard, .body, .cardFill, .debutMark, .debutNote, .header, .headerStroke (+20 more)

### Community 45 - "OnlineMatchLink"
Cohesion: 0.11
Nodes (10): .activeMatch, .botIsThrowing, .holdingBotVisit, OnlineMatchLink, .canUndoCareerDart, CareerBackend, .isCareer, .publicMatchID (+2 more)

### Community 46 - "CareerText"
Cohesion: 0.07
Nodes (23): CareerText, CareerCalendarView, .body, .emptyText, .emptyTitle, Filter, all, .id (+15 more)

### Community 47 - "SeatDraft"
Cohesion: 0.08
Nodes (21): ClockStyle, any, doubles, .id, .title, EntryStyle, darts, .id (+13 more)

### Community 48 - "Checkout"
Cohesion: 0.10
Nodes (11): Checkout, AdviceCache, CacheKey, PathBox, RouteBox, SetupBox, SetupHint, Match (+3 more)

### Community 49 - "CareerPlayerDetail"
Cohesion: 0.16
Nodes (11): CareerPlayerDetail, Attributes, Real, CareerStats, PhotoCredit, CareerAvatar, .body, .hue (+3 more)

### Community 50 - "CommentaryCue"
Cohesion: 0.09
Nodes (17): CommentaryCue, .all, bust, celebration180, checkout, .detail, .id, matchStart (+9 more)

### Community 51 - "RivalRow"
Cohesion: 0.10
Nodes (26): h2hStandingTint(), HeadToHeadDetailView, .body, .series, HeadToHeadListView, .body, .hubHero, .standingTint (+18 more)

### Community 52 - "HistoryView"
Cohesion: 0.05
Nodes (35): historyDay(), HistoryDeleteTarget, .id, match, training, HistoryMonth, HistoryOrder, .id (+27 more)

### Community 53 - "BotProfile"
Cohesion: 0.14
Nodes (11): BotCheckoutEngine, BotProfile, BotTargetSelector, OutRule, .detail, double, .id, master (+3 more)

### Community 54 - "TrainingGoal"
Cohesion: 0.16
Nodes (4): TrainingCoach, TrainingRecommendation, .id, TrainingRNG

### Community 56 - "OnlineSession"
Cohesion: 0.15
Nodes (4): OnlineLobbySettings, .invitesSection, OnlineSession, .api

### Community 58 - "TrainingCategory"
Cohesion: 0.11
Nodes (16): TrainingCategory, accuracy, adaptive, checkout, daily, doubles, endurance, .id (+8 more)

### Community 59 - "HeadToHead"
Cohesion: 0.12
Nodes (15): H2HFormPoint, H2HSide, .hasNumbers, HeadToHead, .id, .lastMatch, .myWinRate, .played (+7 more)

### Community 60 - "BotPickerSheet"
Cohesion: 0.11
Nodes (18): BotPickerSheet, .abilityCard, .adaptiveGuide, .averageText, .checkoutText, .confirmedChoice, .customDials, .heroSubtitle (+10 more)

### Community 61 - "ProfileZoom"
Cohesion: 0.10
Nodes (16): .dismissDrag, ProfileZoom, .fullRect, Source, card, toolbar, .sourceRect, .toolbarRect (+8 more)

### Community 62 - "PlayerStatsView"
Cohesion: 0.13
Nodes (13): PlayerStats, .average, .decidingRate, .first9Average, .isEmpty, .winRate, PlayerStatsView, .body (+5 more)

### Community 63 - "PlayTime"
Cohesion: 0.13
Nodes (23): PlayTime, .activeDays, .busiestDay, Components, ContributionCell, .id, ContributionGrid, ContributionWeek (+15 more)

### Community 64 - "CareerTournamentDetail"
Cohesion: 0.13
Nodes (5): Array, CareerMatchRow, .body, CareerTournamentView, .body

### Community 65 - "CommentaryLibraryView"
Cohesion: 0.16
Nodes (8): CommentaryLibraryView, .owner, .progressCard, .progressFraction, .progressTitle, .progressValue, .recorded, .recordedCount

### Community 66 - "LaunchDust"
Cohesion: 0.11
Nodes (9): LaunchDust, Grain, LaunchIcon, .body, LaunchPreview, .body, LaunchView, .body (+1 more)

### Community 67 - "DoubleInsight"
Cohesion: 0.09
Nodes (16): DoubleInsight, .id, .label, .percentText, .rate, TargetSeriesStats, .goalReachable, .goalReached (+8 more)

### Community 68 - "TapOrHoldControl"
Cohesion: 0.10
Nodes (6): TapOrHoldControl, Phase, dragged, held, pressing, TapOrHoldOverlay

### Community 69 - "PushRegistrar"
Cohesion: 0.09
Nodes (5): Notification.Name, PushRegistrar, FirebaseCore, FirebaseMessaging, UserNotifications

### Community 70 - ".body"
Cohesion: 0.22
Nodes (8): Ranking, .body, CareerMovement, .body, CareerRankingRow, .body, CareerRankingsView, .body

### Community 71 - "TrainingCenterView"
Cohesion: 0.16
Nodes (10): TrainingLaunch, .id, TrainingSuggestion, .id, TrainingSuggestions, TrainingCenterView, .body, .divider (+2 more)

### Community 72 - "CoinTossView"
Cohesion: 0.06
Nodes (33): DecidingLegStarterView, .body, Choice, bull, .id, matchOpener, pick, random (+25 more)

### Community 73 - "OnlineHomeView"
Cohesion: 0.12
Nodes (12): OnlineLobby, OnlineHomeView, .body, .hall, .hallMenu, .lobbyList, .mine, OnlineRoute (+4 more)

### Community 74 - "CheckoutStats"
Cohesion: 0.12
Nodes (16): CheckoutStats, .average, .bestDouble, .comparableDoubles, .favourite, .hasData, .highest, .isComparisonReliable (+8 more)

### Community 75 - "Bool"
Cohesion: 0.07
Nodes (17): VoiceScoreMode, darts, .id, .title, total, TurnSnapshot, .dartTitle, ScoringSurface (+9 more)

### Community 76 - "ClassicTrainingSetupView"
Cohesion: 0.11
Nodes (18): ClassicTrainingSetupView, .body, .descent, .hero, ClassicTrainingSpec, Setting, accuracy, checkoutHint (+10 more)

### Community 79 - "CareerAvatar"
Cohesion: 0.14
Nodes (8): CareerCreateView, .body, .rangeChooser, .statsSource, CareerHomeView, .body, .list, OpenCareer

### Community 80 - "HeadToHeadPregameView"
Cohesion: 0.10
Nodes (15): HeadToHeadPregameView, .accessibilityLabel, .body, .bottomBar, .debutBand, .debutLayout, .duration, .faces (+7 more)

### Community 81 - "GameOutcome"
Cohesion: 0.07
Nodes (32): GameOutcome, .badgeSymbol, .color, draw, .ink, loss, .onFill, practice (+24 more)

### Community 82 - "SwiftUI"
Cohesion: 0.05
Nodes (26): AVFoundation, Combine, EnvironmentValues, RootView, .body, .contentReady, .guestBound, .hidesContentInBackground (+18 more)

### Community 83 - "DartSample"
Cohesion: 0.29
Nodes (3): DartLearning, DartSample, .cameraAccuracy

### Community 84 - "OnlineMatch"
Cohesion: 0.10
Nodes (28): OnlineBoard, .thrownDarts, OnlineFailure, .errorDescription, OnlineInvite, .rules, .summary, .playRules (+20 more)

### Community 85 - ".dismiss"
Cohesion: 0.05
Nodes (36): Contacts, ContactsUI, DirectoryPerson, .fullName, .body, .confirmBar, ContactPicker, Coordinator (+28 more)

### Community 86 - "GhostKind"
Cohesion: 0.05
Nodes (39): GhostCategory, day, form, .id, match, record, smart, .title (+31 more)

### Community 87 - "ContributionGrid"
Cohesion: 0.20
Nodes (5): MatchPoint, SoloSegment, BlockLabelStyle, .playTime, .stats

### Community 88 - "BullOffView"
Cohesion: 0.16
Nodes (15): bots, BullOffView, .body, .current, .header, .headline, .humanTurn, .pending (+7 more)

### Community 89 - "TrainingLength"
Cohesion: 0.22
Nodes (6): TrainingLength, .id, long, medium, short, .title

### Community 90 - "OnlineRoomView"
Cohesion: 0.08
Nodes (12): .body, Theme, LobbyPanel, OnlineLiveMatch, .body, OnlineRoomView, .body, .leaveAction (+4 more)

### Community 92 - "CelebrationFillGIF"
Cohesion: 0.12
Nodes (6): CelebrationFillGIF, Coordinator, OneEightyCelebration, OneEightyCelebrationOverlay, .body, ImageIO

### Community 93 - "Dartiqo"
Cohesion: 0.16
Nodes (4): Dartiqo, DartiqoTests, Testing, XCTest

### Community 95 - "MatchCompletionLedger"
Cohesion: 0.09
Nodes (13): MatchCompletionLedger, .abandoned, .completed, .decided, Entry, .percent, .snapshot, MatchCompletionOutcome (+5 more)

### Community 96 - "TrainingXPBreakdown"
Cohesion: 0.21
Nodes (8): TrainingRewards, TrainingStreaks, TrainingXPBreakdown, .hasAward, .total, TrainingXPLine, .signedText, .trainingStreak

### Community 98 - "CalibrationDemo"
Cohesion: 0.32
Nodes (3): CalibrationDemo, Frame, .isOn

### Community 99 - "H2HOutcome"
Cohesion: 0.29
Nodes (7): H2HOutcome, draw, .id, loss, .short, .title, win

### Community 100 - "VoiceScoreCommand"
Cohesion: 0.29
Nodes (4): VoiceScoreCommand, bust, darts, total

### Community 101 - "MatchLiveActivityWidget.swift"
Cohesion: 0.15
Nodes (17): PlayerMarker, .body, CompactLeading, .body, CompactScore, .body, CompactTrailing, .body (+9 more)

### Community 102 - "MatchTabAccessory"
Cohesion: 0.20
Nodes (8): MatchTabAccessory, .accessibilityLabel, .body, .detail, .inline, .liveScore, .matchup, .scoreText

### Community 103 - "RivalKey"
Cohesion: 0.17
Nodes (4): RivalKey, .id, .rivals, HeadToHeadTests

### Community 104 - "DateRangeSheet"
Cohesion: 0.17
Nodes (8): DateRangeSheet, .calendarCard, .dayCount, .monthCells, .presets, .summary, .today, .weekdaySymbols

### Community 105 - "Phase"
Cohesion: 0.29
Nodes (7): Phase, askingPermission, idle, listening, preparing, recognizing, unavailable

### Community 107 - "LiveMatchState"
Cohesion: 0.13
Nodes (15): LiveMatchState, PlayerLine, VisitLine, LiveMatchSync, Job, Array, MatchUpload, Bot (+7 more)

### Community 109 - "AvatarPicker"
Cohesion: 0.07
Nodes (22): AvatarArtwork, AvatarFace, .body, .content, AvatarMorph, .animatableData, .body, AvatarOption (+14 more)

### Community 110 - "CommentaryRecordView"
Cohesion: 0.12
Nodes (16): CommentaryRecordView, .canPlay, .clockText, .cueHeader, .micButton, .micCaption, .owner, .phaseDetail (+8 more)

### Community 111 - "Int"
Cohesion: 0.16
Nodes (10): DuelBoard, .body, MatchActivityAttributes, MatchActivityAttributes.ContentState, .activeScore, .headline, .isDuel, ScoreCard (+2 more)

### Community 112 - "Field"
Cohesion: 0.67
Nodes (3): Field, identity, password

### Community 113 - "LoginView.swift"
Cohesion: 0.09
Nodes (19): AuthenticationServices, segments, FieldRow, .body, GoogleMark, .body, LoginView, .background (+11 more)

### Community 114 - "CodingKeys"
Cohesion: 0.11
Nodes (18): CodingKeys, anchors, calibratedAt, camera, cameraAspect, center, homography, isManual (+10 more)

### Community 115 - "AverageScope"
Cohesion: 0.08
Nodes (22): AverageScope, both, .detail, hidden, .id, leg, match, perLeg (+14 more)

### Community 117 - "MakersNoteView.swift"
Cohesion: 0.16
Nodes (10): DartiqoAbout, .mailURL, .shortVersion, .version, FooterPressStyle, MakersNoteView, .body, ProfileFooter (+2 more)

### Community 118 - "HistoryModeFilter"
Cohesion: 0.09
Nodes (22): .title, HistoryModeFilter, all, game, .id, .isTraining, .menuTitle, .symbol (+14 more)

### Community 119 - "MatchLiveActivityViews.swift"
Cohesion: 0.19
Nodes (14): HintRoute, .body, LiveBadge, .body, .style, MatchFooter, .body, MatchLockScreenView (+6 more)

### Community 120 - "ButtonStyle"
Cohesion: 0.25
Nodes (3): HomePressStyle, HomeRowPressStyle, StudioPressStyle

### Community 121 - "ScoreEntryError"
Cohesion: 0.11
Nodes (18): ScoreEntryError, .errorDescription, finish, impossible, invalidBust, unsupported, useBust, GameError (+10 more)

### Community 122 - "ProfileSummary"
Cohesion: 0.14
Nodes (21): Milestone, .id, MilestonesView, .body, ProfileChrome, ProfileGroup, .body, ProfileInfoRow (+13 more)

### Community 123 - "InactivityLockTests"
Cohesion: 0.16
Nodes (3): .lockGrace, InactivityLock, InactivityLockTests

### Community 126 - "ZoomableDartboard"
Cohesion: 0.29
Nodes (5): ScoreboardBottomCutout, .animatableData, ZoomableDartboard, .body, .controls

### Community 127 - "SettingsView.swift"
Cohesion: 0.05
Nodes (54): AccountView, .body, CalibrationPage, .body, .calibration, .mapped, .statusCard, CalibrationSettingsSection (+46 more)

### Community 129 - "GameMode"
Cohesion: 0.14
Nodes (11): GameMode, aroundClock, countUp, cricket, .detail, .id, .shortTitle, .symbol (+3 more)

### Community 130 - "TrainingDefinition"
Cohesion: 0.16
Nodes (11): TrainingCatalog, .showcase, .showcaseGames, TrainingShelf, .definitions, .dailyPool, TrainingDefinition, TrainingOptions (+3 more)

### Community 131 - ".tapHaptic"
Cohesion: 0.15
Nodes (14): AnimatedLogo, .body, HomeHeroBackground, .body, HomeView, .actionGrid, .averageText, .body (+6 more)

### Community 133 - "QuickPlaySheet"
Cohesion: 0.23
Nodes (6): HomeActivityCard, .body, QuickPlayOption, QuickPlaySheet, .body, .options

### Community 135 - "HistoryRowPlace"
Cohesion: 0.10
Nodes (7): Surface, HistoryCardStyle, HistoryGroupRowStyle, HistoryRowPlace, .isFirst, .isLast, .shape

### Community 136 - "ContentState"
Cohesion: 0.16
Nodes (10): MatchActivityAttributes, ContentState, Line, Phase, bullOff, decidingStarter, finished, legWon (+2 more)

### Community 137 - ".reading"
Cohesion: 0.30
Nodes (4): AdaptiveBotEngine, LegSample, AdaptiveReading, .adaptiveReading

### Community 138 - ".progress"
Cohesion: 0.19
Nodes (6): PlayerLevel, .growthLabel, TrainingAchievements, .level, .levelProgress, PlayerLevelTests

### Community 141 - "PlayTimeActivityCalendar"
Cohesion: 0.18
Nodes (10): HeatmapView, .body, PlayTimeActivityCalendar, .body, .monthBars, MonthGroup, .visibleHint, .window (+2 more)

### Community 144 - "BotLevel"
Cohesion: 0.17
Nodes (12): BotLevel, .averageHigh, .averageLow, .checkoutHigh, .checkoutLow, .checkoutText, .maxVisitText, .oneEightiesPerLeg (+4 more)

### Community 146 - "OnlineHistoryRecord"
Cohesion: 0.26
Nodes (3): OnlineHistoryRecord, Person, Turn

### Community 147 - "PlayTimeLabel"
Cohesion: 0.18
Nodes (8): PlayTimeLabel, .body, .inlineHours, Layout, inline, ring, .minutesFont, .minutesWeight

### Community 148 - "PreviewSupport"
Cohesion: 0.18
Nodes (6): .preview, PreviewSupport, .isXcodePreview, .sampleHeadToHead, .sampleMatch, View

### Community 149 - "Theme.swift"
Cohesion: 0.12
Nodes (18): Charts, DartboardArt, .body, EmptyCard, .body, Eyebrow, .body, StatTile (+10 more)

### Community 150 - ".tasks"
Cohesion: 0.16
Nodes (10): DailyChallengeSheet, .body, HomeCell, .body, HomeRing, .body, .dailyToolbarButton, .moreGroup (+2 more)

### Community 151 - "CommentatorOptionRow"
Cohesion: 0.10
Nodes (19): Commentator, custom, .id, system, .title, .body, CommentaryCopy, CommentaryStudioLink (+11 more)

### Community 152 - "OptionSwitcher"
Cohesion: 0.19
Nodes (12): OptionSwitcher, .body, .chips, .countUpGroup, .cricketNumbersGroup, .cricketScoringGroup, .inGroup, .lengthGroup (+4 more)

### Community 155 - ".body"
Cohesion: 0.12
Nodes (7): PrimaryButton, .signedOut, .body, .body, LockView, .body, .lockMark

### Community 156 - "PlayerStatsSheetController"
Cohesion: 0.19
Nodes (4): PlayerStatsSheetController, PlayerStatsSheetLock, PopGestureLock, Controller

### Community 158 - "HomeHero"
Cohesion: 0.15
Nodes (16): CountingNumber, .animatableData, .body, FeaturePreview, .body, HomeDots, .body, HomeHero (+8 more)

### Community 161 - "ProfileBadge"
Cohesion: 0.23
Nodes (10): .portrait, ProfileBadge, .body, .initials, ProfileBadgeRays, .body, ProfileGlassBadge, .body (+2 more)

### Community 163 - "StatsPeriod"
Cohesion: 0.15
Nodes (12): StatsPeriod, all, custom, .id, month, quarter, .symbol, .title (+4 more)

### Community 166 - "StreakSheet"
Cohesion: 0.17
Nodes (11): .streakToolbarButton, StreakDay, .id, StreakSheet, .body, .days, .hero, .streak (+3 more)

### Community 169 - ".player"
Cohesion: 0.24
Nodes (8): LiveBackground, .body, LivePalette, .body, MatchSmallView, .body, MatchStatus, .body

### Community 172 - "CodingKeys"
Cohesion: 0.18
Nodes (11): CodingKeys, activeMatchId, career, finance, nextTournament, pendingDecision, player, rankings (+3 more)

### Community 178 - "OnlineJoinView"
Cohesion: 0.16
Nodes (5): OnlineJoinView, .body, .codeField, .complete, .joinBar

### Community 179 - "RivalSummary"
Cohesion: 0.40
Nodes (4): ProfileHeadToHeadCard, .body, .total, RivalSummary

### Community 180 - "CodingKeys"
Cohesion: 0.20
Nodes (10): CodingKeys, doubleIn, format, handicaps, legsToWin, mode, options, outRule (+2 more)

### Community 181 - "Kind"
Cohesion: 0.22
Nodes (9): Kind, .detail, friends, .id, online, .symbol, .title, training (+1 more)

### Community 182 - "CodingKeys"
Cohesion: 0.20
Nodes (10): CodingKeys, email, first, id, last, matchCompletion, photo, profileRevision (+2 more)

### Community 183 - "ProfileView"
Cohesion: 0.18
Nodes (9): AvatarPressStyle, ProfileHero, .body, .memberSince, ProfileHeroBackground, .body, .glow, ProfileView (+1 more)

### Community 184 - "CheckoutStatsView"
Cohesion: 0.39
Nodes (3): CheckoutStatsView, .body, .header

### Community 185 - "MatchLiveActivityWidget"
Cohesion: 0.22
Nodes (4): DartiqoLiveActivityBundle, .body, MatchLiveActivityWidget, WidgetKit

### Community 186 - "Level"
Cohesion: 0.22
Nodes (8): .averageText, .tuning, Level, .horizontalDispersion, .id, .singleSigma, .verticalDispersion, .body

### Community 187 - "CodingKeys"
Cohesion: 0.14
Nodes (13): CodingKeys, clockTarget, legs, marks, opened, points, rounds, CodingKeys (+5 more)

### Community 191 - "ProfileDotPulse"
Cohesion: 0.20
Nodes (5): ProfileDotGrid, .body, ProfileDotPulse, .body, ProfileDotTile

### Community 192 - "ProfileFriendsCard"
Cohesion: 0.21
Nodes (5): .yearMonthTotals, ProfileCardButtonStyle, ProfileFriendsCard, .body, .empty

### Community 193 - ".feedback"
Cohesion: 0.11
Nodes (11): MainTabView, .body, .body, .body, SettingsView, .accountValue, .appearanceTitle, .calibrationValue (+3 more)

### Community 194 - "BiometryKind"
Cohesion: 0.25
Nodes (8): BiometryKind, .current, deviceCode, faceID, opticID, .symbol, touchID, .unlockTitle

### Community 197 - "BotPortrait"
Cohesion: 0.29
Nodes (5): .hero, BotPortrait, .body, .corner, .info

### Community 198 - "Mode"
Cohesion: 0.29
Nodes (7): Mode, adaptive, custom, .id, roster, .symbol, .title

### Community 199 - "ClipFilter"
Cohesion: 0.15
Nodes (8): ClipFilter, all, .id, missing, ready, .symbol, .title, RecorderFinishProxy

### Community 204 - "Status"
Cohesion: 0.33
Nodes (6): Status, denied, idle, ready, requesting, unavailable

### Community 207 - "MatchDetailPage"
Cohesion: 0.33
Nodes (6): MatchDetailPage, board, .id, overview, stats, .title

### Community 213 - "MatchScoreboard"
Cohesion: 0.50
Nodes (4): MatchScoreboard, .accessibility, .body, .caption

### Community 214 - "SocialProvider"
Cohesion: 0.50
Nodes (4): SocialProvider, apple, google, .title

## Knowledge Gaps
- **1073 isolated node(s):** `all`, `wins`, `losses`, `.id`, `.symbol` (+1068 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1462 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **21 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `AppStore`, `MatchView`, `Dart`, `SegmentRoseChart`, `Equatable`, `SetupView`, `CareerStore`, `NormPoint`, `OutRule`, `TrainingRun`, `FriendLink`, `ManualScorePad`, `DartWatch`, `TrainingPlayView`, `Decodable`, `BotPlayingStyle`, `Match`, `VisitLog`, `NormPoint`, `CareerOverviewView.swift`, `DartiqoAccount`, `View`, `BoardTrack`, `TrainingSession`, `CareerMoneyView`, `CareerMatchResult`, `SetupView.swift`, `.caption`, `VoiceScoreListener`, `TrainingHomeView`, `TrainingKind`, `Aim`, `DartiqoAPI`, `LegCeremonyView`, `BoardCalibration`, `GameConfig`, `.award`, `SetupDraft`, `HeadToHeadStandingView`, `OnlineMatchLink`, `CareerText`, `SeatDraft`, `Checkout`, `CareerPlayerDetail`, `CommentaryCue`, `RivalRow`, `HistoryView`, `BotProfile`, `TrainingGoal`, `VoiceScoreParser`, `OnlineSession`, `TrainingCategory`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `PlayTime`, `CareerTournamentDetail`, `CommentaryLibraryView`, `DoubleInsight`, `PushRegistrar`, `.body`, `TrainingCenterView`, `CoinTossView`, `OnlineHomeView`, `CheckoutStats`, `Bool`, `ClassicTrainingSetupView`, `CommentaryTakeRecorder`, `CareerAvatar`, `HeadToHeadPregameView`, `GameOutcome`, `OnlineMatch`, `.dismiss`, `GhostKind`, `ContributionGrid`, `BullOffView`, `TrainingLength`, `OnlineRoomView`, `.parse`, `CelebrationFillGIF`, `MatchCompletionLedger`, `TrainingXPBreakdown`, `MatchLiveActivity`, `H2HOutcome`, `VoiceScoreCommand`, `MatchLiveActivityWidget.swift`, `MatchTabAccessory`, `RivalKey`, `DateRangeSheet`, `Phase`, `CommentaryLibrary`, `LiveMatchState`, `.init`, `AvatarPicker`, `CommentaryRecordView`, `Int`, `LoginView.swift`, `CodingKeys`, `AverageScope`, `MakersNoteView.swift`, `HistoryModeFilter`, `MatchLiveActivityViews.swift`, `ScoreEntryError`, `ProfileSummary`, `Probe`, `SettingsView.swift`, `GameMode`, `TrainingDefinition`, `.tapHaptic`, `.adoptLocalServer`, `QuickPlaySheet`, `ContentState`, `.progress`, `PlayTimeActivityCalendar`, `BotLevel`, `OnlineHistoryRecord`, `PlayTimeLabel`, `Theme.swift`, `.tasks`, `CommentatorOptionRow`, `OptionSwitcher`, `.body`, `.discoverLocalServer`, `HomeHero`, `.progressThrowCard`, `ProfileBadge`, `StatsPeriod`, `StreakSheet`, `.player`, `CodingKeys`, `OnlineJoinView`, `RivalSummary`, `CodingKeys`, `Kind`, `CodingKeys`, `ProfileView`, `CheckoutStatsView`, `Level`, `CodingKeys`, `ProfileDotPulse`, `ProfileFriendsCard`, `.feedback`, `BiometryKind`, `Mode`, `ClipFilter`, `MatchDetailPage`, `MatchScoreboard`, `SocialProvider`, `MatchClock`?**
  _High betweenness centrality (0.530) - this node is a cross-community bridge._
- **Are the 114 inferred relationships involving `Dart` (e.g. with `.doubleHitRate()` and `.learn()`) actually correct?**
  _`Dart` has 114 INFERRED edges - model-reasoned connections that need verification._
- **What connects `all`, `wins`, `losses` to the rest of the system?**
  _1073 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `AppStore` be split into smaller, more focused modules?**
  _Cohesion score 0.046831955922865015 - nodes in this community are weakly interconnected._
- **Why does `Double` connect `BoardDetector` to `AppStore`, `MatchView`, `String`, `Dart`, `SegmentRoseChart`, `Equatable`, `SetupView`, `NormPoint`, `.reading`, `OutRule`, `.progress`, `TrainingRun`, `ManualScorePad`, `DartWatch`, `FriendLink`, `BotLevel`, `BotPlayingStyle`, `Decodable`, `BoardCalibrationTests`, `Match`, `NormPoint`, `.tasks`, `CommentatorOptionRow`, `View`, `BoardTrack`, `TrainingSession`, `CareerMoneyView`, `Foundation`, `CameraSession`, `CareerMatchResult`, `SetupView.swift`, `.caption`, `HomeHero`, `TrainingKind`, `Aim`, `LegCeremonyView`, `BoardCalibration`, `GameConfig`, `.award`, `SetupDraft`, `.makePacket`, `HeadToHeadStandingView`, `SeatDraft`, `CareerPlayerDetail`, `BotProfile`, `Level`, `HeadToHead`, `BotPickerSheet`, `PlayerStatsView`, `PlayTime`, `CareerTournamentDetail`, `ProfileDotPulse`, `CommentaryLibraryView`, `DoubleInsight`, `LaunchDust`, `.body`, `CoinTossView`, `BotStatistics`, `CheckoutStats`, `ClassicTrainingSetupView`, `CareerAvatar`, `HeadToHeadPregameView`, `GameOutcome`, `DartSample`, `ContributionGrid`, `ScoringSetup`, `MatchCompletionLedger`, `CalibrationDemo`, `LiveMatchState`, `Theme.swift`, `LoginView.swift`, `ProfileSummary`, `SettingsView.swift`?**
  _High betweenness centrality (0.122) - this node is a cross-community bridge._
- **Are the 23 inferred relationships involving `AppStore` (e.g. with `DartiqoApp` and `CommentaryLibrary`) actually correct?**
  _`AppStore` has 23 INFERRED edges - model-reasoned connections that need verification._
- **Should `MatchView` be split into smaller, more focused modules?**
  _Cohesion score 0.03728070175438596 - nodes in this community are weakly interconnected._