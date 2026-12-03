// lib/views/widgets/app_info_sheet.dart
//
// Hoja modal formal de "Información de la aplicación" (Acerca de Barro Vivo).
// Muestra identidad visual, versión, identificador de paquete, arquitectura,
// políticas de seguridad, equipo desarrollador y licencias de software libre.

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Metadatos formales centralizados de la aplicación Barro Vivo.
class AppFormalMetadata {
  AppFormalMetadata._();

  static const String appName = 'Barro Vivo';
  static const String tagline = 'Sistema de Gestión para Talavería Artesanal';
  static const String version = '1.0.0';
  static const String buildNumber = '2';
  static const String fullVersion = '1.0.0 (Compilación 2)';
  static const String packageId = 'com.barrovivo.barro_vivo';
  static const String releaseChannel = 'PMV • Rama develop';
  static const String location = 'Dolores Hidalgo, Guanajuato, México';
  static const String legalese =
      '© 2026 Barro Vivo – Talavería Artesanal.\n'
      'Dolores Hidalgo, Guanajuato, México.';
  static const String description =
      'Aplicación móvil para la gestión operativa, productiva, comercial y '
      'financiera de talleres artesanales de cerámica y talavera tradicional.';
}

/// Widget reutilizable del ícono oficial de Barro Vivo con respaldo vectorial.
class BarroVivoAppIcon extends StatelessWidget {
  const BarroVivoAppIcon({
    super.key,
    this.size = 64,
    this.useEmblemOnly = false,
  });

  final double size;
  final bool useEmblemOnly;

  @override
  Widget build(BuildContext context) {
    final assetPath = useEmblemOnly
        ? 'assets/icon/app_emblem.png'
        : 'assets/icon/app_icon.png';

    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: useEmblemOnly
                ? Colors.white.withValues(alpha: 0.15)
                : AppColors.cobaltBlue,
            borderRadius: useEmblemOnly
                ? null
                : BorderRadius.circular(size * 0.22),
            shape: useEmblemOnly ? BoxShape.circle : BoxShape.rectangle,
          ),
          child: Icon(
            Icons.local_fire_department_rounded,
            size: size * 0.55,
            color: Colors.white,
          ),
        );
      },
    );
  }
}

/// Abre la hoja modal formal con los detalles técnicos y legales de la app.
Future<void> showAppInfoSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => const AppInfoSheet(),
  );
}

/// Vista formal de información técnica, créditos y licencias de Barro Vivo.
class AppInfoSheet extends StatelessWidget {
  const AppInfoSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.82,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black26,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                children: [
                  // ── Encabezado de identidad oficial ────────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.cobaltBlue.withValues(alpha: 0.22),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const BarroVivoAppIcon(size: 72),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppFormalMetadata.appName,
                              style: textTheme.headlineSmall?.copyWith(
                                color: AppColors.cobaltBlue,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              AppFormalMetadata.tagline,
                              style: textTheme.bodyMedium?.copyWith(
                                color: Colors.black87,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _MetadataChip(
                                  label: 'v${AppFormalMetadata.version}+${AppFormalMetadata.buildNumber}',
                                  color: AppColors.cobaltBlue,
                                ),
                                _MetadataChip(
                                  label: AppFormalMetadata.releaseChannel,
                                  color: AppColors.terracotta,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // ── Descripción institucional ─────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.cobaltBlue.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.cobaltBlue.withValues(alpha: 0.15),
                      ),
                    ),
                    child: Text(
                      AppFormalMetadata.description,
                      style: textTheme.bodyMedium?.copyWith(
                        color: Colors.black87,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Ficha técnica formal de la aplicación ─────────────────
                  Text(
                    'Información de la aplicación',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.cobaltBlue,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: const Column(
                      children: [
                        _InfoRow(
                          icon: Icons.badge_outlined,
                          title: 'Nombre oficial',
                          value: 'Barro Vivo',
                        ),
                        Divider(height: 1),
                        _InfoRow(
                          icon: Icons.tag_rounded,
                          title: 'Versión y compilación',
                          value: AppFormalMetadata.fullVersion,
                        ),
                        Divider(height: 1),
                        _InfoRow(
                          icon: Icons.android_rounded,
                          title: 'Identificador de paquete',
                          value: AppFormalMetadata.packageId,
                        ),
                        Divider(height: 1),
                        _InfoRow(
                          icon: Icons.layers_outlined,
                          title: 'Arquitectura de software',
                          value: 'MVVM • Provider • GoRouter 2.0',
                        ),
                        Divider(height: 1),
                        _InfoRow(
                          icon: Icons.cloud_done_outlined,
                          title: 'Infraestructura en la nube',
                          value: 'Supabase (PostgreSQL + RLS + PKCE)',
                        ),
                        Divider(height: 1),
                        _InfoRow(
                          icon: Icons.verified_user_outlined,
                          title: 'Seguridad y permisos',
                          value: 'HTTPS/TLS obligatorio • Cámara y Galería (evidencias)',
                        ),
                        Divider(height: 1),
                        _InfoRow(
                          icon: Icons.place_outlined,
                          title: 'Origen del proyecto',
                          value: AppFormalMetadata.location,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Equipo desarrollador ──────────────────────────────────
                  Text(
                    'Equipo de desarrollo',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.cobaltBlue,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: const Column(
                      children: [
                        _DeveloperTile(
                          name: 'César E. Garay García',
                          role: 'Arquitectura, Inventario, Producción y Finanzas',
                        ),
                        Divider(height: 1),
                        _DeveloperTile(
                          name: 'Zahir A. Rodríguez Mora',
                          role: 'Autenticación, Alertas, Mermas y Revisión de Código',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // ── Botones de acción (altura mínima 48 dp WCAG 2.1 AA) ───
                  OutlinedButton.icon(
                    key: const Key('app-info-licenses-btn'),
                    onPressed: () {
                      showLicensePage(
                        context: context,
                        applicationName: AppFormalMetadata.appName,
                        applicationVersion: AppFormalMetadata.fullVersion,
                        applicationIcon: const Padding(
                          padding: EdgeInsets.only(top: 8, bottom: 8),
                          child: BarroVivoAppIcon(size: 56),
                        ),
                        applicationLegalese: AppFormalMetadata.legalese,
                      );
                    },
                    icon: const Icon(Icons.description_outlined),
                    label: const Text('Licencias de código abierto'),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    key: const Key('app-info-close-btn'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cerrar'),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    AppFormalMetadata.legalese,
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: Colors.black45,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MetadataChip extends StatelessWidget {
  const _MetadataChip({
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.cobaltBlue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.labelMedium?.copyWith(
                    color: Colors.black54,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: textTheme.bodyMedium?.copyWith(
                    color: Colors.black87,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeveloperTile extends StatelessWidget {
  const _DeveloperTile({
    required this.name,
    required this.role,
  });

  final String name;
  final String role;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.terracotta.withValues(alpha: 0.12),
            child: const Icon(
              Icons.engineering_rounded,
              size: 18,
              color: AppColors.terracotta,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  role,
                  style: textTheme.bodySmall?.copyWith(
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
