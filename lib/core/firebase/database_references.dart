import 'package:firebase_database/firebase_database.dart';

/// Centralized Firebase Realtime Database node paths and references.
class DatabaseReferences {
  final FirebaseDatabase _database;

  DatabaseReferences({FirebaseDatabase? database})
      : _database = database ?? FirebaseDatabase.instance;

  static const String usersNode = 'users';
  static const String categoriesNode = 'categories';
  static const String productsNode = 'products';
  static const String enquiriesNode = 'enquiries';
  static const String activitiesNode = 'activities';
  static const String dashboardStatsNode = 'dashboard_stats';

  DatabaseReference get root => _database.ref();
  DatabaseReference get users => root.child(usersNode);
  DatabaseReference get categories => root.child(categoriesNode);
  DatabaseReference get products => root.child(productsNode);
  DatabaseReference get enquiries => root.child(enquiriesNode);
  DatabaseReference get activities => root.child(activitiesNode);
  DatabaseReference get dashboardStats => root.child(dashboardStatsNode);

  DatabaseReference user(String uid) => users.child(uid);
  DatabaseReference category(String categoryId) => categories.child(categoryId);
  DatabaseReference product(String productId) => products.child(productId);
  DatabaseReference enquiry(String enquiryId) => enquiries.child(enquiryId);
  DatabaseReference activity(String activityId) => activities.child(activityId);
}
