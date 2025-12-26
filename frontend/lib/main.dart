import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

const String apiBaseUrl =
    String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:8081');

void main() {
  runApp(const PetaKulinerApp());
}

class PetaKulinerApp extends StatelessWidget {
  const PetaKulinerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Peta Kuliner',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const PlacesPage(),
    );
  }
}

class ApiClient {
  final http.Client _client;

  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  Future<List<Place>> fetchPlaces() async {
    final response = await _client.get(Uri.parse('$apiBaseUrl/places'));
    if (response.statusCode != 200) {
      throw Exception('Failed to load places');
    }
    final data = jsonDecode(response.body) as List<dynamic>;
    return data.map((item) => Place.fromJson(item as Map<String, dynamic>)).toList();
  }

  Future<Place> createPlace(PlaceInput input) async {
    final response = await _client.post(
      Uri.parse('$apiBaseUrl/places'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(input.toJson()),
    );
    if (response.statusCode != 201) {
      throw Exception('Failed to create place');
    }
    return Place.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<Place> updatePlace(int id, PlaceInput input) async {
    final response = await _client.put(
      Uri.parse('$apiBaseUrl/places/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(input.toJson()),
    );
    if (response.statusCode != 200) {
      throw Exception('Failed to update place');
    }
    return Place.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<void> deletePlace(int id) async {
    final response = await _client.delete(Uri.parse('$apiBaseUrl/places/$id'));
    if (response.statusCode != 204) {
      throw Exception('Failed to delete place');
    }
  }
}

class Place {
  Place({
    required this.id,
    required this.name,
    required this.category,
    required this.address,
    required this.rating,
    this.notes = '',
    this.lat,
    this.lng,
  });

  final int id;
  final String name;
  final String category;
  final String address;
  final int rating;
  final String notes;
  final double? lat;
  final double? lng;

  factory Place.fromJson(Map<String, dynamic> json) {
    return Place(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '') as String,
      category: (json['category'] ?? '') as String,
      address: (json['address'] ?? '') as String,
      notes: (json['notes'] ?? '') as String,
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
    );
  }
}

class PlaceInput {
  PlaceInput({
    required this.name,
    required this.category,
    required this.address,
    required this.rating,
    this.notes = '',
    this.lat,
    this.lng,
  });

  final String name;
  final String category;
  final String address;
  final int rating;
  final String notes;
  final double? lat;
  final double? lng;

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'category': category,
      'address': address,
      'notes': notes,
      'rating': rating,
      'lat': lat,
      'lng': lng,
    };
  }
}

enum PlacesViewMode { list, map }

class PlacesPage extends StatefulWidget {
  const PlacesPage({super.key});

  @override
  State<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState extends State<PlacesPage> {
  final ApiClient _api = ApiClient();
  final List<Place> _places = [];
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  PlacesViewMode _viewMode = PlacesViewMode.list;
  String _searchQuery = '';
  String? _selectedCategory;
  int? _minRating;

  @override
  void initState() {
    super.initState();
    _loadPlaces();
  }

  List<Place> _getFilteredPlaces() {
    var filtered = _places;

    if (_searchQuery.isNotEmpty) {
      filtered = filtered
          .where((place) =>
              place.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              place.address.toLowerCase().contains(_searchQuery.toLowerCase()))
          .toList();
    }

    if (_selectedCategory != null) {
      filtered = filtered
          .where((place) => place.category.toLowerCase() == _selectedCategory!.toLowerCase())
          .toList();
    }

    if (_minRating != null) {
      filtered = filtered.where((place) => place.rating >= _minRating!).toList();
    }

    return filtered;
  }

  void _clearFilters() {
    setState(() {
      _searchQuery = '';
      _selectedCategory = null;
      _minRating = null;
    });
  }

  Future<void> _loadPlaces() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _api.fetchPlaces();
      setState(() {
        _places
          ..clear()
          ..addAll(items);
      });
    } catch (_) {
      setState(() {
        _error = 'Gagal mengambil data tempat.';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<void> _openAddForm() async {
    final PlaceInput? input = await Navigator.of(context).push<PlaceInput>(
      MaterialPageRoute(builder: (_) => const AddPlacePage()),
    );
    if (input == null) {
      return;
    }
    setState(() {
      _submitting = true;
    });
    try {
      final created = await _api.createPlace(input);
      setState(() {
        _places.insert(0, created);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan tempat.')),
      );
    } finally {
      setState(() {
        _submitting = false;
      });
    }
  }

  void _toggleViewMode() {
    setState(() {
      _viewMode =
          _viewMode == PlacesViewMode.list ? PlacesViewMode.map : PlacesViewMode.list;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filteredPlaces = _getFilteredPlaces();

    final body = _loading
        ? const Center(child: CircularProgressIndicator())
        : _error != null
            ? _ErrorState(message: _error!, onRetry: _loadPlaces)
            : _viewMode == PlacesViewMode.list
                ? _PlacesList(
                    places: filteredPlaces,
                    onRefresh: _loadPlaces,
                  )
                : _PlacesMap(
                    places: filteredPlaces,
                    onRefresh: _loadPlaces,
                  );

    final categories = _places.map((p) => p.category).toSet().toList()..sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Peta Kuliner'),
        actions: [
          IconButton(
            onPressed: _toggleViewMode,
            icon: Icon(
              _viewMode == PlacesViewMode.list ? Icons.map_outlined : Icons.list,
            ),
            tooltip: _viewMode == PlacesViewMode.list ? 'Lihat peta' : 'Lihat daftar',
          ),
        ],
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).colorScheme.primary,
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.7),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          _SearchBar(
            query: _searchQuery,
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
          ),
          if (!_loading && _error == null)
            _FilterRow(
              categories: categories,
              selectedCategory: _selectedCategory,
              minRating: _minRating,
              onCategoryChanged: (category) {
                setState(() {
                  _selectedCategory = category;
                });
              },
              onRatingChanged: (rating) {
                setState(() {
                  _minRating = rating;
                });
              },
              onClear: _clearFilters,
            ),
          Expanded(child: body),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _submitting ? null : _openAddForm,
        tooltip: 'Tambah tempat',
        child: _submitting
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.add),
      ),
    );
  }
}

class _PlacesList extends StatelessWidget {
  const _PlacesList({required this.places, required this.onRefresh});

  final List<Place> places;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (places.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.restaurant_menu,
              size: 64,
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'Belum ada tempat kuliner.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: places.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final place = places[index];
          return Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () async {
                final result = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => PlaceDetailPage(place: place)),
                );
                if (result == true) {
                  onRefresh();
                }
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _getCategoryIcon(place.category),
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            place.name,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .secondaryContainer,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  place.category,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSecondaryContainer,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  place.address,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _StarRating(rating: place.rating),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.chevron_right,
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

IconData _getCategoryIcon(String category) {
  final lower = category.toLowerCase();
  if (lower.contains('nasi') || lower.contains('rice')) return Icons.rice_bowl;
  if (lower.contains('mie') || lower.contains('noodle')) return Icons.ramen_dining;
  if (lower.contains('ayam') || lower.contains('chicken')) return Icons.lunch_dining;
  if (lower.contains('sate') || lower.contains('satay')) return Icons.outdoor_grill;
  if (lower.contains('minum') || lower.contains('drink') || lower.contains('beverage')) {
    return Icons.local_cafe;
  }
  if (lower.contains('jajanan') || lower.contains('snack')) return Icons.cookie;
  if (lower.contains('ikan') || lower.contains('fish')) return Icons.set_meal;
  return Icons.restaurant;
}

class _StarRating extends StatelessWidget {
  const _StarRating({required this.rating});

  final int rating;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        if (index < rating) {
          return const Icon(
            Icons.star,
            size: 16,
            color: Colors.amber,
          );
        } else {
          return Icon(
            Icons.star_border,
            size: 16,
            color: Theme.of(context).colorScheme.outlineVariant,
          );
        }
      }),
    );
  }
}

class _PlacesMap extends StatelessWidget {
  const _PlacesMap({required this.places, required this.onRefresh});

  final List<Place> places;
  final Future<void> Function() onRefresh;

  LatLng _getMapCenter() {
    for (final place in places) {
      if (place.lat != null && place.lng != null) {
        return LatLng(place.lat!, place.lng!);
      }
    }
    return const LatLng(-6.2, 106.8);
  }

  @override
  Widget build(BuildContext context) {
    final markers = places
        .where((place) => place.lat != null && place.lng != null)
        .map(
          (place) => Marker(
            point: LatLng(place.lat!, place.lng!),
            width: 40,
            height: 40,
            child: GestureDetector(
              onTap: () async {
                final result = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => PlaceDetailPage(place: place)),
                );
                if (result == true) {
                  onRefresh();
                }
              },
              child: const Icon(Icons.location_pin, color: Colors.red),
            ),
          ),
        )
        .toList();

    return FlutterMap(
      options: MapOptions(
        initialCenter: _getMapCenter(),
        initialZoom: 13,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'peta_kuliner',
        ),
        MarkerLayer(markers: markers),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: onRetry,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class PlaceDetailPage extends StatefulWidget {
  const PlaceDetailPage({super.key, required this.place});

  final Place place;

  @override
  State<PlaceDetailPage> createState() => _PlaceDetailPageState();
}

class _PlaceDetailPageState extends State<PlaceDetailPage> {
  final ApiClient _api = ApiClient();
  bool _deleting = false;

  Future<void> _handleEdit() async {
    final PlaceInput? input = await Navigator.of(context).push<PlaceInput>(
      MaterialPageRoute(builder: (_) => EditPlacePage(place: widget.place)),
    );
    if (input == null) {
      return;
    }
    try {
      await _api.updatePlace(widget.place.id, input);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal mengupdate tempat.')),
      );
    }
  }

  Future<void> _handleDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Tempat'),
        content: const Text('Yakin ingin menghapus tempat ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _deleting = true;
    });
    try {
      await _api.deletePlace(widget.place.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _deleting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menghapus tempat.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.place.name),
        actions: [
          IconButton(
            onPressed: _deleting ? null : _handleEdit,
            icon: const Icon(Icons.edit),
            tooltip: 'Edit',
          ),
          IconButton(
            onPressed: _deleting ? null : _handleDelete,
            icon: _deleting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.delete),
            tooltip: 'Hapus',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      _getCategoryIcon(widget.place.category),
                      size: 40,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.place.name,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      widget.place.category,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSecondaryContainer,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _StarRating(rating: widget.place.rating),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _DetailCard(
            icon: Icons.location_on,
            label: 'Alamat',
            value: widget.place.address,
          ),
          const SizedBox(height: 12),
          _DetailCard(
            icon: Icons.star,
            label: 'Rating',
            value: '${widget.place.rating}/5',
          ),
          if (widget.place.notes.isNotEmpty) ...[
            const SizedBox(height: 12),
            _DetailCard(
              icon: Icons.note,
              label: 'Catatan',
              value: widget.place.notes,
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.arrow_back),
              label: const Text('Kembali'),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AddPlacePage extends StatefulWidget {
  const AddPlacePage({super.key});

  @override
  State<AddPlacePage> createState() => _AddPlacePageState();
}

class _AddPlacePageState extends State<AddPlacePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _categoryController = TextEditingController();
  final _addressController = TextEditingController();
  final _notesController = TextEditingController();
  final _ratingController = TextEditingController(text: '3');

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    _ratingController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final rating = int.tryParse(_ratingController.text.trim()) ?? 0;

    final input = PlaceInput(
      name: _nameController.text.trim(),
      category: _categoryController.text.trim(),
      address: _addressController.text.trim(),
      notes: _notesController.text.trim(),
      rating: rating,
    );

    Navigator.of(context).pop(input);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tambah Tempat'),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).colorScheme.primary,
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.7),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama',
                  prefixIcon: Icon(Icons.restaurant),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Nama wajib' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _categoryController,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  prefixIcon: Icon(Icons.category),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Kategori wajib' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: 'Alamat',
                  prefixIcon: Icon(Icons.location_on),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Alamat wajib' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Catatan',
                  prefixIcon: Icon(Icons.note),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _ratingController,
                decoration: const InputDecoration(
                  labelText: 'Rating (0-5)',
                  prefixIcon: Icon(Icons.star),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  final parsed = int.tryParse(value ?? '');
                  if (parsed == null || parsed < 0 || parsed > 5) {
                    return 'Rating 0 sampai 5';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Simpan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EditPlacePage extends StatefulWidget {
  const EditPlacePage({super.key, required this.place});

  final Place place;

  @override
  State<EditPlacePage> createState() => _EditPlacePageState();
}

class _EditPlacePageState extends State<EditPlacePage> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(text: widget.place.name);
  late final _categoryController = TextEditingController(text: widget.place.category);
  late final _addressController = TextEditingController(text: widget.place.address);
  late final _notesController = TextEditingController(text: widget.place.notes);
  late final _ratingController = TextEditingController(text: widget.place.rating.toString());

  @override
  void dispose() {
    _nameController.dispose();
    _categoryController.dispose();
    _addressController.dispose();
    _notesController.dispose();
    _ratingController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final rating = int.tryParse(_ratingController.text.trim()) ?? 0;

    final input = PlaceInput(
      name: _nameController.text.trim(),
      category: _categoryController.text.trim(),
      address: _addressController.text.trim(),
      notes: _notesController.text.trim(),
      rating: rating,
    );

    Navigator.of(context).pop(input);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Tempat'),
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Theme.of(context).colorScheme.primary,
                Theme.of(context).colorScheme.primary.withValues(alpha: 0.7),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama',
                  prefixIcon: Icon(Icons.restaurant),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Nama wajib' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _categoryController,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  prefixIcon: Icon(Icons.category),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Kategori wajib' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: 'Alamat',
                  prefixIcon: Icon(Icons.location_on),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Alamat wajib' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(
                  labelText: 'Catatan',
                  prefixIcon: Icon(Icons.note),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _ratingController,
                decoration: const InputDecoration(
                  labelText: 'Rating (0-5)',
                  prefixIcon: Icon(Icons.star),
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  final parsed = int.tryParse(value ?? '');
                  if (parsed == null || parsed < 0 || parsed > 5) {
                    return 'Rating 0 sampai 5';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Update',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.query, required this.onChanged});

  final String query;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: TextField(
        decoration: InputDecoration(
          hintText: 'Cari nama atau alamat...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: query.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () => onChanged(''),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
        onChanged: onChanged,
      ),
    );
  }
}

class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.categories,
    required this.selectedCategory,
    required this.minRating,
    required this.onCategoryChanged,
    required this.onRatingChanged,
    required this.onClear,
  });

  final List<String> categories;
  final String? selectedCategory;
  final int? minRating;
  final ValueChanged<String?> onCategoryChanged;
  final ValueChanged<int?> onRatingChanged;
  final VoidCallback onClear;

  bool get hasActiveFilter => selectedCategory != null || minRating != null;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.category,
                size: 18,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              const Text(
                'Kategori',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              if (hasActiveFilter) ...[
                const SizedBox(width: 16),
                TextButton.icon(
                  onPressed: onClear,
                  icon: const Icon(Icons.clear_all, size: 16),
                  label: const Text('Reset'),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    textStyle: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Semua'),
                  selected: selectedCategory == null,
                  onSelected: (_) => onCategoryChanged(null),
                  backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                  selectedColor: Theme.of(context).colorScheme.primaryContainer,
                ),
                const SizedBox(width: 8),
                ...categories.map(
                  (cat) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat),
                      selected: selectedCategory?.toLowerCase() == cat.toLowerCase(),
                      onSelected: (_) => onCategoryChanged(cat),
                      backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                      selectedColor: Theme.of(context).colorScheme.primaryContainer,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                Icons.star,
                size: 18,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              const Text(
                'Rating',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: const Text('Semua'),
                selected: minRating == null,
                onSelected: (_) => onRatingChanged(null),
                backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                selectedColor: Theme.of(context).colorScheme.primaryContainer,
              ),
              for (int i = 1; i <= 5; i++)
                ChoiceChip(
                  label: Text('$i+'),
                  selected: minRating == i,
                  onSelected: (_) => onRatingChanged(i),
                  backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                  selectedColor: Theme.of(context).colorScheme.primaryContainer,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
