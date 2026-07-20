# 出発準備ゲーミフィケーションアプリ 設計

目標の出発時刻までに家を出ることをゲーミフィケーションで後押しする iOS ネイティブアプリの設計。出発準備の TODO を消化し、GPS で実際の退出を検知して記録する。

## 目的（WHY）

遅刻防止を「時刻を見て焦る」体験ではなく、TODO 消化とクリアタイム記録によるゲーム的な達成体験にする。Live Activity / Dynamic Island でロック画面上に進捗を出し続けることで、アプリを開かなくても現在地（タスク・残り時間）が分かる状態を作る。

## スコープ

iOS ネイティブのみ。Android / クロスプラットフォームは対象外とする。Live Activity は WidgetKit Extension のネイティブ実装が前提になり、クロスプラットフォームにしても Live Activity 部分は結局ネイティブコードが必要になるため。

## アーキテクチャ

単一 Xcode プロジェクトに 3 つの構成要素を持たせる。

- **メインアプリ**（SwiftUI）— セッション設定、TODO 編集・完了操作、履歴・ストリーク表示、GPS 監視（CoreLocation）、起動時ヘルスチェック
- **Widget Extension**（WidgetKit）— Live Activity / Dynamic Island の UI 表示
- **共有ファイル群** — `ActivityAttributes`（Live Activity のスキーマ）と SwiftData のモデル定義。App Group 経由で両ターゲットからアクセスする

TODO の完了操作は初期はメインアプリ内でのみ行う。Dynamic Island からの直接操作（App Intents 連携）は、基本の流れが安定してから追加実験する対象とし、今回のスコープには含めない。

## データモデル

**共有スキーマ**

```swift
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

**SwiftData モデル**

- `TodoTemplate` — 出発準備タスクの雛形（名前・並び順）。セッション開始時にこのテンプレートから複製する
- `PrepSession` — 1 回分の出発準備記録。目標出発時刻、GPS で確定した実際の退出時刻、作成日時を持つ
- `PrepSessionTask` — セッションに紐づく TODO 1 件。テンプレートからの複製で、完了時刻を記録する（`PrepSession` に対して 1 対多）

ストリーク（連続成功日数）は `PrepSession` を日付順に見て「退出時刻 ≤ 目標出発時刻」の連続数をクエリ時に算出する。値としては保持せず、`PrepSession` の記録から都度導出することで二重管理を避ける。1 日 1 セッションの運用を前提としており、`PrepSession` の件数をそのまま日数として数える。同一日に複数セッションが生じた場合は、日数ではなくセッション数としてカウントされる。

## データフロー（セッションのライフサイクル）

1. **開始** — 目標出発時刻を設定し、`TodoTemplate` から `PrepSessionTask` を複製して `PrepSession` を作成する。自宅を中心とする `CLCircularRegion` の監視を開始し、Live Activity を起動する
2. **TODO 消化** — 完了操作のたびに `PrepSessionTask.completedAt` を記録し、Live Activity の `ContentState` を次のタスク名・残数で更新する
3. **全 TODO 完了** — `PrepPhase` を `.awaitingDeparture` に遷移させる。この時点では退出はまだ確定していない
4. **出発検知** — `CLLocationManagerDelegate` の `didExitRegion` でジオフェンス脱出を検知し、`PrepSession.departedAt` に記録する。Live Activity を終了し、監視を停止する

CoreLocation の region monitoring は OS レベルで登録されるため、アプリがバックグラウンドや強制終了状態でも、脱出時に iOS がアプリをサイレント起動してイベントを届ける。ジオフェンス検知には数十秒〜数分の遅延が起こり得る前提で設計する。

## エラーハンドリング

- **起動時ヘルスチェック** — アプリ起動のたびに位置情報権限（常に許可）と Live Activities 有効フラグ（`ActivityAuthorizationInfo().areActivitiesEnabled`）を確認する画面を通す。揃っていれば即座にメイン画面へ進み、不足があれば該当項目と設定アプリへの導線を表示する
- **位置情報権限が不足する場合** — ヘルスチェックで拒否・When In Use のみと分かっても先には進める。Live Activity とメインアプリの双方に手動の「家を出た」ボタンを常設し、GPS が使えなくても記録が完結するようにする
- **Live Activity が起動できない場合** — `Activity.request` が失敗しても、TODO 消化・GPS 監視・記録自体は独立して動作させる。Live Activity は補助的な表示という位置づけにする
- **アプリ再起動時の状態復元** — 進行中セッション中にアプリが終了しても、再起動時に SwiftData から未完了の `PrepSession` を検出し、`Activity<PrepActivityAttributes>.activities` から対応する Live Activity を再紐付けする
- **二重セッション防止** — 進行中の `PrepSession`（`departedAt == nil`）が存在する間は、ルート画面が新規セッション開始 UI（`TemplateListView`）ではなく進行中セッション画面（`SessionView`）を表示する。新規セッション開始 UI 自体が到達不能になるため、確認ダイアログは不要

## テスト方針

- **ユニットテスト対象** — ストリーク計算、`PrepPhase` の状態遷移、`TodoTemplate` から `PrepSession`/`PrepSessionTask` への複製ロジック。SwiftData は `ModelConfiguration(isStoredInMemoryOnly: true)` でインメモリ DB を使い XCTest で検証する
- **手動確認が中心になる部分** — Live Activity / Dynamic Island の UI、CoreLocation の実際のジオフェンス脱出検知（シミュレータの GPX 位置シミュレーションで大枠を確認しつつ、最終的には実機での確認が要る）、バックグラウンド終了後の状態復元
- iOS ビルド・テストの CI ジョブ追加は、プロジェクトが実在してから検討する

## スコープ外

- カレンダー連携での目標出発時刻の自動算出
- Dynamic Island / ロック画面からのインタラクティブな TODO 完了操作（App Intents 連携）
- ポイント・レベル制などのゲーミフィケーション拡張（今回は TODO 消化とクリアタイム記録のみ）
