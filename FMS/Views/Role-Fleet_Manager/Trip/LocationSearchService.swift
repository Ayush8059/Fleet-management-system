import MapKit
import Combine

class LocationSearchService: NSObject, ObservableObject, MKLocalSearchCompleterDelegate {

    @Published var searchResults: [MKLocalSearchCompletion] = []

    private let completer = MKLocalSearchCompleter()

    override init() {
        super.init()
        completer.delegate = self
        completer.resultTypes = .address
    }

    func updateSearch(query: String) {
        completer.queryFragment = query
    }

    func clearSearch() {
        completer.queryFragment = ""
        DispatchQueue.main.async {
            self.searchResults = []
        }
    }

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        DispatchQueue.main.async {
            self.searchResults = completer.results
        }
    }

    func resolveLocation(from completion: MKLocalSearchCompletion,
                         completionHandler: @escaping (MKMapItem?) -> Void) {

        let request = MKLocalSearch.Request(completion: completion)
        let search = MKLocalSearch(request: request)

        search.start { response, error in
            if let mapItem = response?.mapItems.first {
                completionHandler(mapItem)
            } else {
                completionHandler(nil)
            }
        }
    }
}
