import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'room_type.dart';

class RoomListPage extends StatefulWidget {
  const RoomListPage({
    super.key,
    required this.preferred,
    required this.guests,
    required this.checkIn,
    this.guestName = '',
    this.firestore,
    this.auth,
  });

  final RoomPreference preferred;
  final int guests;
  final String checkIn;
  final String guestName;
  final FirebaseFirestore? firestore;
  final FirebaseAuth? auth;

  @override
  State<RoomListPage> createState() => _RoomListPageState();
}

class _RoomListPageState extends State<RoomListPage> {
  late final List<RoomType> _rooms;
  String? _selectedHotel;
  bool _saving = false;

  FirebaseFirestore? get _db {
    if (widget.firestore != null) return widget.firestore;
    if (Firebase.apps.isNotEmpty) return FirebaseFirestore.instance;
    return null;
  }

  FirebaseAuth? get _auth {
    if (widget.auth != null) return widget.auth;
    if (Firebase.apps.isNotEmpty) return FirebaseAuth.instance;
    return null;
  }

  @override
  void initState() {
    super.initState();
    _rooms = buildRooms(widget.preferred);
  }

  Future<void> _saveReservation(RoomType room) async {
    final db = _db;
    if (db == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Selected ${room.name}')));
      return;
    }

    setState(() => _saving = true);
    try {
      final user = _auth?.currentUser;
      final hotelName = _selectedHotel ?? 'UNIMAS Inn';

      await db.collection('reservations').add({
        'hotelName': hotelName,
        'roomType': room.name,
        'guests': widget.guests,
        'checkIn': widget.checkIn,
        'guestName': widget.guestName.isNotEmpty
            ? widget.guestName
            : (user?.email ?? 'Guest'),
        'userEmail': user?.email ?? '',
        'userId': user?.uid ?? '',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Booked ${room.name} at $hotelName!')),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save reservation: ${e.message}')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _buildHotelSelector(FirebaseFirestore db, ColorScheme colorScheme) {
    return StreamBuilder(
      stream: db.collection('hotels').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            'Could not load hotels: ${snapshot.error}',
            style: const TextStyle(color: Colors.redAccent),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Text('No hotels found in Firestore.');
        }

        final hotelNames = docs
            .map((doc) => (doc.data()['name'] as String?) ?? 'Unnamed Hotel')
            .toList();

        final activeHotel =
            _selectedHotel != null && hotelNames.contains(_selectedHotel)
            ? _selectedHotel!
            : hotelNames.first;

        return Card(
          color: const Color(0xFF1E293B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: colorScheme.primary.withValues(alpha: 0.35),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose Hotel (Firestore)',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: hotelNames.map((name) {
                    return ChoiceChip(
                      label: Text(name),
                      selected: activeHotel == name,
                      onSelected: (_) => setState(() => _selectedHotel = name),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildReservationsList(FirebaseFirestore db, ColorScheme colorScheme) {
    return StreamBuilder(
      stream: db.collection('reservations').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Text(
            'Error loading reservations: ${snapshot.error}',
            style: const TextStyle(color: Colors.redAccent),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Text(
            'No reservations saved yet. Expand a room above and tap Book This Room.',
            style: TextStyle(color: Colors.white70),
          );
        }

        return Column(
          children: docs.map((doc) {
            final data = doc.data();
            final hotel = data['hotelName'] ?? 'Hotel';
            final room = data['roomType'] ?? 'Room';
            final checkIn = data['checkIn'] ?? '-';
            final guests = data['guests'] ?? 1;

            return Card(
              color: const Color(0xFF1E293B),
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Icon(Icons.hotel, color: colorScheme.primary),
                title: Text('$room — $hotel'),
                subtitle: Text('Check-in: $checkIn • $guests guest(s)'),
                trailing: IconButton(
                  tooltip: 'Cancel reservation',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () async {
                    await db.collection('reservations').doc(doc.id).delete();
                  },
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final db = _db;

    return Scaffold(
      appBar: AppBar(title: const Text('Choose Your Room')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Visual Change 3: Styled summary card with Chip badges
            Card(
              color: const Color(0xFF1E293B),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: colorScheme.primary.withValues(alpha: 0.35),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(
                      avatar: Icon(
                        Icons.calendar_today,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      label: Text('Check-in ${widget.checkIn}'),
                    ),
                    Chip(
                      avatar: Icon(
                        Icons.people_outline,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      label: Text('${widget.guests} guests'),
                    ),
                  ],
                ),
              ),
            ),
            if (db != null) ...[
              const SizedBox(height: 12),
              _buildHotelSelector(db, colorScheme),
            ],
            const SizedBox(height: 16),
            ExpansionPanelList(
              elevation: 2,
              expansionCallback: (int index, bool isExpanded) {
                setState(() => _rooms[index].isExpanded = isExpanded);
              },
              children: _rooms.map<ExpansionPanel>((RoomType room) {
                return ExpansionPanel(
                  backgroundColor: const Color(0xFF1E293B),
                  isExpanded: room.isExpanded,
                  canTapOnHeader: true,
                  headerBuilder: (BuildContext context, bool isExpanded) {
                    return ListTile(
                      leading: Icon(room.icon, color: colorScheme.primary),
                      title: Text(
                        room.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    );
                  },
                  body: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ListTile(
                        title: Text(
                          room.description,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                        child: ElevatedButton.icon(
                          onPressed: _saving
                              ? null
                              : () => _saveReservation(room),
                          icon: const Icon(Icons.check_circle_outline),
                          label: Text(_saving ? 'Saving...' : 'Book This Room'),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            if (db != null) ...[
              const SizedBox(height: 20),
              Text(
                'Saved Reservations',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              _buildReservationsList(db, colorScheme),
            ],
          ],
        ),
      ),
    );
  }
}
