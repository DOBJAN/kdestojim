import 'package:flutter/material.dart';
import '../../core/models/parcela.dart';
import '../../core/theme.dart';

/// Bottom sheet zobrazený, pokud je uživatel u hranice parcel.
/// Nechá ho vybrat konkrétní parcelu ze seznamu.
class ParcelSelectSheet extends StatelessWidget {
  const ParcelSelectSheet({
    super.key,
    required this.parcely,
    required this.onSelect,
    required this.onClose,
  });

  final List<Parcela> parcely;
  final ValueChanged<Parcela> onSelect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey[400],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          Row(
            children: [
              const Icon(Icons.call_split, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Stojíte u hranice – vyberte parcelu',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: onClose,
              ),
            ],
          ),

          const SizedBox(height: 8),
          Text(
            '${parcely.length} parcel v dosahu',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),

          const Divider(height: 20),

          // Seznam parcel
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: parcely.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final p = parcely[index];
              final color = LandTypeColors.fromDruhKod(p.druhKod);

              return ListTile(
                leading: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                title: Text('Parcela č. ${p.cisloParcely}'),
                subtitle: Text(
                  '${p.druhPozemku ?? "–"} · ${p.katastralniUzemi.nazev ?? "–"}'
                  '${p.distanceM != null ? ' · ${p.distanceM!.toStringAsFixed(0)} m' : ''}',
                ),
                trailing: p.maOmezeni
                    ? Icon(Icons.warning_amber,
                        color: theme.colorScheme.error, size: 18)
                    : null,
                onTap: () => onSelect(p),
              );
            },
          ),
        ],
      ),
    );
  }
}
