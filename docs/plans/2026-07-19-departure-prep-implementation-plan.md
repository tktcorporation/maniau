# 出発準備ゲーミフィケーションアプリ Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** 目標出発時刻までにTODOを消化し、GPSで実際の退出を検知・記録するiOSアプリのMVPを、Live Activity表示付きで動く状態にする。

**Architecture:** XcodeGenで生成する単一Xcodeプロジェクトに、メインアプリ（SwiftUI）とWidget Extension（Live Activity UI）の2ターゲットを持たせる。データモデル（SwiftData）とActivityKitのスキーマは両ターゲットから参照する共有ソースとして`Maniau/Shared`に置く。設計の詳細は `docs/plans/2026-07-19-departure-prep-design.md` を参照。

**Tech Stack:** Swift 6.1 / SwiftUI / XcodeGen 2.46 / WidgetKit + ActivityKit / SwiftData / CoreLocation / XCTest

**前提:**
- Bundle ID: `com.tktcorporation.maniau`（メインアプリ）/ `com.tktcorporation.maniau.widget`（Widget Extension）
- App Group: `group.com.tktcorporation.maniau`
- Deployment Target: iOS 17.0
- XcodeGen はインストール済み（`brew install xcodegen` で導入済み）
- Apple Developer Program 登録済みのため、Team ID の設定はXcodeの署名設定画面で行う（`project.yml`にはハードコードしない）

---

### Task 1: XcodeGenでプロジェクト雛形を生成する

**Files:**
- Create: `project.yml`
- Create: `Maniau/App/ManiauApp.swift`
- Create: `Maniau/App/ContentView.swift`
- Create: `Maniau/Widget/ManiauWidgetBundle.swift`
- Create: `.gitignore`

**Step 1: `.gitignore` を作成する**

```gitignore
# Xcode
*.xcodeproj/
DerivedData/
.build/
xcuserdata/
*.xcuserstate
```

`*.xcodeproj` はXcodeGenが `project.yml` から毎回再生成するファイルなのでコミット対象に含めない（`project.yml` が正）。

**Step 2: `project.yml` を作成する**

```yaml
name: Maniau
options:
  bundleIdPrefix: com.tktcorporation
  deploymentTarget:
    iOS: "17.0"
targets:
  Maniau:
    type: application
    platform: iOS
    sources:
      - Maniau/App
      - Maniau/Shared
    info:
      path: Maniau/App/Info.plist
      properties:
        UILaunchScreen: {}
        NSSupportsLiveActivities: true
        NSLocationAlwaysAndWhenInUseUsageDescription: "出発準備の完了を検知するため、自宅周辺の位置情報を使用します。"
        NSLocationWhenInUseUsageDescription: "出発準備の完了を検知するため、位置情報を使用します。"
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.tktcorporation.maniau
        CODE_SIGN_STYLE: Automatic
    entitlements:
      path: Maniau/App/Maniau.entitlements
      properties:
        com.apple.security.application-groups:
          - group.com.tktcorporation.maniau
    dependencies:
      - target: ManiauWidgetExtension
        embed: true
  ManiauWidgetExtension:
    type: app-extension
    platform: iOS
    sources:
      - Maniau/Widget
      - Maniau/Shared
    info:
      path: Maniau/Widget/Info.plist
      properties:
        CFBundleDisplayName: ManiauWidget
        NSExtension:
          NSExtensionPointIdentifier: com.apple.widgetkit-extension
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.tktcorporation.maniau.widget
        CODE_SIGN_STYLE: Automatic
    entitlements:
      path: Maniau/Widget/ManiauWidgetExtension.entitlements
      properties:
        com.apple.security.application-groups:
          - group.com.tktcorporation.maniau
  ManiauTests:
    type: bundle.unit-test
    platform: iOS
    sources:
      - ManiauTests
    dependencies:
      - target: Maniau
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: com.tktcorporation.maniau.tests
```

`Maniau/Shared` を両ターゲットの `sources` に含めることで、`Maniau/App/Info.plist` の `path` はXcodeGenが自動生成する（手書き不要）。

**Step 3: 最小のSwiftUIアプリを書く**

`Maniau/App/ManiauApp.swift`:
```swift
import SwiftUI

@main
struct ManiauApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
```

`Maniau/App/ContentView.swift`:
```swift
import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("Maniau")
            .padding()
    }
}
```

**Step 4: 最小のWidget Extensionを書く**

`Maniau/Widget/ManiauWidgetBundle.swift`:
```swift
import WidgetKit
import SwiftUI

@main
struct ManiauWidgetBundle: WidgetBundle {
    var body: some Widget {
        // Task 10 で PrepLiveActivityWidget に差し替える
    }
}
```

`WidgetBundle` の `body` は最低1つの `Widget` が必要なため、この段階ではビルドが通らない。Task 10 で Live Activity の Widget を実装するまでの間、以下のプレースホルダーを使う:

```swift
import WidgetKit
import SwiftUI

@main
struct ManiauWidgetBundle: WidgetBundle {
    var body: some Widget {
        PlaceholderWidget()
    }
}

struct PlaceholderWidget: Widget {
    let kind = "PlaceholderWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PlaceholderProvider()) { _ in
            Text("Maniau")
        }
    }
}

struct PlaceholderEntry: TimelineEntry {
    let date: Date
}

struct PlaceholderProvider: TimelineProvider {
    func placeholder(in context: Context) -> PlaceholderEntry { PlaceholderEntry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (PlaceholderEntry) -> Void) {
        completion(PlaceholderEntry(date: .now))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PlaceholderEntry>) -> Void) {
        completion(Timeline(entries: [PlaceholderEntry(date: .now)], policy: .never))
    }
}
```

**Step 5: プロジェクトを生成しビルド確認する**

```bash
xcodegen generate
xcodebuild -project Maniau.xcodeproj -scheme Maniau \
  -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Expected: `** BUILD SUCCEEDED **`

シミュレータデバイス名は実行環境の `xcrun simctl list devices available` の出力に合わせる。

**Step 6: Xcodeを開いてTeam IDを設定する**

```bash
open Maniau.xcodeproj
```

Xcode上で `Maniau` ターゲットと `ManiauWidgetExtension` ターゲットそれぞれの `Signing & Capabilities` タブを開き、`Team` に自分のApple Developerアカウントを選択する。この設定は `project.yml` 側では管理しない（開発者ごとに異なる値のため）。

**Step 7: コミット**

```bash
git add .gitignore project.yml Maniau ManiauTests
git commit -m "chore: XcodeGenでプロジェクト雛形を作成"
```

---

### Task 2: Live Activityの共有スキーマを定義する

**Files:**
- Create: `Maniau/Shared/PrepActivityAttributes.swift`
- Test: `ManiauTests/PrepActivityAttributesTests.swift`

**Step 1: 失敗するテストを書く**

```swift
import XCTest
@testable import Maniau

final class PrepActivityAttributesTests: XCTestCase {
    func test_contentStateはJSONラウンドトリップできる() throws {
        let state = PrepActivityAttributes.ContentState(
            phase: .inProgress(currentTaskName: "歯磨き", remainingCount: 2),
            targetDepartureTime: Date(timeIntervalSince1970: 1_700_000_000)
        )

        let data = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(PrepActivityAttributes.ContentState.self, from: data)

        XCTAssertEqual(decoded, state)
    }

    func test_awaitingDepartureフェーズもラウンドトリップできる() throws {
        let state = PrepActivityAttributes.ContentState(
            phase: .awaitingDeparture,
            targetDepartureTime: Date(timeIntervalSince1970: 1_700_000_000)
        )

        let data = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(PrepActivityAttributes.ContentState.self, from: data)

        XCTAssertEqual(decoded, state)
    }
}
```

**Step 2: テストを実行し失敗を確認する**

Run: `xcodebuild test -project Maniau.xcodeproj -scheme Maniau -destination 'platform=iOS Simulator,name=iPhone 16'`
Expected: FAIL（`PrepActivityAttributes` が存在しない）

**Step 3: 実装する**

`Maniau/Shared/PrepActivityAttributes.swift`:
```swift
import ActivityKit
import Foundation

struct PrepActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var phase: PrepPhase
        var targetDepartureTime: Date
    }

    var sessionStartedAt: Date
}

enum PrepPhase: Codable, Hashable {
    case inProgress(currentTaskName: String, remainingCount: Int)
    case awaitingDeparture
}
```

**Step 4: テストを実行し成功を確認する**

Run: 同上のコマンド
Expected: `** TEST SUCCEEDED **`

**Step 5: コミット**

```bash
git add Maniau/Shared/PrepActivityAttributes.swift ManiauTests/PrepActivityAttributesTests.swift
git commit -m "feat: Live ActivityのContentStateスキーマを追加"
```

---

### Task 3: SwiftDataモデルを定義する

**Files:**
- Create: `Maniau/Shared/Models/TodoTemplate.swift`
- Create: `Maniau/Shared/Models/PrepSession.swift`
- Create: `Maniau/Shared/Models/PrepSessionTask.swift`
- Test: `ManiauTests/SwiftDataModelTests.swift`

**Step 1: 失敗するテストを書く**

インメモリの `ModelContainer` を使い、保存したエンティティが取り出せることを確認する。

```swift
import XCTest
import SwiftData
@testable import Maniau

final class SwiftDataModelTests: XCTestCase {
    func makeInMemoryContainer() throws -> ModelContainer {
        let schema = Schema([TodoTemplate.self, PrepSession.self, PrepSessionTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(for: schema, configurations: [config])
    }

    func test_TodoTemplateを保存して取得できる() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)

        let template = TodoTemplate(name: "歯磨き", sortOrder: 0)
        context.insert(template)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<TodoTemplate>())
        XCTAssertEqual(fetched.map(\.name), ["歯磨き"])
    }

    func test_PrepSessionはPrepSessionTaskを複数保持できる() throws {
        let container = try makeInMemoryContainer()
        let context = ModelContext(container)

        let session = PrepSession(targetDepartureTime: Date())
        let task1 = PrepSessionTask(name: "歯磨き", sortOrder: 0, session: session)
        let task2 = PrepSessionTask(name: "着替え", sortOrder: 1, session: session)
        context.insert(session)
        context.insert(task1)
        context.insert(task2)
        try context.save()

        let fetched = try context.fetch(FetchDescriptor<PrepSession>())
        XCTAssertEqual(fetched.first?.tasks.count, 2)
    }
}
```

**Step 2: テストを実行し失敗を確認する**

Run: `xcodebuild test -project Maniau.xcodeproj -scheme Maniau -destination 'platform=iOS Simulator,name=iPhone 16'`
Expected: FAIL（モデルが存在しない）

**Step 3: 実装する**

`Maniau/Shared/Models/TodoTemplate.swift`:
```swift
import SwiftData

@Model
final class TodoTemplate {
    var name: String
    var sortOrder: Int

    init(name: String, sortOrder: Int) {
        self.name = name
        self.sortOrder = sortOrder
    }
}
```

`Maniau/Shared/Models/PrepSession.swift`:
```swift
import Foundation
import SwiftData

@Model
final class PrepSession {
    var targetDepartureTime: Date
    var departedAt: Date?
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \PrepSessionTask.session)
    var tasks: [PrepSessionTask] = []

    init(targetDepartureTime: Date, createdAt: Date = .now) {
        self.targetDepartureTime = targetDepartureTime
        self.createdAt = createdAt
    }
}
```

`Maniau/Shared/Models/PrepSessionTask.swift`:
```swift
import SwiftData

@Model
final class PrepSessionTask {
    var name: String
    var sortOrder: Int
    var completedAt: Date?
    var session: PrepSession?

    init(name: String, sortOrder: Int, session: PrepSession?) {
        self.name = name
        self.sortOrder = sortOrder
        self.session = session
    }
}
```

**Step 4: テストを実行し成功を確認する**

Run: 同上のコマンド
Expected: `** TEST SUCCEEDED **`

**Step 5: コミット**

```bash
git add Maniau/Shared/Models ManiauTests/SwiftDataModelTests.swift
git commit -m "feat: SwiftDataモデル（TodoTemplate/PrepSession/PrepSessionTask）を追加"
```

---

### Task 4: ストリーク計算ロジックをTDDで実装する

**Files:**
- Create: `Maniau/Shared/StreakCalculator.swift`
- Test: `ManiauTests/StreakCalculatorTests.swift`

ストリークは「直近から日付を遡り、`departedAt <= targetDepartureTime` が連続している件数」として、`PrepSession` の配列から都度算出する（専用カウンタは持たない。設計ドキュメントの理由を参照）。

**Step 1: 失敗するテストを書く**

```swift
import XCTest
@testable import Maniau

final class StreakCalculatorTests: XCTestCase {
    private func session(target: Date, departed: Date?) -> StreakCalculator.SessionResult {
        StreakCalculator.SessionResult(targetDepartureTime: target, departedAt: departed)
    }

    func test_全て成功なら件数がそのままストリークになる() {
        let base = Date(timeIntervalSince1970: 0)
        let sessions = [
            session(target: base, departed: base.addingTimeInterval(-60)),
            session(target: base.addingTimeInterval(86_400), departed: base.addingTimeInterval(86_400 - 60)),
        ]

        XCTAssertEqual(StreakCalculator.currentStreak(sessions: sessions), 2)
    }

    func test_直近が失敗ならストリークは0になる() {
        let base = Date(timeIntervalSince1970: 0)
        let sessions = [
            session(target: base, departed: base.addingTimeInterval(-60)),
            session(target: base.addingTimeInterval(86_400), departed: base.addingTimeInterval(86_400 + 60)),
        ]

        XCTAssertEqual(StreakCalculator.currentStreak(sessions: sessions), 0)
    }

    func test_departedAtがnil_つまり未完了セッションは失敗扱いになる() {
        let base = Date(timeIntervalSince1970: 0)
        let sessions = [session(target: base, departed: nil)]

        XCTAssertEqual(StreakCalculator.currentStreak(sessions: sessions), 0)
    }

    func test_空配列なら0を返す() {
        XCTAssertEqual(StreakCalculator.currentStreak(sessions: []), 0)
    }
}
```

**Step 2: テストを実行し失敗を確認する**

Expected: FAIL（`StreakCalculator` が存在しない）

**Step 3: 実装する**

`Maniau/Shared/StreakCalculator.swift`:
```swift
import Foundation

enum StreakCalculator {
    struct SessionResult {
        var targetDepartureTime: Date
        var departedAt: Date?
    }

    /// sessions は作成日時の昇順を想定しない。内部で targetDepartureTime の降順に並べ替えてから判定する。
    static func currentStreak(sessions: [SessionResult]) -> Int {
        let sorted = sessions.sorted { $0.targetDepartureTime > $1.targetDepartureTime }
        var streak = 0
        for session in sorted {
            guard let departedAt = session.departedAt, departedAt <= session.targetDepartureTime else {
                break
            }
            streak += 1
        }
        return streak
    }
}
```

**Step 4: テストを実行し成功を確認する**

Expected: `** TEST SUCCEEDED **`

**Step 5: コミット**

```bash
git add Maniau/Shared/StreakCalculator.swift ManiauTests/StreakCalculatorTests.swift
git commit -m "feat: ストリーク計算ロジックを追加"
```

---

### Task 5: セッション作成ロジック（テンプレート複製）をTDDで実装する

**Files:**
- Create: `Maniau/Shared/SessionFactory.swift`
- Test: `ManiauTests/SessionFactoryTests.swift`

**Step 1: 失敗するテストを書く**

```swift
import XCTest
import SwiftData
@testable import Maniau

final class SessionFactoryTests: XCTestCase {
    func test_テンプレートの並び順どおりにPrepSessionTaskが複製される() throws {
        let schema = Schema([TodoTemplate.self, PrepSession.self, PrepSessionTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = ModelContext(container)

        let templates = [
            TodoTemplate(name: "着替え", sortOrder: 1),
            TodoTemplate(name: "歯磨き", sortOrder: 0),
        ]
        templates.forEach { context.insert($0) }

        let target = Date()
        let session = SessionFactory.makeSession(
            targetDepartureTime: target,
            templates: templates,
            context: context
        )

        XCTAssertEqual(session.tasks.sorted { $0.sortOrder < $1.sortOrder }.map(\.name), ["歯磨き", "着替え"])
        XCTAssertEqual(session.targetDepartureTime, target)
    }
}
```

**Step 2: テストを実行し失敗を確認する**

Expected: FAIL（`SessionFactory` が存在しない）

**Step 3: 実装する**

`Maniau/Shared/SessionFactory.swift`:
```swift
import Foundation
import SwiftData

enum SessionFactory {
    static func makeSession(
        targetDepartureTime: Date,
        templates: [TodoTemplate],
        context: ModelContext
    ) -> PrepSession {
        let session = PrepSession(targetDepartureTime: targetDepartureTime)
        context.insert(session)

        for template in templates.sorted(by: { $0.sortOrder < $1.sortOrder }) {
            let task = PrepSessionTask(name: template.name, sortOrder: template.sortOrder, session: session)
            context.insert(task)
        }

        return session
    }
}
```

**Step 4: テストを実行し成功を確認する**

Expected: `** TEST SUCCEEDED **`

**Step 5: コミット**

```bash
git add Maniau/Shared/SessionFactory.swift ManiauTests/SessionFactoryTests.swift
git commit -m "feat: テンプレートからPrepSessionを複製するロジックを追加"
```

---

### Task 6: TodoTemplate管理画面を実装する

**Files:**
- Create: `Maniau/App/Views/TemplateListView.swift`
- Modify: `Maniau/App/ManiauApp.swift`（`modelContainer` の付与、ルート画面の切り替え）

**Step 1: `ManiauApp.swift` に `modelContainer` を設定する**

```swift
import SwiftUI
import SwiftData

@main
struct ManiauApp: App {
    var body: some Scene {
        WindowGroup {
            TemplateListView()
        }
        .modelContainer(for: [TodoTemplate.self, PrepSession.self, PrepSessionTask.self])
    }
}
```

**Step 2: `TemplateListView` を実装する**

```swift
import SwiftUI
import SwiftData

struct TemplateListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TodoTemplate.sortOrder) private var templates: [TodoTemplate]
    @State private var newTemplateName = ""

    var body: some View {
        NavigationStack {
            List {
                ForEach(templates) { template in
                    Text(template.name)
                }
                .onDelete(perform: delete)
                .onMove(perform: move)
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    EditButton()
                }
            }
            .safeAreaInset(edge: .bottom) {
                HStack {
                    TextField("新しいタスク", text: $newTemplateName)
                        .textFieldStyle(.roundedBorder)
                    Button("追加", action: addTemplate)
                        .disabled(newTemplateName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding()
            }
            .navigationTitle("出発準備タスク")
        }
    }

    private func addTemplate() {
        let nextOrder = (templates.map(\.sortOrder).max() ?? -1) + 1
        context.insert(TodoTemplate(name: newTemplateName, sortOrder: nextOrder))
        newTemplateName = ""
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            context.delete(templates[index])
        }
    }

    private func move(from source: IndexSet, to destination: Int) {
        var reordered = templates
        reordered.move(fromOffsets: source, toOffset: destination)
        for (index, template) in reordered.enumerated() {
            template.sortOrder = index
        }
    }
}
```

このタスクはSwiftUIの標準コンポーネント（`List`, `@Query`）のみで完結するためユニットテストは追加しない。動作確認はTask 1と同じビルド・実行コマンドでシミュレータ上で行う。

**Step 3: ビルド確認**

```bash
xcodebuild -project Maniau.xcodeproj -scheme Maniau -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Expected: `** BUILD SUCCEEDED **`

**Step 4: コミット**

```bash
git add Maniau/App/Views/TemplateListView.swift Maniau/App/ManiauApp.swift
git commit -m "feat: 出発準備タスクのテンプレート管理画面を追加"
```

---

### Task 7: CoreLocationジオフェンス連携を実装する

**Files:**
- Create: `Maniau/Shared/LocationMonitor.swift`
- Test: `ManiauTests/LocationMonitorTests.swift`

CoreLocationの `CLLocationManager` は実機・シミュレータでの位置イベント発火が環境依存のため直接テストしない。`CLLocationManager` への依存を薄いプロトコルで切り離し、ジオフェンス登録パラメータの組み立てだけをユニットテスト対象にする。

**Step 1: 失敗するテストを書く**

```swift
import XCTest
import CoreLocation
@testable import Maniau

final class LocationMonitorTests: XCTestCase {
    func test_自宅座標からジオフェンス半径100mのリージョンを作る() {
        let home = CLLocationCoordinate2D(latitude: 35.0, longitude: 139.0)
        let region = LocationMonitor.makeHomeRegion(center: home)

        XCTAssertEqual(region.center.latitude, 35.0)
        XCTAssertEqual(region.radius, 100)
        XCTAssertTrue(region.notifyOnExit)
        XCTAssertFalse(region.notifyOnEntry)
    }
}
```

**Step 2: テストを実行し失敗を確認する**

Expected: FAIL（`LocationMonitor` が存在しない）

**Step 3: 実装する**

`Maniau/Shared/LocationMonitor.swift`:
```swift
import CoreLocation

final class LocationMonitor: NSObject {
    static let homeRegionIdentifier = "home-departure-region"

    private let manager: CLLocationManager
    private var onExitHome: (() -> Void)?

    init(manager: CLLocationManager = CLLocationManager()) {
        self.manager = manager
        super.init()
        self.manager.delegate = self
    }

    static func makeHomeRegion(center: CLLocationCoordinate2D) -> CLCircularRegion {
        let region = CLCircularRegion(center: center, radius: 100, identifier: homeRegionIdentifier)
        region.notifyOnEntry = false
        region.notifyOnExit = true
        return region
    }

    func requestAlwaysAuthorization() {
        manager.requestAlwaysAuthorization()
    }

    func startMonitoringHome(center: CLLocationCoordinate2D, onExit: @escaping () -> Void) {
        onExitHome = onExit
        manager.startMonitoring(for: Self.makeHomeRegion(center: center))
    }

    func stopMonitoringHome() {
        for region in manager.monitoredRegions where region.identifier == Self.homeRegionIdentifier {
            manager.stopMonitoring(for: region)
        }
    }
}

extension LocationMonitor: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        guard region.identifier == Self.homeRegionIdentifier else { return }
        onExitHome?()
    }
}
```

**Step 4: テストを実行し成功を確認する**

Expected: `** TEST SUCCEEDED **`

**Step 5: 自宅位置の登録画面を作る**

`Maniau/App/Views/HomeLocationSetupView.swift` を作成し、`MapKit` の `Map` + 長押しで自宅座標を選び `UserDefaults`（または `AppStorage`）に緯度経度を保存するUIを実装する。これは標準SwiftUIコンポーネントで完結するため、実装時にAppleの `Map` / `MapCameraPosition` の最新APIをcontext7で確認しながら進める（このAPIはXcodeのバージョンにより変わりやすいため、計画時点のコードを固定で書かない）。

**Step 6: コミット**

```bash
git add Maniau/Shared/LocationMonitor.swift ManiauTests/LocationMonitorTests.swift Maniau/App/Views/HomeLocationSetupView.swift
git commit -m "feat: 自宅ジオフェンス監視とセットアップ画面を追加"
```

---

### Task 8: セッション進行画面を実装する

**Files:**
- Create: `Maniau/App/Views/SessionView.swift`
- Create: `Maniau/App/SessionController.swift`

**Step 1: `SessionController` を実装する（TODO消化とフェーズ遷移の状態管理）**

`Maniau/App/SessionController.swift`:
```swift
import Foundation
import SwiftData
import Observation

@Observable
final class SessionController {
    private(set) var session: PrepSession
    private let context: ModelContext

    init(session: PrepSession, context: ModelContext) {
        self.session = session
        self.context = context
    }

    var sortedTasks: [PrepSessionTask] {
        session.tasks.sorted { $0.sortOrder < $1.sortOrder }
    }

    var currentPhase: PrepPhase {
        if let next = sortedTasks.first(where: { $0.completedAt == nil }) {
            let remaining = sortedTasks.filter { $0.completedAt == nil }.count
            return .inProgress(currentTaskName: next.name, remainingCount: remaining)
        }
        return .awaitingDeparture
    }

    func complete(task: PrepSessionTask) throws {
        task.completedAt = .now
        try context.save()
    }

    func recordDeparture(at date: Date = .now) throws {
        session.departedAt = date
        try context.save()
    }
}
```

**Step 2: ユニットテストを書く**

`ManiauTests/SessionControllerTests.swift`:
```swift
import XCTest
import SwiftData
@testable import Maniau

final class SessionControllerTests: XCTestCase {
    func makeController() throws -> SessionController {
        let schema = Schema([TodoTemplate.self, PrepSession.self, PrepSessionTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = ModelContext(container)

        let session = PrepSession(targetDepartureTime: Date())
        context.insert(session)
        context.insert(PrepSessionTask(name: "歯磨き", sortOrder: 0, session: session))
        context.insert(PrepSessionTask(name: "着替え", sortOrder: 1, session: session))
        try context.save()

        return SessionController(session: session, context: context)
    }

    func test_未完了タスクが残っていればinProgressになる() throws {
        let controller = try makeController()
        XCTAssertEqual(controller.currentPhase, .inProgress(currentTaskName: "歯磨き", remainingCount: 2))
    }

    func test_全タスク完了でawaitingDepartureになる() throws {
        let controller = try makeController()
        for task in controller.sortedTasks {
            try controller.complete(task: task)
        }
        XCTAssertEqual(controller.currentPhase, .awaitingDeparture)
    }
}
```

**Step 3: テストを実行し成功を確認する**

Run: `xcodebuild test -project Maniau.xcodeproj -scheme Maniau -destination 'platform=iOS Simulator,name=iPhone 16'`
Expected: `** TEST SUCCEEDED **`

**Step 4: `SessionView` を実装する**

```swift
import SwiftUI

struct SessionView: View {
    @Bindable var controller: SessionController

    var body: some View {
        VStack(spacing: 16) {
            switch controller.currentPhase {
            case .inProgress(let currentTaskName, let remainingCount):
                Text(currentTaskName).font(.title)
                Text("残り\(remainingCount)件")
                ForEach(controller.sortedTasks) { task in
                    Button {
                        try? controller.complete(task: task)
                    } label: {
                        Label(task.name, systemImage: task.completedAt == nil ? "circle" : "checkmark.circle.fill")
                    }
                    .disabled(task.completedAt != nil)
                }
            case .awaitingDeparture:
                Text("あとは家を出るだけ！").font(.title)
                Button("家を出た（手動）") {
                    try? controller.recordDeparture()
                }
            }
        }
        .padding()
    }
}
```

「家を出た（手動）」ボタンは、GPS権限が不足している場合のフォールバックとして設計ドキュメントに明記した手動確定手段。Task 7で実装したGPS検知と合わせて、どちらか早い方で `recordDeparture` が呼ばれる。

**Step 5: コミット**

```bash
git add Maniau/App/SessionController.swift Maniau/App/Views/SessionView.swift ManiauTests/SessionControllerTests.swift
git commit -m "feat: セッション進行画面とフェーズ管理ロジックを追加"
```

---

### Task 9: ActivityKit連携（Live Activityの開始・更新・終了）を実装する

**Files:**
- Create: `Maniau/App/LiveActivityController.swift`
- Modify: `Maniau/App/SessionController.swift`（タスク完了・退出記録時にLive Activityへ反映する呼び出しを追加）

**Step 1: `LiveActivityController` を実装する**

```swift
import ActivityKit
import Foundation

enum LiveActivityController {
    static func start(session: PrepSession, phase: PrepPhase) -> Activity<PrepActivityAttributes>? {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return nil }

        let attributes = PrepActivityAttributes(sessionStartedAt: .now)
        let state = PrepActivityAttributes.ContentState(phase: phase, targetDepartureTime: session.targetDepartureTime)

        return try? Activity.request(attributes: attributes, content: .init(state: state, staleDate: nil))
    }

    static func update(phase: PrepPhase, targetDepartureTime: Date) async {
        for activity in Activity<PrepActivityAttributes>.activities {
            let state = PrepActivityAttributes.ContentState(phase: phase, targetDepartureTime: targetDepartureTime)
            await activity.update(.init(state: state, staleDate: nil))
        }
    }

    static func endAll() async {
        for activity in Activity<PrepActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .default)
        }
    }
}
```

`Activity.request` の失敗（`areActivitiesEnabled == false` を含む）は設計ドキュメントのエラーハンドリング方針どおり、戻り値`nil`をそのまま許容しアプリの他機能をブロックしない。

**Step 2: `SessionController` から呼び出す**

`complete(task:)` と `recordDeparture(at:)` の末尾で `LiveActivityController.update` / `.endAll` を呼ぶよう変更する。この変更は既存の `SessionControllerTests` が引き続き通ることで壊れていないことを確認する（`Activity` はテスト環境では常に `.activities` が空のため、既存のアサーションに影響しない）。

**Step 3: テストを実行し既存テストが壊れていないことを確認する**

Run: `xcodebuild test -project Maniau.xcodeproj -scheme Maniau -destination 'platform=iOS Simulator,name=iPhone 16'`
Expected: `** TEST SUCCEEDED **`

**Step 4: コミット**

```bash
git add Maniau/App/LiveActivityController.swift Maniau/App/SessionController.swift
git commit -m "feat: Live Activityの開始・更新・終了ロジックを追加"
```

---

### Task 10: Widget Extension（Live Activity UI）を実装する

**Files:**
- Modify: `Maniau/Widget/ManiauWidgetBundle.swift`（Task 1のプレースホルダーを置き換える）
- Create: `Maniau/Widget/PrepLiveActivityWidget.swift`

**Step 1: Live Activity用のWidgetを実装する**

`Maniau/Widget/PrepLiveActivityWidget.swift`:
```swift
import ActivityKit
import WidgetKit
import SwiftUI

struct PrepLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PrepActivityAttributes.self) { context in
            lockScreenView(state: context.state)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.center) {
                    lockScreenView(state: context.state)
                }
            } compactLeading: {
                Image(systemName: "figure.walk")
            } compactTrailing: {
                Text(context.state.targetDepartureTime, style: .timer)
            } minimal: {
                Image(systemName: "figure.walk")
            }
        }
    }

    @ViewBuilder
    private func lockScreenView(state: PrepActivityAttributes.ContentState) -> some View {
        switch state.phase {
        case .inProgress(let currentTaskName, let remainingCount):
            VStack(alignment: .leading) {
                Text(currentTaskName).font(.headline)
                Text("残り\(remainingCount)件・目標 \(state.targetDepartureTime.formatted(date: .omitted, time: .shortened))")
                    .font(.caption)
            }
            .padding()
        case .awaitingDeparture:
            Text("あとは家を出るだけ！")
                .font(.headline)
                .padding()
        }
    }
}
```

**Step 2: `ManiauWidgetBundle` を置き換える**

```swift
import WidgetKit
import SwiftUI

@main
struct ManiauWidgetBundle: WidgetBundle {
    var body: some Widget {
        PrepLiveActivityWidget()
    }
}
```

Task 1で作った `PlaceholderWidget` / `PlaceholderEntry` / `PlaceholderProvider` は削除する。

**Step 3: ビルド確認**

```bash
xcodebuild -project Maniau.xcodeproj -scheme Maniau -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Expected: `** BUILD SUCCEEDED **`

**Step 4: 実機/シミュレータで目視確認する**

`SessionView` からセッションを開始し、ロック画面とDynamic Islandに表示が出ることを確認する。これは自動テストの対象外（設計ドキュメントのテスト方針を参照）。

**Step 5: コミット**

```bash
git add Maniau/Widget
git commit -m "feat: Live ActivityのロックスクリーンUIとDynamic Island UIを実装"
```

---

### Task 11: 起動時ヘルスチェック画面を実装する

**Files:**
- Create: `Maniau/App/Views/LaunchHealthCheckView.swift`
- Modify: `Maniau/App/ManiauApp.swift`（ルートビューを `LaunchHealthCheckView` でラップする）

**Step 1: 権限状態を表すロジックを実装する**

`Maniau/App/Views/LaunchHealthCheckView.swift`:
```swift
import SwiftUI
import CoreLocation
import ActivityKit

struct LaunchHealthCheckView<Content: View>: View {
    @ViewBuilder var content: () -> Content
    @State private var locationStatus = CLLocationManager().authorizationStatus
    @State private var activitiesEnabled = ActivityAuthorizationInfo().areActivitiesEnabled
    @State private var dismissedWarnings = false

    var body: some View {
        if dismissedWarnings || (locationStatus == .authorizedAlways && activitiesEnabled) {
            content()
        } else {
            List {
                if locationStatus != .authorizedAlways {
                    Section("位置情報") {
                        Text("「常に許可」に設定すると、家を出た瞬間を自動で検知できます。")
                        Button("設定を開く") { openSettings() }
                    }
                }
                if !activitiesEnabled {
                    Section("Live Activities") {
                        Text("設定でLive Activitiesが無効になっています。ロック画面表示なしでも記録は続けられます。")
                        Button("設定を開く") { openSettings() }
                    }
                }
                Button("このまま進める") { dismissedWarnings = true }
            }
        }
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
```

**Step 2: `ManiauApp` から使う**

```swift
WindowGroup {
    LaunchHealthCheckView {
        TemplateListView()
    }
}
```

**Step 3: ビルド確認**

```bash
xcodebuild -project Maniau.xcodeproj -scheme Maniau -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Expected: `** BUILD SUCCEEDED **`

**Step 4: コミット**

```bash
git add Maniau/App/Views/LaunchHealthCheckView.swift Maniau/App/ManiauApp.swift
git commit -m "feat: 起動時の権限ヘルスチェック画面を追加"
```

---

### Task 12: アプリ再起動時の状態復元・二重セッション防止を実装する

**Files:**
- Create: `Maniau/App/SessionRestorer.swift`
- Test: `ManiauTests/SessionRestorerTests.swift`

**Step 1: 失敗するテストを書く**

```swift
import XCTest
import SwiftData
@testable import Maniau

final class SessionRestorerTests: XCTestCase {
    func test_departedAtがnilのセッションのみ未完了として検出する() throws {
        let schema = Schema([TodoTemplate.self, PrepSession.self, PrepSessionTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = ModelContext(container)

        let finished = PrepSession(targetDepartureTime: .now)
        finished.departedAt = .now
        let ongoing = PrepSession(targetDepartureTime: .now)
        context.insert(finished)
        context.insert(ongoing)
        try context.save()

        let result = try SessionRestorer.findOngoingSession(context: context)
        XCTAssertEqual(result?.persistentModelID, ongoing.persistentModelID)
    }

    func test_未完了セッションが無ければnilを返す() throws {
        let schema = Schema([TodoTemplate.self, PrepSession.self, PrepSessionTask.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = ModelContext(container)

        XCTAssertNil(try SessionRestorer.findOngoingSession(context: context))
    }
}
```

**Step 2: テストを実行し失敗を確認する**

Expected: FAIL（`SessionRestorer` が存在しない）

**Step 3: 実装する**

`Maniau/App/SessionRestorer.swift`:
```swift
import Foundation
import SwiftData

enum SessionRestorer {
    static func findOngoingSession(context: ModelContext) throws -> PrepSession? {
        var descriptor = FetchDescriptor<PrepSession>(
            predicate: #Predicate { $0.departedAt == nil }
        )
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}
```

**Step 4: テストを実行し成功を確認する**

Expected: `** TEST SUCCEEDED **`

**Step 5: `ManiauApp` 起動時に呼び出す**

`TemplateListView` を開く前に `SessionRestorer.findOngoingSession` を確認し、未完了セッションがあれば `SessionView` を、新規開始しようとした場合は継続/破棄の確認ダイアログを出す分岐を `TemplateListView` に追加する。UIの具体的な分岐実装はTask 6・8で作成した画面の上に `.confirmationDialog` を1つ追加する程度の変更なので、コード全文はここでは示さず実装時にTask 6/8のコードを踏まえて追記する。

**Step 6: コミット**

```bash
git add Maniau/App/SessionRestorer.swift ManiauTests/SessionRestorerTests.swift
git commit -m "feat: 未完了セッションの復元検出ロジックを追加"
```

---

### Task 13: 履歴・ストリーク表示画面を実装する

**Files:**
- Create: `Maniau/App/Views/HistoryView.swift`

**Step 1: 実装する**

```swift
import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(sort: \PrepSession.targetDepartureTime, order: .reverse) private var sessions: [PrepSession]

    private var streak: Int {
        StreakCalculator.currentStreak(
            sessions: sessions.map { .init(targetDepartureTime: $0.targetDepartureTime, departedAt: $0.departedAt) }
        )
    }

    var body: some View {
        List {
            Section {
                Text("現在のストリーク: \(streak)日")
                    .font(.headline)
            }
            Section("履歴") {
                ForEach(sessions) { session in
                    HStack {
                        Text(session.targetDepartureTime.formatted(date: .abbreviated, time: .shortened))
                        Spacer()
                        if let departedAt = session.departedAt {
                            Text(departedAt <= session.targetDepartureTime ? "成功" : "遅刻")
                        } else {
                            Text("未完了")
                        }
                    }
                }
            }
        }
        .navigationTitle("履歴")
    }
}
```

`StreakCalculator` はTask 4で実装済みのロジックをそのまま再利用する（新しいロジックは追加しない）。

**Step 2: ビルド確認**

```bash
xcodebuild -project Maniau.xcodeproj -scheme Maniau -destination 'platform=iOS Simulator,name=iPhone 16' build
```

Expected: `** BUILD SUCCEEDED **`

**Step 3: コミット**

```bash
git add Maniau/App/Views/HistoryView.swift
git commit -m "feat: 履歴・ストリーク表示画面を追加"
```

---

## この計画の後

- カレンダー連携、Dynamic Islandからのインタラクティブ操作、ポイント/レベル制は設計ドキュメントのスコープ外どおりここでは実装しない
- 全Task完了後、実機で「TODO消化 → 家を出る → Live Activity終了 → 履歴に記録される」の一連の流れを通しで確認する
