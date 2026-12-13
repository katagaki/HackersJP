//
//  TranslationManager.swift
//  Hackers
//
//  Created by シンジャスティン on 2026/12/13.
//

import Foundation
import Translation

@MainActor
final class TranslationManager: ObservableObject {

    static let shared = TranslationManager()

    @Published var configuration: TranslationSession.Configuration?

    private struct PendingRequest {
        let text: String
        let continuation: CheckedContinuation<String?, Never>
    }

    private let batchSize = 20
    private var pendingRequests: [PendingRequest] = []
    private var waiter: CheckedContinuation<Void, Never>?
    private var isSessionActive = false
    private var isUnavailable = false

    func translate(_ text: String) async -> String? {
        guard !isUnavailable,
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        return await withCheckedContinuation { continuation in
            pendingRequests.append(PendingRequest(text: text, continuation: continuation))
            if isSessionActive {
                wakeUp()
            } else {
                requestSession()
            }
        }
    }

    // Keeps the session from translationTask alive and feeds it queued requests in batches
    func run(_ session: TranslationSession) async {
        isSessionActive = true
        do {
            try await session.prepareTranslation()
        } catch {
            isUnavailable = true
            finishSession()
            return
        }
        while !Task.isCancelled {
            if pendingRequests.isEmpty {
                await withTaskCancellationHandler {
                    await withCheckedContinuation { continuation in
                        waiter = continuation
                    }
                } onCancel: {
                    Task { @MainActor in
                        self.wakeUp()
                    }
                }
                continue
            }
            let batch = Array(pendingRequests.prefix(batchSize))
            pendingRequests.removeFirst(batch.count)
            let requests = batch.enumerated().map { index, request in
                TranslationSession.Request(sourceText: request.text, clientIdentifier: String(index))
            }
            var results: [String: String] = [:]
            if let responses = try? await session.translations(from: requests) {
                for response in responses {
                    if let identifier = response.clientIdentifier {
                        results[identifier] = response.targetText
                    }
                }
            }
            for (index, request) in batch.enumerated() {
                request.continuation.resume(returning: results[String(index)])
            }
        }
        finishSession()
    }

    private func requestSession() {
        if configuration == nil {
            configuration = TranslationSession.Configuration(
                source: Locale.Language(identifier: "en"),
                target: Locale.Language(identifier: "ja"))
        } else {
            configuration?.invalidate()
        }
    }

    private func wakeUp() {
        waiter?.resume()
        waiter = nil
    }

    private func finishSession() {
        isSessionActive = false
        let requests = pendingRequests
        pendingRequests.removeAll()
        requests.forEach { $0.continuation.resume(returning: nil) }
    }
}
