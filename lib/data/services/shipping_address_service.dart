import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/shipping_address.dart';

class ShippingAddressService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get all shipping addresses for the current user
  static Future<List<ShippingAddressModel>> getUserShippingAddresses() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return [];

      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('shipping_addresses')
          .orderBy('isDefault', descending: true)
          .orderBy('createdAt', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => ShippingAddressModel.fromMap(doc.data(), doc.id))
          .toList();
    } catch (e) {
      print('Error getting shipping addresses: $e');
      return [];
    }
  }

  // Add a new shipping address
  static Future<String?> addShippingAddress(ShippingAddressModel address) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;

      // If this is set as default, remove default from all other addresses
      if (address.isDefault) {
        await _setAllAddressesNonDefault();
      }

      final docRef = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('shipping_addresses')
          .add(address.toMap());

      return docRef.id;
    } catch (e) {
      print('Error adding shipping address: $e');
      return null;
    }
  }

  // Update an existing shipping address
  static Future<bool> updateShippingAddress(ShippingAddressModel address) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      // If this is set as default, remove default from all other addresses
      if (address.isDefault) {
        await _setAllAddressesNonDefault();
      }

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('shipping_addresses')
          .doc(address.id)
          .update(address.toMap());

      return true;
    } catch (e) {
      print('Error updating shipping address: $e');
      return false;
    }
  }

  // Delete a shipping address
  static Future<bool> deleteShippingAddress(String addressId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('shipping_addresses')
          .doc(addressId)
          .delete();

      return true;
    } catch (e) {
      print('Error deleting shipping address: $e');
      return false;
    }
  }

  // Set an address as default
  static Future<bool> setDefaultAddress(String addressId) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      // Remove default from all addresses
      await _setAllAddressesNonDefault();

      // Set the selected address as default
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('shipping_addresses')
          .doc(addressId)
          .update({'isDefault': true});

      return true;
    } catch (e) {
      print('Error setting default address: $e');
      return false;
    }
  }

  // Get the default shipping address
  static Future<ShippingAddressModel?> getDefaultAddress() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return null;

      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('shipping_addresses')
          .where('isDefault', isEqualTo: true)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        return ShippingAddressModel.fromMap(
          snapshot.docs.first.data(),
          snapshot.docs.first.id,
        );
      }

      return null;
    } catch (e) {
      print('Error getting default address: $e');
      return null;
    }
  }

  // Helper method to set all addresses as non-default
  static Future<void> _setAllAddressesNonDefault() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final snapshot = await _firestore
        .collection('users')
        .doc(user.uid)
        .collection('shipping_addresses')
        .where('isDefault', isEqualTo: true)
        .get();

    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.update(doc.reference, {'isDefault': false});
    }
    await batch.commit();
  }
}
