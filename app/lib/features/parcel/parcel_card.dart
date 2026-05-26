import 'package:flutter/material.dart';
import '../../core/models/parcela.dart';
import '../../core/theme.dart';

/// Bottom sheet zobrazující detail jedné parcely.
/// Nezobrazuje žádné osobní údaje vlastníka.
class ParcelCard extends StatelessWidget {
  const ParcelCard({
    super.key,
    required this.parcela,
    required this.onClose,
  });

  final Parcela parcela;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final landColor = LandTypeColors.fromDruhKod(parcela.druhKod);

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

          // Header: číslo parcely + druh pozemku
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: landColor,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Parcela č. ${parcela.cisloParcely}',
                  style: theme.textTheme.titleLarge?.copyWith(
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

          const SizedBox(height: 4),
          Text(
            parcela.druhPozemku ?? 'Neznámý druh pozemku',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),

          const Divider(height: 24),

          // Údaje
          _InfoRow(
            icon: Icons.location_city,
            label: 'Katastrální území',
            value: parcela.katastralniUzemi.nazev ?? '–',
          ),
          _InfoRow(
            icon: Icons.straighten,
            label: 'Výměra',
            value: parcela.vymeraM2 != null
                ? '${_formatVymera(parcela.vymeraM2!)} m²'
                : '–',
          ),
          if (parcela.distanceM != null)
            _InfoRow(
              icon: Icons.near_me,
              label: 'Vzdálenost od středu',
              value: '${parcela.distanceM!.toStringAsFixed(0)} m',
            ),

          // Příznak omezení (břemeno/zástava)
          if (parcela.maOmezeni) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber,
                      color: theme.colorScheme.error, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    'Parcela má evidované omezení (břemeno / zástava)',
                    style: TextStyle(
                      color: theme.colorScheme.onErrorContainer,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Vlastník – dostupný pouze po přihlášení (v2)
          OutlinedButton.icon(
            onPressed: null, // TODO: v2 – přihlášení přes NIA
            icon: const Icon(Icons.person_outline),
            label: const Text('Zobrazit vlastníka (vyžaduje přihlášení)'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
            ),
          ),
        ],
      ),
    );
  }

  static String _formatVymera(int m2) {
    if (m2 >= 10000) {
      final ha = m2 / 10000;
      return '${ha.toStringAsFixed(2)} ha (${_numFmt(m2)}';
    }
    return _numFmt(m2);
  }

  static String _numFmt(int n) {
    final s = n.toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(' ');
      buf.write(s[i]);
    }
    return buf.toString();
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Text('$label: ', style: theme.textTheme.bodySmall),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
