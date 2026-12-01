失敗 f52c36cbfb81b2e6fe4b42f335e65d69bec5a00a

- Run: https://github.com/YutoNishimura-v2/furima-ledger/actions/runs/46624634671
- Failed step: Build and capture screenshots
- 所要時間（秒）: simulator_setup=57, build_for_testing=67, ui_tests=1288

## Error lines

```text
[02-build.log] /Users/runner/work/furima-ledger/furima-ledger/UITests/ScreenshotTests.swift:692: error: -[FurimaLedgerScreenshots.ScreenshotTests testAccessibilityDarkShipping] : XCTAssertTrue failed - Missing control: Button (First Match)
[02-build.log] /Users/runner/work/furima-ledger/furima-ledger/UITests/ScreenshotTests.swift:263: error: -[FurimaLedgerScreenshots.ScreenshotTests testAccessibilityDarkYear] : XCTAssertEqual failed: ("Optional("2,026年")") is not equal to ("Optional("2026年")")
[02-build.log] /Users/runner/work/furima-ledger/furima-ledger/UITests/ScreenshotTests.swift:692: error: -[FurimaLedgerScreenshots.ScreenshotTests testAccessibilityLightShipping] : XCTAssertTrue failed - Missing control: Button (First Match)
[02-build.log] /Users/runner/work/furima-ledger/furima-ledger/UITests/ScreenshotTests.swift:263: error: -[FurimaLedgerScreenshots.ScreenshotTests testAccessibilityLightYear] : XCTAssertEqual failed: ("Optional("2,026年")") is not equal to ("Optional("2026年")")
[02-build.log] /Users/runner/work/furima-ledger/furima-ledger/UITests/ScreenshotTests.swift:263: error: -[FurimaLedgerScreenshots.ScreenshotTests testDarkYear] : XCTAssertEqual failed: ("Optional("2,026年")") is not equal to ("Optional("2026年")")
[02-build.log] /Users/runner/work/furima-ledger/furima-ledger/UITests/ScreenshotTests.swift:263: error: -[FurimaLedgerScreenshots.ScreenshotTests testLightYear] : XCTAssertEqual failed: ("Optional("2,026年")") is not equal to ("Optional("2026年")")
```

## Step logs (last 150 lines each)

### 01-simulator.log ([01-simulator.txt](01-simulator.txt))

```text
[2026-12-01 10:16:47 +0000] Status=2, isTerminal=NO, Elapsed=00:06.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:02 seconds

[2026-12-01 10:16:48 +0000] Status=2, isTerminal=NO, Elapsed=00:06.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:03 seconds

[2026-12-01 10:16:49 +0000] Status=2, isTerminal=NO, Elapsed=00:08.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:04 seconds

[2026-12-01 10:16:50 +0000] Status=2, isTerminal=NO, Elapsed=00:08.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:05 seconds

[2026-12-01 10:16:51 +0000] Status=2, isTerminal=NO, Elapsed=00:10.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:06 seconds

[2026-12-01 10:16:52 +0000] Status=2, isTerminal=NO, Elapsed=00:10.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:07 seconds

[2026-12-01 10:16:53 +0000] Status=2, isTerminal=NO, Elapsed=00:11.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:08 seconds

[2026-12-01 10:16:54 +0000] Status=2, isTerminal=NO, Elapsed=00:12.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:09 seconds

[2026-12-01 10:16:55 +0000] Status=2, isTerminal=NO, Elapsed=00:13.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:10 seconds

[2026-12-01 10:16:56 +0000] Status=2, isTerminal=NO, Elapsed=00:14.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:11 seconds

[2026-12-01 10:16:57 +0000] Status=2, isTerminal=NO, Elapsed=00:15.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:12 seconds

[2026-12-01 10:16:58 +0000] Status=2, isTerminal=NO, Elapsed=00:16.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:13 seconds

[2026-12-01 10:16:59 +0000] Status=2, isTerminal=NO, Elapsed=00:17.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:14 seconds

[2026-12-01 10:17:00 +0000] Status=2, isTerminal=NO, Elapsed=00:18.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:15 seconds

[2026-12-01 10:17:01 +0000] Status=2, isTerminal=NO, Elapsed=00:19.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:16 seconds

[2026-12-01 10:17:02 +0000] Status=2, isTerminal=NO, Elapsed=00:20.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:17 seconds

[2026-12-01 10:17:03 +0000] Status=2, isTerminal=NO, Elapsed=00:21.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:18 seconds

[2026-12-01 10:17:04 +0000] Status=2, isTerminal=NO, Elapsed=00:22.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:19 seconds

[2026-12-01 10:17:05 +0000] Status=2, isTerminal=NO, Elapsed=00:23.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:20 seconds

[2026-12-01 10:17:06 +0000] Status=2, isTerminal=NO, Elapsed=00:24.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:21 seconds

[2026-12-01 10:17:07 +0000] Status=2, isTerminal=NO, Elapsed=00:25.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:22 seconds

[2026-12-01 10:17:08 +0000] Status=2, isTerminal=NO, Elapsed=00:26.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:23 seconds

[2026-12-01 10:17:09 +0000] Status=2, isTerminal=NO, Elapsed=00:27.
	Waiting on Data Migration
		Reason:Running plugin com.apple.-0LaunchServicesMigrator (00LaunchServicesMigrator.migrator, user-agnostic)
		Migration Elapsed:00:24 seconds

[2026-12-01 10:17:11 +0000] Status=2, isTerminal=NO, Elapsed=00:29.
	Waiting on Data Migration
		Reason:Running plugin com.apple.securityd.KeychainMigrator (KeychainMigrator.migrator, user-agnostic)
		Migration Elapsed:00:25 seconds

[2026-12-01 10:17:11 +0000] Status=2, isTerminal=NO, Elapsed=00:30.
	Waiting on Data Migration
		Reason:Running plugin com.apple.managedconfiguration.migrator (MCProfile.migrator, user-agnostic)
		Migration Elapsed:00:26 seconds

[2026-12-01 10:17:13 +0000] Status=2, isTerminal=NO, Elapsed=00:31.
	Waiting on Data Migration
		Reason:Running plugin com.apple.MobileSafari.migrator (MobileSafari.migrator)
		Migration Elapsed:00:27 seconds

[2026-12-01 10:17:13 +0000] Status=2, isTerminal=NO, Elapsed=00:32.
	Waiting on Data Migration
		Reason:Running plugin com.apple.PreferencesMigrator (PreferencesMigrator.migrator)
		Migration Elapsed:00:28 seconds

[2026-12-01 10:17:14 +0000] Status=4, isTerminal=NO, Elapsed=00:32.
	Waiting on System App

[2026-12-01 10:17:15 +0000] Status=4, isTerminal=NO, Elapsed=00:33.
	Waiting on System App

[2026-12-01 10:17:16 +0000] Status=4, isTerminal=NO, Elapsed=00:34.
	Waiting on System App

[2026-12-01 10:17:19 +0000] Status=4, isTerminal=NO, Elapsed=00:37.
	Waiting on System App

[2026-12-01 10:17:21 +0000] Status=4294967295, isTerminal=YES, Elapsed=00:40.
	Finished

```
### 02-build.log ([02-build.txt](02-build.txt))

```text
    t =    46.99s     Wait for app.furimaledger.ios to idle
    t =    46.99s     Find the Target Application 'app.furimaledger.ios'
    t =    47.04s     Check for interrupting elements affecting "フリマ台帳" Application
    t =    47.08s     Synthesize event
    t =    47.08s         Find the Target Application 'app.furimaledger.ios'
    t =    47.12s         Find the Target Application 'app.furimaledger.ios'
    t =    47.17s         Find the Target Application 'app.furimaledger.ios'
    t =    47.20s         Find the Target Application 'app.furimaledger.ios'
    t =    47.25s         Find the Target Application 'app.furimaledger.ios'
    t =    48.29s     Wait for app.furimaledger.ios to idle
    t =    48.32s Checking existence of `Button (First Match)`
    t =    48.45s Find the Button (First Match)
    t =    48.61s Find the "コーヒーミル、在庫35日、出品中、出品価格¥3,170、ラクマ" Button
    t =    48.79s Checking existence of `"コーヒーミル、在庫35日、出品中、出品価格¥3,170、ラクマ" Button`
    t =    48.93s Tap "コーヒーミル、在庫35日、出品中、出品価格¥3,170、ラクマ" Button
    t =    48.93s     Wait for app.furimaledger.ios to idle
    t =    49.35s     Find the "コーヒーミル、在庫35日、出品中、出品価格¥3,170、ラクマ" Button
    t =    49.48s     Check for interrupting elements affecting "コーヒーミル、在庫35日、出品中、出品価格¥3,170、ラクマ" Button
    t =    49.54s     Synthesize event
    t =    49.83s     Wait for app.furimaledger.ios to idle
    t =    49.99s Waiting 8.0s for "商品を編集" NavigationBar to exist
    t =    51.00s     Checking `Expect predicate `existsNoRetry == 1` for object "商品を編集" NavigationBar`
    t =    51.00s         Checking existence of `"商品を編集" NavigationBar`
    t =    51.12s Terminate app.furimaledger.ios:74533
    t =    52.18s Tear Down
Test Case '-[FurimaLedgerScreenshots.ScreenshotTests testLightInventory]' passed (52.274 seconds).
Test Case '-[FurimaLedgerScreenshots.ScreenshotTests testLightYear]' started.
    t =     0.00s Start Test at 2026-12-01 10:39:18.593
    t =     0.04s Set Up
    t =     0.04s Open app.furimaledger.ios
    t =     0.04s     Launch app.furimaledger.ios
2026-12-01 10:39:18.635 xcodebuild[4736:19129] [MT] IDELaunchParametersSnapshot: The operation couldn’t be completed. (DebuggerLLDB.DebuggerVersionStore.StoreError error 0.)
2026-12-01 10:39:18.635 xcodebuild[4736:19129] [MT] IDELaunchParametersSnapshot: no debugger version
    t =     0.26s         Setting up automation session
    t =     1.64s         Wait for app.furimaledger.ios to idle
    t =     3.48s Checking existence of `"year-link" Any`
    t =     3.80s Swipe up Target Application 'app.furimaledger.ios'
    t =     3.80s     Wait for app.furimaledger.ios to idle
    t =     3.80s     Find the Target Application 'app.furimaledger.ios'
    t =     3.85s     Check for interrupting elements affecting "フリマ台帳" Application
    t =     3.90s     Synthesize event
    t =     4.29s     Wait for app.furimaledger.ios to idle
    t =     6.53s Swipe up Target Application 'app.furimaledger.ios'
    t =     6.53s     Wait for app.furimaledger.ios to idle
    t =     6.53s     Find the Target Application 'app.furimaledger.ios'
    t =     6.58s     Check for interrupting elements affecting "フリマ台帳" Application
    t =     6.64s     Synthesize event
    t =     7.03s     Wait for app.furimaledger.ios to idle
    t =     9.34s Swipe up Target Application 'app.furimaledger.ios'
    t =     9.34s     Wait for app.furimaledger.ios to idle
    t =     9.35s     Find the Target Application 'app.furimaledger.ios'
    t =     9.40s     Check for interrupting elements affecting "フリマ台帳" Application
    t =     9.46s     Synthesize event
    t =     9.86s     Wait for app.furimaledger.ios to idle
    t =    12.09s Checking existence of `"year-link" Any`
    t =    12.49s Swipe up Target Application 'app.furimaledger.ios'
    t =    12.49s     Wait for app.furimaledger.ios to idle
    t =    12.49s     Find the Target Application 'app.furimaledger.ios'
    t =    12.54s     Check for interrupting elements affecting "フリマ台帳" Application
    t =    12.59s     Synthesize event
    t =    12.98s     Wait for app.furimaledger.ios to idle
    t =    13.64s Swipe up Target Application 'app.furimaledger.ios'
    t =    13.64s     Wait for app.furimaledger.ios to idle
    t =    13.68s     Find the Target Application 'app.furimaledger.ios'
    t =    13.73s     Check for interrupting elements affecting "フリマ台帳" Application
    t =    13.79s     Synthesize event
    t =    14.18s     Wait for app.furimaledger.ios to idle
    t =    14.68s Swipe up Target Application 'app.furimaledger.ios'
    t =    14.68s     Wait for app.furimaledger.ios to idle
    t =    14.68s     Find the Target Application 'app.furimaledger.ios'
    t =    14.73s     Check for interrupting elements affecting "フリマ台帳" Application
    t =    14.79s     Synthesize event
    t =    15.18s     Wait for app.furimaledger.ios to idle
    t =    16.06s Checking existence of `"year-link" Any`
    t =    16.35s Find the "year-link" Any
    t =    16.62s Find the "year-link" Button
    t =    16.85s Checking existence of `"year-link" Button`
    t =    17.08s Tap "year-link" Button
    t =    17.08s     Wait for app.furimaledger.ios to idle
    t =    17.09s     Find the "year-link" Button
    t =    17.32s     Check for interrupting elements affecting "year-link" Button
    t =    17.41s     Synthesize event
    t =    17.71s     Wait for app.furimaledger.ios to idle
    t =    17.87s Waiting 8.0s for "year-export-link" Button to exist
    t =    18.91s     Checking `Expect predicate `existsNoRetry == 1` for object "year-export-link" Button`
    t =    18.91s         Checking existence of `"year-export-link" Button`
    t =    18.96s Find the "year-export-link" Button
    t =    19.01s Find the "year-export-link" Button
    t =    19.06s Find the Target Application 'app.furimaledger.ios'
    t =    19.09s Find the NavigationBar (First Match)
    t =    19.11s Checking existence of `"year-picker" Button`
    t =    19.15s Find the "year-picker" Button
    t =    19.18s Checking existence of `"year-picker" Button`
    t =    19.23s Tap "year-picker" Button
    t =    19.23s     Wait for app.furimaledger.ios to idle
    t =    19.23s     Find the "year-picker" Button
    t =    19.29s     Check for interrupting elements affecting "year-picker" Button
    t =    19.33s     Synthesize event
    t =    19.63s     Wait for app.furimaledger.ios to idle
    t =    20.80s Checking existence of `"2026年" Button`
    t =    20.87s Tap "2026年" Button
    t =    20.87s     Wait for app.furimaledger.ios to idle
    t =    20.87s     Find the "2026年" Button
    t =    20.91s     Check for interrupting elements affecting "2026年" Button
    t =    20.95s     Synthesize event
    t =    21.26s     Wait for app.furimaledger.ios to idle
    t =    22.70s Waiting 8.0s for "year-profit" Any to exist
    t =    23.70s     Checking `Expect predicate `existsNoRetry == 1` for object "year-profit" Any`
    t =    23.71s         Checking existence of `"year-profit" Any`
    t =    23.90s Find the "year-profit" Any
    t =    24.06s Waiting 8.0s for "year-picker" Button to exist
    t =    25.10s     Checking `Expect predicate `existsNoRetry == 1` for object "year-picker" Button`
    t =    25.11s         Checking existence of `"year-picker" Button`
    t =    25.15s Find the "year-picker" Button
    t =    25.19s Find the "year-picker" Button
    t =    25.24s Find the Target Application 'app.furimaledger.ios'
    t =    25.28s Find the NavigationBar (First Match)
    t =    25.30s Find the "year-picker" Button
/Users/runner/work/furima-ledger/furima-ledger/UITests/ScreenshotTests.swift:263: error: -[FurimaLedgerScreenshots.ScreenshotTests testLightYear] : XCTAssertEqual failed: ("Optional("2,026年")") is not equal to ("Optional("2026年")")
    t =    25.34s Tear Down
Test Case '-[FurimaLedgerScreenshots.ScreenshotTests testLightYear]' failed (25.597 seconds).
Test Case '-[FurimaLedgerScreenshots.ScreenshotTests testPaywallLabelMatchingAcceptsBothYenSigns]' started.
    t =     0.00s Start Test at 2026-12-01 10:39:44.191
    t =     0.03s Set Up
    t =     0.03s Tear Down
Test Case '-[FurimaLedgerScreenshots.ScreenshotTests testPaywallLabelMatchingAcceptsBothYenSigns]' passed (0.101 seconds).
Test Suite 'ScreenshotTests' failed at 2026-12-01 10:39:44.292.
	 Executed 18 tests, with 6 failures (0 unexpected) in 1243.624 (1243.639) seconds
Test Suite 'FurimaLedgerScreenshots.xctest' failed at 2026-12-01 10:39:44.292.
	 Executed 18 tests, with 6 failures (0 unexpected) in 1243.624 (1243.640) seconds
Test Suite 'All tests' failed at 2026-12-01 10:39:44.293.
	 Executed 18 tests, with 6 failures (0 unexpected) in 1243.624 (1243.642) seconds
2026-12-01 10:40:00.549 xcodebuild[4736:19129] [MT] IDETestOperationsObserverDebug: 1278.019 elapsed -- Testing started completed.
2026-12-01 10:40:00.549 xcodebuild[4736:19129] [MT] IDETestOperationsObserverDebug: 0.000 sec, +0.000 sec -- start
2026-12-01 10:40:00.549 xcodebuild[4736:19129] [MT] IDETestOperationsObserverDebug: 1278.019 sec, +1278.019 sec -- end

Test session results, code coverage, and logs:
	/Users/runner/work/furima-ledger/furima-ledger/tmp/Screenshots.xcresult

Failing tests:
	ScreenshotTests.testAccessibilityDarkShipping()
	ScreenshotTests.testAccessibilityDarkYear()
	ScreenshotTests.testAccessibilityLightShipping()
	ScreenshotTests.testAccessibilityLightYear()
	ScreenshotTests.testDarkYear()
	ScreenshotTests.testLightYear()

** TEST EXECUTE FAILED **

Testing started
```
