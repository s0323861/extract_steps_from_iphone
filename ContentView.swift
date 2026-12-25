//
//  ContentView.swift
//  向井聡の歩数
//
//  Created by 向井聡 on 2026/12/25.
//

import HealthKit
import SwiftUI
import UniformTypeIdentifiers

struct DailyStep: Identifiable {
    let date: Date
    let steps: Int
    var id: Date { date }
}

struct CSVDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText] }

    var text: String

    init(text: String = "") {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let text = String(data: data, encoding: .utf8) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.text = text
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}

struct ContentView: View {
    @State private var dailySteps: [DailyStep] = []
    @State private var status = "まだ取得していません"
    @State private var isLoading = false
    @State private var showingExporter = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text(status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                HStack {
                    Button {
                        Task { await loadSteps() }
                    } label: {
                        if isLoading {
                            ProgressView()
                        } else {
                            Text("歩数を取得")
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(isLoading)

                    Button("CSVを書き出す") {
                        showingExporter = true
                    }
                    .buttonStyle(.bordered)
                    .disabled(dailySteps.isEmpty)
                }

                List(dailySteps.reversed()) { dailyStep in
                    HStack {
                        Text(dailyStep.date, format: .dateTime.year().month().day())
                        Spacer()
                        Text("\(dailyStep.steps) 歩")
                            .monospacedDigit()
                    }
                }
            }
            .padding(.top)
            .navigationTitle("歩数CSV")
            .fileExporter(
                isPresented: $showingExporter,
                document: CSVDocument(text: makeCSV()),
                contentType: .commaSeparatedText,
                defaultFilename: "steps"
            ) { result in
                switch result {
                case .success(let url):
                    status = "保存しました: \(url.lastPathComponent)"
                case .failure(let error):
                    if let cocoaError = error as? CocoaError,
                       cocoaError.code == .userCancelled {
                        status = "書き出しをキャンセルしました"
                    } else {
                        status = "書き出しエラー: \(error.localizedDescription)"
                    }
                }
            }
        }
    }

    @MainActor
    private func loadSteps() async {
        guard HKHealthStore.isHealthDataAvailable() else {
            status = "この端末ではヘルスケアデータを利用できません"
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let steps = try await fetchDailySteps()
            dailySteps = steps
            status = steps.isEmpty
                ? "データがありません。歩数の読み取り許可を確認してください"
                : "\(steps.count) 日分を取得しました"
        } catch {
            status = "取得エラー: \(error.localizedDescription)"
        }
    }

    private func fetchDailySteps() async throws -> [DailyStep] {
        let healthStore = HKHealthStore()
        let stepType = HKQuantityType(.stepCount)
        let readTypes: Set<HKObjectType> = [stepType]

        try await healthStore.requestAuthorization(toShare: [], read: readTypes)

        let calendar = Calendar.current
        let start = calendar.date(from: DateComponents(year: 2013, month: 1, day: 1))!
        let today = calendar.startOfDay(for: Date())
        let end = calendar.date(byAdding: .day, value: 1, to: today)!

        let predicate = HKQuery.predicateForSamples(
            withStart: start,
            end: end,
            options: .strictStartDate
        )
        let samplePredicate = HKSamplePredicate.quantitySample(
            type: stepType,
            predicate: predicate
        )
        let descriptor = HKStatisticsCollectionQueryDescriptor(
            predicate: samplePredicate,
            options: .cumulativeSum,
            anchorDate: start,
            intervalComponents: DateComponents(day: 1)
        )

        let collection = try await descriptor.result(for: healthStore)

        var stepsByDate: [Date: Int] = [:]
        for statistics in collection.statistics() {
            let date = calendar.startOfDay(for: statistics.startDate)
            let steps = statistics.sumQuantity()?.doubleValue(for: .count()) ?? 0
            stepsByDate[date] = Int(steps.rounded())
        }

        guard let firstDate = stepsByDate
            .filter({ $0.value > 0 })
            .keys
            .min() else {
            return []
        }

        var result: [DailyStep] = []
        var date = firstDate
        while date <= today {
            result.append(DailyStep(date: date, steps: stepsByDate[date] ?? 0))
            guard let nextDate = calendar.date(byAdding: .day, value: 1, to: date) else {
                break
            }
            date = nextDate
        }
        return result
    }

    private func makeCSV() -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"

        let lines = ["date,steps"] + dailySteps.map {
            "\(formatter.string(from: $0.date)),\($0.steps)"
        }
        return lines.joined(separator: "\n") + "\n"
    }
}
