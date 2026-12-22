//
//  BeaconScanviewModel.swift
//  WalletBuddy
//
//  Created by Hector Lliguichuzca on 12/17/26.
//
import SwiftUI
import AVFoundation



@MainActor
final class BeaconScanViewModel: ObservableObject{
    
    
    enum ScanState: Equatable{
        case checkingPermission
        case scanning
        case claiming
        case cameraDenied
        case error(String)
    }
    
    //Notify the UI when property has changed
    @Published var state: ScanState = .checkingPermission
    @Published var isTorchOn = false
    
    //
       @Published var showManualEntry = false
       @Published var manualCode = ""
       @Published var manualError: String?

    
    
    /// Set by the view: called once a beacon has been claimed
    var onClaimed: ((Beacon) -> Void)?
    
    
    //Dependencis
    private let apiService: ApiService
    private let firebaseAuthService: FirebaseAuthManager
    private var lastScan: (text: String, date: Date)?
    private var didClaim = false
    //Imitialization
    init(apiService: ApiService = .shared, firebaseAuthService: FirebaseAuthManager = .shared, ){
        self.apiService = apiService
        self.firebaseAuthService = firebaseAuthService
  
    }
    
    
    
    //The camera runs while scanning ( or showing an error), but not while
    //Claiming or while the manueal entry sheeet is peresent
    var isScannerActive: Bool{
        guard !showManualEntry else { return false}
        switch state{
        case .scanning, .error: return true
        default: return false
        }
    }
    
    //Reset QR Scanner after Claiming beacon
    func resetAfterClaim() {
        guard state == .claiming else { return }
        manualCode = ""
        state = .scanning
    }
    
    //MARK: Camera permission
    ///Safe to call repeatedly (on appear, and when returning from settings).
    func refreshPermission() async{
        
       /* This only continues if the screen is in one of two states:

        .checkingPermission: the first time the screen opens
        .cameraDenied: the camera was off earlier, and the admin may have just turned it on in Settings*/
        guard state == .checkingPermission || state == .cameraDenied else { return }
       // This reads the camera permission without showing anything to the user. It returns one of four values: .authorized, .notDetermined, .denied, or .restricted. The switch handles each.
        switch AVCaptureDevice.authorizationStatus(for: .video) {
             case .authorized:
                 state = .scanning
             case .notDetermined:
                 let granted = await AVCaptureDevice.requestAccess(for: .video)
                 state = granted ? .scanning : .cameraDenied
             default:
                 state = .cameraDenied
             }
    }
    
    

    
    // MARK: Scanning

      func handleScanned(_ text: String) {
          guard isScannerActive else { return }

          // Don't re-process the same QR while an error is showing
          if let last = lastScan, last.text == text, Date().timeIntervalSince(last.date) < 3 {
              return
          }
          lastScan = (text, Date())

          // Parse: pull the claim code out of the QR link
          guard let code = BeaconCodeParser.claimCode(fromQR: text) else {
           
              fail("That's not a Determit beacon. Try again, or enter the code manually.",
                  
                   fromManualEntry: false)
              return
          }

          Task { await claim(code, fromManualEntry: false) }
      }

    func submitManualCode() {
          guard state != .claiming else { return }

          guard let code = BeaconCodeParser.claimCode(fromManualEntry: manualCode) else {
              manualError = "Enter the 12-character code printed under the QR code."
              return
          }

          Task { await claim(code, fromManualEntry: true) }
      }

    
    // MARK: Claiming

       private func claim(_ code: String, fromManualEntry: Bool) async {
           state = .claiming
           manualError = nil

           do {
               // Get Firebase ID token
               guard let idToken = try await firebaseAuthService.getIDToken(forceRefresh: true) else {
                   fail(APIError.unauthorized.localizedDescription, fromManualEntry: fromManualEntry)
                   return
               }

               // API CALL
               let result = await apiService.claimBeacon(token: idToken, code: code)

               switch result {
               case .success(let beacon):
                   UINotificationFeedbackGenerator().notificationOccurred(.success)
                   isTorchOn = false
                   showManualEntry = false
                   // Stay in .claiming so the camera stays paused while the parent navigates on
                   onClaimed?(beacon)

               case .failure(let error):
                   fail(error.localizedDescription, fromManualEntry: fromManualEntry)
               }

           } catch {
               fail("Unexpected error: \(error.localizedDescription)", fromManualEntry: fromManualEntry)
           }
       }

       private func fail(_ message: String, fromManualEntry: Bool) {
           UINotificationFeedbackGenerator().notificationOccurred(.error)

           if fromManualEntry {
               manualError = message
               state = .scanning
           } else {
               state = .error(message)
           }
       }
    
    
}
