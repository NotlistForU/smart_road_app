import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart';

class AppTheme {
  // 1. Cores Principais (Dark Theme Premium) (fundo do app)
  static const Color backgroundDark = Color(0xFF1E293B);
  // 2. Midnight Blue Azul mais claro (Para Cartões e TextFields)
  static const Color surfaceDark = Color(0xFF334155);
  // 3. Cyber Orange (Botões e Destaques)
  static const Color accentPrimary = Color(0xFFFF5A1F);
  // 4. Cinza claro (Quase branco)
  static const Color textLight = Color(0xFFF8FAFC);
  // 5. Vermelho para erros
  static const Color errorColor = Color(0xFFEF4444);

  // 2. Configuração Global do Tema Escuro
  static ThemeData get darkTheme {
    return ThemeData.dark(useMaterial3: true).copyWith(
      scaffoldBackgroundColor: backgroundDark,
      appBarTheme: const AppBarTheme(
        backgroundColor: backgroundDark,
        elevation: 0,
      ),
      primaryColor: accentPrimary,
      colorScheme: const ColorScheme.dark(
        primary: accentPrimary,
        secondary: accentPrimary,
        surface: surfaceDark,
        error: errorColor,
      ),
      // 3. Tipografia (Inter) já pintada de branco!
      textTheme: GoogleFonts.interTextTheme(
        ThemeData.dark().textTheme,
      ).apply(bodyColor: textLight, displayColor: textLight),
      // 4. Estilo Global dos Botões
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentPrimary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
      ),
      // 5. Estilo Global dos Inputs (TextFields)
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor:
            surfaceDark, // Fundo do input levemente mais claro que a tela
        hintStyle: const TextStyle(color: Colors.grey),
        prefixIconColor: accentPrimary,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: accentPrimary, width: 2),
        ),
      ),
    );
  }

  // Helpers de UI compartilhados (Maintenance & Supply)
  static void showSnack(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : null,
      ),
    );
  }

  static Future<bool?> confirmDeleteDialog(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: surfaceDark,
        title: Text(title, style: const TextStyle(color: textLight)),
        content: Text(message, style: const TextStyle(color: Colors.grey)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('CANCELAR', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'EXCLUIR',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
  }

  static Widget buildEmptyState({
    required IconData icon,
    required String message,
    required String buttonLabel,
    required VoidCallback onPressed,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(color: Colors.grey, fontSize: 18),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onPressed,
            icon: const Icon(Icons.add).animate(
              onPlay: (controller) => controller.repeat()
            ).shimmer(
              duration: 1500.ms,
              delay: 1000.ms,
              color: Colors.white.withValues(
                alpha:0.9,
                ),
              ),
            label: Text(buttonLabel),
          ),
        ],
      ),
    );
  }

  static Widget buildSyncDeleteActions({
    required bool synced,
    required VoidCallback onDelete,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          synced ? Icons.cloud_done : Icons.cloud_off,
          color: synced ? Colors.greenAccent : Colors.grey,
          size: 18,
        ),
        IconButton(
          onPressed: onDelete,
          icon: const Icon(
            Icons.delete_outline,
            color: Colors.redAccent,
            size: 20,
          ),
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }

  static Widget buildBottomButton({
    required String label,
    required VoidCallback onPressed,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: onPressed,
          icon: const Icon(Icons.add).animate(
            onPlay: (controller) => controller.repeat()
          ).shimmer(
            duration: 1500.ms,
            delay: 1000.ms,
            color: Colors.white.withValues(
              alpha:0.9,
              ),
            ),
          label: Text(label),
        ),
      ),
    );
  }

  static Widget buildFormCard(List<Widget> children) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: surfaceDark,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }

  static Widget buildFormField({
    required String label,
    required TextEditingController controller,
    String? hint,
    bool isNumber = true,
    bool boldLabel = true,
    int maxLines = 1,
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: textLight,
            fontWeight: boldLabel ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: isNumber
              ? const TextInputType.numberWithOptions(decimal: true)
              : null,
          inputFormatters: inputFormatters,
          maxLines: maxLines,
          maxLength: maxLength,
          decoration: InputDecoration(
            fillColor: Colors.white24,
            counterText: maxLength != null ? '' : null,
            hintText: hint,
          ),
          style: const TextStyle(color: textLight),
        ),
      ],
    );
  }

  static Widget buildSaveButton({
    required String label,
    required bool isSaving,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isSaving ? null : onPressed,
        child: isSaving ? const CircularProgressIndicator() : Text(label),
      ),
    );
  }

  static Widget buildPeriodNavigationRow({
    required String label,
    required VoidCallback onPrev,
    required VoidCallback onNext,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left, color: textLight),
          onPressed: onPrev,
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: accentPrimary,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right, color: textLight),
          onPressed: onNext,
        ),
      ],
    );
  }

  static Widget buildMaintenanceStatBadge({
    required String text,
    Color color = Colors.amber,
    bool isDiscrepant = false,
    String? discrepantTooltip,
  }) {
    final effectiveColor = isDiscrepant ? Colors.orangeAccent : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: effectiveColor.withValues(alpha: isDiscrepant ? 0.15 : 0.12),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: effectiveColor.withValues(alpha: isDiscrepant ? 0.4 : 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: TextStyle(
              color: effectiveColor,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (isDiscrepant && discrepantTooltip != null) ...[
            const SizedBox(width: 4),
            Tooltip(
              message: discrepantTooltip,
              triggerMode: TooltipTriggerMode.tap,
              showDuration: const Duration(seconds: 4),
              child: const Icon(
                Icons.help_outline_rounded,
                size: 14,
                color: Colors.orangeAccent,
              ),
            ),
          ],
        ],
      ),
    );
  }

  static Widget buildMaintenanceTagCard({
    required String tagName,
    required int count,
    required String rightLabel,
    required List<Widget> badges,
    required List<Widget> occurrences,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D0D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.amber.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.local_offer_rounded,
                  color: Colors.amberAccent,
                  size: 16,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        tagName,
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        "${count}x",
                        style: const TextStyle(
                          color: Colors.amber,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                rightLabel,
                style: const TextStyle(
                  color: Colors.amberAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (badges.isNotEmpty) ...[
            Wrap(spacing: 8, runSpacing: 6, children: badges),
            const SizedBox(height: 10),
          ],
          const Divider(color: Colors.white10, height: 1),
          const SizedBox(height: 10),
          ...occurrences,
        ],
      ),
    );
  }

  static Widget buildMaintenanceOccurrenceRow({
    required double mileage,
    double? price,
    String priceFallbackLabel = 'Incluso no total',
    String? dateStr,
    double topMargin = 0,
  }) {
    final hasPrice = price != null && price > 0;
    return Container(
      margin: EdgeInsets.only(top: topMargin),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                const Icon(Icons.build_circle, size: 16, color: Colors.amber),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    dateStr != null
                        ? "${mileage.toPtBr(0)} km ($dateStr)"
                        : "${mileage.toPtBr(0)} km",
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: textLight,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            hasPrice ? "R\$ ${price.toPtBr(2)}" : priceFallbackLabel,
            style: TextStyle(
              color: hasPrice ? textLight : Colors.white54,
              fontWeight: hasPrice ? FontWeight.w600 : FontWeight.normal,
              fontStyle: hasPrice ? FontStyle.normal : FontStyle.italic,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

extension PtBrNumberFormat on num {
  String toPtBr([int decimals = 2]) {
    final fixed = toStringAsFixed(decimals);
    final parts = fixed.split('.');
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    return decimals > 0 ? '$intPart,${parts[1]}' : intPart;
  }
}

double? parsePtBr(String text) {
  final clean = text.trim();
  if (clean.isEmpty) return null;
  // Se tiver vírgula (ex: "1.480,50" ou "45,90"), '.' é milhar e ',' é decimal
  if (clean.contains(',')) {
    return double.tryParse(clean.replaceAll('.', '').replaceAll(',', '.'));
  }
  // Se tiver ponto no formato de milhar exato de 3 em 3 casas (ex: "100.000" ou "1.250.000")
  if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(clean)) {
    return double.tryParse(clean.replaceAll('.', ''));
  }
  return double.tryParse(clean);
}

String monthLabel(DateTime date) {
  const months = [
    'Janeiro',
    'Fevereiro',
    'Março',
    'Abril',
    'Maio',
    'Junho',
    'Julho',
    'Agosto',
    'Setembro',
    'Outubro',
    'Novembro',
    'Dezembro',
  ];
  return '${months[date.month - 1]} ${date.year}';
}

String formatDatePtBr(DateTime date) {
  final d = date.day.toString().padLeft(2, '0');
  final m = date.month.toString().padLeft(2, '0');
  return '$d/$m/${date.year}';
}

String efficiencyUnitFor(String? vehicleType) {
  switch (vehicleType) {
    case 'ELECTRIC':
      return 'km/kWh';
    case 'PLUGIN_HYBRID':
      return 'km/MJ';
    default:
      return 'km/L';
  }
}

int efficiencyDecimalsFor(String? vehicleType) =>
    vehicleType == 'PLUGIN_HYBRID' ? 3 : 1;

double? extractEfficiencyValue({
  required String? vehicleType,
  double? kmPerLiter,
  double? kmPerKwh,
  double? kmPerMj,
}) {
  switch (vehicleType) {
    case 'ELECTRIC':
      return kmPerKwh;
    case 'PLUGIN_HYBRID':
      return kmPerMj;
    default:
      return kmPerLiter;
  }
}

String? formatEfficiencyLabel({
  required String? vehicleType,
  double? kmPerLiter,
  double? kmPerKwh,
  double? kmPerMj,
}) {
  final val = extractEfficiencyValue(
    vehicleType: vehicleType,
    kmPerLiter: kmPerLiter,
    kmPerKwh: kmPerKwh,
    kmPerMj: kmPerMj,
  );
  if (val == null) return null;
  return '${val.toPtBr(efficiencyDecimalsFor(vehicleType))} ${efficiencyUnitFor(vehicleType)}';
}

bool isValueDiscrepant(List<double> values) {
  if (values.length < 2) return false;
  final minVal = values.reduce((a, b) => a < b ? a : b);
  final maxVal = values.reduce((a, b) => a > b ? a : b);
  return minVal <= 0 || (maxVal / (minVal > 0 ? minVal : 1)) >= 2.5;
}

String calculateModeKm(List<double> values) {
  if (values.isEmpty) return '--';
  if (values.length == 1) {
    return '${values.first.toPtBr(0)} km';
  }
  final exactCounts = <int, int>{};
  for (final v in values) {
    final km = v.round();
    exactCounts[km] = (exactCounts[km] ?? 0) + 1;
  }
  int bestKm = exactCounts.keys.first;
  int maxCount = 0;
  exactCounts.forEach((km, count) {
    if (count > maxCount) {
      maxCount = count;
      bestKm = km;
    }
  });
  if (maxCount > 1) {
    return '${bestKm.toDouble().toPtBr(0)} km (${maxCount}x)';
  }
  final thousandCounts = <int, int>{};
  for (final v in values) {
    final bucket = ((v / 1000).round()) * 1000;
    thousandCounts[bucket] = (thousandCounts[bucket] ?? 0) + 1;
  }
  int bestBucket = thousandCounts.keys.first;
  int maxBucketCount = 0;
  thousandCounts.forEach((bucket, count) {
    if (count > maxBucketCount) {
      maxBucketCount = count;
      bestBucket = bucket;
    }
  });
  if (maxBucketCount > 1) {
    return '~${bestBucket.toDouble().toPtBr(0)} km (${maxBucketCount}x)';
  }
  return 'Sem repetição';
}

String calculateModePrice(List<double> prices) {
  if (prices.isEmpty) return '--';
  if (prices.length == 1) {
    return 'R\$ ${prices.first.toPtBr(2)}';
  }
  final exactCounts = <double, int>{};
  for (final p in prices) {
    final rounded = double.parse(p.toStringAsFixed(2));
    exactCounts[rounded] = (exactCounts[rounded] ?? 0) + 1;
  }
  double bestPrice = exactCounts.keys.first;
  int maxCount = 0;
  exactCounts.forEach((price, count) {
    if (count > maxCount) {
      maxCount = count;
      bestPrice = price;
    }
  });
  if (maxCount > 1) {
    return 'R\$ ${bestPrice.toPtBr(2)} (${maxCount}x)';
  }
  final bucketCounts = <int, int>{};
  for (final p in prices) {
    final bucket = ((p / 50).round()) * 50;
    bucketCounts[bucket] = (bucketCounts[bucket] ?? 0) + 1;
  }
  int bestBucket = bucketCounts.keys.first;
  int maxBucketCount = 0;
  bucketCounts.forEach((b, count) {
    if (count > maxBucketCount) {
      maxBucketCount = count;
      bestBucket = b;
    }
  });
  if (maxBucketCount > 1) {
    return '~R\$ ${bestBucket.toDouble().toPtBr(0)} (${maxBucketCount}x)';
  }
  return 'Sem repetição';
}

/// Formatador para números inteiros com separador de milhar '.' (ex: 1000 -> 1.000)
class ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final cleanNumber = BigInt.tryParse(digitsOnly)?.toString() ?? digitsOnly;
    final formatted = cleanNumber.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Formatador monetário estilo máquina de cartão / ATM:
/// Digita 1 -> 0,01 | 10 -> 0,10 | 100 -> 1,00 | 100000 -> 1.000,00
class CurrencyInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final int cents = int.tryParse(digitsOnly) ?? 0;
    final int whole = cents ~/ 100;
    final int fraction = cents % 100;
    final fractionStr = fraction.toString().padLeft(2, '0');
    final wholeStr = whole.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    final formatted = '$wholeStr,$fractionStr';
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Converte texto formatado (ex: "1.250,50") de volta para double (ex: 1250.50)
double? parseFormattedDouble(String text) {
  final clean = text.replaceAll('.', '').replaceAll(',', '.').trim();
  return double.tryParse(clean);
}

/// Converte texto formatado (ex: "150.000") de volta para int (ex: 150000)
int? parseFormattedInt(String text) {
  final clean = text.replaceAll(RegExp(r'\D'), '').trim();
  return int.tryParse(clean);
}

/// Formatador decimal configurável (ex: 1 casa decimal para Litros e kWh):
/// Com 1 casa: digita 4 -> 0,4 | 45 -> 4,5 | 450 -> 45,0
class DecimalInputFormatter extends TextInputFormatter {
  final int decimalPlaces;

  const DecimalInputFormatter({this.decimalPlaces = 1});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue(text: '');
    }

    final int totalUnits = int.tryParse(digitsOnly) ?? 0;
    int factor = 1;
    for (int i = 0; i < decimalPlaces; i++) {
      factor *= 10;
    }

    final int whole = totalUnits ~/ factor;
    final int fraction = totalUnits % factor;

    final fractionStr = fraction.toString().padLeft(decimalPlaces, '0');
    final wholeStr = whole.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );

    final formatted = '$wholeStr,$fractionStr';
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
