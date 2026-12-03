// test/calidad_usabilidad_rendimiento_test.dart
//
// Pruebas de Usabilidad (WCAG 2.1 AA), Compatibilidad Multi-Resolución
// y Rendimiento bajo carga para Barro Vivo.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:barro_vivo/features/catalogo/models/pieza_catalogo.dart';
import 'package:barro_vivo/features/catalogo/repositories/catalogo_repository.dart';
import 'package:barro_vivo/features/catalogo/viewmodels/catalogo_viewmodel.dart';
import 'package:barro_vivo/features/finanzas/models/analisis_financiero_lote.dart';
import 'package:barro_vivo/features/finanzas/models/categoria_costo.dart';
import 'package:barro_vivo/features/finanzas/models/item_desglose_costo.dart';
import 'package:barro_vivo/features/finanzas/models/resumen_financiero_global.dart';
import 'package:barro_vivo/features/produccion/models/etapa_produccion.dart';
import 'package:barro_vivo/models/user_model.dart';
import 'package:barro_vivo/repositories/auth_repository.dart';
import 'package:barro_vivo/theme/app_theme.dart';
import 'package:barro_vivo/viewmodels/auth_viewmodel.dart';
import 'package:barro_vivo/views/auth/login_screen.dart';
import 'package:barro_vivo/views/cliente/cliente_home_screen.dart';

class _TestAuthRepo implements AuthRepository {
  @override
  Future<UserModel?> getCurrentUser() async => const UserModel(
        id: 'cli_calidad',
        email: 'cliente.calidad@barrovivo.com',
        role: UserRole.cliente,
        displayName: 'Cliente Prueba',
      );

  @override
  Future<UserModel> signIn({required String email, required String password}) =>
      throw UnimplementedError();

  @override
  Future<UserModel> signUp({
    required String email,
    required String password,
    required UserRole role,
    String? displayName,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> signOut() async {}
}

class _TestCatalogoRepo implements CatalogoRepository {
  _TestCatalogoRepo(this.items);

  final List<PiezaCatalogo> items;

  @override
  Future<List<PiezaCatalogo>> getTodasLasPiezas() async => items;

  @override
  Future<List<PiezaCatalogo>> getCatalogoPublicado() async =>
      items.where((p) => p.esPublicableEnCatalogo).toList();

  @override
  Future<PiezaCatalogo> descontarExistencia({
    required String piezaId,
    required int cantidad,
  }) =>
      throw UnimplementedError();

  @override
  Future<PiezaCatalogo> actualizarStockYDatos({
    required String piezaId,
    required int nuevaExistencia,
    double? nuevoPrecioUnitario,
    EtapaProduccion? nuevaEtapa,
    String? nombre,
    String? descripcion,
    String? categoria,
  }) =>
      throw UnimplementedError();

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
  }) =>
      throw UnimplementedError();

  @override
  Future<PiezaCatalogo?> sincronizarLoteConCatalogo({
    required String loteId,
    required String loteCodigo,
    required EtapaProduccion nuevaEtapa,
    int? cantidadSugerida,
    double? precioSugerido,
    String? descripcion,
  }) async =>
      null;

  @override
  VoidCallback suscribirCambiosCatalogo(VoidCallback onCambio) => () {};
}

List<PiezaCatalogo> _generarPiezas(int cantidad) {
  const categorias = ['Vajillas', 'Decoración', 'Mesa y Cocina', 'Jardinería'];
  return List<PiezaCatalogo>.generate(cantidad, (i) {
    return PiezaCatalogo(
      id: 'pieza_$i',
      loteId: 'lote_$i',
      loteCodigo: 'LOTE-2026-${i.toString().padLeft(3, '0')}',
      nombre: 'Pieza Talavera #$i',
      descripcion: 'Acabado tradicional artesanal pintado a mano.',
      categoria: categorias[i % categorias.length],
      etapaActual: EtapaProduccion.terminado,
      existencia: (i % 12) + 1,
      precioUnitario: 350.0 + (i % 10) * 50.0,
    );
  });
}

void main() {
  group('Pruebas de Usabilidad y Accesibilidad (WCAG 2.1 AA)', () {
    testWidgets('Botones principales de LoginScreen cumplen tamaño mínimo de 48 dp',
        (tester) async {
      final authVM = AuthViewModel(authRepository: _TestAuthRepo());

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthViewModel>.value(
          value: authVM,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final submitSize = tester.getSize(find.byKey(const Key('login-submit-btn')));
      final registerSize =
          tester.getSize(find.byKey(const Key('login-register-btn')));

      expect(submitSize.height, greaterThanOrEqualTo(48.0));
      expect(registerSize.height, greaterThanOrEqualTo(48.0));
    });

    testWidgets(
        'LoginScreen y ClienteHomeScreen soportan texto ampliado (1.3x) sin desbordamientos',
        (tester) async {
      final authVM = AuthViewModel(authRepository: _TestAuthRepo());
      final catalogoVM = CatalogoViewModel(
        catalogoRepository: _TestCatalogoRepo(_generarPiezas(6)),
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: ChangeNotifierProvider<AuthViewModel>.value(
            value: authVM,
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const LoginScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthViewModel>.value(value: authVM),
              ChangeNotifierProvider<CatalogoViewModel>.value(value: catalogoVM),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const ClienteHomeScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Verificar área táctil >= 48x48 dp en botones de acción de ClienteHomeScreen
      final pedidosBtn = find.byTooltip('Mis pedidos');
      final carritoBtn = find.byTooltip('Mi Carrito');
      expect(tester.getSize(pedidosBtn).width, greaterThanOrEqualTo(48.0));
      expect(tester.getSize(pedidosBtn).height, greaterThanOrEqualTo(48.0));
      expect(tester.getSize(carritoBtn).width, greaterThanOrEqualTo(48.0));
      expect(tester.getSize(carritoBtn).height, greaterThanOrEqualTo(48.0));
    });
  });

  group('Pruebas de Compatibilidad Multi-Resolución', () {
    const resoluciones = <String, Size>{
      'Smartphone compacto (320x640)': Size(320, 640),
      'Smartphone estándar (360x800)': Size(360, 800),
      'Tablet vertical (800x1280)': Size(800, 1280),
    };

    for (final entry in resoluciones.entries) {
      testWidgets('LoginScreen y ClienteHomeScreen sin overflow en ${entry.key}',
          (tester) async {
        tester.view.physicalSize = entry.value;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final authVM = AuthViewModel(authRepository: _TestAuthRepo());
        final catalogoVM = CatalogoViewModel(
          catalogoRepository: _TestCatalogoRepo(_generarPiezas(8)),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthViewModel>.value(
            value: authVM,
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const LoginScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthViewModel>.value(value: authVM),
              ChangeNotifierProvider<CatalogoViewModel>.value(value: catalogoVM),
            ],
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const ClienteHomeScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Pruebas de Rendimiento bajo carga', () {
    testWidgets('Carga, renderizado y filtrado de 150 piezas en tiempo fluido',
        (tester) async {
      final authVM = AuthViewModel(authRepository: _TestAuthRepo());
      final catalogoVM = CatalogoViewModel(
        catalogoRepository: _TestCatalogoRepo(_generarPiezas(150)),
      );

      final sw = Stopwatch()..start();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthViewModel>.value(value: authVM),
            ChangeNotifierProvider<CatalogoViewModel>.value(value: catalogoVM),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const ClienteHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      catalogoVM.actualizarBusqueda('Pieza Talavera #14');
      await tester.pumpAndSettle();
      sw.stop();

      expect(catalogoVM.piezasFiltradas, isNotEmpty);
      expect(tester.takeException(), isNull);
      expect(sw.elapsedMilliseconds, lessThan(3000));
    });

    test('Cálculo agregado financiero de 150 lotes en menos de 100 ms', () {
      final lotes = List<AnalisisFinancieroLote>.generate(150, (i) {
        return AnalisisFinancieroLote(
          id: 'fin_$i',
          loteId: 'lote_$i',
          loteCodigo: 'LOTE-$i',
          descripcion: 'Lote de prueba de rendimiento #$i',
          etapaActual: EtapaProduccion.terminado,
          cantidadPiezasIniciales: 60,
          piezasMermadas: 4,
          gastoMateriaPrimaTotal: 2400.0,
          costoMermasTotal: 180.0,
          precioVentaUnitario: 120.0,
          desgloseCategorias: const [
            ItemDesgloseCosto(
              categoria: CategoriaCosto.barroPastas,
              monto: 1200.0,
              porcentaje: 50.0,
            ),
            ItemDesgloseCosto(
              categoria: CategoriaCosto.esmaltesVidriado,
              monto: 1200.0,
              porcentaje: 50.0,
            ),
          ],
        );
      });

      final sw = Stopwatch()..start();
      final resumen = ResumenFinancieroGlobal.desdeLotes(lotes);
      sw.stop();

      expect(resumen.totalPiezasUtiles, equals(150 * 56));
      expect(sw.elapsedMilliseconds, lessThan(100));
    });
  });
}
