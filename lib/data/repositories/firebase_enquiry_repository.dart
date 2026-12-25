import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/enquiry_model.dart';
import 'enquiry_repository.dart';

/// Live Firestore enquiry repository with strict UID-based ownership.
///
/// Always derives `customerId` from `FirebaseAuth.currentUser.uid` rather than
/// trusting client-provided identifiers, preventing IDOR across accounts.
class FirebaseEnquiryRepository implements EnquiryRepository {
  static const String _prefCartKey = 'mc_enquiry_cart_items';
  static const String _enquiriesCollection = 'enquiries';

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  FirebaseEnquiryRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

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
    final uid = _auth.currentUser?.uid;
    if (uid == null) return [];

    final snapshot = await _firestore
        .collection(_enquiriesCollection)
        .where('customerId', isEqualTo: uid)
        .orderBy('createdAt', descending: true)
        .get();

    return snapshot.docs.map(_fromDoc).toList();
  }

  @override
  Future<void> recordSentEnquiry(EnquiryModel enquiry) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) {
      // Guest users can still send WhatsApp enquiries without Firestore persistence.
      return;
    }

    await _firestore.collection(_enquiriesCollection).add({
      'customerId': uid,
      'customerName': enquiry.customerName.trim(),
      'customerPhone': enquiry.customerPhone.trim(),
      'items': enquiry.items.map((e) => e.toMap()).toList(),
      'generalMessage': enquiry.generalMessage.trim(),
      'status': EnquiryStatus.pending.name,
      'createdAt': FieldValue.serverTimestamp(),
      'isGeneralInquiry': enquiry.isGeneralInquiry,
    });
  }

  @override
  Stream<List<EnquiryModel>> watchAllEnquiriesForAdmin() {
    return _firestore
        .collection(_enquiriesCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(_fromDoc).toList());
  }

  @override
  Future<List<EnquiryModel>> getAllEnquiriesForAdmin() async {
    await _requireAdmin();
    final snapshot = await _firestore
        .collection(_enquiriesCollection)
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs.map(_fromDoc).toList();
  }

  @override
  Future<void> updateEnquiryStatus(
    String enquiryId,
    EnquiryStatus status,
  ) async {
    await _requireAdmin();
    await _firestore.collection(_enquiriesCollection).doc(enquiryId).update({
      'status': status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteEnquiry(String enquiryId) async {
    await _requireAdmin();
    await _firestore.collection(_enquiriesCollection).doc(enquiryId).delete();
  }

  Future<void> _requireAdmin() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Authentication required.');
    }
    final tokenResult = await user.getIdTokenResult();
    if (tokenResult.claims?['admin'] != true) {
      throw StateError('Administrator privileges required.');
    }
  }

  EnquiryModel _fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = Map<String, dynamic>.from(doc.data());
    final rawCreatedAt = data['createdAt'];
    if (rawCreatedAt is Timestamp) {
      data['createdAt'] = rawCreatedAt.toDate();
    }
    return EnquiryModel.fromMap(data, doc.id);
  }

  Future<void> _saveCart(List<EnquiryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toMap()).toList());
    await prefs.setString(_prefCartKey, encoded);
  }
}
