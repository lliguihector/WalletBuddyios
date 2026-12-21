//
//  BeaconCodeParser.swift
//  WalletBuddy
//
//  Created by Hector Lliguichuzca on 12/18/26.
//
import Foundation

enum BeaconCodeParser {

    static let host = "determit.com"
    static let codeLength = 12

    private static func normalize(_ text: String) -> String {
        text.uppercased().filter { $0.isASCII && ($0.isLetter || $0.isNumber) }
    }

    /// From a scanned QR string: https://determit.com/b/<code>, or a bare code.
    /// Returns nil if it isn't one of your beacon QR codes.
    static func claimCode(fromQR text: String) -> String? {
        print("Beacon Data Scanded String before parsing: \(text)")
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)

        if let url = URL(string: trimmed), let scheme = url.scheme, !scheme.isEmpty {
            guard scheme.lowercased() == "https",
                  url.host?.lowercased() == host else { return nil }

            let parts = url.pathComponents          // ["/", "b", "<code>"]
            guard parts.count == 3, parts[1] == "b" else { return nil }

            let code = normalize(parts[2])
            return code.count == codeLength ? code : nil
        }

        // Bare code (no slashes)
        guard !trimmed.contains("/") else { return nil }
        let code = normalize(trimmed)
        return code.count == codeLength ? code : nil
    }

    /// From the manual entry field: dashes and spaces are fine.
    static func claimCode(fromManualEntry text: String) -> String? {
        let code = normalize(text)
        return code.count == codeLength ? code : nil
    }
}

