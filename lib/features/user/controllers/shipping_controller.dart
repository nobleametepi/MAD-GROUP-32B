import 'package:flutter/material.dart';
import '../../../data/models/shipping_address.dart';
import '../../../data/services/shipping_address_service.dart';

class ShippingController extends ChangeNotifier {
  List<ShippingAddressModel> _shippingAddresses = [];
  ShippingAddressModel? _selectedAddress;
  bool _isLoading = false;

  List<ShippingAddressModel> get shippingAddresses => _shippingAddresses;
  ShippingAddressModel? get selectedAddress => _selectedAddress;
  bool get isLoading => _isLoading;

  Future<void> loadShippingAddresses() async {
    try {
      _isLoading = true;
      notifyListeners();

      _shippingAddresses = await ShippingAddressService.getUserShippingAddresses();

      // Auto-select default address if available
      final defaultAddress = _shippingAddresses.firstWhere(
        (address) => address.isDefault,
        orElse: () => _shippingAddresses.isNotEmpty ? _shippingAddresses.first : ShippingAddressModel(
          id: '',
          fullName: '',
          address: '',
          city: '',
          phoneNumber: '',
          createdAt: DateTime.now(),
        ),
      );

      if (defaultAddress.id.isNotEmpty) {
        _selectedAddress = defaultAddress;
      }

    } catch (e) {
      print('Error loading shipping addresses: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addShippingAddress({
    required String fullName,
    required String address,
    required String city,
    required String phoneNumber,
    bool isDefault = false,
  }) async {
    try {
      final newAddress = ShippingAddressModel(
        id: '',
        fullName: fullName,
        address: address,
        city: city,
        phoneNumber: phoneNumber,
        isDefault: isDefault,
        createdAt: DateTime.now(),
      );

      final addressId = await ShippingAddressService.addShippingAddress(newAddress);

      if (addressId != null) {
        await loadShippingAddresses(); // Reload to get updated list
        return true;
      }

      return false;
    } catch (e) {
      print('Error adding shipping address: $e');
      return false;
    }
  }

  Future<bool> updateShippingAddress(ShippingAddressModel address) async {
    try {
      final success = await ShippingAddressService.updateShippingAddress(address);

      if (success) {
        await loadShippingAddresses(); // Reload to get updated list
      }

      return success;
    } catch (e) {
      print('Error updating shipping address: $e');
      return false;
    }
  }

  Future<bool> deleteShippingAddress(String addressId) async {
    try {
      final success = await ShippingAddressService.deleteShippingAddress(addressId);

      if (success) {
        // If deleted address was selected, clear selection
        if (_selectedAddress?.id == addressId) {
          _selectedAddress = null;
        }
        await loadShippingAddresses(); // Reload to get updated list
      }

      return success;
    } catch (e) {
      print('Error deleting shipping address: $e');
      return false;
    }
  }

  Future<bool> setDefaultAddress(String addressId) async {
    try {
      final success = await ShippingAddressService.setDefaultAddress(addressId);

      if (success) {
        await loadShippingAddresses(); // Reload to get updated list
      }

      return success;
    } catch (e) {
      print('Error setting default address: $e');
      return false;
    }
  }

  void selectAddress(ShippingAddressModel address) {
    _selectedAddress = address;
    notifyListeners();
  }

  void clearSelection() {
    _selectedAddress = null;
    notifyListeners();
  }
}
