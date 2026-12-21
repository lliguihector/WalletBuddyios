//
//  BeaconConnectedView.swift
//  WalletBuddy
//
//  Created by Hector Lliguichuzca on 12/20/26.
//
import SwiftUI
import Foundation



enum BeaconIcons{
    
    static let defaultIcon = "mappin.and.ellipse"
    
    static let all = [
           "mappin.and.ellipse", "door.left.hand.open", "building.2", "stairs",
           "cart", "fork.knife", "cross.case", "parkingsign",
           "person.2", "desktopcomputer", "shippingbox", "cup.and.saucer"
       ]
  
}



// MARK: - View

struct BeaconConnectedView: View {

    @EnvironmentObject var onboardingVM: AdminOnboardingViewModel
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: BeaconConnectedViewModel

    /// Called when the admin taps Continue (after saving any changes).
    var onContinue: () -> Void

    private let columns = [GridItem(.adaptive(minimum: 52), spacing: 10)]

    init(beacon: Beacon, onContinue: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: BeaconConnectedViewModel(beacon: beacon))
        self.onContinue = onContinue
    }

    var body: some View {
        VStack(spacing: 0) {

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {

                    // Success header
                    VStack(spacing: 10) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 24, weight: .semibold))
                            .foregroundStyle(.green)
                            .frame(width: 56, height: 56)
                            .background(Color.green.opacity(0.15))
                            .clipShape(Circle())

                        Text("Beacon connected")
                            .font(.title2.weight(.semibold))

                        Text(viewModel.beacon.serialNumber)
                            .font(.footnote.monospaced())
                            .foregroundStyle(Color(.secondaryLabel))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)

                    // Error banner
                    if let message = viewModel.errorMessage {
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

                    // Name
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Beacon name")
                            .font(.subheadline.weight(.semibold))
                        TextField("Front desk", text: $viewModel.name)
                            .textFieldStyle(.roundedBorder)
                            .submitLabel(.done)
                    }

                    // Icon
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Icon")
                            .font(.subheadline.weight(.semibold))

                        LazyVGrid(columns: columns, spacing: 10) {
                            ForEach(BeaconIcons.all, id: \.self) { icon in
                                Button {
                                    viewModel.selectedIcon = icon
                                } label: {
                                    Image(systemName: icon)
                                        .font(.system(size: 20))
                                        .foregroundStyle(Color(.label))
                                        .frame(width: 52, height: 52)
                                        .background(Color(.secondarySystemBackground))
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 10)
                                                .stroke(viewModel.selectedIcon == icon ? Color.blue : Color.clear,
                                                        lineWidth: 2)
                                        )
                                }
                                .accessibilityLabel(icon)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
            }
            .scrollDismissesKeyboard(.interactively)

            // Actions
            VStack(spacing: 8) {
                Button {
                    Task {
                        if await viewModel.saveIfNeeded() {
                            onContinue()
                        }
                    }
                } label: {
                    Group {
                        if viewModel.isSaving {
                            ProgressView().tint(Color(.systemBackground))
                        } else {
                            Text(viewModel.errorMessage == nil ? "Continue" : "Try again")
                                .font(.headline)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 50)
                    .foregroundStyle(Color(.systemBackground))
                    .background(Color(.label))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(viewModel.isSaving)

                Button {
                    Task {
                        // Save any edits, then go back to the scanner
                        if await viewModel.saveIfNeeded() {
                            dismiss()
                        }
                    }
                } label: {
                    Text("Add another beacon")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .foregroundStyle(Color(.label))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color(.separator))
                        )
                }
                .disabled(viewModel.isSaving)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 12)
        }
        .navigationTitle("Beacon Setup")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
       
    }
}
