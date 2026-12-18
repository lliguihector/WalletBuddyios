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
    @EnvironmentObject var appViewModel: AppViewModel
    //Detects weather the app is in light or dark mode
    @Environment(\.colorScheme) private var colorScheme

    //@StateObject is a SwiftUI property wrapper that creates, owns, and manages an observable object
//    Logic (What happens behind the scenes)
//    SwiftUI creates the View.
//    @StateObject creates and owns the LocationSearchViewModel.
//    The ViewModel manages its properties and search logic.
//    When a property marked @Published changes, SwiftUI is notified.
//    SwiftUI updates the parts of the View that depend on that data.
    @StateObject private var addressSearch = AddressSearchService()
    @StateObject private var locationManager = LocationManager()
    
    
    //Controls where MapKit map initialy positions its camera .userLocation tells the map to center around the users location
    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)
    //Store selected place
    @State private var selectedPlace: PlaceResult?
    @State private var isResolving = false
    
    //If set true naviagete user to next onboarding view
    @State private var navigateToBbBeaconsSetUp =  false
    
    
    @FocusState private var searchFocused: Bool
    
    
    var body: some View {
      
        ZStack(alignment: .top){
        ZStack(alignment: .top){
            
            //MARK: Full Map Screen
            mapSection
                .ignoresSafeArea()
            
            
            //MARK: Search + suggestions (stacked together)
            VStack(spacing: 0){
                searchField
                //Show suggestions if addressSearch field is focused and suggestions is not empty
                if searchFocused && !addressSearch.suggestions.isEmpty{
                    suggestionsList
                }
            }
   
                .padding(.horizontal, 24)
                .padding(.top, 16)
            

            //MARK: Location button + bottom panel
            VStack(spacing: 0) {
                Spacer()

                if !searchFocused {
                    VStack(spacing: 0) {
                        HStack {
                            Spacer()
                            locationButton
                        }
                        bottomPanel
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.easeInOut(duration: 0.2), value: searchFocused)
        }
        .disabled(onboardingVM.isLoading)

           //MARK: Loading overlay
           if onboardingVM.isLoading {
               Color.black.opacity(0.3)
                   .ignoresSafeArea()

               LoadingSpinner()
                   .scaleEffect(1.5)
                   .padding(30)
                   .background(.black)
                   .tint(.white)
                   .clipShape(RoundedRectangle(cornerRadius: 15))
                   .frame(maxWidth: .infinity, maxHeight: .infinity)
           }
       }

        //MARK: On Appear
        //.onAppear is a view lifecycle modifier that executes code when a view appears on the screen.
        .onAppear{
            //Ask user for location permission 
            locationManager.requestWhenInUseAuthorization()
            onboardingVM.updateStep(from: appViewModel)
        }
        
        
        //MARK: Segue
        .navigationDestination(isPresented: $navigateToBbBeaconsSetUp) {
            BeaconSetup()
                .environmentObject(onboardingVM)
                .environmentObject(appViewModel)
        }
  
        //MARK: Navigation
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
        .toolbar{
            
            //MARK: - Progress indicator
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text("Organization Location")
                        .font(.subheadline).fontWeight(.semibold)
                }
            }
        }
        
        //MARK: Alert
        .alert(onboardingVM.alertTitle, isPresented: $onboardingVM.showAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(onboardingVM.errorMessage ?? "Something went wrong.")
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
        .background {
            RoundedRectangle(cornerRadius: 28)
                .fill(Color(.tertiarySystemBackground).opacity(0.80))
                .shadow(color: .black.opacity(0.15), radius: 8, x: 0, y: 2)
        }
        
    }
    //MARK: -Map + pin + suggestion
    private var mapSection: some View {
        
        ZStack{
            Map(position: $cameraPosition){
     
                //MapKit component that displays the users current location directly on the map
                //the blue dot showing where you are
                UserAnnotation()
            }
            .onMapCameraChange(frequency: .onEnd){context in
                handleCameraChange(context.region.center)
                
            }
            //Fixed pin in the center. The map moves underneath it.
            Image(systemName: "mappin")
                .font(.system(size: 34))
                .foregroundStyle(colorScheme == .dark ? .red : .black)
                .shadow(radius: 2)
                .offset(y: -17)  //Puts the pin's tip on the exact center
                .allowsHitTesting(false)
        }
     
    }
    
    //MARK: Current Location Button
    private var locationButton: some View {

        Button {
            useCurrentLocation()
        } label: {
            Image(systemName: "location")
                .font(.title3)
                .foregroundStyle(colorScheme == .dark ? Color.white : Color.black)
                .frame(width: 48, height: 48)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(colorScheme == .dark ? Color.black : Color.white)
                        .shadow(
                            color: .black.opacity(colorScheme == .dark ? 0.25 : 0.15),
                            radius: 6, x: 0, y: 2
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(
                            colorScheme == .dark
                                ? Color.white.opacity(0.15)
                                : Color.black.opacity(0.08),
                            lineWidth: 1
                        )
                )
        }
        .padding(12)
    }
  
    
    //MARK: -- Sugestions List
    private var suggestionsList: some View {
        ScrollView{
            //SwiftUI creates views when they are needed on screen
            LazyVStack(alignment: .leading, spacing: 0)
            {
                
                ForEach(addressSearch.suggestions, id: \.self){ suggestion in
                    
                    Button{
                        //Select the suggestion on the list and pass it to the function select
                        
                        
                        Task{await select(suggestion)}
                        
                        
                        
                    } label:{
                        VStack(alignment: .leading, spacing: 2){
                            Text(suggestion.title)
                                .foregroundStyle(.primary)
                            if !suggestion.subtitle.isEmpty{
                                Text(suggestion.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            
                        }
                        .frame(maxWidth: .infinity,alignment: .leading)
                        .padding(.horizontal)
                        .padding(.vertical, 10)
                    }
                    Divider()
                }
            }
            
        }
        .frame(maxHeight: 260)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(radius: 4)
    
    }
        
    //MARK: -- Bottom panel
    private var bottomPanel: some View{
        VStack(alignment: .leading, spacing: 12) {
            
            //SMARK: Header
            HStack(spacing: 8) {
                Label("Selected location", systemImage: "mappin.and.ellipse")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.blue)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.blue.opacity(0.15))
                    .clipShape(Capsule())

                Spacer()

                if isResolving {
                    ProgressView()
                }
            }

            //MARK: Address (street bigger, details smaller)
                   VStack(alignment: .leading, spacing: 2) {
                       Text(primaryLine)
                           .font(.title3)
                           .fontWeight(.semibold)
                           .foregroundStyle(selectedPlace == nil ? .secondary : .primary)
                           .lineLimit(2)

                       Text(secondaryLine)
                           .font(.subheadline)
                           .foregroundStyle(.secondary)
                           .lineLimit(2)
                   }
                   .frame(maxWidth: .infinity, alignment: .leading)

           
            //MARK: Hint
            
            if selectedPlace != nil{
                
                Divider()
  
                Label("Move the map to adjust the address", systemImage: "dot.scope")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                
            }
               
       
  //MARK: Confirm
        Button{
            guard let place = selectedPlace else {return}
            
            Task{
                let success = await onboardingVM.registerOrganizationLocation(selectedPlace)
                
                if success{
                    navigateToBbBeaconsSetUp = true
                }
            }
          
            
            
        }label:{
            Text("Confirm Location")
                .fontWeight(.semibold)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(Color.blue)
                .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .disabled(selectedPlace == nil)
        .opacity(selectedPlace == nil ? 0.5 : 1)
    }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background {
            UnevenRoundedRectangle(
                topLeadingRadius: 24,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: 24
            )
            .fill(colorScheme == .dark ? Color.black : Color.white)
            .overlay(
                UnevenRoundedRectangle(
                    topLeadingRadius: 24,
                    bottomLeadingRadius: 0,
                    bottomTrailingRadius: 0,
                    topTrailingRadius: 24
                )
                .stroke(
                    colorScheme == .dark
                        ? Color.white.opacity(0.12)
                        : Color.black.opacity(0.08),
                    lineWidth: 1
                )
            )
            .shadow(
                color: .black.opacity(colorScheme == .dark ? 0.25 : 0.15),
                radius: 12, x: 0, y: -4
            )
            .ignoresSafeArea(edges: .bottom)
        }
        
    }
    
    
    //MARK: - Actions
    
    // Bigger line: "250 W 34th St"
    private var primaryLine: String {
        guard let place = selectedPlace else { return "Chose a location" }
        return place.street ?? place.name
    }

    // Smaller line: "New York, NY 10119"
    private var secondaryLine: String {
        guard let place = selectedPlace else { return "Search for your address to get started" }

        let cityState = [place.city, place.state]
            .compactMap { $0 }
            .joined(separator: ", ")

        let line = [cityState, place.postalCode]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " ")

        return line.isEmpty ? place.formattedAddress : line
    }
    //User taps the sugestion
    private func select(_ suggestion: MKLocalSearchCompletion) async{
        
        isResolving = true
          defer { isResolving = false }
        
        
        guard let place = await addressSearch.resolve(suggestion) else {
            return
        }
        
        
        selectedPlace = place
        searchFocused = false
        //Displays the address selected inside the searchfield
        addressSearch.query = place.formattedAddress

        //Move the camera to the selected place
        
        moveCamera(to: CLLocationCoordinate2D(latitude: place.latitude, longitude: place.longitude))
        
    }
    //User Taps the location button
    private func useCurrentLocation(){
        guard let location = locationManager.currentLocation else {
            locationManager.requestWhenInUseAuthorization()
            return
        }
    
        searchFocused = false
        moveCamera(to: location.coordinate)
        
   
        Task { await reverseGeocode(location.coordinate) }
    }
    
    
    private func handleCameraChange(_ center: CLLocationCoordinate2D){
        //Only adjusted after the user has chosen a location
        guard let place = selectedPlace else {return}
        
        
        // Ignore tiny moves, including the camera moving to the place we just selected
               let old = CLLocation(latitude: place.latitude, longitude: place.longitude)
               let new = CLLocation(latitude: center.latitude, longitude: center.longitude)
               guard new.distance(from: old) > 20 else { return }

        Task { await reverseGeocode(center) }
    }
    
    
    private func moveCamera(to coordinate: CLLocationCoordinate2D) {
          withAnimation {
              cameraPosition = .region(
                  MKCoordinateRegion(center: coordinate,
                                     latitudinalMeters: 500,
                                     longitudinalMeters: 500)
              )
          }
      }
    /// Turns pin coordinates into a readable address
        private func reverseGeocode(_ coordinate: CLLocationCoordinate2D) async {
            isResolving = true
            defer { isResolving = false }

            let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)

            do {
                let placemarks = try await CLGeocoder().reverseGeocodeLocation(location)

                guard let p = placemarks.first else {
                    selectedPlace = pinOnlyPlace(at: coordinate)
                    return
                }

                let street = [p.subThoroughfare, p.thoroughfare]
                    .compactMap { $0 }
                    .joined(separator: " ")

                let formatted = [street, p.locality, p.administrativeArea, p.postalCode]
                    .compactMap { $0 }
                    .filter { !$0.isEmpty }
                    .joined(separator: ", ")

                selectedPlace = PlaceResult(
                    name: p.name ?? street,
                    formattedAddress: formatted.isEmpty ? "Pinned location" : formatted,
                    latitude: coordinate.latitude,      // the pin's position, not Apple's guess
                    longitude: coordinate.longitude,
                    street: street.isEmpty ? nil : street,
                    city: p.locality,
                    state: p.administrativeArea,
                    postalCode: p.postalCode,
                    country: p.country
                )

            } catch {
                // Address lookup failed, but the coordinates are still valid
                selectedPlace = pinOnlyPlace(at: coordinate)
            }
        }

    private func pinOnlyPlace(at coordinate: CLLocationCoordinate2D) -> PlaceResult {
        PlaceResult(
            name: "Pinned location",
            formattedAddress: "Pinned location",
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            street: nil, city: nil, state: nil, postalCode: nil, country: nil
        )
    }
} //END
