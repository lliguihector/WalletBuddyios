//
//  BeaconScanView.swift
//  WalletBuddy
//
//  Created by Hector Lliguichuzca on 12/17/26.
//

import SwiftUI
import SafariServices


struct BeaconScanView: View{
    
    
    @EnvironmentObject var onboardingVM: AdminOnboardingViewModel
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var viewModel = BeaconScanViewModel()
    @State private var showShop = false
    
    
    
    var onClaimed: (Beacon) -> Void
    var onSkip: () -> Void
    
    // Replace with your storefront URL
      private let shopURL = URL(string: "https://determit.com")!
    
    
    
    //MARK: Body
    var body: some View{
        
        VStack(alignment: .leading, spacing: 0) {
            
            titleBlock
            
            if case .error(let message) = viewModel.state {
                errorBanner(message)
                    .padding(.top, 12)
            }
            
            cameraArea
                .padding(.top, 14)
            
            footer
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .task {
            viewModel.onClaimed = onClaimed
            await viewModel.refreshPermission()
            
        }
        // iOS 17+ form. On iOS 16 use: .onChange(of: scenePhase) { phase in ... }
               .onChange(of: scenePhase) { _, phase in
                   if phase == .active {
                       Task { await viewModel.refreshPermission() }
                   }
               }
               .sheet(isPresented: $viewModel.showManualEntry) {
                   ManualCodeSheet(viewModel: viewModel)
               }
               .sheet(isPresented: $showShop) {
                   ShopSafariView(url: shopURL).ignoresSafeArea()
               }
               //MARK: Navigation
               .navigationTitle("Scan Beacon")
               .navigationBarTitleDisplayMode(.inline)
               .toolbar {
                   ToolbarItem(placement: .principal) {
                       VStack(spacing: 2) {
                           Text("Step \(onboardingVM.currentStep) of \(onboardingVM.totalSteps)")
                               .font(.caption)
                               .foregroundStyle(.secondary)

                           ProgressView(
                               value: Double(onboardingVM.currentStep),
                               total: Double(onboardingVM.totalSteps)
                           )
                           .progressViewStyle(.linear)
                           .frame(width: 160)
                           .tint(.blue)
                       }
                   }
               }
        
    }
    
    
    
 //MARK: - Section
    
    private var titleBlock: some View{
        VStack(alignment: .leading, spacing: 4){
        
            Text("Scan your beacon")
                .font(.title2.weight(.semibold))
                
                      if viewModel.state != .cameraDenied {
                    
                    
                    Text("Point your camera at the QR code on the beacon.")
                        .font(.subheadline)
                        .foregroundStyle(Color(.secondaryLabel))
                }
                
          
            }
    }
    
    
    //MARK: Camera Area
    
    @ViewBuilder
    private var cameraArea: some View {
        switch viewModel.state {
        case .checkingPermission:
            ProgressView()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .cameraDenied:
            deniedArea
        case .scanning, .claiming, .error:
            scannerArea
        }
    }

    private var scannerArea: some View {
        ZStack {
            QRScannerView(
                isActive: viewModel.isScannerActive,
                isTorchOn: viewModel.isTorchOn
            ) { text in
                viewModel.handleScanned(text)
            }

            // Viewfinder frame
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.white.opacity(0.9), lineWidth: 3)
                .frame(width: 190, height: 190)

            // Claiming overlay
            if viewModel.state == .claiming {
                Color.black.opacity(0.55)
                VStack(spacing: 10) {
                    ProgressView()
                        .tint(.white)
                    Text("Adding your beacon…")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white)
                }
            } else {
                // Torch toggle
                VStack {
                    HStack {
                        Spacer()
                        Button {
                            viewModel.isTorchOn.toggle()
                        } label: {
                            Image(systemName: viewModel.isTorchOn ? "bolt.fill" : "bolt.slash.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(.white)
                                .frame(width: 36, height: 36)
                                .background(Color.black.opacity(0.4))
                                .clipShape(Circle())
                        }
                        .accessibilityLabel("Flashlight")
                    }
                    Spacer()
                }
                .padding(12)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 260)
        .frame(maxHeight: .infinity)
        .background(Color.black)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var deniedArea: some View {
        VStack(spacing: 12) {
            Spacer()

            Image(systemName: "video.slash")
                .font(.system(size: 36))
                .foregroundStyle(Color(.secondaryLabel))

            Text("Camera access is off")
                .font(.headline)

            Text("Allow camera access in Settings to scan the QR code, or type the code printed under it.")
                .font(.subheadline)
                .foregroundStyle(Color(.secondaryLabel))
                .multilineTextAlignment(.center)

            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Text("Open Settings")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .foregroundStyle(Color(.systemBackground))
                    .background(Color(.label))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
            .padding(.top, 4)

            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 8)
    }

    
    //MARK: Error Banner
    private func errorBanner(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.circle")
            Text(message)
                .font(.footnote)
            Spacer(minLength: 0)
        }
        .foregroundStyle(.red)
        .padding(12)
        .background(Color.red.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 10))
    }
    
    
    //MARK: Footer
    private var footer: some View {
         VStack(spacing: 6) {

             Button {
                 viewModel.manualError = nil
                 viewModel.showManualEntry = true
             } label: {
                 Text("Enter code manually")
                     .font(.headline)
                     .frame(maxWidth: .infinity)
                     .frame(height: 50)
                     .foregroundStyle(Color(.label))
                     .overlay(
                         RoundedRectangle(cornerRadius: 12)
                             .stroke(Color(.separator))
                     )
             }
             .disabled(viewModel.state == .claiming)

             Button(action: onSkip) {
                 Text("Skip for now")
                     .font(.subheadline)
                     .foregroundStyle(Color(.secondaryLabel))
                     .frame(maxWidth: .infinity)
                     .frame(height: 40)
             }
             .disabled(viewModel.state == .claiming)

             HStack(spacing: 4) {
                 Text("Don't have a beacon?")
                     .foregroundStyle(Color(.secondaryLabel))
                 Button {
                     showShop = true
                 } label: {
                     HStack(spacing: 2) {
                         Text("Get beacons")
                         Image(systemName: "arrow.up.right.square")
                     }
                     .foregroundStyle(.blue)
                 }
             }
             .font(.footnote)
         }
         .padding(.top, 14)
     }
    
    
    
    // MARK: - Manual entry sheet

    private struct ManualCodeSheet: View {

        @ObservedObject var viewModel: BeaconScanViewModel
        @FocusState private var isFocused: Bool

        var body: some View {
            NavigationStack {
                VStack(alignment: .leading, spacing: 12) {

                    Text("You'll find the code printed under the QR code.")
                        .font(.subheadline)
                        .foregroundStyle(Color(.secondaryLabel))

                    TextField("K7M2-9QXD-4TWE", text: $viewModel.manualCode)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .font(.system(.title3, design: .monospaced))
                        .textFieldStyle(.roundedBorder)
                        .focused($isFocused)
                        .submitLabel(.go)
                        .onSubmit { viewModel.submitManualCode() }

                    if let error = viewModel.manualError {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(.red)
                    }

                    Button {
                        viewModel.submitManualCode()
                    } label: {
                        Group {
                            if viewModel.state == .claiming {
                                ProgressView().tint(Color(.systemBackground))
                            } else {
                                Text("Connect beacon").font(.headline)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .foregroundStyle(Color(.systemBackground))
                        .background(Color(.label))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(viewModel.state == .claiming)
                    .padding(.top, 4)

                    Spacer()
                }
                .padding(20)
                .navigationTitle("Enter beacon code")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { viewModel.showManualEntry = false }
                    }
                }
                .onAppear { isFocused = true }
            }
            .presentationDetents([.medium])
        }
    }

    // MARK: - In-app browser for the shop link

    private struct ShopSafariView: UIViewControllerRepresentable {
        let url: URL

        func makeUIViewController(context: Context) -> SFSafariViewController {
            SFSafariViewController(url: url)
        }

        func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
    }
 }
    
    

