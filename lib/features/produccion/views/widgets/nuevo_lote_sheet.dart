// lib/features/produccion/views/widgets/nuevo_lote_sheet.dart
//
// Formulario modal para registrar un nuevo lote de producción – HU-05,
// integrado con la Bandeja de Pedidos de Clientes (HU-09) para seleccionar un
// pedido realizado, auto-llenar los datos del lote y actualizar el pedido a
// "En preparación".

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../theme/app_theme.dart';
import '../../../pedidos/models/estado_pedido.dart';
import '../../../pedidos/models/item_pedido.dart';
import '../../../pedidos/models/pedido.dart';
import '../../../pedidos/viewmodels/pedidos_viewmodel.dart';
import '../../models/etapa_produccion.dart';
import '../../viewmodels/produccion_viewmodel.dart';
import 'etapa_badge.dart';

/// Modal inferior para la creación de un nuevo lote artesanal (manual o desde un pedido).
class NuevoLoteSheet extends StatefulWidget {
  const NuevoLoteSheet({
    super.key,
    this.pedidoPreseleccionado,
  });

  /// Pedido opcional preseleccionado al abrir el formulario desde un acceso rápido.
  final Pedido? pedidoPreseleccionado;

  static Future<bool?> show(
    BuildContext context, {
    Pedido? pedidoPreseleccionado,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => NuevoLoteSheet(
        pedidoPreseleccionado: pedidoPreseleccionado,
      ),
    );
  }

  @override
  State<NuevoLoteSheet> createState() => _NuevoLoteSheetState();
}

class _NuevoLoteSheetState extends State<NuevoLoteSheet> {
  final _formKey = GlobalKey<FormState>();
  final _codigoController = TextEditingController();
  final _cantidadController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _notasController = TextEditingController();

  late DateTime _fechaCreacion;
  Pedido? _pedidoSeleccionado;
  int? _indiceItemSeleccionado; // null = todo el pedido; >=0 = partida específica
  bool _actualizarEstadoPedido = true;

  @override
  void initState() {
    super.initState();
    _fechaCreacion = DateTime.now();

    if (widget.pedidoPreseleccionado != null) {
      _aplicarPedido(widget.pedidoPreseleccionado!, notificarSetState: false);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pedidosVM = context.read<PedidosViewModel?>();
      if (pedidosVM != null) {
        pedidosVM.cargarPedidos(silencioso: pedidosVM.isLoaded);
      }
    });
  }

  @override
  void dispose() {
    _codigoController.dispose();
    _cantidadController.dispose();
    _descripcionController.dispose();
    _notasController.dispose();
    super.dispose();
  }

  void _aplicarPedido(
    Pedido? pedido, {
    int? indiceItem,
    bool notificarSetState = true,
  }) {
    void actualizar() {
      _pedidoSeleccionado = pedido;
      _indiceItemSeleccionado = indiceItem;

      if (pedido == null) {
        _codigoController.clear();
        _cantidadController.clear();
        _descripcionController.clear();
        _notasController.clear();
        return;
      }

      _actualizarEstadoPedido =
          pedido.estadoActual.orden < EstadoPedido.enPreparacion.orden;

      final clienteEtiqueta = (pedido.clienteNombre != null &&
              pedido.clienteNombre!.trim().isNotEmpty)
          ? pedido.clienteNombre!.trim()
          : pedido.clienteEmail;

      if (indiceItem != null &&
          indiceItem >= 0 &&
          indiceItem < pedido.items.length) {
        final ItemPedido item = pedido.items[indiceItem];
        _codigoController.text =
            _acortarCodigo('${pedido.folio} (${item.nombrePieza})');
        _cantidadController.text = '${item.cantidad}';
        _descripcionController.text =
            'Pedido ${pedido.folio} · Cliente: $clienteEtiqueta · Partida: ${item.cantidad}x ${item.nombrePieza}';
      } else {
        final String resumenCorto = pedido.items.isEmpty
            ? 'Orden cliente'
            : (pedido.items.length == 1
                ? pedido.items.first.nombrePieza
                : '${pedido.items.first.nombrePieza} +${pedido.items.length - 1}');
        _codigoController.text =
            _acortarCodigo('${pedido.folio} ($resumenCorto)');
        _cantidadController.text = '${pedido.totalPiezas}';

        final desgloseArticulos = pedido.items
            .map((i) => '${i.cantidad}x ${i.nombrePieza}')
            .join(', ');
        _descripcionController.text =
            'Pedido ${pedido.folio} · Cliente: $clienteEtiqueta · Artículos: $desgloseArticulos';
      }

      final bufferNotas = StringBuffer(
        'Producción vinculada al pedido ${pedido.folio}.',
      );
      if (pedido.direccionEntrega != null &&
          pedido.direccionEntrega!.trim().isNotEmpty) {
        bufferNotas.write(' Entrega: ${pedido.direccionEntrega!.trim()}.');
      }
      if (pedido.notasCliente != null &&
          pedido.notasCliente!.trim().isNotEmpty) {
        bufferNotas.write(' Nota cliente: ${pedido.notasCliente!.trim()}');
      }
      _notasController.text = bufferNotas.toString();
    }

    if (notificarSetState) {
      setState(actualizar);
    } else {
      actualizar();
    }
  }

  /// Garantiza que el código no supere el límite VARCHAR(100) de PostgreSQL.
  String _acortarCodigo(String raw) {
    final limpio = raw.trim();
    if (limpio.length <= 95) return limpio;
    return '${limpio.substring(0, 91)}...)';
  }

  Future<void> _seleccionarFecha() async {
    final seleccionada = await showDatePicker(
      context: context,
      initialDate: _fechaCreacion,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Fecha asignada al lote',
      confirmText: 'Aceptar',
      cancelText: 'Cancelar',
    );

    if (seleccionada != null) {
      setState(() {
        _fechaCreacion = DateTime(
          seleccionada.year,
          seleccionada.month,
          seleccionada.day,
          _fechaCreacion.hour,
          _fechaCreacion.minute,
        );
      });
    }
  }

  Future<void> _guardarLote() async {
    if (!_formKey.currentState!.validate()) return;

    final codigo = _codigoController.text.trim();
    final cantidad = int.tryParse(_cantidadController.text.trim()) ?? 0;
    final descripcion = _descripcionController.text.trim();
    final notas = _notasController.text.trim();

    final prodVM = context.read<ProduccionViewModel>();
    final pedidosVM = context.read<PedidosViewModel?>();
    final pedidoVinculado = _pedidoSeleccionado;

    final exito = await prodVM.crearLote(
      codigo: codigo,
      cantidadPiezas: cantidad,
      fechaCreacion: _fechaCreacion,
      descripcion: descripcion.isNotEmpty ? descripcion : null,
      notasIniciales: notas.isNotEmpty ? notas : null,
    );

    bool pedidoActualizado = false;
    if (exito &&
        pedidoVinculado != null &&
        _actualizarEstadoPedido &&
        pedidosVM != null) {
      // Avanza secuencialmente hasta EstadoPedido.enPreparacion respetando
      // el timeline estricto (en_espera_pago -> pagado -> en_preparacion).
      var estadoIter = pedidoVinculado.estadoActual;
      while (estadoIter.orden < EstadoPedido.enPreparacion.orden) {
        final siguiente = estadoIter.siguiente;
        if (siguiente == null) break;
        final notaPaso = siguiente == EstadoPedido.enPreparacion
            ? 'Lote "$codigo" iniciado en Producción y Horno (Barro crudo).'
            : 'Validado para ingreso a producción de lote "$codigo".';
        final ok = await pedidosVM.avanzarEstadoPedido(
          pedidoVinculado.id,
          nota: notaPaso,
        );
        if (!ok) break;
        estadoIter = siguiente;
        pedidoActualizado = true;
      }
    }

    if (mounted) {
      if (exito) {
        Navigator.of(context).pop(true);
        final extra = pedidoActualizado && pedidoVinculado != null
            ? ' Pedido ${pedidoVinculado.folio} actualizado a En preparación.'
            : '';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('¡Lote "$codigo" creado en Barro crudo!$extra'),
            backgroundColor: AppColors.cobaltBlue,
          ),
        );
      } else if (prodVM.errorMessage != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(prodVM.errorMessage!),
            backgroundColor: AppColors.terracotta,
          ),
        );
      }
    }
  }

  bool _tieneLoteExistente(List<dynamic> lotes, String folio) {
    final norm = folio.toLowerCase();
    return lotes.any((l) => l.codigo.toLowerCase().contains(norm));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;
    final vm = context.watch<ProduccionViewModel>();
    final pedidosVM = context.watch<PedidosViewModel?>();

    // Pedidos disponibles para producir (priorizando los no entregados)
    final todosPedidos = pedidosVM?.pedidos ?? const <Pedido>[];
    final pedidosActivos = todosPedidos
        .where((p) => p.estadoActual != EstadoPedido.entregado)
        .toList();
    if (_pedidoSeleccionado != null &&
        !pedidosActivos.any((p) => p.id == _pedidoSeleccionado!.id)) {
      pedidosActivos.insert(0, _pedidoSeleccionado!);
    }

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.only(
        top: 16,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Barra de arrastre
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Encabezado
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.cobaltBlue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.add_box_rounded,
                      color: AppColors.cobaltBlue,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Registrar Lote de Producción',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.cobaltBlue,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // ── Selector de Pedidos de Clientes (auto-llenado en 1 toque) ──
              if (pedidosVM != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.cobaltBlue.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _pedidoSeleccionado != null
                          ? AppColors.cobaltBlue
                          : AppColors.cobaltBlue.withValues(alpha: 0.22),
                      width: _pedidoSeleccionado != null ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.receipt_long_rounded,
                            size: 19,
                            color: AppColors.cobaltBlue,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Cargar desde Pedido de Cliente',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.cobaltBlue,
                              ),
                            ),
                          ),
                          if (_pedidoSeleccionado != null)
                            TextButton(
                              onPressed: () => _aplicarPedido(null),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(0, 36),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                              ),
                              child: const Text('Limpiar'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        pedidosActivos.isEmpty
                            ? (pedidosVM.isLoading
                                ? 'Buscando pedidos recientes...'
                                : 'No hay pedidos activos pendientes. Puedes llenar un lote libre abajo.')
                            : 'Selecciona un pedido realizado para rellenar automáticamente el lote e iniciar su producción:',
                        style: textTheme.bodySmall?.copyWith(
                          color: Colors.black54,
                        ),
                      ),
                      if (pedidosActivos.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          key: ValueKey(_pedidoSeleccionado?.id ?? 'sin_pedido'),
                          initialValue: _pedidoSeleccionado?.id,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Seleccionar pedido realizado',
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items: [
                            const DropdownMenuItem<String>(
                              value: null,
                              child: Text('— Lote libre del taller (manual) —'),
                            ),
                            ...pedidosActivos.map((p) {
                              final yaEnLote =
                                  _tieneLoteExistente(vm.lotes, p.folio);
                              final etiquetaEstado = yaEnLote
                                  ? 'Ya en lote'
                                  : p.estadoActual.titulo;
                              final nombreCli = (p.clienteNombre != null &&
                                      p.clienteNombre!.trim().isNotEmpty)
                                  ? p.clienteNombre!.trim()
                                  : p.clienteEmail;
                              return DropdownMenuItem<String>(
                                value: p.id,
                                child: Text(
                                  '${p.folio} · ${p.totalPiezas} pzas · $nombreCli ($etiquetaEstado)',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }),
                          ],
                          onChanged: (pedidoId) {
                            if (pedidoId == null) {
                              _aplicarPedido(null);
                              return;
                            }
                            final encontrado = pedidosActivos
                                .firstWhere((p) => p.id == pedidoId);
                            _aplicarPedido(encontrado);
                          },
                        ),

                        // Si el pedido tiene varias partidas distintas, permite producir todo o una partida específica
                        if (_pedidoSeleccionado != null &&
                            _pedidoSeleccionado!.items.length > 1) ...[
                          const SizedBox(height: 10),
                          Text(
                            'Partidas del pedido ${_pedidoSeleccionado!.folio}:',
                            style: textTheme.labelMedium?.copyWith(
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              ChoiceChip(
                                label: Text(
                                  'Todo (${_pedidoSeleccionado!.totalPiezas} pzas)',
                                ),
                                selected: _indiceItemSeleccionado == null,
                                onSelected: (_) => _aplicarPedido(
                                  _pedidoSeleccionado,
                                  indiceItem: null,
                                ),
                              ),
                              ...List.generate(
                                _pedidoSeleccionado!.items.length,
                                (idx) {
                                  final it = _pedidoSeleccionado!.items[idx];
                                  return ChoiceChip(
                                    label: Text(
                                      '${it.cantidad}x ${it.nombrePieza}',
                                    ),
                                    selected: _indiceItemSeleccionado == idx,
                                    onSelected: (_) => _aplicarPedido(
                                      _pedidoSeleccionado,
                                      indiceItem: idx,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],

                        // Switch para pasar el pedido a "En preparación" al crear el lote
                        if (_pedidoSeleccionado != null &&
                            _pedidoSeleccionado!.estadoActual.orden <
                                EstadoPedido.enPreparacion.orden) ...[
                          const SizedBox(height: 8),
                          Material(
                            type: MaterialType.transparency,
                            child: SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              activeTrackColor: AppColors.cobaltBlue,
                              value: _actualizarEstadoPedido,
                              onChanged: (val) =>
                                  setState(() => _actualizarEstadoPedido = val),
                              title: Text(
                                'Actualizar pedido ${_pedidoSeleccionado!.folio} a "En preparación"',
                                style: textTheme.labelMedium?.copyWith(
                                  color: Colors.black87,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'El cliente verá el avance reflejado en su línea de tiempo.',
                                style: textTheme.labelSmall?.copyWith(
                                  color: Colors.black54,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Banner informativo de etapa inicial estricta
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: EtapaProduccion.barroCrudo.color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: EtapaProduccion.barroCrudo.color.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    const EtapaBadge(etapa: EtapaProduccion.barroCrudo),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Todo nuevo lote inicia estrictamente en la etapa 1: Barro crudo.',
                        style: textTheme.bodySmall?.copyWith(
                          color: Colors.black87,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Código / Nombre del Lote
              TextFormField(
                controller: _codigoController,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Código o nombre del lote *',
                  hintText: 'Ej: BV-0128 (Vajilla Clásica) o LOTE-2026-01',
                  prefixIcon:
                      const Icon(Icons.qr_code_rounded, color: AppColors.cobaltBlue),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
                validator: (valor) {
                  if (valor == null || valor.trim().isEmpty) {
                    return 'El código o nombre es obligatorio.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),

              // Fila: Cantidad de Piezas y Selector de Fecha
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 1,
                    child: TextFormField(
                      controller: _cantidadController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Piezas *',
                        hintText: 'Ej: 25',
                        prefixIcon: const Icon(
                          Icons.numbers_rounded,
                          color: AppColors.cobaltBlue,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      validator: (valor) {
                        if (valor == null || valor.trim().isEmpty) {
                          return 'Requerido';
                        }
                        final parsed = int.tryParse(valor.trim());
                        if (parsed == null || parsed <= 0) {
                          return 'Inválido (> 0)';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    flex: 1,
                    child: InkWell(
                      onTap: _seleccionarFecha,
                      borderRadius: BorderRadius.circular(14),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: 'Fecha asignada *',
                          prefixIcon: const Icon(
                            Icons.calendar_today_rounded,
                            color: AppColors.cobaltBlue,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          _formatearFecha(_fechaCreacion),
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Descripción o tipo de pieza
              TextFormField(
                controller: _descripcionController,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Tipo de piezas o descripción (opcional)',
                  hintText: 'Ej: Azulejos 10x10 cm, tibor floral, etc.',
                  prefixIcon: const Icon(
                    Icons.description_outlined,
                    color: Colors.black45,
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 14),

              // Notas iniciales del artesano
              TextFormField(
                controller: _notasController,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Observaciones iniciales (opcional)',
                  hintText: 'Ej: Barro negro mezclado, piezas torneadas a mano.',
                  prefixIcon: const Icon(
                    Icons.note_alt_outlined,
                    color: Colors.black45,
                  ),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 20),

              // Botones de acción
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: vm.isSaving
                          ? null
                          : () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: vm.isSaving ? null : _guardarLote,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.cobaltBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: vm.isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _pedidoSeleccionado != null
                                  ? 'Iniciar Lote (${_pedidoSeleccionado!.folio})'
                                  : 'Crear Lote',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatearFecha(DateTime f) {
    final d = f.day.toString().padLeft(2, '0');
    final m = f.month.toString().padLeft(2, '0');
    final y = f.year;
    return '$d/$m/$y';
  }
}
