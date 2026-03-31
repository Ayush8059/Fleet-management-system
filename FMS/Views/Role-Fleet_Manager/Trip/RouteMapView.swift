//
//  RouteMapView.swift
//  FMS
//
//  Created by Krish Kumar on 18/03/26.
//

import SwiftUI
import MapKit

struct RouteMapView: UIViewRepresentable {
    let startAddress: String
    let endAddress: String
    var currentLat: Double?
    var currentLng: Double?
    
    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.showsUserLocation = false // Hide live location
        mapView.isScrollEnabled = true
        mapView.isZoomEnabled = true
        fetchCoordinates(for: startAddress, endAddress, on: mapView)
        return mapView
    }

    func updateUIView(_ uiView: MKMapView, context: Context) {
        // Find existing live annotation
        var liveAnnotation: MKPointAnnotation?
        for annotation in uiView.annotations {
            if annotation.title == "Active Location" {
                liveAnnotation = annotation as? MKPointAnnotation
                break
            }
        }
        
        if let lat = currentLat, let lng = currentLng {
            let coord = CLLocationCoordinate2D(latitude: lat, longitude: lng)
            if let live = liveAnnotation {
                // Animate position update
                UIView.animate(withDuration: 1.0) {
                    live.coordinate = coord
                }
            } else {
                let newLive = MKPointAnnotation()
                newLive.coordinate = coord
                newLive.title = "Active Location"
                uiView.addAnnotation(newLive)
            }
        } else {
            // Remove if no longer active
            if let live = liveAnnotation {
                uiView.removeAnnotation(live)
            }
        }
    }

    func makeCoordinator() -> Coordinator {
        return Coordinator()
    }

    // Convert addresses to coordinates & draw route
    private func fetchCoordinates(for start: String, _ end: String, on mapView: MKMapView) {
        let geocoder = CLGeocoder()
        
        geocoder.geocodeAddressString(start) { startPlacemarks, _ in
            geocoder.geocodeAddressString(end) { endPlacemarks, _ in
                if let startLocation = startPlacemarks?.first?.location,
                   let endLocation = endPlacemarks?.first?.location {
                    
                    let startCoordinate = startLocation.coordinate
                    let endCoordinate = endLocation.coordinate
                    
                    let startAnnotation = MKPointAnnotation()
                    startAnnotation.coordinate = startCoordinate
                    startAnnotation.title = "Start"
                    
                    let endAnnotation = MKPointAnnotation()
                    endAnnotation.coordinate = endCoordinate
                    endAnnotation.title = "Destination"
                    
                    mapView.addAnnotations([startAnnotation, endAnnotation])
                    
                    let request = MKDirections.Request()
                    request.source = MKMapItem(placemark: MKPlacemark(coordinate: startCoordinate))
                    request.destination = MKMapItem(placemark: MKPlacemark(coordinate: endCoordinate))
                    request.transportType = .automobile
                    
                    let directions = MKDirections(request: request)
                    directions.calculate { response, _ in
                        if let route = response?.routes.first {
                            mapView.addOverlay(route.polyline)
                            mapView.setVisibleMapRect(route.polyline.boundingMapRect, animated: true)
                        }
                    }
                }
            }
        }
    }

    class Coordinator: NSObject, MKMapViewDelegate {
        func mapView(_ mapView: MKMapView, rendererFor overlay: MKOverlay) -> MKOverlayRenderer {
            if let polyline = overlay as? MKPolyline {
                let renderer = MKPolylineRenderer(polyline: polyline)
                renderer.strokeColor = .blue
                renderer.lineWidth = 5
                return renderer
            }
            return MKOverlayRenderer()
        }
        
        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if annotation.title == "Active Location" {
                let identifier = "LiveLocation"
                var view = mapView.dequeueReusableAnnotationView(withIdentifier: identifier)
                if view == nil {
                    view = MKAnnotationView(annotation: annotation, reuseIdentifier: identifier)
                    view?.canShowCallout = true
                    // Draw a green circle or use an image
                    let circleView = UIView(frame: CGRect(x: 0, y: 0, width: 20, height: 20))
                    circleView.backgroundColor = UIColor.systemBlue
                    circleView.layer.cornerRadius = 10
                    circleView.layer.borderColor = UIColor.white.cgColor
                    circleView.layer.borderWidth = 3
                    
                    let imageRenderer = UIGraphicsImageRenderer(size: circleView.bounds.size)
                    let image = imageRenderer.image { context in
                        circleView.layer.render(in: context.cgContext)
                    }
                    view?.image = image
                } else {
                    view?.annotation = annotation
                }
                return view
            }
            return nil
        }
    }
}
