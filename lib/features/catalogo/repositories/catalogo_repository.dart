// lib/features/catalogo/repositories/catalogo_repository.dart
//
// Capa de acceso a datos para el catálogo comercial de piezas (HU-08) y
// gestión de existencias desde el Taller.
// Sigue el patrón Repository: interfaz abstracta + implementación concreta Supabase
// con memoria local de respaldo, sincronización en tiempo real y cumplimiento
// estricto de la regla crítica de publicación (etapa == terminado && existencia > 0).

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supa;

import '../../../services/supabase_service.dart';
import '../../produccion/models/etapa_produccion.dart';
import '../models/pieza_catalogo.dart';

/// Contrato abstracto del repositorio de catálogo comercial y stock de tienda.
abstract class CatalogoRepository {
  /// Retorna todas las piezas activas registradas en taller (incluyendo no terminadas
  /// o agotadas) para gestión del taller y validación de reglas.
  Future<List<PiezaCatalogo>> getTodasLasPiezas();

  /// Retorna únicamente el catálogo publicado al cliente:
  /// etapa "terminado" y existencia mayor a cero.
  Future<List<PiezaCatalogo>> getCatalogoPublicado();

  /// Descuenta [cantidad] unidades de existencia al confirmar un pedido de cliente.
  Future<PiezaCatalogo> descontarExistencia({
    required String piezaId,
    required int cantidad,
  });

  /// Permite al Taller actualizar existencias (agregar o quitar piezas del stock),
  /// precio unitario, etapa o datos comerciales de una pieza.
  Future<PiezaCatalogo> actualizarStockYDatos({
    required String piezaId,
    required int nuevaExistencia,
    double? nuevoPrecioUnitario,
    EtapaProduccion? nuevaEtapa,
    String? nombre,
    String? descripcion,
    String? categoria,
  });

  /// Permite al Taller registrar una nueva pieza en el catálogo comercial.
  Future<PiezaCatalogo> crearPiezaCatalogo({
    String? loteId,
    required String loteCodigo,
    required String nombre,
    required String descripcion,
    required String categoria,
    required EtapaProduccion etapaActual,
    required int existencia,
    required double precioUnitario,
  });

  /// Sincroniza automáticamente un lote de producción con el catálogo comercial
  /// cuando avanza de etapa en el horno (especialmente al llegar a `terminado`).
  Future<PiezaCatalogo?> sincronizarLoteConCatalogo({
    required String loteId,
    required String loteCodigo,
    required EtapaProduccion nuevaEtapa,
    int? cantidadSugerida,
    double? precioSugerido,
    String? descripcion,
  });

  /// Suscribe un callback a cambios remotos en `catalogo_piezas` (Realtime).
  /// Retorna una función para cancelar la suscripción.
  VoidCallback suscribirCambiosCatalogo(VoidCallback onCambio) => () {};
}

/// Implementación concreta contra Supabase con respaldo en memoria local y Realtime.
class SupabaseCatalogoRepository implements CatalogoRepository {
  SupabaseCatalogoRepository({this.client}) {
    _inicializarDatosSemilla();
  }

  final supa.SupabaseClient? client;
  supa.SupabaseClient get _resolvedClient => client ?? SupabaseService.client;

  static const String _tablaCatalogo = 'catalogo_piezas';

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  final List<PiezaCatalogo> _memoriaPiezas = [];

  void _inicializarDatosSemilla() {
    if (_memoriaPiezas.isNotEmpty) return;

    final ahora = DateTime.now();

    _memoriaPiezas.addAll([
      // ── Piezas publicables (etapa == terminado && existencia > 0) ───────────
      PiezaCatalogo(
        id: 'cat_001',
        loteId: 'lote_seed_001',
        loteCodigo: 'LOTE-2024-001',
        nombre: 'Vajilla Clásica 6 Servicios',
        descripcion:
            'Vajilla artesanal de 24 piezas con grecas azul cobalto pintadas a mano en Dolores Hidalgo.',
        categoria: 'Vajillas',
        etapaActual: EtapaProduccion.terminado,
        existencia: 8,
        precioUnitario: 1850.00,
        createdAt: ahora.subtract(const Duration(days: 15)),
      ),
      PiezaCatalogo(
        id: 'cat_002',
        loteId: 'lote_seed_005',
        loteCodigo: 'LOTE-2024-005',
        nombre: 'Tibores Coloniales Azul Cobalto',
        descripcion:
            'Par de tibores torneados y esmaltados a gran fuego (1050 °C) con tapa tradicional.',
        categoria: 'Decoración',
        etapaActual: EtapaProduccion.terminado,
        existencia: 5,
        precioUnitario: 920.00,
        createdAt: ahora.subtract(const Duration(days: 12)),
      ),
      PiezaCatalogo(
        id: 'cat_003',
        loteId: 'lote_seed_006',
        loteCodigo: 'LOTE-2024-006',
        nombre: 'Juego de Tazas Cacatúa (6 pzas)',
        descripcion:
            'Seis tazas de barro bruñido y esmalte blanco estannífero con motivos florales.',
        categoria: 'Tazas y Mesa',
        etapaActual: EtapaProduccion.terminado,
        existencia: 14,
        precioUnitario: 640.00,
        createdAt: ahora.subtract(const Duration(days: 10)),
      ),
      PiezaCatalogo(
        id: 'cat_004',
        loteId: 'lote_seed_007',
        loteCodigo: 'LOTE-2024-007',
        nombre: 'Platón Ceremonial Flor de Liz',
        descripcion:
            'Platón ovalado de 42 cm decorado con pigmentos minerales tradicionales.',
        categoria: 'Mesa y Cocina',
        etapaActual: EtapaProduccion.terminado,
        existencia: 4,
        precioUnitario: 780.00,
        createdAt: ahora.subtract(const Duration(days: 8)),
      ),
      PiezaCatalogo(
        id: 'cat_005',
        loteId: 'lote_seed_008',
        loteCodigo: 'LOTE-2024-008',
        nombre: 'Caja de Azulejos Mayólica (20 pzas)',
        descripcion:
            'Azulejos cuadrados 10x10 cm listos para instalación en muros o fuentes.',
        categoria: 'Murales y Azulejos',
        etapaActual: EtapaProduccion.terminado,
        existencia: 12,
        precioUnitario: 1100.00,
        createdAt: ahora.subtract(const Duration(days: 6)),
      ),

      // ── Piezas NO publicables (regla crítica: ocultas al cliente) ──────────
      PiezaCatalogo(
        id: 'cat_006',
        loteId: 'lote_seed_002',
        loteCodigo: 'LOTE-2024-002',
        nombre: 'Juego de Tazas Grecas (En taller)',
        descripcion:
            'En proceso de decorado manual; aún no entra a segunda quema.',
        categoria: 'Tazas y Mesa',
        etapaActual: EtapaProduccion.decorado,
        existencia: 36,
        precioUnitario: 580.00,
        createdAt: ahora.subtract(const Duration(days: 4)),
      ),
      PiezaCatalogo(
        id: 'cat_007',
        loteId: 'lote_seed_003',
        loteCodigo: 'LOTE-2024-003',
        nombre: 'Florero Cervantino Gran Formato',
        descripcion: 'En etapa de jahuete tras primera cocción.',
        categoria: 'Decoración',
        etapaActual: EtapaProduccion.jahuete,
        existencia: 12,
        precioUnitario: 480.00,
        createdAt: ahora.subtract(const Duration(days: 3)),
      ),
      PiezaCatalogo(
        id: 'cat_008',
        loteId: 'lote_seed_009',
        loteCodigo: 'LOTE-2024-009',
        nombre: 'Licorera Tradicional Edición Especial',
        descripcion: 'Lote terminado pero actualmente sin unidades en existencia.',
        categoria: 'Decoración',
        etapaActual: EtapaProduccion.terminado,
        existencia: 0,
        precioUnitario: 690.00,
        createdAt: ahora.subtract(const Duration(days: 20)),
      ),
    ]);
  }

  @override
  Future<List<PiezaCatalogo>> getTodasLasPiezas() async {
    try {
      final response = await _resolvedClient
          .from(_tablaCatalogo)
          .select()
          .eq('activo', true)
          .order('created_at', ascending: false);

      final remotos = (response as List)
          .map((item) => PiezaCatalogo.fromJson(item as Map<String, dynamic>))
          .toList();

      if (remotos.isNotEmpty) {
        _memoriaPiezas
          ..clear()
          ..addAll(remotos);
        return List.unmodifiable(_memoriaPiezas);
      }
    } catch (e) {
      debugPrint(
        '[SupabaseCatalogoRepository] Usando memoria de respaldo al consultar catálogo: $e',
      );
    }

    return List.unmodifiable(_memoriaPiezas);
  }

  @override
  Future<List<PiezaCatalogo>> getCatalogoPublicado() async {
    final todas = await getTodasLasPiezas();
    return todas.where((p) => p.esPublicableEnCatalogo).toList();
  }

  @override
  Future<PiezaCatalogo> descontarExistencia({
    required String piezaId,
    required int cantidad,
  }) async {
    if (cantidad <= 0) {
      throw const CatalogoException(
        'La cantidad a descontar debe ser mayor a cero.',
      );
    }

    var idx = _memoriaPiezas.indexWhere((p) => p.id == piezaId);
    if (idx == -1) {
      await getTodasLasPiezas();
      idx = _memoriaPiezas.indexWhere((p) => p.id == piezaId);
    }
    if (idx == -1) {
      throw const PiezaNoDisponibleException();
    }

    final actual = _memoriaPiezas[idx];
    if (!actual.estaTerminada) {
      throw const PiezaNoDisponibleException(
        'No se puede vender una pieza que no ha alcanzado la etapa terminado.',
      );
    }
    if (actual.existencia < cantidad) {
      throw StockInsuficienteException(
        nombrePieza: actual.nombre,
        disponible: actual.existencia,
      );
    }

    final nuevaExistencia = actual.existencia - cantidad;
    final ahora = DateTime.now();
    final actualizada = actual.copyWith(
      existencia: nuevaExistencia,
      updatedAt: ahora,
    );

    try {
      await _resolvedClient.from(_tablaCatalogo).update({
        'existencia': nuevaExistencia,
        'updated_at': ahora.toIso8601String(),
      }).eq('id', piezaId);
    } catch (e) {
      debugPrint(
        '[SupabaseCatalogoRepository] Descuento actualizado en memoria local: $e',
      );
    }

    _memoriaPiezas[idx] = actualizada;
    return actualizada;
  }

  @override
  Future<PiezaCatalogo> actualizarStockYDatos({
    required String piezaId,
    required int nuevaExistencia,
    double? nuevoPrecioUnitario,
    EtapaProduccion? nuevaEtapa,
    String? nombre,
    String? descripcion,
    String? categoria,
  }) async {
    if (nuevaExistencia < 0) {
      throw const CatalogoException(
        'La existencia no puede ser negativa.',
      );
    }
    if (nuevoPrecioUnitario != null && nuevoPrecioUnitario <= 0) {
      throw const CatalogoException(
        'El precio unitario debe ser mayor a cero.',
      );
    }

    var idx = _memoriaPiezas.indexWhere((p) => p.id == piezaId);
    if (idx == -1) {
      await getTodasLasPiezas();
      idx = _memoriaPiezas.indexWhere((p) => p.id == piezaId);
    }
    if (idx == -1) {
      throw const CatalogoException('No se encontró la pieza seleccionada.');
    }

    final actual = _memoriaPiezas[idx];
    final ahora = DateTime.now();
    final actualizada = actual.copyWith(
      existencia: nuevaExistencia,
      precioUnitario: nuevoPrecioUnitario ?? actual.precioUnitario,
      etapaActual: nuevaEtapa ?? actual.etapaActual,
      nombre: (nombre != null && nombre.trim().isNotEmpty)
          ? nombre.trim()
          : actual.nombre,
      descripcion:
          descripcion != null ? descripcion.trim() : actual.descripcion,
      categoria: (categoria != null && categoria.trim().isNotEmpty)
          ? categoria.trim()
          : actual.categoria,
      updatedAt: ahora,
    );

    final payload = <String, dynamic>{
      'existencia': actualizada.existencia,
      'precio_unitario': actualizada.precioUnitario,
      'etapa_actual': actualizada.etapaActual.codigo,
      'nombre': actualizada.nombre,
      'descripcion': actualizada.descripcion,
      'categoria': actualizada.categoria,
      'updated_at': ahora.toIso8601String(),
    };

    try {
      final res = await _resolvedClient
          .from(_tablaCatalogo)
          .update(payload)
          .eq('id', piezaId)
          .select()
          .maybeSingle();
      if (res != null) {
        final remota = PiezaCatalogo.fromJson(res);
        _memoriaPiezas[idx] = remota;
        return remota;
      }
    } catch (e) {
      debugPrint(
        '[SupabaseCatalogoRepository] Stock actualizado en memoria local: $e',
      );
    }

    _memoriaPiezas[idx] = actualizada;
    return actualizada;
  }

  @override
  Future<PiezaCatalogo> crearPiezaCatalogo({
    String? loteId,
    required String loteCodigo,
    required String nombre,
    required String descripcion,
    required String categoria,
    required EtapaProduccion etapaActual,
    required int existencia,
    required double precioUnitario,
  }) async {
    if (nombre.trim().isEmpty) {
      throw const CatalogoException('El nombre de la pieza es obligatorio.');
    }
    if (existencia < 0) {
      throw const CatalogoException('La existencia no puede ser negativa.');
    }
    if (precioUnitario <= 0) {
      throw const CatalogoException('El precio unitario debe ser mayor a cero.');
    }

    final ahora = DateTime.now();
    final loteUuidValido =
        (loteId != null && _uuidRegex.hasMatch(loteId.trim()))
            ? loteId.trim()
            : null;
    final codigoLimpio =
        loteCodigo.trim().isNotEmpty ? loteCodigo.trim() : 'LOTE-TIENDA';

    final insertPayload = <String, dynamic>{
      if (loteUuidValido != null) 'lote_id': loteUuidValido,
      'lote_codigo': codigoLimpio,
      'nombre': nombre.trim(),
      'descripcion': descripcion.trim(),
      'categoria':
          categoria.trim().isNotEmpty ? categoria.trim() : 'Decoración',
      'etapa_actual': etapaActual.codigo,
      'existencia': existencia,
      'precio_unitario': precioUnitario,
      'activo': true,
    };

    try {
      final res = await _resolvedClient
          .from(_tablaCatalogo)
          .insert(insertPayload)
          .select()
          .single();
      final creada = PiezaCatalogo.fromJson(res);
      _memoriaPiezas.insert(0, creada);
      return creada;
    } catch (e) {
      debugPrint(
        '[SupabaseCatalogoRepository] Pieza creada en memoria de respaldo: $e',
      );
      final local = PiezaCatalogo(
        id: 'cat_${ahora.microsecondsSinceEpoch}',
        loteId: loteId ?? '',
        loteCodigo: codigoLimpio,
        nombre: nombre.trim(),
        descripcion: descripcion.trim(),
        categoria:
            categoria.trim().isNotEmpty ? categoria.trim() : 'Decoración',
        etapaActual: etapaActual,
        existencia: existencia,
        precioUnitario: precioUnitario,
        activo: true,
        createdAt: ahora,
        updatedAt: ahora,
      );
      _memoriaPiezas.insert(0, local);
      return local;
    }
  }

  @override
  Future<PiezaCatalogo?> sincronizarLoteConCatalogo({
    required String loteId,
    required String loteCodigo,
    required EtapaProduccion nuevaEtapa,
    int? cantidadSugerida,
    double? precioSugerido,
    String? descripcion,
  }) async {
    await getTodasLasPiezas();

    final codigoBase = loteCodigo.split('(').first.trim().toLowerCase();
    final idx = _memoriaPiezas.indexWhere((p) {
      if (loteId.isNotEmpty && p.loteId == loteId) return true;
      final codPieza = p.loteCodigo.split('(').first.trim().toLowerCase();
      return codigoBase.isNotEmpty && codPieza == codigoBase;
    });

    if (idx != -1) {
      final existente = _memoriaPiezas[idx];
      return actualizarStockYDatos(
        piezaId: existente.id,
        nuevaExistencia: existente.existencia > 0
            ? existente.existencia
            : (cantidadSugerida ?? existente.existencia),
        nuevaEtapa: nuevaEtapa,
      );
    }

    // Si el lote acaba de alcanzar la etapa "terminado" y aún no existía en el
    // catálogo, se registra automáticamente para que aparezca listo en tienda.
    if (nuevaEtapa == EtapaProduccion.terminado &&
        (cantidadSugerida ?? 0) > 0) {
      final nombreInferido = _extraerNombreComercial(loteCodigo);
      final codigoCorto = loteCodigo.split('(').first.trim();
      return crearPiezaCatalogo(
        loteId: loteId,
        loteCodigo: codigoCorto.isNotEmpty ? codigoCorto : loteCodigo,
        nombre: nombreInferido,
        descripcion: (descripcion != null && descripcion.trim().isNotEmpty)
            ? descripcion.trim()
            : 'Lote artesanal terminado en el horno del taller y listo para venta.',
        categoria: _inferirCategoria(nombreInferido),
        etapaActual: EtapaProduccion.terminado,
        existencia: cantidadSugerida!,
        precioUnitario:
            (precioSugerido != null && precioSugerido > 0) ? precioSugerido : 450.0,
      );
    }

    return null;
  }

  @override
  VoidCallback suscribirCambiosCatalogo(VoidCallback onCambio) {
    try {
      final channel = _resolvedClient
          .channel('realtime_catalogo_piezas_${DateTime.now().microsecondsSinceEpoch}')
          .onPostgresChanges(
            event: supa.PostgresChangeEvent.all,
            schema: 'public',
            table: _tablaCatalogo,
            callback: (_) => onCambio(),
          )
          .subscribe();
      return () {
        try {
          _resolvedClient.removeChannel(channel);
        } catch (_) {}
      };
    } catch (_) {
      return () {};
    }
  }

  String _extraerNombreComercial(String loteCodigo) {
    final inicio = loteCodigo.indexOf('(');
    final fin = loteCodigo.lastIndexOf(')');
    if (inicio != -1 && fin > inicio + 1) {
      return loteCodigo.substring(inicio + 1, fin).trim();
    }
    return loteCodigo.trim();
  }

  String _inferirCategoria(String nombre) {
    final norm = nombre.toLowerCase();
    if (norm.contains('vajilla')) return 'Vajillas';
    if (norm.contains('taza')) return 'Tazas y Mesa';
    if (norm.contains('azulejo') || norm.contains('mural')) {
      return 'Murales y Azulejos';
    }
    if (norm.contains('platon') || norm.contains('platón')) {
      return 'Mesa y Cocina';
    }
    return 'Decoración';
  }
}
