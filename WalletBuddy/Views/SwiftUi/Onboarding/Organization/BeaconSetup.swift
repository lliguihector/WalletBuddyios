//
//  BeaconSetup.swift
//  WalletBuddy
//
//  Created by Hector Lliguichuzca on 12/11/26.
//

import SwiftUI
import SafariServices



struct BeaconSetup: View {
    
    @EnvironmentObject var onboardingVM: AdminOnboardingViewModel
    @EnvironmentObject var appViewModel: AppViewModel
    @Environment(\.colorScheme) private var colorScheme
    @State private var showShop = false
    
    
    @State private var showScanner = false
 
    
    
    
    
    // Replace with your storefront URL
    private let shopURL = URL(string: "https://determit.com")!

    var body: some View {
        
        VStack(spacing: 0) {
            
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    
                    //MARK: Illustration (placeholder)
                    HStack(spacing: 14) {
                        Image(systemName: "light.beacon.min")
                            .font(.system(size: 32))
                        Image(systemName: "wave.3.forward")
                            .font(.system(size: 20))
                            .symbolEffect(.variableColor.iterative, options: .repeating)
                        Image(systemName: "iphone")
                            .font(.system(size: 32))
                    }
                    .foregroundStyle(.blue)
                    .frame(maxWidth: .infinity)
                    .frame(height: 110)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
                    
                    //MARK: Title
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Set up your beacons")
                            .font(.title2.weight(.semibold))
                        Text("Beacons help your app know where people are inside your space.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    
                    //MARK: Why / how / what
                    VStack(alignment: .leading, spacing: 14) {
                        BeaconInfoRow(
                            icon: "mappin.and.ellipse",
                            title: "Why",
                            detail: "Show indoor locations and guide people around."
                        )
                        BeaconInfoRow(
                            icon: "dot.radiowaves.left.and.right",
                            title: "How it works",
                            detail: "Each beacon sends a small signal the app picks up on its own."
                        )
                        BeaconInfoRow(
                            icon: "qrcode",
                            title: "What you'll do",
                            detail: "Scan the QR code on each beacon to add it to your organization."
                        )
                    }
                    .padding(.top, 4)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
            }
            
            //MARK: Actions
            VStack(spacing: 6) {
                
                Button {
                    scanBeacon()
                } label: {
                    Text("Scan a beacon")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .foregroundStyle(.white)
                        .background(colorScheme == .dark ? Color(.tertiarySystemBackground) : Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                
                Button {
                    skipBeacons()
                } label: {
                    Text("Skip for now")
                        .font(.subheadline)
                        .foregroundStyle(Color(.secondaryLabel))
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                }
                
                HStack(spacing: 4) {
                    Text("Don't have beacons?")
                        .foregroundStyle(.secondary)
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
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 12)
        }
        .onAppear(){
            onboardingVM.updateStep(from: appViewModel)
        }
        .sheet(isPresented: $showShop) {
            BeaconSafariView(url: shopURL).ignoresSafeArea()
        }
        .navigationDestination(isPresented: $showScanner) {
            BeaconScanView(
                onContinue: { continueFromBeacons() },
                onSkip: { skipBeacons() }
            )
        }

       
        
        //MARK: Navigation
            .navigationTitle("Beacon Setup")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden(true)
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
            .tint(.black)
            .alert(onboardingVM.alertTitle, isPresented: $onboardingVM.showAlert) {
                  Button("OK", role: .cancel) { }
              } message: {
                  Text(onboardingVM.errorMessage ?? "")
              }

    }
    
    //MARK: Actions
    
    private func scanBeacon() {
        showScanner = true
    }
    
    private func skipBeacons() {
        finishBeaconStep()
    }
    
    private func continueFromBeacons() {
    finishBeaconStep()
    }
    

    private func finishBeaconStep(){
        Task{
            let success = await onboardingVM.completeBeaconSetup()
            
            if success{
                await appViewModel.handleLoginSuccess()
            }
        }
    }

}

//MARK: - Info row

private struct BeaconInfoRow: View {
    let icon: String
    let title: String
    let detail: String
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .frame(width: 32, height: 32)
                .background(colorScheme == .dark ? Color(.tertiarySystemBackground) : Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
    
    
    
    
    
}


//MARK: - In-app browser for the shop link

private struct BeaconSafariView: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }

    func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
