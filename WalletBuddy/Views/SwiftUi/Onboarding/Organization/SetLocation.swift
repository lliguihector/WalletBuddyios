//
//  OrganizationLocationView.swift
//  WalletBuddy
//
//  Created by Hector Lliguichuzca on 7/31/26.
//

import SwiftUI
import MapKit
import CoreLocation




struct SetLocation: View {
    
    @EnvironmentObject var onboardingVM: AdminOnboardingViewModel
    @EnvironmentObject var appViewmodel: AppViewModel

    //@StateObject is a SwiftUI property wrapper that creates, owns, and manages an observable object
//    Logic (What happens behind the scenes)
//    SwiftUI creates the View.
//    @StateObject creates and owns the LocationSearchViewModel.
//    The ViewModel manages its properties and search logic.
//    When a property marked @Published changes, SwiftUI is notified.
//    SwiftUI updates the parts of the View that depend on that data.
    @StateObject private var addressSearch = AddressSearchService()
    @StateObject private var locationManager = LocationManager()
    
    
    
    @State private var navigateToBbBeaconsSetUp =  false
    
    
    
    @FocusState private var searchFocused: Bool
    
    
    var body: some View {
      
        VStack(alignment: .leading, spacing: 16){
            
            
            //MARK: Header
            VStack(alignment: .leading, spacing: 8){
                Text("Where is your organization?")
                    .font(.title)
                    .fontWeight(.bold)
                     
                     
                     Text("Search for your address, then move the map to fine-tune the pin.")
                    .foregroundStyle(.secondary)
            }
            
            
            .padding(.horizontal, 24)
            
            
            //MARK: Search
            searchField
            .padding(.horizontal, 24)
            
            
            
            
            
            
        }
        
        //MARK: Navigation Modafiers
        
        .navigationTitle("JR.")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            
            //MARK: - Progress indicator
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
        
    //MARK: - Search Field
    
    
    private var searchField: some View {
        
        HStack(spacing:10){
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            
            TextField("Search address or bussiness", text: $addressSearch.query)
                .focused($searchFocused)
                .submitLabel(.search)
                .autocorrectionDisabled()
            
            
    
            if !addressSearch.query.isEmpty{
                Button{
                    
                    //action clear 
                    addressSearch.query = ""
                }label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
            }
 
        }
        .padding()
               .background(Color(.tertiarySystemBackground))
               .clipShape(RoundedRectangle(cornerRadius: 12))
               .overlay(
                   RoundedRectangle(cornerRadius: 12)
                       .stroke(Color.secondary.opacity(0.7), lineWidth: 1)
               )
        
    }
    
    
} //END
