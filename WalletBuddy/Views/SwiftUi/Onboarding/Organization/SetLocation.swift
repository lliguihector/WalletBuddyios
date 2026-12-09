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
 
        }
        
        bottomPanel
            .padding(.horizontal, 24)
            .padding(.bottom, 16)
        //.onAppear is a view lifecycle modifier that executes code when a view appears on the screen.
        .onAppear{
            //Ask user for location permission 
            locationManager.requestWhenInUseAuthorization()
        }
        //MARK: Navigation Modafiers
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
        .toolbar{
            
            //MARK: - Progress indicator
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text("Set Organization Location")
                        .font(.subheadline).fontWeight(.semibold)
//                    
//                    Text("Search your address and position the pin on your workplace.")
//                        .font(.caption2)
//                        .foregroundStyle(.secondary)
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
        .background(Color(.tertiarySystemBackground).opacity(0.80))
               .clipShape(RoundedRectangle(cornerRadius: 28))
               .overlay(
                   RoundedRectangle(cornerRadius: 28)
                       .stroke(Color.secondary.opacity(0.7), lineWidth: 1)
               )
        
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
     
        //Center location button
        .overlay(alignment: .bottomTrailing){
            Button{
                useCurrentLocation()
            }label: {
                Image(systemName: "location.fill")
                    .font(.title3)
                    .padding(12)
                    .background(.regularMaterial)
                    .clipShape(Circle())
            }
            .padding(12)
        }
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

        HStack(alignment: .top, spacing: 10){
            
            Image(systemName: selectedPlace == nil ? "mappin.slash" : "mappin.and.ellipse")
                .foregroundStyle(.blue)
            
            
            
            Text(selectedPlace?.formattedAddress ?? "No location selected yet")
                .font(.subheadline)
                .foregroundStyle(selectedPlace == nil ? .secondary : .primary)
            
            Spacer()
            
            
            if isResolving{
                ProgressView()
            }
            
        }
        
        Button{
            guard let place = selectedPlace else {return}
            
            print("Ready to send: \(place)")
        }label:{
            Text("Continue")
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
        
        
        
    }
    
    
    //MARK: - Actions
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
