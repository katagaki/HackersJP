//
//  StoryManager+Translation.swift
//  Hackers
//
//  Created by シンジャスティン on 2023/08/28.
//

import Foundation

extension StoryManager {

    // MARK: - Translation

    func translateText(_ text: String) async -> String {
        await TranslationManager.shared.translate(text) ?? ""
    }
}
