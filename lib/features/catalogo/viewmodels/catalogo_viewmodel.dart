// lib/features/catalogo/viewmodels/catalogo_viewmodel.dart
//
// ViewModel para el Catálogo de Piezas, Carrito Persistente por Usuario (HU-08)
// y Gestión de Stock Comercial desde el Taller.
//
// REGLA ARQUITECTÓNICA DE ORO:
//   - Este archivo importa ÚNICAMENTE [package:flutter/foundation.dart].
//   - CERO dependencias de [package:flutter/material.dart].
//   - CERO [BuildContext].

import 'package:flutter/foundation.dart';

import '../../produccion/models/etapa_produccion.dart';
import '../models/item_carrito.dart';
import '../models/pieza_catalogo.dart';
import '../models/resumen_carrito.dart';
import '../repositories/carrito_storage_repository.dart';
import '../repositories/catalogo_repository.dart';

/// Estados posibles de carga del catálogo comercial.
enum CatalogoStatus {
  initial,
  loading,
  loaded,
  error,
}

/// Filtros administrativos para la vista de gestión de stock del Taller.
enum FiltroStockTaller {
  todas('Todas'),
  publicadas('En Tienda (Terminadas con stock)'),
  agotadas('Sin Stock (Agotadas)'),
  enProceso('En Horno / Proceso');

  const FiltroStockTaller(this.etiqueta);
  final String etiqueta;
}

/// ViewModel reactivo que administra el catálogo publicado, la gestión de stock
/// del taller y el carrito aislado y persistente de cada cliente.
class CatalogoViewModel extends ChangeNotifier {
  CatalogoViewModel({
    required CatalogoRepository catalogoRepository,
    CarritoStorageRepository? carritoStorage,
  })  : _repository = catalogoRepository,
        _carritoStorage = carritoStorage ?? InMemoryCarritoStorageRepository() {
    _cancelarRealtime = _repository.suscribirCambiosCatalogo(() {
      cargarCatalogo(silencioso: true);
    });
  }

  final CatalogoRepository _repository;
  final CarritoStorageRepository _carritoStorage;
  VoidCallback? _cancelarRealtime;

  CatalogoStatus _status = CatalogoStatus.initial;
  List<PiezaCatalogo> _todasLasPiezas = [];
  final Map<String, ItemCarrito> _carrito = {};
  String? _usuarioActivoId;
  String? _categoriaSeleccionada;
  String _busqueda = '';
  FiltroStockTaller _filtroTaller = FiltroStockTaller.todas;
  bool _isSaving = false;
  String? _errorMessage;

  // ── Getters de Estado ───────────────────────────────────────────────────────

  CatalogoStatus get status => _status;
  bool get isLoading => _status == CatalogoStatus.loading;
  bool get isLoaded => _status == CatalogoStatus.loaded;
  bool get isSaving => _isSaving;
  bool get hasError => _errorMessage != null;
  String? get errorMessage => _errorMessage;
  String? get usuarioActivoId => _usuarioActivoId;

  String? get categoriaSeleccionada => _categoriaSeleccionada;
  String get busqueda => _busqueda;
  FiltroStockTaller get filtroTaller => _filtroTaller;

  /// Todas las piezas registradas en taller (incluyendo agotadas o en proceso).
  List<PiezaCatalogo> get todasLasPiezas => List.unmodifiable(_todasLasPiezas);

  /// Catálogo publicado visible al cliente.
  ///
  /// Regla de negocio crítica (HU-08 Criterio 1):
  /// Solo expone piezas que hayan alcanzado la etapa "terminado" y que
  /// tengan existencia mayor a cero.
  List<PiezaCatalogo> get piezasPublicadas =>
      _todasLasPiezas.where((p) => p.esPublicableEnCatalogo).toList();

  /// Piezas terminadas pero sin existencias disponibles (`existencia == 0`).
  List<PiezaCatalogo> get piezasAgotadas => _todasLasPiezas
      .where((p) => p.activo && p.estaTerminada && p.existencia <= 0)
      .toList();

  /// Piezas que aún no alcanzan la etapa `terminado`.
  List<PiezaCatalogo> get piezasEnProceso =>
      _todasLasPiezas.where((p) => p.activo && !p.estaTerminada).toList();

  /// Suma total de unidades listas para la venta inmediata en tienda.
  int get stockTotalPublicado =>
      piezasPublicadas.fold<int>(0, (acc, p) => acc + p.existencia);

  /// Cantidad de piezas ocultadas por no estar terminadas o estar agotadas.
  int get totalPiezasExcluidasPorRegla =>
      _todasLasPiezas.where((p) => !p.esPublicableEnCatalogo).length;

  /// Lista filtrada para la pantalla administrativa de Stock del Taller.
  List<PiezaCatalogo> get piezasTallerFiltradas {
    return switch (_filtroTaller) {
      FiltroStockTaller.todas => todasLasPiezas,
      FiltroStockTaller.publicadas => piezasPublicadas,
      FiltroStockTaller.agotadas => piezasAgotadas,
      FiltroStockTaller.enProceso => piezasEnProceso,
    };
  }

  /// Categorías únicas disponibles dentro del catálogo publicado.
  List<String> get categoriasDisponibles {
    final categorias = piezasPublicadas.map((p) => p.categoria).toSet().toList();
    categorias.sort();
    return categorias;
  }

  /// Lista reactiva filtrada por categoría y texto de búsqueda para el Cliente.
  List<PiezaCatalogo> get piezasFiltradas {
    final query = _busqueda.trim().toLowerCase();
    return piezasPublicadas.where((pieza) {
      if (_categoriaSeleccionada != null &&
          pieza.categoria != _categoriaSeleccionada) {
        return false;
      }
      if (query.isNotEmpty) {
        final coincideNombre = pieza.nombre.toLowerCase().contains(query);
        final coincideDesc = pieza.descripcion.toLowerCase().contains(query);
        final coincideLote = pieza.loteCodigo.toLowerCase().contains(query);
        if (!coincideNombre && !coincideDesc && !coincideLote) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  // ── Getters de Carrito (HU-08 Criterio 2) ───────────────────────────────────

  List<ItemCarrito> get itemsCarrito => List.unmodifiable(_carrito.values);

  /// Resumen explícito del carrito (partidas, piezas, subtotal, envío, total).
  ResumenCarrito get resumenCarrito => ResumenCarrito(items: itemsCarrito);

  int get cantidadTotalEnCarrito => resumenCarrito.totalPiezas;

  double get totalCarrito => resumenCarrito.totalAPagar;

  bool get carritoVacio => _carrito.isEmpty;

  int cantidadEnCarrito(String piezaId) => _carrito[piezaId]?.cantidad ?? 0;

  // ── Sincronización de Sesión y Persistencia de Carrito ──────────────────────

  /// Vincula el carrito con el usuario actualmente autenticado ([userId]).
  ///
  /// * Al cerrar sesión (`userId == null`), limpia la memoria activa sin borrar
  ///   el respaldo en disco del usuario anterior.
  /// * Al iniciar sesión o reabrir la app, restaura el carrito guardado de ese
  ///   usuario específico.
  /// * Al registrar un usuario nuevo, su almacén está vacío, por lo que nunca
  ///   hereda artículos de sesiones previas.
  Future<void> sincronizarUsuarioActivo(String? userId) async {
    final normId =
        (userId != null && userId.trim().isNotEmpty) ? userId.trim() : null;
    if (_usuarioActivoId == normId) return;

    _usuarioActivoId = normId;
    _carrito.clear();
    _errorMessage = null;
    notifyListeners();

    if (normId == null) return;

    final guardados = await _carritoStorage.cargarCarritoUsuario(normId);
    if (_usuarioActivoId != normId) return;

    for (final item in guardados) {
      if (item.pieza.esPublicableEnCatalogo && item.cantidad > 0) {
        final cantAjustada = item.cantidad > item.pieza.existencia
            ? item.pieza.existencia
            : item.cantidad;
        if (cantAjustada > 0) {
          _carrito[item.pieza.id] = item.copyWith(cantidad: cantAjustada);
        }
      }
    }

    if (_todasLasPiezas.isNotEmpty) {
      _reconciliarCarritoConCatalogo();
    }
    notifyListeners();
  }

  void _persistirCarritoActual() {
    final uid = _usuarioActivoId;
    if (uid == null || uid.isEmpty) return;
    _carritoStorage.guardarCarritoUsuario(uid, itemsCarrito);
  }

  void _reconciliarCarritoConCatalogo() {
    if (_carrito.isEmpty || _todasLasPiezas.isEmpty) return;

    final porId = {for (final p in _todasLasPiezas) p.id: p};
    final idsAEliminar = <String>[];
    bool huboAjuste = false;

    for (final entry in _carrito.entries.toList()) {
      final viva = porId[entry.key];
      if (viva == null || !viva.esPublicableEnCatalogo) {
        idsAEliminar.add(entry.key);
        huboAjuste = true;
      } else {
        final nuevaCant = entry.value.cantidad > viva.existencia
            ? viva.existencia
            : entry.value.cantidad;
        if (nuevaCant <= 0) {
          idsAEliminar.add(entry.key);
          huboAjuste = true;
        } else if (nuevaCant != entry.value.cantidad ||
            viva.precioUnitario != entry.value.pieza.precioUnitario ||
            viva.existencia != entry.value.pieza.existencia ||
            viva.nombre != entry.value.pieza.nombre) {
          _carrito[entry.key] = ItemCarrito(pieza: viva, cantidad: nuevaCant);
          huboAjuste = true;
        }
      }
    }

    for (final id in idsAEliminar) {
      _carrito.remove(id);
    }

    if (huboAjuste) {
      _persistirCarritoActual();
    }
  }

  // ── Acciones de Catálogo ────────────────────────────────────────────────────

  /// Carga el inventario comercial aplicando el filtro de piezas terminadas con stock.
  Future<void> cargarCatalogo({bool silencioso = false}) async {
    if (!silencioso) {
      _status = CatalogoStatus.loading;
      _errorMessage = null;
      notifyListeners();
    }

    try {
      final piezas = await _repository.getTodasLasPiezas();
      _todasLasPiezas = List.of(piezas);
      _reconciliarCarritoConCatalogo();
      _status = CatalogoStatus.loaded;
    } on CatalogoException catch (e) {
      if (!silencioso) {
        _errorMessage = e.message;
        _status = CatalogoStatus.error;
      }
    } catch (e) {
      debugPrint('[catalogo_viewmodel] Error al cargar el catálogo: $e');
      if (!silencioso) {
        _errorMessage = 'No se pudo cargar el catálogo. Intenta de nuevo.';
        _status = CatalogoStatus.error;
      }
    } finally {
      notifyListeners();
    }
  }

  void seleccionarCategoria(String? categoria) {
    _categoriaSeleccionada = categoria;
    notifyListeners();
  }

  void seleccionarFiltroTaller(FiltroStockTaller filtro) {
    _filtroTaller = filtro;
    notifyListeners();
  }

  void actualizarBusqueda(String texto) {
    _busqueda = texto;
    notifyListeners();
  }

  void limpiarError() {
    _errorMessage = null;
    notifyListeners();
  }

  // ── Acciones de Gestión de Stock desde el Taller ────────────────────────────

  /// Incrementa o reduce rápidamente la existencia de una pieza (`+1`, `-1`, etc.).
  Future<bool> ajustarStockRapido({
    required String piezaId,
    required int delta,
  }) async {
    final idx = _todasLasPiezas.indexWhere((p) => p.id == piezaId);
    if (idx == -1) return false;

    final nuevaExistencia = _todasLasPiezas[idx].existencia + delta;
    if (nuevaExistencia < 0) return false;

    return actualizarPiezaTaller(
      piezaId: piezaId,
      nuevaExistencia: nuevaExistencia,
    );
  }

  /// Actualiza stock, precio, etapa o información comercial de una pieza del taller.
  Future<bool> actualizarPiezaTaller({
    required String piezaId,
    required int nuevaExistencia,
    double? nuevoPrecioUnitario,
    EtapaProduccion? nuevaEtapa,
    String? nombre,
    String? descripcion,
    String? categoria,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final actualizada = await _repository.actualizarStockYDatos(
        piezaId: piezaId,
        nuevaExistencia: nuevaExistencia,
        nuevoPrecioUnitario: nuevoPrecioUnitario,
        nuevaEtapa: nuevaEtapa,
        nombre: nombre,
        descripcion: descripcion,
        categoria: categoria,
      );

      final idx = _todasLasPiezas.indexWhere((p) => p.id == actualizada.id);
      if (idx != -1) {
        final copia = List<PiezaCatalogo>.from(_todasLasPiezas);
        copia[idx] = actualizada;
        _todasLasPiezas = copia;
      } else {
        _todasLasPiezas = [actualizada, ..._todasLasPiezas];
      }

      _reconciliarCarritoConCatalogo();
      _status = CatalogoStatus.loaded;
      return true;
    } on CatalogoException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      debugPrint('[catalogo_viewmodel] Error al actualizar stock: $e');
      _errorMessage = 'No se pudo actualizar el stock de la pieza.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Registra una nueva pieza en el catálogo de la tienda desde el Taller.
  Future<bool> crearPiezaTaller({
    String? loteId,
    required String loteCodigo,
    required String nombre,
    required String descripcion,
    required String categoria,
    required EtapaProduccion etapaActual,
    required int existencia,
    required double precioUnitario,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final creada = await _repository.crearPiezaCatalogo(
        loteId: loteId,
        loteCodigo: loteCodigo,
        nombre: nombre,
        descripcion: descripcion,
        categoria: categoria,
        etapaActual: etapaActual,
        existencia: existencia,
        precioUnitario: precioUnitario,
      );

      _todasLasPiezas = [creada, ..._todasLasPiezas];
      _status = CatalogoStatus.loaded;
      return true;
    } on CatalogoException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      debugPrint('[catalogo_viewmodel] Error al crear pieza en catálogo: $e');
      _errorMessage = 'No se pudo registrar la pieza en el catálogo.';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Sincroniza automáticamente el avance de un lote del horno con el catálogo.
  Future<PiezaCatalogo?> sincronizarLoteConTienda({
    required String loteId,
    required String loteCodigo,
    required EtapaProduccion nuevaEtapa,
    int? cantidadSugerida,
    double? precioSugerido,
    String? descripcion,
  }) async {
    try {
      final resultado = await _repository.sincronizarLoteConCatalogo(
        loteId: loteId,
        loteCodigo: loteCodigo,
        nuevaEtapa: nuevaEtapa,
        cantidadSugerida: cantidadSugerida,
        precioSugerido: precioSugerido,
        descripcion: descripcion,
      );
      if (resultado != null) {
        await cargarCatalogo(silencioso: true);
      }
      return resultado;
    } catch (e) {
      debugPrint('[catalogo_viewmodel] Error al sincronizar lote con tienda: $e');
      return null;
    }
  }

  // ── Acciones de Carrito ─────────────────────────────────────────────────────

  /// Añade [cantidad] unidades de [pieza] al carrito validando la regla de
  /// negocio crítica (etapa terminado y existencia disponible).
  bool agregarAlCarrito(PiezaCatalogo pieza, {int cantidad = 1}) {
    if (!pieza.esPublicableEnCatalogo) {
      _errorMessage =
          'Solo se pueden adquirir piezas terminadas con existencia disponible.';
      notifyListeners();
      return false;
    }

    if (cantidad <= 0) {
      _errorMessage = 'La cantidad debe ser mayor a cero.';
      notifyListeners();
      return false;
    }

    final cantidadActual = cantidadEnCarrito(pieza.id);
    final nuevaCantidad = cantidadActual + cantidad;

    if (nuevaCantidad > pieza.existencia) {
      _errorMessage =
          'Stock insuficiente: solo hay ${pieza.existencia} unidades disponibles de "${pieza.nombre}".';
      notifyListeners();
      return false;
    }

    _carrito[pieza.id] = ItemCarrito(pieza: pieza, cantidad: nuevaCantidad);
    _errorMessage = null;
    _persistirCarritoActual();
    notifyListeners();
    return true;
  }

  /// Incrementa en 1 la cantidad de un artículo ya agregado al carrito.
  bool incrementarCantidad(String piezaId) {
    final actual = _carrito[piezaId];
    if (actual == null) return false;

    if (actual.cantidad + 1 > actual.pieza.existencia) {
      _errorMessage =
          'Alcanzaste la existencia máxima disponible (${actual.pieza.existencia} pzas).';
      notifyListeners();
      return false;
    }

    _carrito[piezaId] = actual.copyWith(cantidad: actual.cantidad + 1);
    _errorMessage = null;
    _persistirCarritoActual();
    notifyListeners();
    return true;
  }

  /// Decrementa en 1 la cantidad de un artículo; si llega a 0 lo elimina.
  bool decrementarCantidad(String piezaId) {
    final actual = _carrito[piezaId];
    if (actual == null) return false;

    if (actual.cantidad <= 1) {
      _carrito.remove(piezaId);
    } else {
      _carrito[piezaId] = actual.copyWith(cantidad: actual.cantidad - 1);
    }
    _errorMessage = null;
    _persistirCarritoActual();
    notifyListeners();
    return true;
  }

  /// Establece manualmente una [nuevaCantidad] para [piezaId].
  bool cambiarCantidad(String piezaId, int nuevaCantidad) {
    final actual = _carrito[piezaId];
    if (actual == null) return false;

    if (nuevaCantidad <= 0) {
      _carrito.remove(piezaId);
      _errorMessage = null;
      _persistirCarritoActual();
      notifyListeners();
      return true;
    }

    if (nuevaCantidad > actual.pieza.existencia) {
      _errorMessage =
          'Stock insuficiente: solo hay ${actual.pieza.existencia} unidades disponibles.';
      notifyListeners();
      return false;
    }

    _carrito[piezaId] = actual.copyWith(cantidad: nuevaCantidad);
    _errorMessage = null;
    _persistirCarritoActual();
    notifyListeners();
    return true;
  }

  void eliminarDelCarrito(String piezaId) {
    _carrito.remove(piezaId);
    _errorMessage = null;
    _persistirCarritoActual();
    notifyListeners();
  }

  void vaciarCarrito() {
    _carrito.clear();
    _errorMessage = null;
    _persistirCarritoActual();
    notifyListeners();
  }

  /// Descuenta existencias en el repositorio tras confirmar un pedido y vacía el carrito.
  Future<void> aplicarDescuentoExistencias(List<ItemCarrito> itemsComprados) async {
    for (final item in itemsComprados) {
      try {
        final actualizada = await _repository.descontarExistencia(
          piezaId: item.pieza.id,
          cantidad: item.cantidad,
        );
        final idx = _todasLasPiezas.indexWhere((p) => p.id == actualizada.id);
        if (idx != -1) {
          _todasLasPiezas[idx] = actualizada;
        }
      } catch (e) {
        debugPrint(
          '[catalogo_viewmodel] Advertencia al descontar existencia de ${item.pieza.id}: $e',
        );
      }
    }
    _carrito.clear();
    _errorMessage = null;
    final uid = _usuarioActivoId;
    if (uid != null && uid.isNotEmpty) {
      await _carritoStorage.limpiarCarritoUsuario(uid);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _cancelarRealtime?.call();
    super.dispose();
  }
}
