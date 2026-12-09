//
//  AddressSearchService.swift
//  WalletBuddy
//
//  Created by Hector Lliguichuzca on 12/3/26.
//

import Foundation
import MapKit


struct PlaceResult {
    let name: String
    let formattedAddress: String
    let latitude: Double
    let longitude: Double
    let street: String?
    let city: String?
    let state: String?
    let postalCode: String?
    let country: String?
}
@MainActor
class AddressSearchService: NSObject, ObservableObject, @preconcurrency MKLocalSearchCompleterDelegate{
    
    private let completer = MKLocalSearchCompleter() //generates autocompletion suggestions Finds sugestions but does not display
    
    
    @Published var query = ""{
        didSet { updateQuery() } //Did set is a property observer runs a block of code immediately after a stored property value is cahnaged
    }
    
    // Suggestions shown under the field @Published: Notifies SwiftUI when the array changes so the View can update.
    @Published private(set) var suggestions: [MKLocalSearchCompletion] = []
    
    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = [.address, .pointOfInterest]
    }
    
    private func updateQuery() {
        
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        
        //if the field is empty
        if trimmed.isEmpty {
            //removes all previously displayed location suggestions
            suggestions = []
            //Clears the text being used by thr autocomplete search service
            completer.queryFragment = ""
        }else{
            //passes clear text to completer gueryfragment text mapkit should use to generate suggestions (the property that starts the search
            completer.queryFragment = trimmed
        }
        
    }
    
//MARK: DELEGATE METHODS
    
    //Called when new suggestions are ready
    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        suggestions = completer.results
    }
    
    
    //Called if the search fails (offline, throttled, etc,)
    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) {
        print("Address search failed: \(error.localizedDescription)")
    }
    
    
    
    //MARK: Resolve a tapped suggestion into coordinates
    func resolve(_ suggestion: MKLocalSearchCompletion) async -> PlaceResult? {

            let request = MKLocalSearch.Request(completion: suggestion)

            do {
                let response = try await MKLocalSearch(request: request).start()

                guard let item = response.mapItems.first else { return nil }

                let placemark = item.placemark

                let street = [placemark.subThoroughfare, placemark.thoroughfare]
                    .compactMap { $0 }
                    .joined(separator: " ")

                
                
                //Place Result Model needed in order to send to database 
                return PlaceResult(
                    name: suggestion.title,
                    formattedAddress: [suggestion.title, suggestion.subtitle]
                        .filter { !$0.isEmpty }
                        .joined(separator: ", "),
                    latitude: placemark.coordinate.latitude,
                    longitude: placemark.coordinate.longitude,
                    street: street.isEmpty ? nil : street,
                    city: placemark.locality,
                    state: placemark.administrativeArea,
                    postalCode: placemark.postalCode,
                    country: placemark.country
                )

            } catch {
                print("Resolving address failed: \(error.localizedDescription)")
                return nil
            }
        }
    
    
}
