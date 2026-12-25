import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/firebase/firebase_service.dart';
import '../models/activity_model.dart';
import '../models/enquiry_model.dart';
import 'enquiry_repository.dart';

/// Firebase Realtime Database implementation of [EnquiryRepository].
class RtdbEnquiryRepository implements EnquiryRepository {
  static const String _prefCartKey = 'mc_enquiry_cart_items';
  final FirebaseService _service;

  RtdbEnquiryRepository({FirebaseService? service})
      : _service = service ?? FirebaseService();

  @override
  Future<List<EnquiryItem>> getEnquiryCartItems() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefCartKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => EnquiryItem.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  Future<void> addToEnquiryCart(EnquiryItem item) async {
    final items = await getEnquiryCartItems();
    final existingIndex = items.indexWhere(
      (e) =>
          e.productId == item.productId &&
          e.selectedSize == item.selectedSize &&
          e.selectedFinish == item.selectedFinish,
    );
    if (existingIndex == -1) {
      items.add(item);
      await _saveCart(items);
    }
  }

  @override
  Future<void> updateEnquiryCartItemNote(
    String productId,
    String size,
    String finish,
    String? note,
  ) async {
    final items = await getEnquiryCartItems();
    final idx = items.indexWhere(
      (e) =>
          e.productId == productId &&
          e.selectedSize == size &&
          e.selectedFinish == finish,
    );
    if (idx != -1) {
      final cleanNote =
          (note != null && note.trim().isNotEmpty) ? note.trim() : null;
      items[idx] = items[idx].copyWith(note: cleanNote);
      await _saveCart(items);
    }
  }

  @override
  Future<void> removeFromEnquiryCart(
    String productId,
    String size,
    String finish,
  ) async {
    final items = await getEnquiryCartItems();
    items.removeWhere(
      (e) =>
          e.productId == productId &&
          e.selectedSize == size &&
          e.selectedFinish == finish,
    );
    await _saveCart(items);
  }

  @override
  Future<void> clearEnquiryCart() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefCartKey);
  }

  @override
  Future<List<EnquiryModel>> getMyEnquiries() async {
    final uid = _service.currentUid;
    if (uid == null) return [];

    final snap = await _service.get(
      _service.refs.enquiries.orderByChild('customerId').equalTo(uid),
    );
    return _parseEnquiriesSnapshot(snap.value);
  }

  @override
  Future<void> recordSentEnquiry(EnquiryModel enquiry) async {
    final uid = _service.currentUid;
    if (uid == null) return;

    await _service.push(_service.refs.enquiries, {
      'customerId': uid,
      'customerName': enquiry.customerName.trim(),
      'customerPhone': enquiry.customerPhone.trim(),
      'items': enquiry.items.map((e) => e.toMap()).toList(),
      'generalMessage': enquiry.generalMessage.trim(),
      'status': EnquiryStatus.pending.name,
      'createdAt': FirebaseService.serverTimestamp,
      'isGeneralInquiry': enquiry.isGeneralInquiry,
    });
  }

  @override
  Stream<List<EnquiryModel>> watchAllEnquiriesForAdmin() {
    final query = _service.refs.enquiries.orderByChild('createdAt');
    return _service.watchValue(query).map((event) {
      return _parseEnquiriesSnapshot(event.snapshot.value);
    });
  }

  @override
  Future<List<EnquiryModel>> getAllEnquiriesForAdmin() async {
    await _service.requireAdmin();
    final snap = await _service.get(
      _service.refs.enquiries.orderByChild('createdAt'),
    );
    return _parseEnquiriesSnapshot(snap.value);
  }

  @override
  Future<void> updateEnquiryStatus(
    String enquiryId,
    EnquiryStatus status,
  ) async {
    final adminUid = await _service.requireAdmin();
    await _service.update(_service.refs.enquiry(enquiryId), {
      'status': status.name,
      'updatedAt': FirebaseService.serverTimestamp,
    });

    await _service.push(
      _service.refs.activities,
      ActivityModel(
        id: '',
        type: ActivityType.enquiryStatusChanged,
        title: 'Enquiry ${status.name.toUpperCase()}',
        description: 'Updated enquiry $enquiryId to ${status.name}',
        actorId: adminUid,
        targetId: enquiryId,
        createdAt: DateTime.now(),
      ).toMap(useServerTimestamp: true),
    );
  }

  @override
  Future<void> deleteEnquiry(String enquiryId) async {
    await _service.requireAdmin();
    await _service.remove(_service.refs.enquiry(enquiryId));
  }

  List<EnquiryModel> _parseEnquiriesSnapshot(Object? value) {
    if (value is! Map) return <EnquiryModel>[];
    final list = <EnquiryModel>[];
    value.forEach((key, raw) {
      if (raw is Map) {
        list.add(
          EnquiryModel.fromMap(
            FirebaseService.normalizeMap(raw),
            key.toString(),
          ),
        );
      }
    });
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  Future<void> _saveCart(List<EnquiryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toMap()).toList());
    await prefs.setString(_prefCartKey, encoded);
  }
}
