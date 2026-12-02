//
//  Industry.swift
//  WalletBuddy
//
//  Created by Hector Lliguichuzca on 11/30/26.
//
import UIKit
import Foundation
import UIKit

struct Industry: Codable, Identifiable, Hashable {
    let value: String
    let label: String
    var id: String { value }

    // Used until the server list loads, or if the request fails.
    static let fallback: [Industry] = [
        Industry(value: "construction", label: "Construction"),
        Industry(value: "education", label: "Education"),
        Industry(value: "finance", label: "Finance"),
        Industry(value: "government", label: "Government"),
        Industry(value: "healthcare", label: "Healthcare"),
        Industry(value: "hospitality", label: "Hospitality"),
        Industry(value: "information_technology", label: "Information Technology"),
        Industry(value: "manufacturing", label: "Manufacturing"),
        Industry(value: "retail", label: "Retail"),
        Industry(value: "transportation", label: "Transportation"),
        Industry(value: "utilities", label: "Utilities"),
        Industry(value: "other", label: "Other")
    ]
}

struct IndustriesResponse: Codable {
    let industries: [Industry]
}
