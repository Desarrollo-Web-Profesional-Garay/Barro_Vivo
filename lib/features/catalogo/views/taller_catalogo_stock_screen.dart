// lib/features/catalogo/views/taller_catalogo_stock_screen.dart
//
// Pantalla administrativa del Taller para gestionar el Catálogo Comercial y
// agregar o quitar piezas del stock en tiempo real (/taller/catalogo).
//
// Conecta automáticamente con:
//   – Producción y Horno (HU-05): permite importar lotes terminados.
//   – Mermas (HU-06) y Finanzas (HU-07): sugiere piezas útiles y precio de venta.
//   – Tienda del Cliente (HU-08): actualiza al instante qué piezas están disponibles.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../theme/app_theme.dart';
import '../../finanzas/viewmodels/finanzas_viewmodel.dart';
import '../../mermas/viewmodels/mermas_viewmodel.dart';
import '../../produccion/models/etapa_produccion.dart';
import '../../produccion/models/lote_produccion.dart';
import '../../produccion/viewmodels/produccion_viewmodel.dart';
import '../models/pieza_catalogo.dart';
import '../viewmodels/catalogo_viewmodel.dart';
import 'widgets/catalogo_ui_helpers.dart';

class TallerCatalogoStockScreen extends StatefulWidget {
  const TallerCatalogoStockScreen({super.key});

  @override
  State<TallerCatalogoStockScreen> createState() =>
      _TallerCatalogoStockScreenState();
}

class _TallerCatalogoStockScreenState extends State<TallerCatalogoStockScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final catVM = context.read<CatalogoViewModel>();
      catVM.cargarCatalogo(silencioso: catVM.isLoaded);

      try {
        final prodVM = context.read<ProduccionViewModel>();
        if (prodVM.status == ProduccionStatus.initial) {
          prodVM.cargarLotes();
        }
      } catch (_) {}
    });
  }

  Future<void> _abrirFormularioPieza(
    BuildContext context, {
    PiezaCatalogo? piezaExistente,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditorPiezaStockSheet(piezaExistente: piezaExistente),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalogoVM = context.watch<CatalogoViewModel>();
    final piezas = catalogoVM.piezasTallerFiltradas;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Catálogo y Stock'),
        actions: [
          IconButton(
            tooltip: 'Sincronizar catálogo',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => catalogoVM.cargarCatalogo(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormularioPieza(context),
        backgroundColor: AppColors.cobaltBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_business_rounded),
        label: const Text(
          'Nueva Pieza',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => catalogoVM.cargarCatalogo(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
          children: [
            // Resumen ejecutivo del stock comercial
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.cobaltBlue.withValues(alpha: 0.2),
                ),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceAround,
                spacing: 16,
                runSpacing: 12,
                children: [
                  _MetricaStock(
                    valor: '${catalogoVM.piezasPublicadas.length}',
                    etiqueta: 'En tienda',
                    color: const Color(0xFF2E7D32),
                  ),
                  _MetricaStock(
                    valor: '${catalogoVM.stockTotalPublicado}',
                    etiqueta: 'Unidades listas',
                    color: AppColors.cobaltBlue,
                  ),
                  _MetricaStock(
                    valor: '${catalogoVM.piezasAgotadas.length}',
                    etiqueta: 'Agotadas',
                    color: AppColors.terracotta,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Nota informativa de automatización
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.cobaltBlue.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.sync_rounded,
                    color: AppColors.cobaltBlue,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Agrega o quita unidades en tiempo real. Solo las piezas en etapa Terminado con stock mayor a 0 son visibles para los clientes.',
                      style: textTheme.bodySmall?.copyWith(
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Filtros por estado comercial
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: FiltroStockTaller.values.map((filtro) {
                  final activo = catalogoVM.filtroTaller == filtro;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(filtro.etiqueta),
                      selected: activo,
                      onSelected: (_) =>
                          catalogoVM.seleccionarFiltroTaller(filtro),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),

            if (catalogoVM.hasError) ...[
              MaterialBanner(
                backgroundColor: AppColors.terracotta.withValues(alpha: 0.1),
                content: Text(
                  catalogoVM.errorMessage ?? '',
                  style: const TextStyle(color: AppColors.terracotta),
                ),
                actions: [
                  TextButton(
                    onPressed: catalogoVM.limpiarError,
                    child: const Text('Cerrar'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            if (catalogoVM.isLoading && piezas.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (piezas.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
                child: Column(
                  children: [
                    const Icon(
                      Icons.storefront_outlined,
                      size: 48,
                      color: Colors.black38,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No hay piezas en esta vista del catálogo.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(color: Colors.black54),
                    ),
                  ],
                ),
              )
            else
              ...piezas.map(
                (pieza) => _TallerPiezaStockCard(
                  pieza: pieza,
                  isSaving: catalogoVM.isSaving,
                  onRestarUno: pieza.existencia > 0
                      ? () => catalogoVM.ajustarStockRapido(
                            piezaId: pieza.id,
                            delta: -1,
                          )
                      : null,
                  onSumarUno: () => catalogoVM.ajustarStockRapido(
                    piezaId: pieza.id,
                    delta: 1,
                  ),
                  onSumarCinco: () => catalogoVM.ajustarStockRapido(
                    piezaId: pieza.id,
                    delta: 5,
                  ),
                  onEditar: () =>
                      _abrirFormularioPieza(context, piezaExistente: pieza),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MetricaStock extends StatelessWidget {
  const _MetricaStock({
    required this.valor,
    required this.etiqueta,
    required this.color,
  });

  final String valor;
  final String etiqueta;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          valor,
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          etiqueta,
          style: textTheme.labelMedium?.copyWith(
            color: Colors.black54,
          ),
        ),
      ],
    );
  }
}

class _TallerPiezaStockCard extends StatelessWidget {
  const _TallerPiezaStockCard({
    required this.pieza,
    required this.isSaving,
    required this.onRestarUno,
    required this.onSumarUno,
    required this.onSumarCinco,
    required this.onEditar,
  });

  final PiezaCatalogo pieza;
  final bool isSaving;
  final VoidCallback? onRestarUno;
  final VoidCallback onSumarUno;
  final VoidCallback onSumarCinco;
  final VoidCallback onEditar;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final visible = pieza.esPublicableEnCatalogo;
    final colorEstado = visible
        ? const Color(0xFF2E7D32)
        : (pieza.estaTerminada ? AppColors.terracotta : Colors.blueGrey);
    final textoEstado = visible
        ? 'VISIBLE EN TIENDA'
        : (pieza.estaTerminada
            ? 'AGOTADA (OCULTA AL CLIENTE)'
            : 'EN PROCESO: ${pieza.etapaActual.titulo.toUpperCase()}');

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: colorEstado.withValues(alpha: 0.35),
          width: 1.3,
        ),
      ),
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: colorEstado.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    textoEstado,
                    style: textTheme.labelSmall?.copyWith(
                      color: colorEstado,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '${pieza.categoria} · ${pieza.loteCodigo}',
                  style: textTheme.labelSmall?.copyWith(color: Colors.black54),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              pieza.nombre,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
            if (pieza.descripcion.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                pieza.descripcion,
                style: textTheme.bodySmall?.copyWith(color: Colors.black54),
              ),
            ],
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 8,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PRECIO DE VENTA',
                        style: textTheme.labelSmall?.copyWith(
                          color: Colors.black54,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${CatalogoUIHelpers.formatMoneda(pieza.precioUnitario)} MXN',
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.cobaltBlue,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'STOCK ACTUAL',
                        style: textTheme.labelSmall?.copyWith(
                          color: Colors.black54,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${pieza.existencia} ${pieza.existencia == 1 ? 'pieza' : 'piezas'}',
                        style: textTheme.titleLarge?.copyWith(
                          color: pieza.existencia == 0
                              ? AppColors.terracotta
                              : const Color(0xFF2E7D32),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Controles rápidos de stock (48 dp mínimo accesible)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 52,
                      height: 48,
                      child: OutlinedButton(
                        onPressed: isSaving ? null : onRestarUno,
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(52, 48),
                          foregroundColor: AppColors.terracotta,
                          side: const BorderSide(color: AppColors.terracotta),
                        ),
                        child: const Text(
                          '-1',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 52,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: isSaving ? null : onSumarUno,
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(52, 48),
                          backgroundColor: const Color(0xFF2E7D32),
                          foregroundColor: Colors.white,
                        ),
                        child: const Text(
                          '+1',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 56,
                      height: 48,
                      child: OutlinedButton(
                        onPressed: isSaving ? null : onSumarCinco,
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(56, 48),
                        ),
                        child: const Text(
                          '+5',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: isSaving ? null : onEditar,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    icon: const Icon(Icons.edit_rounded, size: 18),
                    label: const Text('Editar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EditorPiezaStockSheet extends StatefulWidget {
  const _EditorPiezaStockSheet({this.piezaExistente});

  final PiezaCatalogo? piezaExistente;

  @override
  State<_EditorPiezaStockSheet> createState() => _EditorPiezaStockSheetState();
}

class _EditorPiezaStockSheetState extends State<_EditorPiezaStockSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _loteCodigoCtrl;
  late final TextEditingController _descripcionCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _precioCtrl;
  late String _categoria;
  late EtapaProduccion _etapa;
  String? _loteIdVinculado;

  static const List<String> _categoriasBase = [
    'Vajillas',
    'Decoración',
    'Tazas y Mesa',
    'Mesa y Cocina',
    'Murales y Azulejos',
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.piezaExistente;
    _nombreCtrl = TextEditingController(text: p?.nombre ?? '');
    _loteCodigoCtrl = TextEditingController(text: p?.loteCodigo ?? 'LOTE-2026-');
    _descripcionCtrl = TextEditingController(text: p?.descripcion ?? '');
    _stockCtrl = TextEditingController(text: p != null ? '${p.existencia}' : '10');
    _precioCtrl = TextEditingController(
      text: p != null ? p.precioUnitario.toStringAsFixed(2) : '650.00',
    );
    _categoria = (p != null && _categoriasBase.contains(p.categoria))
        ? p.categoria
        : _categoriasBase.first;
    _etapa = p?.etapaActual ?? EtapaProduccion.terminado;
    _loteIdVinculado = p?.loteId;
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _loteCodigoCtrl.dispose();
    _descripcionCtrl.dispose();
    _stockCtrl.dispose();
    _precioCtrl.dispose();
    super.dispose();
  }

  void _importarDesdeLote(BuildContext context, LoteProduccion lote) {
    int mermadas = 0;
    try {
      final mermasVM = context.read<MermasViewModel>();
      mermadas = mermasVM.mermas
          .where((m) => m.loteId == lote.id)
          .fold<int>(0, (acc, m) => acc + m.cantidadPiezas);
    } catch (_) {}

    double? precioFinanzas;
    try {
      final finVM = context.read<FinanzasViewModel>();
      final match = finVM.todosLosLotes.where((f) => f.loteId == lote.id);
      if (match.isNotEmpty && match.first.precioVentaUnitario > 0) {
        precioFinanzas = match.first.precioVentaUnitario;
      }
    } catch (_) {}

    final utiles = (lote.cantidadPiezas - mermadas).clamp(0, lote.cantidadPiezas);
    final codigoCorto = lote.codigo.split('(').first.trim();
    final inicio = lote.codigo.indexOf('(');
    final fin = lote.codigo.lastIndexOf(')');
    final nombreSugerido = (inicio != -1 && fin > inicio + 1)
        ? lote.codigo.substring(inicio + 1, fin).trim()
        : lote.codigo;

    setState(() {
      _loteIdVinculado = lote.id;
      _loteCodigoCtrl.text = codigoCorto.isNotEmpty ? codigoCorto : lote.codigo;
      _nombreCtrl.text = nombreSugerido;
      _descripcionCtrl.text = lote.descripcion ?? '';
      _stockCtrl.text = '$utiles';
      if (precioFinanzas != null) {
        _precioCtrl.text = precioFinanzas.toStringAsFixed(2);
      }
      _etapa = lote.etapaActual;
    });
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    final catVM = context.read<CatalogoViewModel>();
    final stock = int.parse(_stockCtrl.text.trim());
    final precio = double.parse(_precioCtrl.text.trim());

    bool ok;
    if (widget.piezaExistente != null) {
      ok = await catVM.actualizarPiezaTaller(
        piezaId: widget.piezaExistente!.id,
        nuevaExistencia: stock,
        nuevoPrecioUnitario: precio,
        nuevaEtapa: _etapa,
        nombre: _nombreCtrl.text.trim(),
        descripcion: _descripcionCtrl.text.trim(),
        categoria: _categoria,
      );
    } else {
      ok = await catVM.crearPiezaTaller(
        loteId: _loteIdVinculado,
        loteCodigo: _loteCodigoCtrl.text.trim(),
        nombre: _nombreCtrl.text.trim(),
        descripcion: _descripcionCtrl.text.trim(),
        categoria: _categoria,
        etapaActual: _etapa,
        existencia: stock,
        precioUnitario: precio,
      );
    }

    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.piezaExistente != null
                ? 'Stock y datos actualizados en el catálogo.'
                : 'Pieza publicada en el catálogo comercial.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final catVM = context.watch<CatalogoViewModel>();
    List<LoteProduccion> lotesTerminados = const [];
    try {
      lotesTerminados = context
          .watch<ProduccionViewModel>()
          .lotes
          .where((l) => l.estaTerminado)
          .toList();
    } catch (_) {}

    final esEdicion = widget.piezaExistente != null;
    final viewInsets = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + viewInsets),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      esEdicion
                          ? 'Ajustar Stock y Precio'
                          : 'Publicar Pieza en Tienda',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: AppColors.cobaltBlue,
                          ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (!esEdicion && lotesTerminados.isNotEmpty) ...[
                DropdownButtonFormField<LoteProduccion>(
                  decoration: const InputDecoration(
                    labelText: 'Importar desde lote terminado (opcional)',
                    prefixIcon: Icon(Icons.local_fire_department_rounded),
                  ),
                  items: lotesTerminados
                      .map(
                        (l) => DropdownMenuItem(
                          value: l,
                          child: Text(
                            '${l.codigo} (${l.cantidadPiezas} pzas)',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (lote) {
                    if (lote != null) _importarDesdeLote(context, lote);
                  },
                ),
                const SizedBox(height: 12),
              ],

              TextFormField(
                controller: _nombreCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nombre comercial de la pieza',
                  prefixIcon: Icon(Icons.shopping_bag_outlined),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Ingresa el nombre de la pieza.'
                    : null,
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _stockCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Stock (piezas)',
                        prefixIcon: Icon(Icons.inventory_2_outlined),
                      ),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        if (n == null || n < 0) {
                          return 'Cantidad >= 0';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _precioCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Precio (\$ MXN)',
                        prefixIcon: Icon(Icons.attach_money_rounded),
                      ),
                      validator: (v) {
                        final n = double.tryParse(v?.trim() ?? '');
                        if (n == null || n <= 0) {
                          return 'Mayor a \$0';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                initialValue: _categoria,
                decoration: const InputDecoration(
                  labelText: 'Categoría comercial',
                  prefixIcon: Icon(Icons.category_outlined),
                ),
                items: _categoriasBase
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _categoria = val);
                },
              ),
              const SizedBox(height: 12),

              DropdownButtonFormField<EtapaProduccion>(
                initialValue: _etapa,
                decoration: const InputDecoration(
                  labelText: 'Etapa productiva',
                  prefixIcon: Icon(Icons.verified_outlined),
                ),
                items: EtapaProduccion.values
                    .map(
                      (e) => DropdownMenuItem(
                        value: e,
                        child: Text(
                          e == EtapaProduccion.terminado
                              ? '${e.titulo} (Publicable en tienda)'
                              : '${e.titulo} (Oculto al cliente)',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _etapa = val);
                },
              ),
              const SizedBox(height: 12),

              if (!esEdicion) ...[
                TextFormField(
                  controller: _loteCodigoCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Código de lote',
                    prefixIcon: Icon(Icons.qr_code_rounded),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              TextFormField(
                controller: _descripcionCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Descripción para el cliente',
                ),
              ),
              const SizedBox(height: 18),

              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: catVM.isSaving ? null : _guardar,
                  icon: catVM.isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(
                    esEdicion ? 'Guardar Cambios' : 'Publicar en Tienda',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
