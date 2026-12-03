// test/features/catalogo/catalogo_viewmodel_test.dart

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:barro_vivo/features/catalogo/models/pieza_catalogo.dart';
import 'package:barro_vivo/features/catalogo/models/resumen_carrito.dart';
import 'package:barro_vivo/features/catalogo/repositories/carrito_storage_repository.dart';
import 'package:barro_vivo/features/catalogo/repositories/catalogo_repository.dart';
import 'package:barro_vivo/features/catalogo/viewmodels/catalogo_viewmodel.dart';
import 'package:barro_vivo/features/produccion/models/etapa_produccion.dart';

class _FakeCatalogoRepository implements CatalogoRepository {
  _FakeCatalogoRepository(this._piezas);

  final List<PiezaCatalogo> _piezas;

  @override
  Future<List<PiezaCatalogo>> getTodasLasPiezas() async => List.of(_piezas);

  @override
  Future<List<PiezaCatalogo>> getCatalogoPublicado() async =>
      _piezas.where((p) => p.esPublicableEnCatalogo).toList();

  @override
  Future<PiezaCatalogo> descontarExistencia({
    required String piezaId,
    required int cantidad,
  }) async {
    final idx = _piezas.indexWhere((p) => p.id == piezaId);
    if (idx == -1) throw const PiezaNoDisponibleException();
    final actual = _piezas[idx];
    if (actual.existencia < cantidad) {
      throw StockInsuficienteException(
        nombrePieza: actual.nombre,
        disponible: actual.existencia,
      );
    }
    final actualizada = actual.copyWith(existencia: actual.existencia - cantidad);
    _piezas[idx] = actualizada;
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
    final idx = _piezas.indexWhere((p) => p.id == piezaId);
    final actual = _piezas[idx];
    final actualizada = actual.copyWith(
      existencia: nuevaExistencia,
      precioUnitario: nuevoPrecioUnitario ?? actual.precioUnitario,
      etapaActual: nuevaEtapa ?? actual.etapaActual,
      nombre: nombre ?? actual.nombre,
      descripcion: descripcion ?? actual.descripcion,
      categoria: categoria ?? actual.categoria,
    );
    _piezas[idx] = actualizada;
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
    final nueva = PiezaCatalogo(
      id: 'nueva_${_piezas.length + 1}',
      loteId: loteId ?? '',
      loteCodigo: loteCodigo,
      nombre: nombre,
      descripcion: descripcion,
      categoria: categoria,
      etapaActual: etapaActual,
      existencia: existencia,
      precioUnitario: precioUnitario,
    );
    _piezas.insert(0, nueva);
    return nueva;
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
    final idx = _piezas.indexWhere((p) => p.loteId == loteId);
    if (idx != -1) {
      return actualizarStockYDatos(
        piezaId: _piezas[idx].id,
        nuevaExistencia: _piezas[idx].existencia,
        nuevaEtapa: nuevaEtapa,
      );
    }
    if (nuevaEtapa == EtapaProduccion.terminado &&
        (cantidadSugerida ?? 0) > 0) {
      return crearPiezaCatalogo(
        loteId: loteId,
        loteCodigo: loteCodigo,
        nombre: loteCodigo,
        descripcion: descripcion ?? '',
        categoria: 'Decoración',
        etapaActual: nuevaEtapa,
        existencia: cantidadSugerida!,
        precioUnitario: precioSugerido ?? 450.0,
      );
    }
    return null;
  }

  @override
  VoidCallback suscribirCambiosCatalogo(VoidCallback onCambio) => () {};
}

void main() {
  late List<PiezaCatalogo> semilla;
  late _FakeCatalogoRepository repository;
  late InMemoryCarritoStorageRepository storage;
  late CatalogoViewModel viewModel;

  setUp(() {
    semilla = [
      const PiezaCatalogo(
        id: 'p1',
        loteId: 'l1',
        loteCodigo: 'LOTE-001',
        nombre: 'Vajilla Azul Cobalto',
        descripcion: 'Vajilla terminada lista para venta.',
        categoria: 'Vajillas',
        etapaActual: EtapaProduccion.terminado,
        existencia: 5,
        precioUnitario: 1200.0,
      ),
      const PiezaCatalogo(
        id: 'p2',
        loteId: 'l2',
        loteCodigo: 'LOTE-002',
        nombre: 'Tibor Imperial',
        descripcion: 'Tibor terminado de colección.',
        categoria: 'Decoración',
        etapaActual: EtapaProduccion.terminado,
        existencia: 3,
        precioUnitario: 800.0,
      ),
      const PiezaCatalogo(
        id: 'p3',
        loteId: 'l3',
        loteCodigo: 'LOTE-003',
        nombre: 'Juego en Decorado',
        descripcion: 'Aún en proceso de pintado.',
        categoria: 'Vajillas',
        etapaActual: EtapaProduccion.decorado,
        existencia: 10,
        precioUnitario: 500.0,
      ),
      const PiezaCatalogo(
        id: 'p4',
        loteId: 'l4',
        loteCodigo: 'LOTE-004',
        nombre: 'Platón en Jahuete',
        descripcion: 'Primera quema.',
        categoria: 'Mesa y Cocina',
        etapaActual: EtapaProduccion.jahuete,
        existencia: 8,
        precioUnitario: 400.0,
      ),
      const PiezaCatalogo(
        id: 'p5',
        loteId: 'l5',
        loteCodigo: 'LOTE-005',
        nombre: 'Florero Agotado',
        descripcion: 'Terminado pero sin existencias.',
        categoria: 'Decoración',
        etapaActual: EtapaProduccion.terminado,
        existencia: 0,
        precioUnitario: 650.0,
      ),
    ];

    repository = _FakeCatalogoRepository(semilla);
    storage = InMemoryCarritoStorageRepository();
    viewModel = CatalogoViewModel(
      catalogoRepository: repository,
      carritoStorage: storage,
    );
  });

  group('HU-08 Criterio 1: Regla de negocio crítica del catálogo', () {
    test('Solo publica piezas en etapa terminado con existencia > 0', () async {
      await viewModel.cargarCatalogo();

      expect(viewModel.piezasPublicadas.length, equals(2));
      expect(viewModel.piezasPublicadas.map((p) => p.id), containsAll(['p1', 'p2']));
      expect(viewModel.piezasPublicadas.map((p) => p.id), isNot(contains('p3')));
      expect(viewModel.piezasPublicadas.map((p) => p.id), isNot(contains('p4')));
      expect(viewModel.piezasPublicadas.map((p) => p.id), isNot(contains('p5')));
      expect(viewModel.totalPiezasExcluidasPorRegla, equals(3));
    });

    test('Rechaza agregar al carrito piezas no terminadas o con existencia 0', () {
      final enDecorado = semilla[2];
      final agotada = semilla[4];

      expect(viewModel.agregarAlCarrito(enDecorado), isFalse);
      expect(viewModel.hasError, isTrue);
      expect(viewModel.carritoVacio, isTrue);

      expect(viewModel.agregarAlCarrito(agotada), isFalse);
      expect(viewModel.carritoVacio, isTrue);
    });

    test('Impide agregar o incrementar por encima de la existencia física', () {
      final tibor = semilla[1]; // existencia: 3

      expect(viewModel.agregarAlCarrito(tibor, cantidad: 3), isTrue);
      expect(viewModel.cantidadEnCarrito('p2'), equals(3));

      expect(viewModel.incrementarCantidad('p2'), isFalse);
      expect(viewModel.cantidadEnCarrito('p2'), equals(3));
      expect(viewModel.errorMessage, contains('existencia máxima'));
    });

    test('Al descontar toda la existencia de una pieza deja de mostrarse en el catálogo', () async {
      await viewModel.cargarCatalogo();
      final tibor = semilla[1]; // existencia: 3
      viewModel.agregarAlCarrito(tibor, cantidad: 3);

      await viewModel.aplicarDescuentoExistencias(viewModel.itemsCarrito);

      expect(viewModel.carritoVacio, isTrue);
      expect(viewModel.piezasPublicadas.map((p) => p.id), isNot(contains('p2')));
      expect(viewModel.piezasPublicadas.length, equals(1));
    });
  });

  group('HU-08 Criterio 2: Carrito y totales explícitos antes de pagar', () {
    test('Calcula partidas, total de piezas, subtotal, envío y total a pagar', () {
      final vajilla = semilla[0]; // $1,200
      final tibor = semilla[1]; // $800

      viewModel.agregarAlCarrito(vajilla);
      ResumenCarrito resumen = viewModel.resumenCarrito;
      expect(resumen.totalPartidas, equals(1));
      expect(resumen.totalPiezas, equals(1));
      expect(resumen.subtotalProductos, equals(1200.0));
      expect(resumen.costoEnvio, equals(ResumenCarrito.costoEnvioEstandar));
      expect(resumen.totalAPagar, equals(1350.0));
      expect(resumen.tieneEnvioGratis, isFalse);

      viewModel.agregarAlCarrito(tibor);
      resumen = viewModel.resumenCarrito;
      expect(resumen.totalPartidas, equals(2));
      expect(resumen.totalPiezas, equals(2));
      expect(resumen.subtotalProductos, equals(2000.0));
      expect(resumen.costoEnvio, equals(0.0));
      expect(resumen.totalAPagar, equals(2000.0));
      expect(resumen.tieneEnvioGratis, isTrue);

      viewModel.decrementarCantidad('p1');
      resumen = viewModel.resumenCarrito;
      expect(resumen.totalPartidas, equals(1));
      expect(resumen.subtotalProductos, equals(800.0));
      expect(resumen.costoEnvio, equals(150.0));
      expect(resumen.totalAPagar, equals(950.0));
    });
  });

  group('Persistencia de carrito y aislamiento entre sesiones de usuarios', () {
    test('Conserva el carrito al cerrar y reabrir la app, pero inicia vacío en usuarios nuevos', () async {
      await viewModel.cargarCatalogo();
      await viewModel.sincronizarUsuarioActivo('user_cliente_1');

      viewModel.agregarAlCarrito(semilla[0], cantidad: 2);
      expect(viewModel.cantidadTotalEnCarrito, equals(2));

      // Simular cierre de sesión y registro de un usuario nuevo: debe iniciar vacío
      await viewModel.sincronizarUsuarioActivo(null);
      expect(viewModel.carritoVacio, isTrue);

      await viewModel.sincronizarUsuarioActivo('user_nuevo_recien_creado');
      expect(viewModel.carritoVacio, isTrue);
      expect(viewModel.cantidadTotalEnCarrito, equals(0));

      // Simular cierre total y reapertura de la app con sesión de user_cliente_1
      final nuevoViewModelTrasReinicio = CatalogoViewModel(
        catalogoRepository: repository,
        carritoStorage: storage,
      );
      await nuevoViewModelTrasReinicio.cargarCatalogo();
      await nuevoViewModelTrasReinicio.sincronizarUsuarioActivo('user_cliente_1');

      expect(nuevoViewModelTrasReinicio.cantidadTotalEnCarrito, equals(2));
      expect(nuevoViewModelTrasReinicio.cantidadEnCarrito('p1'), equals(2));
      nuevoViewModelTrasReinicio.dispose();
    });
  });

  group('Gestión de stock desde el Taller y publicación automática', () {
    test('Agregar stock a pieza agotada la publica al cliente y avanzar lote a terminado la habilita', () async {
      await viewModel.cargarCatalogo();
      expect(viewModel.piezasPublicadas.map((p) => p.id), isNot(contains('p5')));

      // El taller repone +4 unidades a Florero Agotado (p5)
      final ok = await viewModel.ajustarStockRapido(piezaId: 'p5', delta: 4);
      expect(ok, isTrue);
      expect(viewModel.piezasPublicadas.map((p) => p.id), contains('p5'));

      // Avanzar lote l3 (Juego en Decorado) a etapa terminado lo publica automáticamente
      await viewModel.sincronizarLoteConTienda(
        loteId: 'l3',
        loteCodigo: 'LOTE-003',
        nuevaEtapa: EtapaProduccion.terminado,
      );
      expect(viewModel.piezasPublicadas.map((p) => p.id), contains('p3'));
    });
  });
}
