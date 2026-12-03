// lib/features/catalogo/repositories/carrito_storage_repository.dart
//
// Persistencia local del carrito de compras aislada por usuario autenticado.
// Garantiza que:
//   1. Al cerrar y reabrir la aplicación móvil, el cliente conserva su carrito.
//   2. Al cerrar sesión o registrar un usuario nuevo, cada cuenta tiene su
//      propio carrito aislado (un usuario nuevo inicia con carrito vacío).

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/item_carrito.dart';

/// Contrato para persistir y restaurar las partidas del carrito por usuario.
abstract class CarritoStorageRepository {
  /// Carga las partidas guardadas localmente para [userId].
  Future<List<ItemCarrito>> cargarCarritoUsuario(String userId);

  /// Guarda las partidas actuales del carrito para [userId].
  Future<void> guardarCarritoUsuario(String userId, List<ItemCarrito> items);

  /// Elimina el carrito almacenado de [userId] (por ejemplo tras confirmar compra).
  Future<void> limpiarCarritoUsuario(String userId);
}

/// Implementación persistente en el dispositivo mediante [SharedPreferences].
class SharedPreferencesCarritoStorageRepository
    implements CarritoStorageRepository {
  static const String _keyPrefix = 'barro_vivo_carrito_v1_';

  String _keyFor(String userId) => '$_keyPrefix${userId.trim().toLowerCase()}';

  @override
  Future<List<ItemCarrito>> cargarCarritoUsuario(String userId) async {
    if (userId.trim().isEmpty) return const [];
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyFor(userId));
      if (raw == null || raw.isEmpty) return const [];

      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];

      return decoded
          .whereType<Map>()
          .map((m) => ItemCarrito.fromJson(m.cast<String, dynamic>()))
          .where((item) => item.pieza.id.isNotEmpty && item.cantidad > 0)
          .toList();
    } catch (e) {
      debugPrint(
        '[SharedPreferencesCarritoStorageRepository] Error al leer carrito: $e',
      );
      return const [];
    }
  }

  @override
  Future<void> guardarCarritoUsuario(
    String userId,
    List<ItemCarrito> items,
  ) async {
    if (userId.trim().isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (items.isEmpty) {
        await prefs.remove(_keyFor(userId));
        return;
      }
      final payload = jsonEncode(items.map((i) => i.toJson()).toList());
      await prefs.setString(_keyFor(userId), payload);
    } catch (e) {
      debugPrint(
        '[SharedPreferencesCarritoStorageRepository] Error al guardar carrito: $e',
      );
    }
  }

  @override
  Future<void> limpiarCarritoUsuario(String userId) async {
    if (userId.trim().isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyFor(userId));
    } catch (e) {
      debugPrint(
        '[SharedPreferencesCarritoStorageRepository] Error al limpiar carrito: $e',
      );
    }
  }
}

/// Implementación ligera en memoria para pruebas unitarias o entornos sin disco.
class InMemoryCarritoStorageRepository implements CarritoStorageRepository {
  final Map<String, List<ItemCarrito>> _porUsuario = {};

  String _norm(String userId) => userId.trim().toLowerCase();

  @override
  Future<List<ItemCarrito>> cargarCarritoUsuario(String userId) async {
    if (userId.trim().isEmpty) return const [];
    return List.unmodifiable(_porUsuario[_norm(userId)] ?? const []);
  }

  @override
  Future<void> guardarCarritoUsuario(
    String userId,
    List<ItemCarrito> items,
  ) async {
    if (userId.trim().isEmpty) return;
    if (items.isEmpty) {
      _porUsuario.remove(_norm(userId));
    } else {
      _porUsuario[_norm(userId)] = List.of(items);
    }
  }

  @override
  Future<void> limpiarCarritoUsuario(String userId) async {
    if (userId.trim().isEmpty) return;
    _porUsuario.remove(_norm(userId));
  }
}
