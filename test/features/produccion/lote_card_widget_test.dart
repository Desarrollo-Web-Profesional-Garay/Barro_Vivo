// test/features/produccion/lote_card_widget_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:barro_vivo/features/pedidos/models/estado_pedido.dart';
import 'package:barro_vivo/features/pedidos/models/historial_estado_pedido.dart';
import 'package:barro_vivo/features/pedidos/models/item_pedido.dart';
import 'package:barro_vivo/features/pedidos/models/pedido.dart';
import 'package:barro_vivo/features/pedidos/repositories/pedidos_repository.dart';
import 'package:barro_vivo/features/pedidos/viewmodels/pedidos_viewmodel.dart';
import 'package:barro_vivo/features/produccion/models/etapa_produccion.dart';
import 'package:barro_vivo/features/produccion/models/historial_etapa.dart';
import 'package:barro_vivo/features/produccion/models/lote_produccion.dart';
import 'package:barro_vivo/features/produccion/repositories/produccion_repository.dart';
import 'package:barro_vivo/features/produccion/viewmodels/produccion_viewmodel.dart';
import 'package:barro_vivo/features/produccion/views/lotes_screen.dart';
import 'package:barro_vivo/features/produccion/views/widgets/lote_card.dart';
import 'package:barro_vivo/theme/app_theme.dart';

class _FakeProduccionRepo implements ProduccionRepository {
  final List<LoteProduccion> _lotes = [];
  int _seq = 1;

  @override
  Future<List<LoteProduccion>> getLotes({bool soloActivos = true}) async =>
      List.unmodifiable(_lotes);

  @override
  Future<LoteProduccion> getLotePorId(String id) async =>
      _lotes.firstWhere((l) => l.id == id);

  @override
  Future<LoteProduccion> crearLote({
    required String codigo,
    required int cantidadPiezas,
    required DateTime fechaCreacion,
    String? descripcion,
    String? notasIniciales,
  }) async {
    final id = 'lote_creado_${_seq++}';
    final nuevo = LoteProduccion(
      id: id,
      codigo: codigo,
      cantidadPiezas: cantidadPiezas,
      fechaCreacion: fechaCreacion,
      descripcion: descripcion,
      etapaActual: EtapaProduccion.barroCrudo,
      historial: [
        HistorialEtapa(
          id: 'hist_$id',
          loteId: id,
          etapa: EtapaProduccion.barroCrudo,
          fecha: fechaCreacion,
          notas: notasIniciales,
        ),
      ],
    );
    _lotes.insert(0, nuevo);
    return nuevo;
  }

  @override
  Future<LoteProduccion> avanzarEtapa({
    required String loteId,
    required DateTime fecha,
    String? notas,
  }) async =>
      throw UnimplementedError();

  @override
  Future<List<HistorialEtapa>> getHistorialLote(String loteId) async => [];

  @override
  Future<void> darDeBajaLote(String id) async {}
}

class _FakePedidosRepo implements PedidosRepository {
  _FakePedidosRepo(List<Pedido> iniciales) : _pedidos = List.of(iniciales);

  final List<Pedido> _pedidos;

  @override
  int get ultimoConsecutivo => 128;

  @override
  Future<List<Pedido>> getPedidos({String? clienteEmail}) async =>
      List.unmodifiable(_pedidos);

  @override
  Future<Pedido> confirmarPedido({
    required String clienteEmail,
    String? clienteNombre,
    required List<ItemPedido> items,
    required double subtotal,
    required double costoEnvio,
    required double total,
    String? direccionEntrega,
    String? notasCliente,
  }) async =>
      throw UnimplementedError();

  @override
  Future<Pedido> avanzarEstadoPedido({
    required String pedidoId,
    String? nota,
  }) async {
    final idx = _pedidos.indexWhere((p) => p.id == pedidoId);
    final actualizado = _pedidos[idx].avanzarASiguienteEstado(
      fecha: DateTime(2026, 11, 29, 12, 0),
      nota: nota,
    );
    _pedidos[idx] = actualizado;
    return actualizado;
  }

  @override
  VoidCallback suscribirCambiosPedidos(VoidCallback onCambio) => () {};
}

void main() {
  testWidgets(
      'LoteCard se renderiza correctamente sin errores de layout ni BoxConstraints',
      (tester) async {
    final lote = LoteProduccion(
      id: 'lote_test_1',
      codigo: 'LOTE-TEST-001',
      cantidadPiezas: 25,
      fechaCreacion: DateTime(2026, 10, 29),
      descripcion: 'Platos de talavera decorados',
      etapaActual: EtapaProduccion.barroCrudo,
      historial: [
        HistorialEtapa(
          id: 'hist_1',
          loteId: 'lote_test_1',
          etapa: EtapaProduccion.barroCrudo,
          fecha: DateTime(2026, 10, 29),
        ),
      ],
    );

    final vm = ProduccionViewModel(produccionRepository: _FakeProduccionRepo());

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: ChangeNotifierProvider<ProduccionViewModel>.value(
            value: vm,
            child: ListView(
              children: [
                LoteCard(lote: lote),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('LOTE-TEST-001'), findsOneWidget);
    expect(find.text('25 pzas'), findsOneWidget);
    expect(find.text('Historial'), findsOneWidget);
    expect(find.text('A Jahuete'), findsOneWidget);
  });

  testWidgets(
      'LotesScreen muestra pedidos de clientes y NuevoLoteSheet auto-llena y avanza pedido a En preparación',
      (tester) async {
    final pedidoCliente = Pedido(
      id: 'ped_128',
      folio: 'BV-0128',
      numeroConsecutivo: 128,
      clienteEmail: 'cliente@barrovivo.com',
      clienteNombre: 'Cliente Demo',
      direccionEntrega: 'Calle Real 10, Puebla',
      notasCliente: 'Empacar para regalo',
      estadoActual: EstadoPedido.enEsperaPago,
      items: const [
        ItemPedido(
          piezaId: 'cat_1',
          loteCodigo: 'LOTE-001',
          nombrePieza: 'Vajilla Clásica Talavera',
          cantidad: 3,
          precioUnitario: 850.0,
        ),
      ],
      subtotal: 2550.0,
      costoEnvio: 150.0,
      total: 2700.0,
      historialEstados: [
        HistorialEstadoPedido(
          id: 'h_ped_128',
          pedidoId: 'ped_128',
          estado: EstadoPedido.enEsperaPago,
          fecha: DateTime(2026, 11, 29, 10, 0),
        ),
      ],
      fechaCreacion: DateTime(2026, 11, 29, 10, 0),
    );

    final prodVM =
        ProduccionViewModel(produccionRepository: _FakeProduccionRepo());
    final pedidosVM = PedidosViewModel(
      pedidosRepository: _FakePedidosRepo([pedidoCliente]),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ProduccionViewModel>.value(value: prodVM),
          ChangeNotifierProvider<PedidosViewModel>.value(value: pedidosVM),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const LotesScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // 1. Aparece la bandeja rápida de pedidos por producir en Producción y Lotes
    expect(find.text('Pedidos por producir (1)'), findsOneWidget);
    expect(find.textContaining('BV-0128'), findsWidgets);
    expect(find.text('Iniciar Lote'), findsOneWidget);

    // 2. Al tocar "Iniciar Lote" se abre NuevoLoteSheet con el pedido preseleccionado y auto-llenado
    await tester.tap(find.text('Iniciar Lote'));
    await tester.pumpAndSettle();

    expect(find.text('Cargar desde Pedido de Cliente'), findsOneWidget);
    expect(find.text('BV-0128 (Vajilla Clásica Talavera)'), findsOneWidget);
    expect(find.text('Iniciar Lote (BV-0128)'), findsOneWidget);

    // 3. Confirmar creación del lote desde el pedido
    await tester.ensureVisible(find.text('Iniciar Lote (BV-0128)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar Lote (BV-0128)'));
    await tester.pumpAndSettle();

    // 4. Se creó el lote en Barro crudo y el pedido avanzó automáticamente a En preparación
    expect(prodVM.lotes, hasLength(1));
    expect(prodVM.lotes.first.etapaActual, EtapaProduccion.barroCrudo);
    expect(prodVM.lotes.first.cantidadPiezas, 3);
    expect(prodVM.lotes.first.codigo, contains('BV-0128'));
    expect(pedidosVM.pedidos.first.estadoActual, EstadoPedido.enPreparacion);

    // 5. En LotesScreen ya no sale como pendiente por producir y la tarjeta muestra el vínculo Pedido BV-0128
    expect(find.text('Pedidos por producir (1)'), findsNothing);
    expect(find.text('Pedido BV-0128'), findsOneWidget);
  });
}
