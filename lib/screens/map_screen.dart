import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final LocationService _locationService = LocationService();
  final Completer<GoogleMapController> _mapController = Completer();
  LatLng? _currentPosition;
  bool _isTracking = false;
  Set<Polyline> _polylines = {};
  Set<Marker> _markers = {};
  static const CameraPosition _defaultPosition = CameraPosition(
    target: LatLng(-6.2088, 106.8456),
    zoom: 14,
  );

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    final position = await _locationService.getCurrentPosition();
    if (position != null && mounted) {
      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
        _addCurrentMarker();
      });
      _moveToPosition(_currentPosition!);
    }
  }

  void _addCurrentMarker() {
    if (_currentPosition == null) return;
    _markers = {
      Marker(
        markerId: const MarkerId('current'),
        position: _currentPosition!,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueAzure),
        infoWindow: const InfoWindow(title: 'Your Location'),
      ),
    };
  }

  void _moveToPosition(LatLng position) {
    _mapController.future.then((controller) {
      controller.animateCamera(
        CameraUpdate.newLatLngZoom(position, 16),
      );
    });
  }

  void _toggleTracking() {
    setState(() {
      _isTracking = !_isTracking;
      if (_isTracking) {
        _locationService.clearPath();
        _locationService.startTracking((position) {
          if (mounted) {
            setState(() {
              _currentPosition = position;
              _addCurrentMarker();
              _polylines = {
                Polyline(
                  polylineId: const PolylineId('track'),
                  points: _locationService.trackedPath,
                  color: Colors.blue,
                  width: 5,
                ),
              };
            });
          }
        });
      } else {
        _locationService.stopTracking();
      }
    });
  }

  void _centerOnUser() async {
    final position = await _locationService.getCurrentPosition();
    if (position != null && mounted) {
      final latLng = LatLng(position.latitude, position.longitude);
      setState(() {
        _currentPosition = latLng;
        _addCurrentMarker();
      });
      _moveToPosition(latLng);
    }
  }

  void _clearPath() {
    setState(() {
      _locationService.clearPath();
      _polylines = {};
    });
  }

  @override
  void dispose() {
    _locationService.stopTracking();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Map Tracker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await context.read<AuthService>().signOut();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: _currentPosition != null
                ? CameraPosition(target: _currentPosition!, zoom: 16)
                : _defaultPosition,
            onMapCreated: (controller) {
              _mapController.complete(controller);
              if (_currentPosition != null) {
                _moveToPosition(_currentPosition!);
              }
            },
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            polylines: _polylines,
            markers: _markers,
          ),
          Positioned(
            right: 16,
            bottom: 100,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'center',
                  onPressed: _centerOnUser,
                  child: const Icon(Icons.my_location),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'clear',
                  onPressed: _isTracking ? null : _clearPath,
                  child: const Icon(Icons.clear_all),
                ),
              ],
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      onPressed: _toggleTracking,
                      icon: Icon(
                        _isTracking ? Icons.stop : Icons.play_arrow,
                      ),
                      label: Text(
                        _isTracking ? 'Stop Tracking' : 'Start Tracking',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: _isTracking
                            ? Colors.red
                            : Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    if (_currentPosition != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Lat: ${_currentPosition!.latitude.toStringAsFixed(5)}, '
                          'Lng: ${_currentPosition!.longitude.toStringAsFixed(5)}',
                          style: Theme.of(context).textTheme.bodySmall,
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
