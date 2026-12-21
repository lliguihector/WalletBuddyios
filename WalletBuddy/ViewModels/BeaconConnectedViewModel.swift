//
//  BeaconConnectedViewModel.swift
//  WalletBuddy
//
//  Created by Hector Lliguichuzca on 12/20/26.
//
import SwiftUI

//MARK: -- Request body
struct UpdateBeaconRequest: Encodable{
    let name: String
    let icon: String
}


@MainActor
final class BeaconConnectedViewModel: ObservableObject {

    @Published var name: String
    @Published var selectedIcon: String
    @Published var isSaving = false
    @Published var errorMessage: String?

    let beacon: Beacon

    private var savedName: String
    private var savedIcon: String
    private let apiService: ApiService
    private let firebaseAuthService: FirebaseAuthManager
    // ADJUST: match however your other view models get these two services
    init(beacon: Beacon,
         apiService: ApiService = .shared,
         firebaseAuthService: FirebaseAuthManager = .shared) {
        self.beacon = beacon
        self.apiService = apiService
        self.firebaseAuthService = firebaseAuthService

        let startName = beacon.name ?? ""
        let startIcon = beacon.icon ?? BeaconIcons.defaultIcon
        self.name = startName
        self.selectedIcon = startIcon
        self.savedName = startName
        self.savedIcon = startIcon
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var hasChanges: Bool {
        trimmedName != savedName || selectedIcon != savedIcon
    }

    /// Saves the name and icon if they changed.
    /// Returns true when it's OK to move on (nothing to save, or the save worked).
    func saveIfNeeded() async -> Bool {
        guard hasChanges else { return true }

        guard !trimmedName.isEmpty else {
            errorMessage = "Give this beacon a name."
            return false
        }

        isSaving = true
        errorMessage = nil
        defer { isSaving = false }

        do {
            // Get Firebase ID token
            guard let idToken = try await firebaseAuthService.getIDToken(forceRefresh: true) else {
                errorMessage = APIError.unauthorized.localizedDescription
                return false
            }

            let body = UpdateBeaconRequest(name: trimmedName, icon: selectedIcon)

            // API CALL
            let result = await apiService.updateBeacon(token: idToken, id: beacon.id, body: body)

            switch result {
            case .success:
                savedName = trimmedName
                savedIcon = selectedIcon
                return true

            case .failure(let error):
                errorMessage = error.localizedDescription
                return false
            }

        } catch {
            errorMessage = "Unexpected error: \(error.localizedDescription)"
            return false
        }
    }
}
