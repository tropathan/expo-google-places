import GooglePlaces
import ExpoModulesCore

public class ExpoGooglePlacesModule: Module {
    private var sessionToken = GMSAutocompleteSessionToken.init()
        
    public func definition() -> ModuleDefinition {
        Name("ExpoGooglePlaces")
        
        AsyncFunction("fetchPredictionsWithSession") { (inputText: String, originalFilter: AutocompleteFilter?, promise: Promise) in
            let request = GMSAutocompleteRequest(query: inputText)
            request.sessionToken = self.sessionToken
            
            if let filter = serializeAutocompleteFilter(originalFiler: originalFilter) {
                request.filter = filter
            }
            
            GMSPlacesClient.shared().fetchAutocompleteSuggestions(from: request, callback: { (results, error) in
                if let error = error {
                    promise.reject(error)
                    return
                }

                if let results = results {
                    let predictions: [[String: Any]] = results.compactMap { suggestion in
                        guard let placeSuggestion = suggestion.placeSuggestion else {
                            return nil
                        }
                        return [
                            "fullText": placeSuggestion.attributedFullText.string,
                            "primaryText": placeSuggestion.attributedPrimaryText.string,
                            "placeID": placeSuggestion.placeID ?? "",
                            "types": placeSuggestion.types ?? [],
                            "distanceMeters": placeSuggestion.distanceMeters as Any,
                            "secondaryText": placeSuggestion.attributedSecondaryText?.string as Any
                        ]
                    }
                    promise.resolve(predictions)
                } else {
                    promise.resolve([])
                }
            })
        }.runOnQueue(DispatchQueue.main)
        
        AsyncFunction("fetchPlaceWithSession") { (placeID: String, originalPlaceFields: [String]?, promise: Promise) in
            let placeProperties = (originalPlaceFields != nil) ? serializePlaceProperties(originalFields: originalPlaceFields!) : [GMSPlaceProperty.all.rawValue]
            
            let fetchPlaceRequest = GMSFetchPlaceRequest(placeID: placeID, placeProperties: placeProperties, sessionToken: self.sessionToken)
            
            GMSPlacesClient.shared().fetchPlace(with: fetchPlaceRequest, callback: { (place, error) in
                // Once we use the session token to fetch a place, we must update it since the session has finished.
                self.sessionToken = GMSAutocompleteSessionToken.init()
                
                if let error = error {
                    promise.reject(error)
                    return
                }
                
                if let place = place {
                    promise.resolve(getPlaceDictionary(place: place))
                }
            })
            
        }.runOnQueue(DispatchQueue.main)
    }
}
