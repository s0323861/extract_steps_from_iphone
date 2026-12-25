# 👣 Extract Steps from iPhone

iPhoneのヘルスケアに記録された過去の歩数を、日別に集計してCSVファイルへ書き出すための、シンプルなSwiftUIサンプルです。📱✨

マラソン大会の日🏃‍♂️や、たくさん歩いた旅行の日✈️など、長年の歩数データを振り返って分析するのに使えます。

## ✨ できること

- 🩺 HealthKitから歩数（`stepCount`）を読み取る
- 📅 2013年1月1日から今日までの歩数を1日ごとに集計する
- 📋 取得した日別歩数をアプリ内に一覧表示する
- 💾 `steps.csv`としてファイルに書き出す
- 0️⃣ 最初に歩数が記録された日以降は、記録のない日も0歩として残す

## 🛠️ 必要なもの

- 📱 iOS 16以降のiPhone実機
- 💻 Xcode
- 🍎 アプリへ署名するためのApple ID
- 🔓 iPhoneのデベロッパモード

シミュレータには自動記録された歩数がないため、動作確認は実機で行ってください。

## 🚀 使い方

このリポジトリには、アプリの中心となる`ContentView.swift`だけを置いています。まずはXcodeで新しいiOSアプリのプロジェクトを作成してください。

1. XcodeでSwiftUIのiOSアプリプロジェクトを作成する
2. プロジェクト内の`ContentView.swift`を、このリポジトリのファイルで置き換える
3. ターゲットの「Signing & Capabilities」で **HealthKit** capabilityを追加する
   - 「Clinical Health Records」のチェックは不要です
4. ターゲットの「Info」に **Privacy - Health Share Usage Description** を追加する
   - 例：`歩数を日別に集計してCSVに書き出すため`
5. iPhone実機を選んでアプリを実行する
6. 「歩数を取得」をタップし、歩数の読み取りを許可する
7. 「CSVを書き出す」をタップして、保存先を選ぶ

## 📄 CSVの形式

```csv
date,steps
2024-01-01,8234
2024-01-02,10231
2024-01-03,0
```

| 列 | 内容 |
| --- | --- |
| `date` | 日付（`yyyy-MM-dd`） |
| `steps` | その日の歩数 |

## 🔍 仕組み

`HKStatisticsCollectionQueryDescriptor`を使い、歩数を1日ごとの区間に分けて合計しています。

```swift
let descriptor = HKStatisticsCollectionQueryDescriptor(
    predicate: samplePredicate,
    options: .cumulativeSum,
    anchorDate: start,
    intervalComponents: DateComponents(day: 1)
)
```

CSVの保存には、SwiftUIの`fileExporter`を使っています。iCloud DriveやiPhone内のフォルダなど、保存先を選べます。☁️

## ⚠️ 注意点

- 🕒 今日の歩数は、取得した時点までの途中経過です
- 0️⃣ 0歩の日は、実際に歩かなかった日とは限りません。iPhoneを持ち歩いていなかった可能性もあります
- 🔐 このサンプルは歩数を読み取るだけで、外部サーバーへ送信しません
- 🚫 歩数の読み取りを許可しなかった場合は、iPhoneの「設定 > プライバシーとセキュリティ > ヘルスケア」から許可を変更できます

## 🌱 今後追加したいもの

- 🚶 歩行＋ランニングの距離
- 🪜 上った階数
- 🔥 アクティブエネルギー
- 🏃 ワークアウト記録の一覧
- 📊 月別・年別グラフ

---

歩数データには、大会や旅行など、その日の思い出がたくさん詰まっています。👣🎉
